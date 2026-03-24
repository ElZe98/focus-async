import 'dart:async';
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/focus_record.dart';
import '../data/repositories/record_repository.dart';
import '../../heatmap/providers/heatmap_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../../core/services/tray_notif_service.dart';
import '../../../core/sync/sync_manager.dart';
import 'habit_provider.dart';
import '../../../core/services/focus_mode_service.dart';

enum TimerState {
  idle,
  running,
  paused,
  completed,
  interrupted,
  resting
}

class FocusTimerState {
  final TimerState status;
  final int remainingSeconds;
  final int plannedSeconds;
  final String? currentRecordId;
  final DateTime? currentStartTime;
  final DateTime? expectedEndTime; // 新增：预期的结束时刻
  final bool isRestingPhase;
  final String? currentTaskId;
  final String? currentHabitId; // 新增：当前关联的习惯 ID
  final int completedSessionsCount;
  
  const FocusTimerState({
    required this.status,
    required this.remainingSeconds,
    required this.plannedSeconds,
    this.currentRecordId,
    this.currentStartTime,
    this.expectedEndTime,
     this.isRestingPhase = false,
    this.currentTaskId,
    this.currentHabitId,
    this.completedSessionsCount = 0,
  });

  FocusTimerState copyWith({
    TimerState? status,
    int? remainingSeconds,
    int? plannedSeconds,
    String? currentRecordId,
    DateTime? currentStartTime,
    DateTime? expectedEndTime,
    bool? isRestingPhase,
    String? currentTaskId,
    String? currentHabitId,
    int? completedSessionsCount,
  }) {
    return FocusTimerState(
      status: status ?? this.status,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      plannedSeconds: plannedSeconds ?? this.plannedSeconds,
      currentRecordId: currentRecordId ?? this.currentRecordId,
      currentStartTime: currentStartTime ?? this.currentStartTime,
      expectedEndTime: expectedEndTime ?? this.expectedEndTime,
      isRestingPhase: isRestingPhase ?? this.isRestingPhase,
      currentTaskId: currentTaskId ?? this.currentTaskId,
      currentHabitId: currentHabitId ?? this.currentHabitId,
      completedSessionsCount: completedSessionsCount ?? this.completedSessionsCount,
    );
  }
}

class FocusTimerNotifier extends Notifier<FocusTimerState> with WidgetsBindingObserver {
  Timer? _ticker;
  bool _isResetting = false;
  late DateTime _lastCheckDate;
  
  final _uuid = const Uuid();

