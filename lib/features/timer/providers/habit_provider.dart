import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/habit_model.dart';
import '../data/models/habit_log_model.dart';
import '../data/repositories/habit_repository.dart';
import '../../../core/sync/sync_manager.dart';
import 'package:uuid/uuid.dart';

final habitListProvider = NotifierProvider<HabitListNotifier, List<HabitModel>>(HabitListNotifier.new);

class HabitListNotifier extends Notifier<List<HabitModel>> {
  late HabitRepository _repository;

  @override
  List<HabitModel> build() {
    _repository = ref.watch(habitRepositoryProvider);
    _loadHabits();
    return [];
  }

  Future<void> _loadHabits() async {
    state = await _repository.getActiveHabits();
  }

  Future<void> addHabit({
    required String name,
    String color = '#E67E22',
    int? defaultDuration,
    int goalCountPerDay = 1,
    String frequencyType = 'daily',
    int frequencyValue = 1,
    bool autoHideOnDone = false,
  }) async {
    print('FocusSync: HabitListNotifier.addHabit start for "$name"');
    final habit = HabitModel(
      name: name,
      color: color,
      defaultDuration: defaultDuration,
      goalCountPerDay: goalCountPerDay,
      frequencyType: frequencyType,
      frequencyValue: frequencyValue,
      autoHideOnDone: autoHideOnDone,
    );
    try {
      await _repository.insertHabit(habit);
      print('FocusSync: HabitListNotifier.insertHabit success');
      await _loadHabits();
      print('FocusSync: HabitListNotifier.addHabit completed');
      ref.read(syncProvider).sync(force: true);
    } catch (e) {
      print('FocusSync: HabitListNotifier.addHabit ERROR: $e');
      rethrow;
    }
  }

  Future<void> updateHabit(HabitModel habit) async {
    await _repository.updateHabit(habit);
    await _loadHabits();
    ref.read(syncProvider).sync(force: true);
  }

  Future<void> deleteHabit(String id) async {
    await _repository.softDeleteHabit(id);
    await _loadHabits();
    ref.read(syncProvider).sync(force: true);
  }

  Future<void> restoreHabit(String id) async {
    await _repository.restoreHabit(id);
    await _loadHabits();
    ref.read(syncProvider).sync(force: true);
  }


  Future<void> checkIn(String habitId, {String? associatedRecordId, int value = 1, DateTime? completedAt}) async {
    final log = HabitLogModel(
      id: const Uuid().v4(),
      habitId: habitId,
      completedAt: completedAt ?? DateTime.now(),
      value: value,
      associatedRecordId: associatedRecordId,
    );
    await _repository.insertHabitLog(log);
    // Invalidate logs related providers
    ref.invalidate(habitLogsProvider(habitId));
    ref.invalidate(todayHabitLogsProvider);
    ref.invalidate(habitCycleProgressProvider);
    ref.read(syncProvider).sync(force: true);
  }

  Future<void> deleteLog(String habitId, String logId) async {
    await _repository.deleteHabitLog(logId);
    // Invalidate logs related providers
    ref.invalidate(habitLogsProvider(habitId));
    ref.invalidate(todayHabitLogsProvider);
    ref.invalidate(habitCycleProgressProvider);
    ref.read(syncProvider).sync(force: true);
  }
}

final deletedHabitsProvider = FutureProvider<List<HabitModel>>((ref) async {
  final repo = ref.watch(habitRepositoryProvider);
  return await repo.getDeletedHabits();
});

final habitLogsProvider = FutureProvider.family<List<HabitLogModel>, String>((ref, habitId) async {
  final repo = ref.watch(habitRepositoryProvider);
  return await repo.getHabitLogs(habitId);
});


final todayHabitLogsProvider = FutureProvider<List<HabitLogModel>>((ref) async {
  final repo = ref.watch(habitRepositoryProvider);
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
  return await repo.getLogsForDateRange(start, end);
});

final habitCycleProgressProvider = FutureProvider.family<int, HabitModel>((ref, habit) async {
  final repo = ref.watch(habitRepositoryProvider);
  final now = DateTime.now();
  DateTime start;
  
  switch (habit.frequencyType) {
    case 'weekly':
      // 周一作为一周开始
      final dayOffset = now.weekday - 1;
      start = DateTime(now.year, now.month, now.day).subtract(Duration(days: dayOffset));
      break;
    case 'monthly':
      start = DateTime(now.year, now.month, 1);
      break;
    case 'daily':
    default:
      start = DateTime(now.year, now.month, now.day);
      break;
  }
  
  final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
  final logs = await repo.getLogsForDateRange(start, end);
  return logs.where((l) => l.habitId == habit.id).length;
});

final visibleHabitsProvider = FutureProvider<List<HabitModel>>((ref) async {
  return ref.watch(habitListProvider);
});
