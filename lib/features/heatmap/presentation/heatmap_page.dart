import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/heatmap_provider.dart';
import 'widgets/heatmap_chart.dart';

class HeatmapPage extends ConsumerWidget {
  const HeatmapPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heatmapDataAsync = ref.watch(heatmapDataProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('HEATMAP')),
      body: heatmapDataAsync.when(
        data: (data) {
          final endDate = DateTime.now();
          final startDate = endDate.subtract(const Duration(days: 365));

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: HeatmapChart(
                data: data,
                startDate: startDate,
                endDate: endDate,
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text('Error loading heatmap: $error', style: const TextStyle(color: Colors.red)),
        ),
      ),
    );
  }
}

