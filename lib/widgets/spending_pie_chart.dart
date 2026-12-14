import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/local_db.dart';
import '../utils/formatters.dart';

class SpendingPieChart extends StatefulWidget {
  final LocalDb db;
  final DateTime selectedMonth;

  const SpendingPieChart(
      {super.key, required this.db, required this.selectedMonth});

  @override
  State<SpendingPieChart> createState() => _SpendingPieChartState();
}

class _SpendingPieChartState extends State<SpendingPieChart> {
  int touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    // 1. Gather data for the selected month
    final categoryData = <String, double>{};
    double totalSpent = 0;

    for (var cat in widget.db.categories) {
      final spent =
          widget.db.getSpentInCategoryForMonth(cat, widget.selectedMonth);
      if (spent > 0) {
        categoryData[cat] = spent;
        totalSpent += spent;
      }
    }

    if (totalSpent == 0) {
      return const SizedBox.shrink(); // Hide chart if no expenses
    }

    // 2. Define a color palette for the categories
    final colors = [
      Colors.red.shade400,
      Colors.blue.shade400,
      Colors.orange.shade400,
      Colors.teal.shade400,
      Colors.purple.shade400,
      Colors.green.shade400,
      Colors.pink.shade400,
      Colors.indigo.shade400,
      Colors.lime.shade600,
      Colors.grey.shade400,
    ];

    int colorIndex = 0;
    final sections = categoryData.entries.map((entry) {
      final color = colors[colorIndex % colors.length];
      colorIndex++;

      final isTouched = colorIndex - 1 == touchedIndex;
      final radius = isTouched ? 50.0 : 40.0;

      // FIXED: Removed the unused 'percentage' variable that caused the error

      return PieChartSectionData(
        color: color,
        value: entry.value,
        title: isTouched ? 'AED ${formatMoney(entry.value)}' : '',
        radius: radius,
        titleStyle: const TextStyle(
            fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PieChart(
            PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (FlTouchEvent event, pieTouchResponse) {
                  setState(() {
                    if (!event.isInterestedForInteractions ||
                        pieTouchResponse == null ||
                        pieTouchResponse.touchedSection == null) {
                      touchedIndex = -1;
                      return;
                    }
                    touchedIndex =
                        pieTouchResponse.touchedSection!.touchedSectionIndex;
                  });
                },
              ),
              borderData: FlBorderData(show: false),
              sectionsSpace: 2,
              centerSpaceRadius: 60,
              sections: sections,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Legend showing Category and Amount
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: categoryData.entries.toList().asMap().entries.map((entry) {
            final idx = entry.key;
            final cat = entry.value.key;
            final amount = entry.value.value;
            final color = colors[idx % colors.length];

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                    width: 10,
                    height: 10,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle)),
                const SizedBox(width: 4),
                Text('$cat (AED ${formatMoney(amount)})',
                    style: const TextStyle(fontSize: 12)),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}
