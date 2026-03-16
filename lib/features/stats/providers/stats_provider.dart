import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../timer/providers/timer_provider.dart';

enum StatsPeriod { day, week, month }

class StatsData {
  final Map<String, dynamic> summary;
  final List<Map<String, dynamic>> barData;
  final List<String> labels;
  final List<Map<String, dynamic>> detailedRecords; // 新增：带任务信息的详细记录

  const StatsData({
    required this.summary,
    required this.barData,
    required this.labels,
    required this.detailedRecords,
  });
}

class StatsPeriodNotifier extends Notifier<StatsPeriod> {
  @override
  StatsPeriod build() => StatsPeriod.day;
  
  void set(StatsPeriod p) => state = p;
}

final statsPeriodProvider = NotifierProvider<StatsPeriodNotifier, StatsPeriod>(() => StatsPeriodNotifier());

final statsDataProvider = FutureProvider.autoDispose<StatsData>((ref) async {
  final period = ref.watch(statsPeriodProvider);
  final repo = ref.read(recordRepositoryProvider);

  final now = DateTime.now();
  final DateTime start;
  final DateTime end;
  final List<String> labels;

  if (period == StatsPeriod.day) {
    start = DateTime(now.year, now.month, now.day);
    end = start.add(const Duration(hours: 23, minutes: 59, seconds: 59));
    labels = List.generate(24, (i) => i.toString()); // 0 to 23 hours
  } else if (period == StatsPeriod.week) {
    final weekday = now.weekday;
    start = DateTime(now.year, now.month, now.day - (weekday - 1));
    end = start.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));
    labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  } else {
    start = DateTime(now.year, now.month, 1);
    end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    final daysInMonth = end.day;
    labels = List.generate(daysInMonth, (i) => '${i + 1}');
  }

  final summary = await repo.getPeriodSummary(start, end);
  final rawBarData = await repo.getDailyBarData(start, end);

  final Map<String, int> countByDay = {};
  for (final item in rawBarData) {
    countByDay[item['day'] as String] = item['count'] as int;
  }

  final List<Map<String, dynamic>> fullBarData = [];
  if (period == StatsPeriod.day) {
    // rawBarData day contains complete keys. We need it by hour. 
    final dayRecords = await repo.getRecordsBetween(start, end); 
    
    final Map<int, int> countByHour = {};
    for (var r in dayRecords) {
      countByHour[r.startTime.hour] = (countByHour[r.startTime.hour] ?? 0) + 1;
    }
    
    for (int i = 0; i < 24; i++) {
       fullBarData.add({'label': labels[i], 'count': countByHour[i] ?? 0});
    }

  } else if (period == StatsPeriod.week) {
    for (int i = 0; i < 7; i++) {
      final date = start.add(Duration(days: i));
      final key = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      fullBarData.add({'label': labels[i], 'count': countByDay[key] ?? 0});
    }
  } else {
    final daysInMonth = end.day;
    for (int i = 0; i < daysInMonth; i++) {
      final date = DateTime(now.year, now.month, i + 1);
      final key = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      fullBarData.add({'label': '${i + 1}', 'count': countByDay[key] ?? 0});
    }
  }

  // 获取详细复盘记录
  final detailedRecords = await repo.getRecordsWithTasksBetween(start, end);

  return StatsData(
    summary: summary, 
    barData: fullBarData, 
    labels: labels,
    detailedRecords: detailedRecords,
  );
});
