import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/task_provider.dart';
import '../providers/tag_provider.dart';
import '../data/models/task_model.dart';
import '../data/models/tag_model.dart';
import '../../../core/sync/sync_manager.dart';
import '../../stats/providers/stats_provider.dart';
import 'tag_management_page.dart';
import '../providers/habit_provider.dart';
import '../providers/timer_provider.dart';
import '../data/models/habit_model.dart';
import '../data/models/habit_log_model.dart';

class TasksPage extends ConsumerStatefulWidget {
  const TasksPage({super.key});

  @override
  ConsumerState<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends ConsumerState<TasksPage> {
  final TextEditingController _taskController = TextEditingController();
  bool _showCompleted = false;
  TaskModel? _editingTask; // 当前正在侧边栏编辑的任务
  bool _isAddingHabit = false; // 是否正在添加新习惯
  String? _editingHabitId; // 当前正在编辑的习惯ID
  bool _isEditingHabitDetails = false; // 右侧面版：是否正处于习惯的"编辑"状态

  void _addTask() async {
    if (_taskController.text.isNotEmpty) {
      final title = _taskController.text;
      _taskController.clear();
      await ref.read(taskListProvider.notifier).addTask(title);
    }
  }

  void openHabitEditor({String? habitId}) {
    setState(() {
      _editingTask = null;
      _isAddingHabit = true;
      _editingHabitId = habitId;
    });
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
        title: const Text(
          'Rythmo',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _showCompleted
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
            onPressed: () => setState(() => _showCompleted = !_showCompleted),
          ),
          IconButton(
            icon: const Icon(Icons.label_important_outline),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TagManagementPage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: '回收站',
            onPressed: () => _showUnifiedTrash(),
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
                    border: Border(
                      left: BorderSide(
                        color: Theme.of(
                          context,
                        ).dividerColor.withValues(alpha: 0.05),
                      ),
                    ),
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

              // 右侧习惯编辑面板 (仅桌面端/宽屏显示)
              if (isWide && (_isAddingHabit || _editingHabitId != null))
                Container(
                  width: 380,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFA),
                    border: Border(
                      left: BorderSide(
                        color: Theme.of(
                          context,
                        ).dividerColor.withValues(alpha: 0.05),
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 20,
                        offset: const Offset(-5, 0),
                      ),
                    ],
                  ),
                  child: _buildHabitEditPanel(),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMainList(
    List<TaskModel> tasks,
    AsyncValue<List<TagModel>> tagsAsync,
    AsyncValue<StatsData> statsDataAsync,
    bool isWide,
  ) {
    return Column(
      children: [
        // 习惯横向滚动区
        _buildHabitSection(isWide),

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
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _taskController,
                    decoration: InputDecoration(
                      hintText: '写下你的下一个目标...',
                      hintStyle: TextStyle(
                        color: Colors.grey.withValues(alpha: 0.6),
                        fontSize: 14,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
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
            itemBuilder: (context, index) =>
                _buildTaskItem(tasks[index], statsDataAsync, isWide),
          ),
        ),
      ],
    );
  }

  Widget _buildTagFilterBar(AsyncValue<List<TagModel>> tagsAsync) {
    final selectedTags = ref.watch(selectedTagsProvider);
    return tagsAsync.when(
      data: (tags) => tags.isEmpty
          ? const SizedBox.shrink()
          : Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: tags.map((tag) {
                  final isSelected = selectedTags.contains(tag.id);
                  return GestureDetector(
                    onTap: () =>
                        ref.read(selectedTagsProvider.notifier).toggle(tag.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      margin: const EdgeInsets.only(
                        right: 8,
                        top: 4,
                        bottom: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? _parseColor(tag.color).withValues(alpha: 0.3)
                              : Colors.transparent,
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
                                  color: _parseColor(
                                    tag.color,
                                  ).withValues(alpha: 0.3),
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
                              color: isSelected
                                  ? Colors.black
                                  : Colors.black.withValues(alpha: 0.7),
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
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

  Widget _buildTaskItem(
    TaskModel task,
    AsyncValue<StatsData> statsDataAsync,
    bool isWide,
  ) {
    final isCompleted = task.status == 'completed';
    final taskTags = ref.watch(taskTagsProvider(task.id));
    final selectedFilterTags = ref.watch(selectedTagsProvider);

    if (selectedFilterTags.isNotEmpty) {
      return taskTags.maybeWhen(
        data: (tags) {
          final hasMatch = tags.any((t) => selectedFilterTags.contains(t.id));
          if (!hasMatch) return const SizedBox.shrink();
          return _buildTaskCard(
            task,
            tags,
            isCompleted,
            statsDataAsync,
            isWide,
          );
        },
        orElse: () => const SizedBox.shrink(),
      );
    }

    return taskTags.maybeWhen(
      data: (tags) =>
          _buildTaskCard(task, tags, isCompleted, statsDataAsync, isWide),
      loading: () =>
          _buildTaskCard(task, [], isCompleted, statsDataAsync, isWide),
      orElse: () =>
          _buildTaskCard(task, [], isCompleted, statsDataAsync, isWide),
    );
  }

  Widget _buildTaskCard(
    TaskModel task,
    List<TagModel> tags,
    bool isCompleted,
    AsyncValue<StatsData> statsDataAsync,
    bool isWide,
  ) {
    final isEditing = _editingTask?.id == task.id;

    return InkWell(
      onTap: () {
        if (isWide) {
          setState(() {
            _editingTask = task;
            _isAddingHabit = false; // 互斥：关闭习惯添加
            _editingHabitId = null; // 互斥：从详情切回任务编辑
          });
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
          side: BorderSide(
            color: isEditing
                ? const Color(0xFFE67E22).withValues(alpha: 0.3)
                : Colors.transparent,
          ),
        ),
        color: Colors.white,
        child: ListTile(
          contentPadding: const EdgeInsets.only(left: 12, right: 12),
          leading: Checkbox(
            value: isCompleted,
            onChanged: (_) =>
                ref.read(taskListProvider.notifier).toggleTaskStatus(task.id),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          trailing: task.priority > 0
              ? Icon(
                  task.priority == 2
                      ? Icons.keyboard_double_arrow_up
                      : Icons.keyboard_arrow_up,
                  size: 20,
                  color: task.priority == 2
                      ? const Color(0xFFE67E22)
                      : const Color(0xFFE67E22).withValues(alpha: 0.6),
                )
              : Icon(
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
          subtitle: task.deadline != null
              ? Text(
                  '截止: ${task.deadline!.year}/${task.deadline!.month.toString().padLeft(2, '0')}/${task.deadline!.day.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    fontSize: 11,
                    color: !isCompleted &&
                            task.deadline!.isBefore(DateTime(
                              DateTime.now().year,
                              DateTime.now().month,
                              DateTime.now().day,
                            ))
                        ? Colors.red
                        : Colors.grey,
                  ),
                )
              : null,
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
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: Color(0xFFFAFAFA),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: TaskEditPanel(
            key: ValueKey(taskId),
            taskId: taskId,
            onClose: () => Navigator.pop(context),

            onSave: (title, notes, startTime, deadline) {
              ref
                  .read(taskListProvider.notifier)
                  .updateTaskDetails(
                    taskId,
                    title,
                    notes,
                    startTime: startTime,
                    deadline: deadline,
                  );
              Navigator.pop(context);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildEditPanel(TaskModel task) {
    return TaskEditPanel(
      key: ValueKey(task.id),
      taskId: task.id,
      onClose: () => setState(() => _editingTask = null),
      onSave: (title, notes, startTime, deadline) {
        ref
            .read(taskListProvider.notifier)
            .updateTaskDetails(
              task.id,
              title,
              notes,
              startTime: startTime,
              deadline: deadline,
            );
        setState(() => _editingTask = null);
      },
    );
  }

  Widget _buildHabitSection(bool isWide) {
    final habitsAsync = ref.watch(visibleHabitsProvider);

    return habitsAsync.when(
      data: (habits) => Container(
        height: 140,
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          itemCount: habits.length + 1,
          itemBuilder: (context, index) {
            if (index == habits.length) {
              return _buildAddHabitBtn(isWide);
            }
            return _HabitCard(
              habit: habits[index],
              isWide: isWide,
              onTap: () {
                if (isWide) {
                  setState(() {
                    _editingTask = null;
                    _isAddingHabit = false;
                    _editingHabitId = habits[index].id;
                    _isEditingHabitDetails = false; // 默认显示历史
                  });
                } else {
                  _showHabitDetailsBottomSheet(habits[index].id);
                }
              },
            );
          },
        ),
      ),
      loading: () => const SizedBox(
        height: 140,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => const SizedBox.shrink(),
    );
  }

  void _showUnifiedTrash() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (_, controller) => const _UnifiedTrashSheet(),
      ),
    );
  }

  Widget _buildAddHabitBtn(bool isWide) {
    return GestureDetector(
      onTap: () {
        debugPrint('FocusSync: Clicked Add Habit Card (isWide: $isWide)');
        if (isWide) {
          setState(() {
            _editingTask = null;
            _isAddingHabit = true;
            _editingHabitId = null;
            _isEditingHabitDetails = true; // 添加新习惯时，强制展示编辑面板
          });
          debugPrint('FocusSync: UI State updated to show habit panel');
        } else {
          _showHabitEditBottomSheet();
        }
      },
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.grey.withValues(alpha: 0.1),
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, color: Colors.grey.withValues(alpha: 0.5)),
            const SizedBox(height: 4),
            Text(
              '新习惯',
              style: TextStyle(
                color: Colors.grey.withValues(alpha: 0.6),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showHabitDetailsBottomSheet(String habitId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _HabitDetailsSheet(habitId: habitId),
    );
  }

  void _showHabitEditBottomSheet({String? habitId}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: Color(0xFFFAFAFA),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: HabitEditPanel(
            habitId: habitId,
            onClose: () => Navigator.pop(context),
            onSave: () async {
              // Assuming HabitEditPanel's onSave triggers the actual save logic internally
              // and we just need to close the bottom sheet after it's done.
              // If onSave itself is responsible for saving, it should be async.
              // For now, we just close the sheet.
              Navigator.pop(context);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHabitEditPanel() {
    if (_isAddingHabit) {
      return HabitEditPanel(
        onClose: () => setState(() {
          _isAddingHabit = false;
          _editingHabitId = null;
        }),
        onSave: () => setState(() {
          _isAddingHabit = false;
          _editingHabitId = null;
        }),
      );
    }

    if (_editingHabitId != null) {
      if (_isEditingHabitDetails) {
        return HabitEditPanel(
          habitId: _editingHabitId,
          onClose: () =>
              setState(() => _isEditingHabitDetails = false), // 退回历史面板
          onSave: () => setState(() => _isEditingHabitDetails = false),
        );
      } else {
        return HabitHistoryPanel(
          habitId: _editingHabitId!,
          onClose: () => setState(() {
            _isAddingHabit = false;
            _editingHabitId = null;
          }),
          onEdit: () => setState(() => _isEditingHabitDetails = true),
        );
      }
    }

    return const SizedBox();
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

class _HabitCard extends ConsumerWidget {
  final HabitModel habit;
  final bool isWide;
  final VoidCallback? onTap;

  const _HabitCard({required this.habit, this.isWide = false, this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = ref.watch(habitCycleProgressProvider(habit));

    return progressAsync.maybeWhen(
      data: (progress) {
        final isCompleted = progress >= habit.goalCountPerDay;

        return GestureDetector(
          onTap: () {
            if (onTap != null) {
              onTap!();
            }
          },
          onLongPress: () {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('删除习惯'),
                content: Text('确定要删除「${habit.name}」吗？历史打卡记录将保留。'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                  TextButton(
                    onPressed: () {
                      ref
                          .read(habitListProvider.notifier)
                          .deleteHabit(habit.id);
                      Navigator.pop(context);
                    },
                    child: const Text(
                      '删除',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            );
          },
          child: Container(
            width: 160,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isCompleted
                    ? const Color(0xFFE67E22).withValues(alpha: 0.3)
                    : Colors.transparent,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: isCompleted
                      ? const Color(0xFFE67E22).withValues(alpha: 0.1)
                      : Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            habit.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$progress/${habit.goalCountPerDay}',
                            style: TextStyle(
                              color: isCompleted
                                  ? const Color(0xFFE67E22)
                                  : Colors.grey,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(
                            isCompleted
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            size: 18,
                            color: isCompleted
                                ? const Color(0xFFE67E22)
                                : Colors.grey.withValues(alpha: 0.3),
                          ),
                          if (!isCompleted)
                            GestureDetector(
                              onTap: () {
                                ref
                                    .read(focusTimerProvider.notifier)
                                    .setDuration(
                                      habit.defaultDuration ?? 25 * 60,
                                    );
                                ref
                                    .read(focusTimerProvider.notifier)
                                    .setHabit(habit.id);
                                ref.read(focusTimerProvider.notifier).start();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('已发起习惯「${habit.name}」专注计时'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE67E22),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isWide)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton(
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: Colors.grey,
                      ),
                      onPressed: () {
                        final tasksPageState = context
                            .findAncestorStateOfType<_TasksPageState>();
                        if (isWide) {
                          tasksPageState?.openHabitEditor(habitId: habit.id);
                        } else {
                          tasksPageState?._showHabitEditBottomSheet(
                            habitId: habit.id,
                          );
                        }
                      },
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(4),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      orElse: () => const SizedBox(width: 160),
    );
  }
}

class TaskEditPanel extends ConsumerStatefulWidget {
  final String taskId;
  final VoidCallback onClose;
  final Function(
    String title,
    String? notes,
    DateTime? startTime,
    DateTime? deadline,
  )
  onSave;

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
  late TextEditingController _notesController;
  DateTime? _startTime;
  DateTime? _deadline;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _notesController = TextEditingController();
    _loadTaskData();
  }

  @override
  void didUpdateWidget(TaskEditPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.taskId != widget.taskId) {
      _loadTaskData();
    }
  }

  void _loadTaskData() {
    final tasks = ref.read(taskListProvider);
    final taskIndex = tasks.indexWhere((t) => t.id == widget.taskId);

    if (taskIndex != -1) {
      final task = tasks[taskIndex];
      _titleController.text = task.title;
      _notesController.text = task.notes ?? '';
      _startTime = task.startTime;
      _deadline = task.deadline;
    } else {
      _titleController.clear();
      _notesController.clear();
      _startTime = null;
      _deadline = null;
    }

    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final task = ref.watch(taskProvider(widget.taskId));

    if (task == null) {
      return const Center(child: Text('任务不存在'));
    }

    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '编辑任务',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('删除任务'),
                            content: const Text('确定要删除该任务吗？此操作无法撤销。'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('取消'),
                              ),
                              TextButton(
                                onPressed: () {
                                  ref.read(taskListProvider.notifier).softDeleteTask(widget.taskId);
                                  Navigator.pop(context); // Close dialog
                                  widget.onClose(); // Close edit panel
                                },
                                child: const Text('删除', style: TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
                      tooltip: '删除任务',
                    ),
                    IconButton(
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 32),

            const Text(
              '任务名称',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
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
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  hintText: '输入任务名称...',
                ),
                style: const TextStyle(fontSize: 14),
                onSubmitted: (_) => widget.onSave(
                  _titleController.text,
                  _notesController.text,
                  _startTime,
                  _deadline,
                ),
              ),
            ),

            const SizedBox(height: 24),
            const Text(
              '备注 (Notes)',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: _notesController,
                maxLines: 5,
                minLines: 3,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(12),
                  hintText: '添加任务详细说明...',
                  hintStyle: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                style: const TextStyle(fontSize: 13),
              ),
            ),

            const SizedBox(height: 24),
            const SizedBox(height: 12),
            _buildPrioritySelector(task),

            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildTimeSelector(
                    '开始时间',
                    _startTime,
                    (val) => setState(() => _startTime = val),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTimeSelector(
                    '截止时间',
                    _deadline,
                    (val) => setState(() => _deadline = val),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),
            const Text(
              '标签 (Tagging)',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 12),
            _buildTagSelector(task.id),

            const SizedBox(height: 48), // 代替 Spacer，避免在 ScrollView 中崩溃
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.onClose,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      side: BorderSide(
                        color: Colors.grey.withValues(alpha: 0.2),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      '取消',
                      style: TextStyle(color: Colors.black),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (_titleController.text.isNotEmpty) {
                        widget.onSave(
                          _titleController.text,
                          _notesController.text,
                          _startTime,
                          _deadline,
                        );
                      }
                    },

                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE67E22),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      '保存',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrioritySelector(TaskModel task) {
    return Row(
      children: [
        _buildPriorityBtn(
          0,
          '低',
          Icons.keyboard_arrow_down,
          task.priority == 0,
          task,
        ),
        const SizedBox(width: 8),
        _buildPriorityBtn(
          1,
          '中',
          Icons.keyboard_arrow_up,
          task.priority == 1,
          task,
        ),
        const SizedBox(width: 8),
        _buildPriorityBtn(
          2,
          '高',
          Icons.keyboard_double_arrow_up,
          task.priority == 2,
          task,
        ),
      ],
    );
  }

  Widget _buildPriorityBtn(
    int level,
    String label,
    IconData icon,
    bool isSelected,
    TaskModel task,
  ) {
    return Expanded(
      child: InkWell(
        onTap: () => ref
            .read(taskListProvider.notifier)
            .updateTaskPriority(task.id, level),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFFFFB347).withValues(alpha: 0.1)
                : Colors.grey.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFFFFB347).withValues(alpha: 0.3)
                  : Colors.transparent,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFFFFB347).withValues(alpha: 0.2),
                      blurRadius: 10,
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.orange : Colors.grey,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: isSelected ? Colors.black : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTagSelector(String taskId) {
    return Consumer(
      builder: (context, ref, _) {
        final allTagsAsync = ref.watch(tagListProvider);
        final taskTagsAsync = ref.watch(taskTagsProvider(taskId));

        return allTagsAsync.when(
          data: (tags) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...tags.map((tag) {
                final isSelected = taskTagsAsync.maybeWhen(
                  data: (tTags) => tTags.any((t) => t.id == tag.id),
                  orElse: () => false,
                );
                return InkWell(
                  onTap: () async {
                    if (isSelected) {
                      await ref
                          .read(tagRepositoryProvider)
                          .unlinkTagFromTask(taskId, tag.id);
                    } else {
                      await ref
                          .read(tagRepositoryProvider)
                          .linkTagToTask(taskId, tag.id);
                    }
                    ref.invalidate(taskTagsProvider(taskId));
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFE1F0F0)
                          : Colors.grey.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      tag.name,
                      style: TextStyle(
                        fontSize: 12,
                        color: isSelected
                            ? const Color(0xFF6DA3A3)
                            : Colors.black87,
                      ),
                    ),
                  ),
                );
              }),
              IconButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TagManagementPage()),
                ),
                icon: const Icon(Icons.add, size: 16, color: Colors.grey),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.grey.withValues(alpha: 0.05),
                ),
              ),
            ],
          ),
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Error: $e'),
        );
      },
    );
  }

  Widget _buildTimeSelector(
    String label,
    DateTime? value,
    Function(DateTime?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: value ?? DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
            );
            if (date != null) {
              onChanged(DateTime(date.year, date.month, date.day));
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value != null
                        ? "${value.year}/${value.month}/${value.day}"
                        : '未设置',
                    style: TextStyle(
                      fontSize: 12,
                      color: value != null ? Colors.black : Colors.grey,
                    ),
                  ),
                ),
                if (value != null)
                  GestureDetector(
                    onTap: () => onChanged(null),
                    child: const Icon(
                      Icons.close,
                      size: 14,
                      color: Colors.grey,
                    ),
                  )
                else
                  const Icon(
                    Icons.calendar_today,
                    size: 14,
                    color: Colors.grey,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class HabitEditPanel extends ConsumerStatefulWidget {
  final String? habitId;
  final VoidCallback onClose;
  final VoidCallback onSave;

  const HabitEditPanel({
    super.key,
    this.habitId,
    required this.onClose,
    required this.onSave,
  });

  @override
  ConsumerState<HabitEditPanel> createState() => _HabitEditPanelState();
}

class _HabitEditPanelState extends ConsumerState<HabitEditPanel> {
  late TextEditingController _nameController;
  late TextEditingController _durationController;
  late TextEditingController _goalController;
  String _freqType = 'daily';
  bool _autoHide = true;
  bool _isSaving = false; // 新增加载状态

  @override
  void initState() {
    super.initState();
    if (widget.habitId != null) {
      final habit = ref
          .read(habitListProvider)
          .firstWhere((h) => h.id == widget.habitId);
      _nameController = TextEditingController(text: habit.name);
      _durationController = TextEditingController(
        text: ((habit.defaultDuration ?? 1500) / 60).round().toString(),
      );
      _goalController = TextEditingController(
        text: habit.goalCountPerDay.toString(),
      );
      _freqType = habit.frequencyType;
      _autoHide = habit.autoHideOnDone;
    } else {
      _nameController = TextEditingController();
      _durationController = TextEditingController(text: '25');
      _goalController = TextEditingController(text: '1');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _durationController.dispose();
    _goalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.habitId == null ? '新建习惯' : '编辑习惯';

    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.habitId != null)
                      IconButton(
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('删除习惯'),
                              content: const Text('确定要删除这个习惯吗？此操作不可撤销。'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('取消'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text(
                                    '删除',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true && mounted) {
                            await ref
                                .read(habitListProvider.notifier)
                                .deleteHabit(widget.habitId!);
                            widget.onClose();
                          }
                        },
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: Colors.red,
                        ),
                      ),
                    IconButton(
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 32),

            const Text(
              '习惯名称',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 8),
            _buildTextField(
              _nameController,
              '例如：每日阅读',
              onSubmitted: _saveHabit,
            ),

            const SizedBox(height: 24),
            const Text(
              '预设专注时长 (分钟)',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 8),
            _buildTextField(
              _durationController,
              '25',
              keyboardType: TextInputType.number,
              onSubmitted: _saveHabit,
            ),

            const SizedBox(height: 24),
            const Text(
              '周期频率与目标',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(flex: 3, child: _buildFreqSelector()),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: _buildTextField(
                    _goalController,
                    '次数',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),
            Row(
              children: [
                const Text('完成后自动隐藏', style: TextStyle(fontSize: 14)),
                const Spacer(),
                Switch(
                  value: _autoHide,
                  onChanged: (v) => setState(() => _autoHide = v),
                  activeTrackColor: const Color(0xFFE67E22),
                  activeThumbColor: Colors.white,
                ),
              ],
            ),
            const Text(
              '本周期目标达标后，将不在列表中显示',
              style: TextStyle(color: Colors.grey, fontSize: 11),
            ),

            const SizedBox(height: 48),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.onClose,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      side: BorderSide(
                        color: Colors.grey.withValues(alpha: 0.2),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      '取消',
                      style: TextStyle(color: Colors.black),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveHabit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE67E22),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            widget.habitId == null ? '创建' : '保存',
                            style: const TextStyle(color: Colors.white),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint, {
    TextInputType? keyboardType,
    VoidCallback? onSubmitted,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          hintText: hint,
        ),
        style: const TextStyle(fontSize: 14),
        keyboardType: keyboardType,
        onSubmitted: (_) => onSubmitted?.call(),
      ),
    );
  }

  Widget _buildFreqSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _freqType,
          isExpanded: true,
          items: const [
            DropdownMenuItem(
              value: 'daily',
              child: Text('每天', style: TextStyle(fontSize: 14)),
            ),
            DropdownMenuItem(
              value: 'weekly',
              child: Text('每周', style: TextStyle(fontSize: 14)),
            ),
            DropdownMenuItem(
              value: 'monthly',
              child: Text('每月', style: TextStyle(fontSize: 14)),
            ),
          ],
          onChanged: (v) => setState(() => _freqType = v!),
        ),
      ),
    );
  }

  void _saveHabit() async {
    final name = _nameController.text.trim();
    debugPrint('FocusSync: _saveHabit triggered, name: "$name"');

    if (name.isEmpty) {
      debugPrint('FocusSync: Name is empty, showing SnackBar');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('请输入习惯名称'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    debugPrint('FocusSync: Start saving habit...');

    try {
      final mins = int.tryParse(_durationController.text) ?? 25;
      final goal = int.tryParse(_goalController.text) ?? 1;

      if (widget.habitId == null) {
        debugPrint('FocusSync: Calling addHabit...');
        await ref
            .read(habitListProvider.notifier)
            .addHabit(
              name: name,
              defaultDuration: mins * 60,
              goalCountPerDay: goal,
              frequencyType: _freqType,
              autoHideOnDone: _autoHide,
            );
        debugPrint('FocusSync: addHabit finished');
      } else {
        debugPrint('FocusSync: Calling updateHabit for ${widget.habitId}');
        final habit = ref
            .read(habitListProvider)
            .firstWhere((h) => h.id == widget.habitId);
        await ref
            .read(habitListProvider.notifier)
            .updateHabit(
              habit.copyWith(
                name: name,
                defaultDuration: mins * 60,
                goalCountPerDay: goal,
                frequencyType: _freqType,
                autoHideOnDone: _autoHide,
              ),
            );
        debugPrint('FocusSync: updateHabit finished');
      }

      if (mounted) {
        debugPrint('FocusSync: Triggering onSave callback');
        widget.onSave();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('保存失败: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _deleteHabit() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除习惯'),
        content: const Text('确定要删除此习惯吗？历史记录将保留。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确定删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (mounted) setState(() => _isSaving = true);
      try {
        await ref.read(habitListProvider.notifier).deleteHabit(widget.habitId!);
        if (mounted) widget.onSave();
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('删除失败: $e')));
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }
}

// ---- 统一回收站弹窗（双 Tab：任务 + 习惯）----

class _UnifiedTrashSheet extends ConsumerStatefulWidget {
  const _UnifiedTrashSheet();

  @override
  ConsumerState<_UnifiedTrashSheet> createState() => _UnifiedTrashSheetState();
}

class _UnifiedTrashSheetState extends ConsumerState<_UnifiedTrashSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // 顶部把手
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '回收站',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabController,
            labelColor: const Color(0xFFE67E22),
            unselectedLabelColor: Colors.grey,
            indicatorColor: const Color(0xFFE67E22),
            tabs: const [
              Tab(text: '任务'),
              Tab(text: '习惯'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [_TrashTasksTab(), _TrashHabitsTab()],
            ),
          ),
        ],
      ),
    );
  }
}

// -- 任务回收站 Tab --
class _TrashTasksTab extends ConsumerWidget {
  const _TrashTasksTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trashAsync = ref.watch(trashListProvider);
    return trashAsync.when(
      data: (tasks) {
        if (tasks.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.delete_outline, size: 48, color: Colors.grey),
                SizedBox(height: 12),
                Text('没有已删除的任务', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          itemCount: tasks.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final task = tasks[index];
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                task.title,
                style: const TextStyle(
                  decoration: TextDecoration.lineThrough,
                  color: Colors.grey,
                ),
              ),
              subtitle: Text(
                '删除于 ${_fmt(task.updatedAt)}',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
              trailing: TextButton.icon(
                onPressed: () {
                  ref.read(taskListProvider.notifier).restoreTask(task.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('已恢复「${task.title}」'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.restore, size: 16),
                label: const Text('恢复'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFE67E22),
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('加载失败: $e')),
    );
  }

  String _fmt(DateTime dt) =>
      '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}';
}

// -- 习惯回收站 Tab --
class _TrashHabitsTab extends ConsumerWidget {
  const _TrashHabitsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deletedAsync = ref.watch(deletedHabitsProvider);
    return deletedAsync.when(
      data: (habits) {
        if (habits.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.delete_outline, size: 48, color: Colors.grey),
                SizedBox(height: 12),
                Text('没有已删除的习惯', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          itemCount: habits.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final habit = habits[index];
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Color(
                    int.parse(habit.color.replaceFirst('#', '0xFF')),
                  ),
                  shape: BoxShape.circle,
                ),
              ),
              title: Text(habit.name, style: const TextStyle(fontSize: 15)),
              subtitle: Text(
                '删除于 ${_fmt(habit.updatedAt)}',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
              trailing: TextButton.icon(
                onPressed: () async {
                  await ref
                      .read(habitListProvider.notifier)
                      .restoreHabit(habit.id);
                  ref.invalidate(deletedHabitsProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('已恢复「${habit.name}」'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.restore, size: 16),
                label: const Text('恢复'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFE67E22),
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('加载失败: $e')),
    );
  }

  String _fmt(DateTime dt) =>
      '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}';
}

// ---- 习惯历史面板 ----

class HabitHistoryPanel extends ConsumerWidget {
  final String habitId;
  final VoidCallback onClose;
  final VoidCallback onEdit;

  const HabitHistoryPanel({
    super.key,
    required this.habitId,
    required this.onClose,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allHabits = ref.watch(habitListProvider);
    final habit = allHabits.firstWhere(
      (h) => h.id == habitId,
      orElse: () => HabitModel(
        id: '',
        name: '未知',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );

    if (habit.id.isEmpty) return const SizedBox();

    final logsAsync = ref.watch(habitLogsProvider(habitId));

    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                habit.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
                  IconButton(
                    onPressed: onClose,
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: logsAsync.when(
              data: (logs) => _buildBody(context, ref, habit, logs),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('加载失败: $e')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    HabitModel habit,
    List<HabitLogModel> logs,
  ) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummaryCard(habit, logs),
          const SizedBox(height: 32),
          const Text(
            '打卡历史',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          if (logs.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text(
                  '暂无记录，开启你的第一次专注吧！',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: logs.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) => _buildLogItem(context, ref, logs[index], habit),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(HabitModel habit, List<HabitLogModel> logs) {
    final totalCount = logs.length;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('累计打卡', '$totalCount', Icons.check_circle_outline),
          _buildStatItem(
            '当前周期',
            habit.frequencyType == 'daily' ? '每日' : '每周',
            Icons.refresh,
          ),
          _buildStatItem('连击', '0', Icons.local_fire_department_outlined),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFFE67E22), size: 20),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  Widget _buildLogItem(BuildContext context, WidgetRef ref, HabitLogModel log, HabitModel habit) {
    final timeStr =
        "${log.completedAt.year}-${log.completedAt.month.toString().padLeft(2, '0')}-${log.completedAt.day.toString().padLeft(2, '0')} ${log.completedAt.hour.toString().padLeft(2, '0')}:${log.completedAt.minute.toString().padLeft(2, '0')}";
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFE67E22).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: Color(0xFFE67E22),
                  size: 18,
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '专注达成',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    timeStr,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '+1',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
              ),
              const SizedBox(width: 16),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.delete_outline, color: Colors.grey, size: 20),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (BuildContext dContext) {
                      return AlertDialog(
                        title: const Text('彻底删除'),
                        content: const Text('确定要删除这条打卡记录吗？此操作将同步至云端。'),
                        actions: [
                          TextButton(
                            child: const Text('取消'),
                            onPressed: () => Navigator.of(dContext).pop(),
                          ),
                          TextButton(
                            child: const Text('删除', style: TextStyle(color: Colors.red)),
                            onPressed: () {
                              ref.read(habitListProvider.notifier).deleteLog(habit.id, log.id);
                              Navigator.of(dContext).pop();
                            },
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---- 窄屏兼容的带状态切换的 BottomSheet 组件 ----
class _HabitDetailsSheet extends StatefulWidget {
  final String habitId;

  const _HabitDetailsSheet({required this.habitId});

  @override
  State<_HabitDetailsSheet> createState() => _HabitDetailsSheetState();
}

class _HabitDetailsSheetState extends State<_HabitDetailsSheet> {
  bool _isEditing = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Color(0xFFFAFAFA),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: _isEditing
            ? HabitEditPanel(
                habitId: widget.habitId,
                onClose: () => setState(() => _isEditing = false), // 返回历史页
                onSave: () => setState(() => _isEditing = false),
              )
            : HabitHistoryPanel(
                habitId: widget.habitId,
                onClose: () => Navigator.pop(context), // 关闭Sheet
                onEdit: () => setState(() => _isEditing = true), // 切换到编辑页
              ),
      ),
    );
  }
}