  @override
  FocusTimerState build() {
    // Register lifecycle observer
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      _ticker?.cancel();
      WidgetsBinding.instance.removeObserver(this);
    });
    
    // Watch settings to get default durations
    final settingsAsync = ref.watch(settingsProvider);
    final focusSeconds = settingsAsync.maybeWhen(
      data: (settings) => settings.focusDuration,
      orElse: () => 25 * 60, // Fallback
    );

    // 初始化日期
    _lastCheckDate = DateTime.now();

    return FocusTimerState(
      status: TimerState.idle,
      remainingSeconds: focusSeconds,
      plannedSeconds: focusSeconds,
      isRestingPhase: false,
      completedSessionsCount: 0,
    );
  }

  void start() async {
    if (state.status == TimerState.running || _isResetting) return;

    // 1. 强制清理旧的 Ticker，彻底解决“跳秒”问题
    _ticker?.cancel();
    _ticker = null;

    // First time start from idle => create DB record
    if (state.status == TimerState.idle || state.status == TimerState.completed || state.status == TimerState.interrupted) {
      final newRecordId = _uuid.v4();
      final now = DateTime.now();

      state = state.copyWith(
        status: TimerState.running,
        currentRecordId: newRecordId,
        currentStartTime: now,
        // 设置目标结束时刻锚点
        expectedEndTime: now.add(Duration(seconds: state.plannedSeconds)),
        remainingSeconds: state.plannedSeconds,
      );
    } else {
      // Resume from paused - 基于剩余秒数重新锁定目标结束时刻
      state = state.copyWith(
        status: TimerState.running,
        expectedEndTime: DateTime.now().add(Duration(seconds: state.remainingSeconds)),
      );
    }

    // 开启系统级别专注模式
    ref.read(focusModeServiceProvider).enableFocusMode();

    // 采用每秒对齐一次系统时间的策略，即便中间跳过几秒（后台挂起），回来也能瞬间对齐
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      _tick();
    });
  }

  void _tick() {
    if (state.expectedEndTime == null) return;
    if (state.status != TimerState.running && state.status != TimerState.resting) {
      _ticker?.cancel();
      return;
    }
    
    final now = DateTime.now();
    final remaining = state.expectedEndTime!.difference(now).inSeconds;
    
    if (remaining > 0) {
      // 始终从 DateTime 差值中取数，保证精准
      state = state.copyWith(remainingSeconds: remaining);
      if (state.status == TimerState.running) {
        ref.read(trayServiceProvider).updateTray();
      }
    } else {
      if (state.status == TimerState.running) {
        _completeTimer();
      } else {
        reset(); // 休息结束，回到待机
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // 1. 跨日检测：应用回到前台时，如果日期变了，强制刷新首页数据
      final now = DateTime.now();
      if (now.year != _lastCheckDate.year || 
          now.month != _lastCheckDate.month || 
          now.day != _lastCheckDate.day) {
        _lastCheckDate = now;
        ref.invalidate(todayStatsProvider);
        ref.invalidate(todayRecordsProvider);
        ref.invalidate(heatmapDataProvider);
      }

      // 2. 自动同步：回到前台时进行一次静默同步（延时执行防止并发冲突）
      Future.delayed(const Duration(milliseconds: 500), () {
        if (ref.exists(syncProvider)) {
          ref.read(syncProvider).sync();
        }
      });

      // 3. 核心修复点：应用回到前台时，立即主动校准时间（支持所有计时状态）
      if (this.state.status == TimerState.running || this.state.status == TimerState.resting) {
        _tick(); 
      }
    }
  }

  void pause() {
    _ticker?.cancel();
    state = state.copyWith(status: TimerState.paused);
    // 暂停时关闭系统级专注模式
    ref.read(focusModeServiceProvider).disableFocusMode();
  }

  void reset() async {
    if (state.status == TimerState.running || state.status == TimerState.paused) {
      interrupt();
      return;
    }
    
    // Set a guard to prevent immediate restart during logical reset
    _isResetting = true;
    _ticker?.cancel();
    _ticker = null;

    final settingsAsync = ref.read(settingsProvider);
    final focusSeconds = settingsAsync.maybeWhen(
      data: (settings) => settings.focusDuration,
      orElse: () => 25 * 60,
    );

    state = FocusTimerState(
      status: TimerState.idle,
      remainingSeconds: focusSeconds,
      plannedSeconds: focusSeconds,
      isRestingPhase: false,
      currentTaskId: state.currentTaskId, // 保留当前任务选择
      currentHabitId: state.currentHabitId, // 保留当前习惯选择
      completedSessionsCount: 0,
    );
    
    await Future.delayed(const Duration(milliseconds: 100));
    _isResetting = false;
  }
  
  void setDuration(int seconds) {
    if (state.status == TimerState.idle) {
      state = state.copyWith(
        remainingSeconds: seconds,
        plannedSeconds: seconds,
      );
    }
  }

  void setCurrentTask(String? taskId) {
    state = state.copyWith(currentTaskId: taskId);
  }

  void setHabit(String? habitId) {
    state = state.copyWith(currentHabitId: habitId);
  }

  void interrupt() async {
    _ticker?.cancel();
    final previousState = state;
    
    state = state.copyWith(status: TimerState.interrupted);
    // 中断时关闭系统级专注模式
    ref.read(focusModeServiceProvider).disableFocusMode();
    
    if (previousState.currentRecordId != null && previousState.currentStartTime != null) {
      final now = DateTime.now();
      final actualSeconds = now.difference(previousState.currentStartTime!).inSeconds;

      // Only record if duration is at least 1 minute (60 seconds)
      if (actualSeconds >= 60) {
        final recordToSave = FocusRecord(
          id: previousState.currentRecordId!,
          taskId: previousState.currentTaskId,
          habitId: previousState.currentHabitId, // 关键：注入关联习惯
          deviceId: 'local_device',
          platform: Platform.operatingSystem,
          startTime: previousState.currentStartTime!,
          endTime: now,
          durationPlanned: previousState.plannedSeconds,
          durationActual: actualSeconds,
          status: 'interrupted',
          syncStatus: 'pending',
          createdAt: previousState.currentStartTime!,
          updatedAt: now,
        );
        
        await ref.read(recordRepositoryProvider).insertRecord(recordToSave);
        ref.invalidate(todayStatsProvider);
        ref.invalidate(todayRecordsProvider); 
        ref.invalidate(heatmapDataProvider);
        
        // 自动触发一次同步 (强制，不受 5 分钟限制)
        ref.read(syncProvider).sync(force: true);
      }
    }
  }

  void _completeTimer() async {
    _ticker?.cancel();
    final previousState = state;
    
    state = state.copyWith(status: TimerState.completed, remainingSeconds: 0);
    // 完成时关闭系统级专注模式 (进入休息前恢复)
    ref.read(focusModeServiceProvider).disableFocusMode();
    
    if (previousState.currentRecordId != null && previousState.currentStartTime != null) {
      final now = DateTime.now();
      
      // 核心修复: 如果预期结束时间存在且早于当前系统时间（挂在后台过了很久才唤醒），则使用预期的结束时间
      final actualEndTime = previousState.expectedEndTime != null && previousState.expectedEndTime!.isBefore(now)
          ? previousState.expectedEndTime! 
          : now;

      // Only record if planned duration is at least 1 minute
      if (previousState.plannedSeconds >= 60) {
        final recordToSave = FocusRecord(
          id: previousState.currentRecordId!,
          taskId: previousState.currentTaskId,
          habitId: previousState.currentHabitId, // 关键：注入关联习惯
          deviceId: 'local_device',
          platform: Platform.operatingSystem,
          startTime: previousState.currentStartTime!,
          endTime: actualEndTime,
          durationPlanned: previousState.plannedSeconds,
          durationActual: previousState.plannedSeconds,
          status: 'completed',
          syncStatus: 'pending',
          createdAt: previousState.currentStartTime!,
          updatedAt: now, // updateAt 必须永远是写入数据的时刻
        );
        
        await ref.read(recordRepositoryProvider).insertRecord(recordToSave);
        ref.invalidate(todayStatsProvider);
        ref.invalidate(todayRecordsProvider); 
        ref.invalidate(heatmapDataProvider);
        
        // 自动触发同步 (强制，不受 5 分钟限制)
        ref.read(syncProvider).sync(force: true);

        // 核心：如果是习惯任务，自动触发打卡。并且传入 actualEndTime 作为真正的完成时间，防止习惯记录算到第二天
        if (previousState.currentHabitId != null) {
          ref.read(habitListProvider.notifier).checkIn(
            previousState.currentHabitId!,
            associatedRecordId: previousState.currentRecordId,
            completedAt: actualEndTime,
          );
        }
      }
    }
    
    // Transition to resting phase logic
    final settingsAsync = ref.read(settingsProvider);
    final settings = settingsAsync.asData?.value;
    final isAutoBreak = settings?.autoStartBreak ?? false;
    final longBreakInterval = settings?.longBreakInterval ?? 4;
    
    // 增加计数
    final newCount = previousState.completedSessionsCount + 1;
    final isLongBreak = newCount >= longBreakInterval;
    
    final breakDuration = isLongBreak
        ? (settings?.longBreakDuration ?? 15 * 60)
        : (settings?.shortBreakDuration ?? 5 * 60);

    state = state.copyWith(
      status: TimerState.completed, 
      remainingSeconds: breakDuration,
      plannedSeconds: breakDuration,
      isRestingPhase: true,
      completedSessionsCount: isLongBreak ? 0 : newCount, // 触发长假后重置
    );
    
    if (isAutoBreak) {
      startRest();
    }
    
    // Show completion notification and update tray
    await ref.read(trayServiceProvider).showCompletionNotif();
    ref.read(trayServiceProvider).updateTray();
  }

  void startRest() {
    final now = DateTime.now();
    state = state.copyWith(
      status: TimerState.resting,
      expectedEndTime: now.add(Duration(seconds: state.remainingSeconds)),
    );
    
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      _tick();
    });
  }

  void skipRest() {
    reset();
    ref.read(trayServiceProvider).updateTray();
  }
}

final recordRepositoryProvider = Provider<RecordRepository>((ref) {
  return RecordRepository();
});

final todayStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repo = ref.read(recordRepositoryProvider);
  return await repo.getTodaySummary();
});

final todayRecordsProvider = FutureProvider<List<FocusRecord>>((ref) async {
  final repo = ref.read(recordRepositoryProvider);
  final now = DateTime.now();
  final startOfDay = DateTime(now.year, now.month, now.day);
  final endOfDay = startOfDay.add(const Duration(hours: 23, minutes: 59, seconds: 59));
  return repo.getRecordsBetween(startOfDay, endOfDay, statuses: ['completed', 'interrupted']);
});

// Ensure proper cleanup
final focusTimerProvider = NotifierProvider<FocusTimerNotifier, FocusTimerState>(() {
  return FocusTimerNotifier();
});
