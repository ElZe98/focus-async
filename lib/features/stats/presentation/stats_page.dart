import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../timer/providers/timer_provider.dart';
import '../providers/stats_provider.dart';

class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todayStats = ref.watch(todayStatsProvider);
    final period = ref.watch(statsPeriodProvider);
    final periodData = ref.watch(statsDataProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('统计')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // TODAY
          _label('今日汇报', context),
          const SizedBox(height: 16),
          todayStats.when(
            data: (stats) => Row(children: [
              Expanded(child: _metricCard('已完成', '${stats['count'] ?? 0}', context)),
              const SizedBox(width: 16),
              Expanded(child: _metricCard('专注时长', '${(stats['durationSeconds'] ?? 0) ~/ 60}m', context)),
            ]),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => const SizedBox.shrink(),
          ),

          const SizedBox(height: 32),

          // W / M Tab
          Row(
            children: [
              _label('周期统计', context),
              const Spacer(),
              _TabToggle(
                selected: period,
                onTap: (p) => ref.read(statsPeriodProvider.notifier).set(p),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Summary Cards
          periodData.when(
            data: (data) {
              final s = data.summary;
              final count = s['count'] as int? ?? 0;
              final durSec = s['durationSeconds'] as int? ?? 0;
              final avg = (s['avgPerDay'] as num?)?.toDouble() ?? 0.0;
              final streak = s['longestStreak'] as int? ?? 0;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(child: _metricCard('已完成', '$count', context)),
                    const SizedBox(width: 16),
                    Expanded(child: _metricCard('专注时长', '${durSec ~/ 60}m', context)),
                  ]),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: _metricCard('日均', avg.toStringAsFixed(1), context)),
                    const SizedBox(width: 16),
                    Expanded(child: _metricCard('最长连胜', '$streak 天', context)),
                  ]),
                  const SizedBox(height: 32),
                  _BarChart(barData: data.barData, period: period),
                  const SizedBox(height: 32),
                  _label('专注复盘', context),
                  const SizedBox(height: 16),
                  _buildDetailedRecordsList(data.detailedRecords, context),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('加载失败: $e'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedRecordsList(List<Map<String, dynamic>> records, BuildContext context) {
    if (records.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text('此期间暂无记录', style: TextStyle(color: Colors.grey.shade400)),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: records.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
itemBuilder: (context, index) {
        final r = records[index];
        final taskTitle = r['task_title'] as String?;
        final habitName = r['habit_name'] as String?;
        final startTime = DateTime.fromMillisecondsSinceEpoch(r['start_time'] as int);
        final duration = r['duration_actual'] as int;
        final status = r['status'] as String;

        final bool isHabit = habitName != null;
        final displayText = isHabit ? habitName : (taskTitle ?? '无关联任务');
        final accentColor = isHabit ? Colors.orange : Colors.blue;
        final iconData = isHabit ? Icons.auto_awesome : (status == 'completed' ? Icons.check_circle_outline : Icons.history_outlined);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  iconData,
                  size: 20,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isHabit ? '习惯' : '任务',
                            style: TextStyle(color: accentColor, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            displayText,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')} · 分钟: ${duration ~/ 60}',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (status == 'interrupted')
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('已中止', style: TextStyle(color: Colors.orange, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _label(String text, BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Theme.of(context).textTheme.bodyMedium?.color, // Softer muted color
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _metricCard(String title, String value, BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24), // Larger breathing room
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24), // Big squircle
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(
            color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7), 
            fontSize: 13, 
            fontWeight: FontWeight.w600
          )),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              color: Theme.of(context).textTheme.bodyLarge?.color,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabToggle extends StatelessWidget {
  final StatsPeriod selected;
  final void Function(StatsPeriod) onTap;
  const _TabToggle({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // The "pill track" background
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(30), // Squircle track
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _tab('日', StatsPeriod.day, context), 
          _tab('周', StatsPeriod.week, context),
          _tab('月', StatsPeriod.month, context),
        ],
      ),
    );
  }

  Widget _tab(String label, StatsPeriod period, BuildContext context) {
    final isSelected = selected == period;
    return GestureDetector(
      onTap: () => onTap(period),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).colorScheme.surface : Colors.transparent, // White active pill
          borderRadius: BorderRadius.circular(26), // Active pill
          boxShadow: isSelected ? [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04), // Extremely subtle shadow
              blurRadius: 4,
              offset: const Offset(0, 2),
            )
          ] : [],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Theme.of(context).primaryColor : Theme.of(context).textTheme.bodyMedium?.color,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class _BarChart extends StatelessWidget {
  final List<Map<String, dynamic>> barData;
  final StatsPeriod period;
  const _BarChart({required this.barData, required this.period});

  @override
  Widget build(BuildContext context) {
    final maxCount = barData.fold<int>(1, (max, e) => ((e['count'] as int) > max ? (e['count'] as int) : max));
    final isMonth = period == StatsPeriod.month;
    final isDay = period == StatsPeriod.day;
    final accentColor = Theme.of(context).primaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 120,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: barData.map((item) {
              final count = item['count'] as int;
              final ratio = count / maxCount;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1.5),
                  child: Tooltip(
                    message: '${item['label']}: $count',
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: count == 0 ? 2 : 120 * ratio,
                      decoration: BoxDecoration(
                        color: count == 0 ? Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.1) : accentColor,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(2),
                          topRight: Radius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 6),
        // X axis labels - show every 2nd for month, all for week
        Row(
          children: barData.asMap().entries.map((entry) {
            final i = entry.key;
            final item = entry.value;
            bool showLabel = true;
            if (isMonth) {
              showLabel = (i % 5 == 0 || i == barData.length - 1);
            } else if (isDay) {
              showLabel = (i % 4 == 0 || i == 23); // 0, 4, 8, 12, 16, 20, 23
            }
            return Expanded(
              child: Text(
                showLabel ? (item['label'] as String) : '',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                  fontSize: 9,
                  fontFamily: 'monospace',
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
