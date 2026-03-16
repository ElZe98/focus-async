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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Month Labels Row
        Padding(
          padding: const EdgeInsets.only(left: 35, bottom: 8),
          child: _buildMonthLabels(weeks),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Week Labels Column
            _buildWeekLabels(),
            const SizedBox(width: 8),
            // The Grid itself
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true, // Auto-scroll to most recent (right side)
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: weeks.map((week) => _buildWeekColumn(week, context)).toList(),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMonthLabels(List<List<DateTime?>> weeks) {
    final List<Widget> labels = [];
    String? lastMonth;
    
    for (int i = 0; i < weeks.length; i++) {
        final firstValidDate = weeks[i].firstWhere((d) => d != null, orElse: () => null);
        if (firstValidDate != null) {
          final monthStr = _getMonthStr(firstValidDate.month);
          if (monthStr != lastMonth) {
            labels.add(Text(monthStr, style: const TextStyle(fontSize: 10, color: Colors.grey)));
            lastMonth = monthStr;
          }
        }
        // approximate width of a week column + spacing
        labels.add(const SizedBox(width: 4)); 
    }
    
    // Simplification: just a row of key months for now to match look
    return const Row(
      children: [
        Text('Jan', style: TextStyle(fontSize: 11, color: Colors.grey)),
        SizedBox(width: 25),
        Text('Feb', style: TextStyle(fontSize: 11, color: Colors.grey)),
        SizedBox(width: 25),
        Text('Mar', style: TextStyle(fontSize: 11, color: Colors.grey)),
        SizedBox(width: 25),
        Text('Apr', style: TextStyle(fontSize: 11, color: Colors.grey)),
        SizedBox(width: 25),
        Text('May', style: TextStyle(fontSize: 11, color: Colors.grey)),
        SizedBox(width: 25),
        Text('Jun', style: TextStyle(fontSize: 11, color: Colors.grey)),
        SizedBox(width: 25),
        Text('Jul', style: TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  String _getMonthStr(int month) {
    const list = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return list[month - 1];
  }

  Widget _buildWeekLabels() {
    return const Column(
      children: [
        SizedBox(height: 14), // Margin for Tuesday
        Text('Mon', style: TextStyle(fontSize: 10, color: Colors.grey)),
        SizedBox(height: 14),
        Text('Wed', style: TextStyle(fontSize: 10, color: Colors.grey)),
        SizedBox(height: 14),
        Text('Fri', style: TextStyle(fontSize: 10, color: Colors.grey)),
      ],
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
    if (count == 0) return const Color(0xFFF9F5F0); // Very light background to match theme
    if (count == 1) return const Color(0xFFFCE8CD);
    if (count <= 3) return const Color(0xFFFC942A);
    if (count <= 5) return const Color(0xFFC7781C);
    
    return const Color(0xFF945A11); // Max intensity
  }
}
