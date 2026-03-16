import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/heatmap_provider.dart';
import '../../timer/providers/timer_provider.dart';
import 'widgets/heatmap_chart.dart';

class HeatmapPage extends ConsumerWidget {
  const HeatmapPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heatmapDataAsync = ref.watch(heatmapDataProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('HEATMAP', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heatmapDataAsync.when(
                data: (data) {
                  final endDate = DateTime.now();
                  final startDate = endDate.subtract(const Duration(days: 365));

                  return HeatmapChart(
                    data: data,
                    startDate: startDate,
                    endDate: endDate,
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) => Center(
                  child: Text('Error loading heatmap: $error', style: const TextStyle(color: Colors.red)),
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                '今日成就 (Today\'s Achievements)', 
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
              const SizedBox(height: 16),
              ref.watch(todayRecordsProvider).when(
                data: (records) {
                  if (records.isEmpty) {
                    return Text('今日暂无专注记录，开始第一个番茄钟吧！', style: TextStyle(color: Colors.grey.shade400, fontSize: 13));
                  }
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.start,
                    children: records.map((record) {
                      final isCompleted = record.status == 'completed';
                      return _buildTomatoIcon(context, isCompleted);
                    }).toList(),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (err, stack) => const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTomatoIcon(BuildContext context, bool isCompleted) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: isCompleted ? const Color(0xFFE67E22) : Colors.amber.shade400,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: (isCompleted ? const Color(0xFFE67E22) : Colors.amber.shade400).withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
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
          Positioned(
            top: 14,
            left: 8,
            child: Container(width: 4, height: 4, decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle)),
          ),
          Positioned(
            top: 14,
            right: 8,
            child: Container(width: 4, height: 4, decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle)),
          ),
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
}

