import 'package:flutter/material.dart';
import '../utils/category_style.dart';
import '../utils/formatters.dart';

class BudgetRing extends StatelessWidget {
  final String label;
  final double budget;
  final double spent;

  const BudgetRing(
      {super.key,
      required this.label,
      required this.budget,
      required this.spent});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = budget == 0 ? 0.0 : (spent / budget).clamp(0.0, 1.0);
    final isOver = spent > budget;
    final left = budget - spent;
    final ringColor = isOver ? Colors.red : categoryColor(label);

    return Container(
      width: 118,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 58,
                height: 58,
                child: CircularProgressIndicator(
                  value: progress,
                  backgroundColor: ringColor.withValues(alpha: 0.15),
                  color: ringColor,
                  strokeWidth: 7,
                  strokeCap: StrokeCap.round,
                ),
              ),
              Text(
                '${(progress * 100).toInt()}%',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            isOver
                ? 'AED ${formatMoney(-left)} over'
                : 'AED ${formatMoney(left)} left',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: isOver ? Colors.red : scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
