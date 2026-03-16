import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../timer/providers/timer_provider.dart';

final heatmapDataProvider = FutureProvider<Map<DateTime, int>>((ref) async {
  final repo = ref.read(recordRepositoryProvider);
  
  // Calculate date range (e.g., past 365 days until today)
  final endDate = DateTime.now();
  final startDate = endDate.subtract(const Duration(days: 365));
  
  return await repo.getHeatmapData(startDate, endDate);
});
