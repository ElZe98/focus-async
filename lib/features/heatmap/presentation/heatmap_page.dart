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
    final todayStats = ref.watch(todayStatsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('focus_sync', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1.2)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // CARD 1: HEATMAP
              _buildCard(
                context,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'HEATMAP (热力图追踪)', 
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),
                    heatmapDataAsync.when(
                      data: (data) {
                        final endDate = DateTime.now();
                        final startDate = endDate.subtract(const Duration(days: 365));
                        return HeatmapChart(data: data, startDate: startDate, endDate: endDate);
                      },
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (error, stack) => Text('Error: $error'),
                    ),
                    const SizedBox(height: 20),
                    _buildHeatmapLegend(),
                  ],
                ),
              ),
              
              const SizedBox(height: 20),

              // CARD 2: ACHIEVEMENTS
              _buildCard(
                context,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '今日成就 (Today\'s Achievements)', 
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    todayStats.when(
                      data: (stats) {
                        final count = stats['count'] ?? 0;
                        final minutes = (stats['durationSeconds'] ?? 0) ~/ 60;
                        return Text(
                          '共完成 $count 个番茄钟 | 累计专注 $minutes 分钟',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 14, fontWeight: FontWeight.w600),
                        );
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 24),
                    ref.watch(todayRecordsProvider).when(
                      data: (records) {
                        return _buildTomatoGrid(context, records);
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (err, stack) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, {required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildHeatmapLegend() {
    final colors = [
      const Color(0xFFFCE8CD),
      const Color(0xFFFC942A),
      const Color(0xFFC7781C),
      const Color(0xFF945A11),
    ];
    final labels = ['#FCE8CD', '#FC942A', '#C7781C', '#945A11'];

    return Row(
      children: [
        const Text('10+ min / day: ', style: TextStyle(fontSize: 11, color: Colors.grey)),
        const SizedBox(width: 4),
        ...List.generate(colors.length, (index) {
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: colors[index],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 4),
                Text(labels[index], style: const TextStyle(fontSize: 9, color: Colors.grey, fontFamily: 'monospace')),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildTomatoGrid(BuildContext context, List<dynamic> records) {
    const int columns = 5;
    const int totalSlots = 10; // Show at least 2 rows
    final filledCount = records.length;
    final displayCount = filledCount > totalSlots ? (filledCount + (columns - (filledCount % columns)) % columns) : totalSlots;
    
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: List.generate(displayCount, (index) {
        if (index < filledCount) {
          final isCompleted = records[index].status == 'completed';
          return _buildTomatoIcon(context, isCompleted);
        } else {
          // Placeholder
          return _buildPlaceholderIcon();
        }
      }),
    );
  }

  Widget _buildPlaceholderIcon() {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.grey.shade300,
          width: 1.5,
          style: BorderStyle.solid, // Simplified, maybe dashed if possible but solid looks clean
        ),
      ),
      child: Center(
         child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10), // Squircle-ish
            ),
            child: CustomPaint(
              painter: _DashedCirclePainter(),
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
            color: (isCompleted ? const Color(0xFFE67E22) : Colors.amber.shade400).withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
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
}

class _DashedCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade300
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const double dashWidth = 4;
    const double dashSpace = 3;
    final double radius = size.width / 2;
    final double circumference = 2 * 3.1415926 * radius;
    final int dashCount = (circumference / (dashWidth + dashSpace)).floor();

    for (int i = 0; i < dashCount; i++) {
        final double startAngle = (i * (dashWidth + dashSpace) / circumference) * 2 * 3.1415926;
        final double sweepAngle = (dashWidth / circumference) * 2 * 3.1415926;
        canvas.drawArc(
          Rect.fromCircle(center: Offset(size.width / 2, size.height / 2), radius: radius),
          startAngle,
          sweepAngle,
          false,
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

