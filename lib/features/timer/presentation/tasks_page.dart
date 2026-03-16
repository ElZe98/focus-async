import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/task_provider.dart';
import '../providers/tag_provider.dart';
import '../data/models/task_model.dart';
import '../data/models/tag_model.dart';
import '../../../core/sync/sync_manager.dart';
import '../../stats/providers/stats_provider.dart';
import 'tag_management_page.dart';
import 'trash_page.dart';

class TasksPage extends ConsumerStatefulWidget {
  const TasksPage({super.key});

  @override
  ConsumerState<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends ConsumerState<TasksPage> {
  final TextEditingController _taskController = TextEditingController();
  bool _showCompleted = false; // 控制是否显示已完成任务

  Future<void> _showEditDialog(TaskModel task) async {
    final titleController = TextEditingController(text: task.title);
    int selectedPriority = task.priority;
    
    return showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('编辑任务'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: '任务名称'),
                  autofocus: true,
                ),
                const SizedBox(height: 20),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('优先级', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildPriorityOption(setDialogState, 0, '低', Colors.grey, selectedPriority, (v) => setDialogState(() => selectedPriority = v)),
                    _buildPriorityOption(setDialogState, 1, '中', Colors.orange, selectedPriority, (v) => setDialogState(() => selectedPriority = v)),
                    _buildPriorityOption(setDialogState, 2, '高', Colors.red, selectedPriority, (v) => setDialogState(() => selectedPriority = v)),
                  ],
                ),
                const SizedBox(height: 20),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('标签 (Tagging)', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                _buildTagSelector(task.id),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
            ElevatedButton(
              onPressed: () {
                if (titleController.text.isNotEmpty) {
                  ref.read(taskListProvider.notifier).updateTaskTitle(task.id, titleController.text);
                  if (selectedPriority != task.priority) {
                    ref.read(taskListProvider.notifier).updateTaskPriority(task.id, selectedPriority);
                  }
                  Navigator.pop(context);
                }
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityOption(StateSetter setDialogState, int value, String label, Color color, int selected, void Function(int) onSelected) {
    bool isSelected = selected == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: color.withValues(alpha: 0.3),
      onSelected: (bool selected) {
        if (selected) onSelected(value);
      },
    );
  }


  Widget _buildTagSelector(String taskId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Consumer(builder: (context, ref, _) {
          final allTagsAsync = ref.watch(tagListProvider);
          final taskTagsAsync = ref.watch(taskTagsProvider(taskId));
          
          return allTagsAsync.when(
            data: (tags) => Wrap(
              spacing: 8,
              runSpacing: 4,
              children: tags.map((tag) {
                final isSelected = taskTagsAsync.maybeWhen(
                  data: (tTags) => tTags.any((t) => t.id == tag.id),
                  orElse: () => false,
                );
                return FilterChip(
                  label: Text(tag.name, style: TextStyle(
                    fontSize: 12, 
                    color: isSelected ? Colors.white : _parseColor(tag.color),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  )),
                  selected: isSelected,
                  selectedColor: _parseColor(tag.color),
                  checkmarkColor: Colors.white,
                  onSelected: (selected) async {
                    if (selected) {
                      await ref.read(tagRepositoryProvider).linkTagToTask(taskId, tag.id);
                    } else {
                      await ref.read(tagRepositoryProvider).unlinkTagFromTask(taskId, tag.id);
                    }
                    if (mounted) ref.invalidate(taskTagsProvider(taskId));
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: _parseColor(tag.color).withValues(alpha: 0.5)),
                  ),
                );
              }).toList(),
            ),
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('错误: $e'),
          );
        }),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TagManagementPage())),
          icon: const Icon(Icons.settings_outlined, size: 16),
          label: const Text('管理标签', style: TextStyle(fontSize: 12)),
        ),
      ],
    );
  }

  Color _parseColor(String? colorStr) {
    if (colorStr == null || !colorStr.startsWith('#')) return Colors.grey;
    try {
      return Color(int.parse(colorStr.substring(1), radix: 16) + 0xFF000000);
    } catch (_) {
      return Colors.grey;
    }
  }

  void _addTask() async {
    if (_taskController.text.isNotEmpty) {
      final title = _taskController.text;
      _taskController.clear();
      await ref.read(taskListProvider.notifier).addTask(title);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allTasks = ref.watch(taskListProvider);
    final selectedTags = ref.watch(selectedTagsProvider);
    final tagsAsync = ref.watch(tagListProvider);
    final statsDataAsync = ref.watch(statsDataProvider);

    // 计算过滤后的任务
    final tasks = allTasks.where((task) {
      if (!_showCompleted && task.status == 'completed') return false;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('任务中心', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(_showCompleted ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            tooltip: _showCompleted ? '隐藏已完成' : '显示已完成',
            onPressed: () => setState(() => _showCompleted = !_showCompleted),
          ),
          IconButton(
            icon: const Icon(Icons.label_important_outline),
            tooltip: '管理标签',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TagManagementPage())),
          ),
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () => ref.read(syncProvider).sync(force: true),
            tooltip: '强制同步',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'trash') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const TrashPage()));
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'trash',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep_outlined, size: 20),
                    SizedBox(width: 8),
                    Text('回收站'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // 标签过滤器
          tagsAsync.when(
            data: (tags) => tags.isEmpty ? const SizedBox.shrink() : Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: tags.map((tag) {
                  final isSelected = selectedTags.contains(tag.id);
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(tag.name),
                      selected: isSelected,
                      onSelected: (val) {
                        ref.read(selectedTagsProvider.notifier).toggle(tag.id);
                      },
                      avatar: CircleAvatar(backgroundColor: _parseColor(tag.color), radius: 6),
                    ),
                  );
                }).toList(),
              ),
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _taskController,
                    decoration: InputDecoration(
                      hintText: '写下你的下一个目标...',
                      hintStyle: TextStyle(color: Theme.of(context).disabledColor.withValues(alpha: 0.8), fontSize: 14),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.normal),
                    onSubmitted: (_) => _addTask(),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filled(
                  onPressed: _addTask,
                  icon: const Icon(Icons.add),
                  style: IconButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => await ref.read(syncProvider).sync(force: true),
              child: tasks.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      itemCount: tasks.length,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemBuilder: (context, index) => _buildTaskItem(tasks[index], statsDataAsync),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.5,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.checklist_outlined, size: 64, color: Colors.grey.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            const Text('在这里开始你的高效一天', style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskItem(TaskModel task, AsyncValue<StatsData> statsDataAsync) {
    final isCompleted = task.status == 'completed';
    final taskTags = ref.watch(taskTagsProvider(task.id));
    final selectedFilterTags = ref.watch(selectedTagsProvider);

    // 执行标签筛选过滤
    if (selectedFilterTags.isNotEmpty) {
      return taskTags.maybeWhen(
        data: (tags) {
          final hasMatch = tags.any((t) => selectedFilterTags.contains(t.id));
          if (!hasMatch) return const SizedBox.shrink();
          return _buildTaskCard(task, tags, isCompleted, statsDataAsync);
        },
        orElse: () => const SizedBox.shrink(),
      );
    }

    return taskTags.maybeWhen(
      data: (tags) => _buildTaskCard(task, tags, isCompleted, statsDataAsync),
      loading: () => _buildTaskCard(task, [], isCompleted, statsDataAsync),
      orElse: () => _buildTaskCard(task, [], isCompleted, statsDataAsync),
    );
  }

  Widget _buildTaskCard(TaskModel task, List<TagModel> tags, bool isCompleted, AsyncValue<StatsData> statsDataAsync) {
    Color priorityColor = Colors.transparent;
    if (task.priority == 1) priorityColor = Colors.orange;
    if (task.priority == 2) priorityColor = Colors.red;

    // 获取番茄数
    int pomos = 0;
    statsDataAsync.whenData((data) {
      pomos = data.detailedRecords.where((r) => r['taskId'] == task.id).length;
    });

    return Dismissible(
      key: Key(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(color: Colors.red.shade400, borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => ref.read(taskListProvider.notifier).softDeleteTask(task.id),
      child: Card(
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.1)),
        ),
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: priorityColor, width: 4)),
            borderRadius: const BorderRadius.only(topRight: Radius.circular(12), bottomRight: Radius.circular(12)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.only(left: 8, right: 12),
            leading: Checkbox(
              value: isCompleted,
              onChanged: (_) => ref.read(taskListProvider.notifier).toggleTaskStatus(task.id),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            ),
            title: Text(
              task.title,
              style: TextStyle(
                decoration: isCompleted ? TextDecoration.lineThrough : null,
                color: isCompleted ? Colors.grey : null,
                fontWeight: FontWeight.normal,
              ),
            ),
            subtitle: _buildTaskSubtitle(tags, pomos),
            trailing: IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: () {
                _showEditDialog(task);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTaskSubtitle(List<TagModel> tags, int pomos) {
    if (tags.isEmpty && pomos == 0) return const SizedBox.shrink();

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (pomos > 0) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.timer_outlined, size: 10, color: Colors.orange),
                const SizedBox(width: 2),
                Text('$pomos', style: const TextStyle(fontSize: 10, color: Colors.orange, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(width: 4),
        ],
        ...tags.map((t) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: _parseColor(t.color).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: _parseColor(t.color).withValues(alpha: 0.2)),
          ),
          child: Text(t.name, style: TextStyle(
            fontSize: 10, 
            color: _parseColor(t.color),
            fontWeight: FontWeight.normal,
          )),
        )),
      ],
    );
  }
}
