import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/timer_provider.dart';
import '../../settings/providers/settings_provider.dart';
import './widgets/task_selector.dart';
import './widgets/sync_status_badge.dart';

class TimerPage extends ConsumerWidget {
  const TimerPage({super.key});

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _translateStatus(TimerState status) {
    switch (status) {
      case TimerState.idle:
        return '已就绪';
      case TimerState.running:
        return '专注中';
      case TimerState.paused:
        return '已暂停';
      case TimerState.completed:
        return '专注完成';
      case TimerState.interrupted:
        return '专注中止';
      case TimerState.resting:
        return '休息中';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timerState = ref.watch(focusTimerProvider);
    final timerNotifier = ref.read(focusTimerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: const [
          SyncStatusBadge(),
          SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const TaskSelector(),
              const SizedBox(height: 16),
              Text(
                timerState.isRestingPhase 
                    ? (timerState.status == TimerState.completed ? '准备开始休息' : '休息中')
                    : _translateStatus(timerState.status),
                style: TextStyle(
                  color: timerState.status == TimerState.running || timerState.status == TimerState.resting
                      ? Theme.of(context).primaryColor
                      : Theme.of(context).textTheme.bodyMedium?.color,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 120,
                child: timerState.status == TimerState.idle
                    ? TimeWheelDisplay(
                        initialMinutes: timerState.plannedSeconds ~/ 60,
                        primaryColor: Theme.of(context).primaryColor,
                        onMinutesChanged: (_) {},
                        onScrollEnd: (minutes) {
                          timerNotifier.setDuration(minutes * 60);
                          ref.read(settingsProvider.notifier).updateSetting(focusDuration: minutes * 60);
                        },
                      )
                    : Center(
                        child: Text(
                          _formatTime(timerState.remainingSeconds),
                          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            fontSize: 88,
                            height: 1.0,
                            letterSpacing: -2,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 48),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () => timerNotifier.reset(),
                    child: const Text('重置'),
                  ),
                  const SizedBox(width: 20),
                  if (timerState.isRestingPhase) ...[
                    if (timerState.status == TimerState.completed)
                      ElevatedButton(
                        onPressed: () => timerNotifier.startRest(),
                        child: const Text('开始休息', style: TextStyle(fontWeight: FontWeight.bold)),
                      )
                    else if (timerState.status == TimerState.resting) ...[
                      ElevatedButton(
                        onPressed: () => timerNotifier.pause(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.surface,
                          foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
                        ),
                        child: const Text('暂停', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton(
                        onPressed: () => timerNotifier.skipRest(),
                        child: const Text('跳过'),
                      ),
                    ] else
                      ElevatedButton(
                        onPressed: () => timerNotifier.startRest(),
                        child: const Text('继续休息', style: TextStyle(fontWeight: FontWeight.bold)),
                      )
                  ] else if (timerState.status != TimerState.running) 
                    ElevatedButton(
                      onPressed: () => timerNotifier.start(),
                      child: const Text('开始专注', style: TextStyle(fontWeight: FontWeight.bold)),
                    )
                  else 
                    ElevatedButton(
                      onPressed: () => timerNotifier.pause(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.surface,
                        foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
                      ),
                      child: const Text('暂停', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                ],
              ),
              const SizedBox(height: 32),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: ref.watch(todayStatsProvider).when(
                  data: (stats) {
                    final count = stats['count'] ?? 0;
                    final totalSeconds = stats['durationSeconds'] ?? 0;
                    final minutes = totalSeconds ~/ 60;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildStatItem('今日', '$count', context),
                        const SizedBox(width: 40),
                        _buildStatItem('专注时长', '${minutes}m', context),
                      ],
                    );
                  },
                  loading: () => const CircularProgressIndicator(),
                  error: (err, stack) => const Text('Failed to load stats'),
                ),
              ),
              const SizedBox(height: 24),
              // Tomato Wrap Stream
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: ref.watch(todayRecordsProvider).when(
                  data: (records) {
                    if (records.isEmpty) return const SizedBox.shrink();
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      alignment: WrapAlignment.center,
                      children: records.map((record) {
                        final isCompleted = record.status == 'completed';
                        return _buildTomatoIcon(context, isCompleted);
                      }).toList(),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (err, stack) => const SizedBox.shrink(),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTomatoIcon(BuildContext context, bool isCompleted) {
    // A cute custom painted-like widget combining leaf, face, and orange/yellow body
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: isCompleted ? Theme.of(context).primaryColor : Colors.amber.shade400,
        shape: BoxShape.circle,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Stem/Leaf
          Positioned(
            top: 4,
            child: Container(
              width: 10,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.green.shade500,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          // Left Eye
          Positioned(
            top: 14,
            left: 8,
            child: Container(width: 4, height: 4, decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle)),
          ),
          // Right Eye
          Positioned(
            top: 14,
            right: 8,
            child: Container(width: 4, height: 4, decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle)),
          ),
          // Smile Mouth
          Positioned(
            top: 20,
            child: Container(
              width: 8,
              height: 4,
              decoration: const BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(8),
                  bottomRight: Radius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: Theme.of(context).textTheme.displayLarge?.color,
            fontSize: 24, // Slightly larger
            fontWeight: FontWeight.w800, // Make it punchy
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.8),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class TimeWheelDisplay extends ConsumerStatefulWidget {
  final int initialMinutes;
  final ValueChanged<int> onMinutesChanged;
  final ValueChanged<int> onScrollEnd;
  final Color primaryColor;

  const TimeWheelDisplay({
    super.key,
    required this.initialMinutes,
    required this.onMinutesChanged,
    required this.onScrollEnd,
    required this.primaryColor,
  });

  @override
  ConsumerState<TimeWheelDisplay> createState() => _TimeWheelDisplayState();
}

class _TimeWheelDisplayState extends ConsumerState<TimeWheelDisplay> {
  late FixedExtentScrollController _controller;
  bool _isScrolling = false;

  @override
  void initState() {
    super.initState();
    _controller = FixedExtentScrollController(initialItem: widget.initialMinutes - 1);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 120,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.trackpad,
                },
              ),
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification is ScrollStartNotification) {
                    setState(() => _isScrolling = true);
                  } else if (notification is ScrollEndNotification) {
                    setState(() => _isScrolling = false);
                    widget.onScrollEnd(_controller.selectedItem + 1);
                  }
                  return false;
                },
                child: ListWheelScrollView.useDelegate(
                  controller: _controller,
                  itemExtent: 85,
                  perspective: 0.005,
                  diameterRatio: 1.2,
                  physics: const FixedExtentScrollPhysics(),
                  overAndUnderCenterOpacity: _isScrolling ? 0.3 : 0.0,
                  onSelectedItemChanged: (index) {
                    setState(() {});
                    widget.onMinutesChanged(index + 1);
                  },
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: 90,
                    builder: (context, index) {
                      final val = (index + 1).toString().padLeft(2, '0');
                      return Container(
                        alignment: Alignment.center,
                        color: Colors.transparent, // Ensure drag events are caught in empty space
                        child: Text(
                          val,
                          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            fontSize: 80,
                            height: 1.0,
                            color: _controller.hasClients && _controller.selectedItem == index 
                                ? widget.primaryColor 
                                : Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.5),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 6.0), // visual alignment
            child: Text(
              ':00',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: 88,
                height: 1.0,
                letterSpacing: -2,
                color: Theme.of(context).textTheme.bodyMedium?.color, // Softer than displayLarge default
              ),
            ),
          ),
        ],
      ),
    );
  }
}


