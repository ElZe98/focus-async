import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/task_model.dart';
import '../data/repositories/task_repository.dart';
import '../../../core/sync/sync_manager.dart';

final taskRepositoryProvider = Provider((ref) => TaskRepository());

final taskListProvider = NotifierProvider<TaskListNotifier, List<TaskModel>>(() {
  return TaskListNotifier();
});

final trashListProvider = FutureProvider<List<TaskModel>>((ref) async {
  final repo = ref.watch(taskRepositoryProvider);
  return await repo.getDeletedTasks();
});

final taskProvider = Provider.family<TaskModel?, String>((ref, id) {
  final tasks = ref.watch(taskListProvider);
  return tasks.cast<TaskModel?>().firstWhere((t) => t?.id == id, orElse: () => null);
});

class TaskListNotifier extends Notifier<List<TaskModel>> {
  late TaskRepository _repository;

  @override
  List<TaskModel> build() {
    _repository = ref.watch(taskRepositoryProvider);
    refresh();
    return [];
  }

  Future<void> refresh() async {
    final tasks = await _repository.getActiveTasks();
    state = tasks;
  }

  Future<void> addTask(String title, {int priority = 0}) async {
    await _repository.insertTask(title, priority: priority);
    await refresh();
    ref.read(syncProvider).sync(force: true);
  }

  Future<void> softDeleteTask(String id) async {
    await _repository.softDeleteTask(id);
    await refresh();
    ref.invalidate(trashListProvider);
    ref.read(syncProvider).sync(force: true);
  }

  Future<void> restoreTask(String id) async {
    await _repository.restoreTask(id);
    await refresh();
    ref.invalidate(trashListProvider);
    ref.read(syncProvider).sync(force: true);
  }

  /* 物理删除被禁止，仅保留逻辑删除以确保数据安全 */

  Future<void> updateTaskTitle(String id, String newTitle) async {
    final task = await _repository.getTaskById(id);
    if (task != null) {
      await _repository.updateTask(task.copyWith(title: newTitle));
      await refresh();
      ref.read(syncProvider).sync(force: true);
    }
  }

  Future<void> updateTaskDetails(String id, String newTitle, String? newNotes, {DateTime? startTime, DateTime? deadline}) async {
    final task = await _repository.getTaskById(id);
    if (task != null) {
      await _repository.updateTask(task.copyWith(
        title: newTitle,
        notes: newNotes,
        startTime: startTime,
        deadline: deadline,
        clearStartTime: startTime == null,
        clearDeadline: deadline == null,
      ));
      await refresh();
      ref.read(syncProvider).sync(force: true);
    }
  }

  Future<void> updateTaskPriority(String id, int priority) async {
    final task = await _repository.getTaskById(id);
    if (task != null) {
      await _repository.updateTask(task.copyWith(priority: priority));
      await refresh();
      ref.read(syncProvider).sync(force: true);
    }
  }

  Future<void> toggleTaskStatus(String id) async {
    final task = await _repository.getTaskById(id);
    if (task != null) {
      final newStatus = task.status == 'completed' ? 'todo' : 'completed';
      await _repository.updateTask(task.copyWith(status: newStatus));
      await refresh();
      ref.read(syncProvider).sync(force: true);
    }
  }
}
