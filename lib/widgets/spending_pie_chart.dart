import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/local_db.dart';
import '../utils/formatters.dart';
import '../utils/category_style.dart';
import 'package:provider/provider.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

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

    int colorIndex = 0;
    final sections = categoryData.entries.map((entry) {
      var color = categoryColor(entry.key);
      if (Theme.of(context).brightness == Brightness.dark) {
        final hsl = HSLColor.fromColor(color);
        color = hsl
            .withLightness((hsl.lightness * 0.72).clamp(0.0, 1.0))
            .withSaturation((hsl.saturation * 1.15).clamp(0.0, 1.0))
            .toColor();
      }
      colorIndex++;

      final isTouched = colorIndex - 1 == touchedIndex;
      final radius = isTouched ? 58.0 : 40.0;

      // FIXED: Removed the unused 'percentage' variable that caused the error

      return PieChartSectionData(
        color: color,
        value: entry.value,
        title: isTouched ? '\u20C3 ${formatMoney(entry.value)}' : '',
        radius: radius,
        titlePositionPercentageOffset: 1.35,
        titleStyle: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface),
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
            final color = categoryColor(cat);

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                    width: 10,
                    height: 10,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle)),
                const SizedBox(width: 4),
                Text(
                    '${S.category(context.watch<SettingsProvider>().isArabic, cat)} (\u20C3 ${formatMoney(amount)})',
                    style: const TextStyle(fontSize: 12)),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}
