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
  bool _showCompleted = false;
  TaskModel? _editingTask; // 当前正在侧边栏编辑的任务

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
    final tagsAsync = ref.watch(tagListProvider);
    final statsDataAsync = ref.watch(statsDataProvider);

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
            onPressed: () => setState(() => _showCompleted = !_showCompleted),
          ),
          IconButton(
            icon: const Icon(Icons.label_important_outline),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TagManagementPage())),
          ),
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () => ref.read(syncProvider).sync(force: true),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'trash') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const TrashPage()));
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'trash', child: Text('回收站')),
            ],
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 800;
          
          return Row(
            children: [
              // 左侧主列表
              Expanded(
                flex: 3,
                child: _buildMainList(tasks, tagsAsync, statsDataAsync, isWide),
              ),
              
              // 右侧编辑面板 (仅桌面端/宽屏显示)
              if (isWide && _editingTask != null)
                Container(
                  width: 380,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFA), // 切换为更纯净的冷白色，增加专业冷峻交互感
                    border: Border(left: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.05))),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 20,
                        offset: const Offset(-5, 0),
                      ),
                    ],
                  ),
                  child: _buildEditPanel(_editingTask!),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMainList(List<TaskModel> tasks, AsyncValue<List<TagModel>> tagsAsync, AsyncValue<StatsData> statsDataAsync, bool isWide) {
    return Column(
      children: [
        // 顶部标签筛选
        _buildTagFilterBar(tagsAsync),
        
        // 任务输入框 (对标设计图)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: TextField(
                    controller: _taskController,
                    decoration: InputDecoration(
                      hintText: '写下你的下一个目标...',
                      hintStyle: TextStyle(color: Colors.grey.withValues(alpha: 0.6), fontSize: 14),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    style: const TextStyle(fontSize: 14),
                    onSubmitted: (_) => _addTask(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFE67E22), // 品牌橙色
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  onPressed: _addTask,
                  icon: const Icon(Icons.add, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
        
        // 任务列表
        Expanded(
          child: ListView.builder(
            itemCount: tasks.length,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            itemBuilder: (context, index) => _buildTaskItem(tasks[index], statsDataAsync, isWide),
          ),
        ),
      ],
    );
  }

  Widget _buildTagFilterBar(AsyncValue<List<TagModel>> tagsAsync) {
    final selectedTags = ref.watch(selectedTagsProvider);
    return tagsAsync.when(
      data: (tags) => tags.isEmpty ? const SizedBox.shrink() : Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: tags.map((tag) {
            final isSelected = selectedTags.contains(tag.id);
            return GestureDetector(
              onTap: () => ref.read(selectedTagsProvider.notifier).toggle(tag.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                margin: const EdgeInsets.only(right: 8, top: 4, bottom: 8),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? Colors.white 
                      : Colors.white.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? _parseColor(tag.color).withValues(alpha: 0.3) : Colors.transparent,
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected 
                          ? _parseColor(tag.color).withValues(alpha: 0.15) 
                          : Colors.black.withValues(alpha: 0.04),
                      blurRadius: isSelected ? 12 : 8,
                      offset: Offset(0, isSelected ? 4 : 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _parseColor(tag.color),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _parseColor(tag.color).withValues(alpha: 0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      tag.name,
                      style: TextStyle(
                        fontSize: 12,
                        color: isSelected ? Colors.black : Colors.black.withValues(alpha: 0.7),
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
      loading: () => const SizedBox.shrink(),
      error: (err, stack) => const SizedBox.shrink(),
    );
  }

  Widget _buildTaskItem(TaskModel task, AsyncValue<StatsData> statsDataAsync, bool isWide) {
    final isCompleted = task.status == 'completed';
    final taskTags = ref.watch(taskTagsProvider(task.id));
    final selectedFilterTags = ref.watch(selectedTagsProvider);

    if (selectedFilterTags.isNotEmpty) {
      return taskTags.maybeWhen(
        data: (tags) {
          final hasMatch = tags.any((t) => selectedFilterTags.contains(t.id));
          if (!hasMatch) return const SizedBox.shrink();
          return _buildTaskCard(task, tags, isCompleted, statsDataAsync, isWide);
        },
        orElse: () => const SizedBox.shrink(),
      );
    }

    return taskTags.maybeWhen(
      data: (tags) => _buildTaskCard(task, tags, isCompleted, statsDataAsync, isWide),
      loading: () => _buildTaskCard(task, [], isCompleted, statsDataAsync, isWide),
      orElse: () => _buildTaskCard(task, [], isCompleted, statsDataAsync, isWide),
    );
  }

  Widget _buildTaskCard(TaskModel task, List<TagModel> tags, bool isCompleted, AsyncValue<StatsData> statsDataAsync, bool isWide) {
    final isEditing = _editingTask?.id == task.id;

    return InkWell(
      onTap: () {
        if (isWide) {
          setState(() => _editingTask = task);
        } else {
          _showEditBottomSheet(task.id);
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Card(
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: isEditing ? const Color(0xFFE67E22).withValues(alpha: 0.3) : Colors.transparent),
        ),
        color: Colors.white,
        child: ListTile(
          contentPadding: const EdgeInsets.only(left: 12, right: 12),
          leading: Checkbox(
            value: isCompleted,
            onChanged: (_) => ref.read(taskListProvider.notifier).toggleTaskStatus(task.id),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
          trailing: task.priority > 0 ? Icon(
            task.priority == 2 ? Icons.keyboard_double_arrow_up : Icons.keyboard_arrow_up,
            size: 20,
            color: task.priority == 2 ? const Color(0xFFE67E22) : const Color(0xFFE67E22).withValues(alpha: 0.6),
          ) : Icon(
            Icons.horizontal_rule,
            size: 16,
            color: Colors.grey.withValues(alpha: 0.3),
          ),
          title: Text(
            task.title,
            style: TextStyle(
              decoration: isCompleted ? TextDecoration.lineThrough : null,
              color: isCompleted ? Colors.grey : null,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  void _showEditBottomSheet(String taskId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFAFAFA),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: TaskEditPanel(
            taskId: taskId,
            onClose: () => Navigator.pop(context),
            onSave: (title) {
              ref.read(taskListProvider.notifier).updateTaskTitle(taskId, title);
              Navigator.pop(context);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildEditPanel(TaskModel task) {
    return TaskEditPanel(
      taskId: task.id,
      onClose: () => setState(() => _editingTask = null),
      onSave: (title) {
        ref.read(taskListProvider.notifier).updateTaskTitle(task.id, title);
        setState(() => _editingTask = null);
      },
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
}

class TaskEditPanel extends ConsumerStatefulWidget {
  final String taskId;
  final VoidCallback onClose;
  final Function(String) onSave;

  const TaskEditPanel({
    super.key,
    required this.taskId,
    required this.onClose,
    required this.onSave,
  });

  @override
  ConsumerState<TaskEditPanel> createState() => _TaskEditPanelState();
}

class _TaskEditPanelState extends ConsumerState<TaskEditPanel> {
  late TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    // Initial content setup, will be reactive later
    final task = ref.read(taskListProvider).firstWhere((t) => t.id == widget.taskId);
    _titleController = TextEditingController(text: task.title);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final task = ref.watch(taskProvider(widget.taskId));
    
    if (task == null) {
      return const Center(child: Text('任务不存在'));
    }

    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('编辑任务', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              IconButton(onPressed: widget.onClose, icon: const Icon(Icons.close, size: 20)),
            ],
          ),
          const SizedBox(height: 32),
          
          const Text('任务名称', style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                border: InputBorder.none, 
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                hintText: '输入任务名称...',
              ),
              style: const TextStyle(fontSize: 14),
              onSubmitted: (_) => widget.onSave(_titleController.text),
            ),
          ),
          
          const SizedBox(height: 24),
          const Text('优先级', style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 12),
          _buildPrioritySelector(task),
          
          const SizedBox(height: 32),
          const Text('标签 (Tagging)', style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 12),
          _buildTagSelector(task.id),
          
          const SizedBox(height: 48), // 代替 Spacer，避免在 ScrollView 中崩溃
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: widget.onClose,
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    side: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('取消', style: TextStyle(color: Colors.black)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    if (_titleController.text.isNotEmpty) {
                      widget.onSave(_titleController.text);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE67E22),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('保存', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPrioritySelector(TaskModel task) {
    return Row(
      children: [
        _buildPriorityBtn(0, '低', Icons.keyboard_arrow_down, task.priority == 0, task),
        const SizedBox(width: 8),
        _buildPriorityBtn(1, '中', Icons.keyboard_arrow_up, task.priority == 1, task),
        const SizedBox(width: 8),
        _buildPriorityBtn(2, '高', Icons.keyboard_double_arrow_up, task.priority == 2, task),
      ],
    );
  }

  Widget _buildPriorityBtn(int level, String label, IconData icon, bool isSelected, TaskModel task) {
    return Expanded(
      child: InkWell(
        onTap: () => ref.read(taskListProvider.notifier).updateTaskPriority(task.id, level),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFFB347).withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? const Color(0xFFFFB347).withValues(alpha: 0.3) : Colors.transparent),
            boxShadow: isSelected ? [BoxShadow(color: const Color(0xFFFFB347).withValues(alpha: 0.2), blurRadius: 10)] : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: isSelected ? Colors.orange : Colors.grey),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontSize: 13, color: isSelected ? Colors.black : Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTagSelector(String taskId) {
    return Consumer(builder: (context, ref, _) {
      final allTagsAsync = ref.watch(tagListProvider);
      final taskTagsAsync = ref.watch(taskTagsProvider(taskId));
      
      return allTagsAsync.when(
        data: (tags) => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...tags.map((tag) {
              final isSelected = taskTagsAsync.maybeWhen(data: (tTags) => tTags.any((t) => t.id == tag.id), orElse: () => false);
              return InkWell(
                onTap: () async {
                  if (isSelected) {
                    await ref.read(tagRepositoryProvider).unlinkTagFromTask(taskId, tag.id);
                  } else {
                    await ref.read(tagRepositoryProvider).linkTagToTask(taskId, tag.id);
                  }
                  ref.invalidate(taskTagsProvider(taskId));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFE1F0F0) : Colors.grey.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(tag.name, style: TextStyle(fontSize: 12, color: isSelected ? const Color(0xFF6DA3A3) : Colors.black87)),
                ),
              );
            }),
            IconButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TagManagementPage())),
              icon: const Icon(Icons.add, size: 16, color: Colors.grey),
              style: IconButton.styleFrom(backgroundColor: Colors.grey.withValues(alpha: 0.05)),
            ),
          ],
        ),
        loading: () => const LinearProgressIndicator(),
        error: (e, _) => Text('Error: $e'),
      );
    });
  }
}

