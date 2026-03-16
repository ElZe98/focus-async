import 'package:flutter/material.dart';

class HeatmapChart extends StatelessWidget {
  final Map<DateTime, int> data;
  final DateTime startDate;
  final DateTime endDate;

  const HeatmapChart({
    super.key,
    required this.data,
    required this.startDate,
    required this.endDate,
  });

  @override
  Widget build(BuildContext context) {
    // Generate dates from startDate to endDate
    final daysToGenerate = endDate.difference(startDate).inDays + 1;
    final dates = List.generate(
      daysToGenerate,
      (index) => startDate.add(Duration(days: index)),
    );

    // Group dates by week (columns)
    final List<List<DateTime?>> weeks = [];
    List<DateTime?> currentWeek = List.filled(7, null);
    
    for (var date in dates) {
      // 1: Monday, 7: Sunday
      final weekdayIndex = date.weekday - 1; 
      currentWeek[weekdayIndex] = date;
      
      if (weekdayIndex == 6 || date == dates.last) {
        weeks.add(List.from(currentWeek));
        currentWeek = List.filled(7, null);
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true, // Auto-scroll to most recent (right side)
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: weeks.map((week) => _buildWeekColumn(week, context)).toList(),
      ),
    );
  }

  Widget _buildWeekColumn(List<DateTime?> weekDates, BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: weekDates.map((date) => _buildDayCell(date, context)).toList(),
    );
  }

  Widget _buildDayCell(DateTime? date, BuildContext context) {
    if (date == null) {
      return Container(
        width: 12,
        height: 12,
        margin: const EdgeInsets.all(2),
        color: Colors.transparent,
      );
    }

    // Normalize date for dictionary lookup
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final count = data[normalizedDate] ?? 0;

    return Tooltip(
      message: '${date.year}年${date.month}月${date.day}日: $count 次专注',
      child: Container(
        width: 12,
        height: 12,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: _getColorForCount(count, context),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Color _getColorForCount(int count, BuildContext context) {
    final baseColor = Theme.of(context).primaryColor;
    
    if (count == 0) return Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.1) ?? const Color(0xFFEBE6DF);
    if (count == 1) return baseColor.withValues(alpha: 0.3); // Level 1
    if (count <= 3) return baseColor.withValues(alpha: 0.5); // Level 2
    if (count <= 5) return baseColor.withValues(alpha: 0.8); // Level 3
    
    return baseColor; // Level 4 (Max intensity)
  }
}
