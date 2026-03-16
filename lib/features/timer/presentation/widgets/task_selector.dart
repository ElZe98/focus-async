import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/task_provider.dart';
import '../../providers/timer_provider.dart';

class TaskSelector extends ConsumerWidget {
  const TaskSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(taskListProvider);
    final timerState = ref.watch(focusTimerProvider);
    final currentTaskId = timerState.currentTaskId;
    final currentTask = tasks.where((t) => t.id == currentTaskId).firstOrNull;

    return Column(
      children: [
        GestureDetector(
          onTap: () => _showTaskPicker(context, ref),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.assignment_outlined,
                  size: 16,
                  color: Theme.of(context).primaryColor,
                ),
                const SizedBox(width: 8),
                Text(
                  currentTask?.title ?? '选择任务...',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: currentTask != null 
                        ? Theme.of(context).textTheme.bodyLarge?.color 
                        : Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.keyboard_arrow_down, size: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showTaskPicker(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const TaskPickerSheet(),
    );
  }
}

class TaskPickerSheet extends ConsumerStatefulWidget {
  const TaskPickerSheet({super.key});

  @override
  ConsumerState<TaskPickerSheet> createState() => _TaskPickerSheetState();
}

class _TaskPickerSheetState extends ConsumerState<TaskPickerSheet> {
  final _controller = TextEditingController();

  void _addTask() {
    if (_controller.text.trim().isEmpty) return;
    ref.read(taskListProvider.notifier).addTask(_controller.text.trim());
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final allTasks = ref.watch(taskListProvider);
    final tasks = allTasks.where((t) => t.status != 'completed' && !t.isDeleted).toList();
    final currentTaskId = ref.watch(focusTimerProvider).currentTaskId;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '我的任务',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ],
          ),
          const SizedBox(height: 16),
          // Add Task Input
          TextField(
            controller: _controller,
            decoration: InputDecoration(
              hintText: '新增任务...',
              suffixIcon: IconButton(
                onPressed: _addTask,
                icon: const Icon(Icons.add_circle, color: Colors.orange),
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onSubmitted: (_) => _addTask(),
          ),
          const SizedBox(height: 20),
          // Task List
          Flexible(
            child: tasks.isEmpty
                ? const Center(child: Text('暂无任务，快去添加吧'))
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: tasks.length,
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      final isSelected = task.id == currentTaskId;
                      return ListTile(
                        onTap: () {
                          ref.read(focusTimerProvider.notifier).setCurrentTask(task.id);
                          Navigator.pop(context);
                        },
                        title: Text(
                          task.title,
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected ? Theme.of(context).primaryColor : null,
                          ),
                        ),
                        trailing: isSelected ? const Icon(Icons.check_circle, color: Colors.orange) : null,
                        contentPadding: EdgeInsets.zero,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
