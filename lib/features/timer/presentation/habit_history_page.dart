import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/habit_provider.dart';
import '../data/models/habit_model.dart';
import '../data/models/habit_log_model.dart';
import 'tasks_page.dart';

class HabitHistoryPage extends ConsumerWidget {
  final HabitModel habit;

  const HabitHistoryPage({super.key, required this.habit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(habitLogsProvider(habit.id));

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        title: Text(habit.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _showEditUI(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: logsAsync.when(
        data: (logs) => _buildBody(context, logs),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
      ),
    );
  }

  Widget _buildBody(BuildContext context, List<HabitLogModel> logs) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummaryCard(logs),
          const SizedBox(height: 32),
          const Text('打卡历史', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          if (logs.isEmpty)
            const Center(child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Text('暂无记录，开启你的第一次专注吧！', style: TextStyle(color: Colors.grey)),
            ))
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: logs.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) => _buildLogItem(logs[index]),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(List<HabitLogModel> logs) {
    final totalCount = logs.length;
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('累计打卡', '$totalCount', Icons.check_circle_outline),
          _buildStatItem('当前周期', habit.frequencyType == 'daily' ? '每日' : '每周', Icons.refresh),
          _buildStatItem('连击', '0', Icons.local_fire_department_outlined), // 连击逻辑后续实现
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFFE67E22), size: 20),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  Widget _buildLogItem(HabitLogModel log) {
    final timeStr = DateFormat('yyyy-MM-dd HH:mm').format(log.completedAt);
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
                child: const Icon(Icons.check, color: Color(0xFFE67E22), size: 18),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('专注达成', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(timeStr, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ],
          ),
          const Text('+1', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
        ],
      ),
    );
  }

  void _showEditUI(BuildContext context, WidgetRef ref) async {
    // 宽屏/窄屏统一通过底栏或特定逻辑处理，这里由于是详情页，通常已经是在窄屏或主视图中
    // 我们优先使用底栏实现编辑，以保持 UI 一致性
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
          child: HabitEditPanel(
            habitId: habit.id,
            onClose: () => Navigator.pop(context),
            onSave: () {
              Navigator.pop(context);
              // 如果删除了习惯，详情页也应该关闭
              // 这里我们可以通过检查 habitListProvider 的状态来决定
              final habits = ref.read(habitListProvider);
              if (!habits.any((h) => h.id == habit.id)) {
                Navigator.pop(context);
              }
            },
          ),
        ),
      ),
    );
  }
}
