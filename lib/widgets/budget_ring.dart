import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

class BudgetRing extends StatelessWidget {
  final String label;
  final double budget;
  final double spent;

  const BudgetRing(
      {super.key,
      required this.label,
      required this.budget,
      required this.spent});

  String _compact(double v) {
    final a = v.abs();
    if (a >= 1000) return '${(a / 1000).toStringAsFixed(1)}k';
    return a.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.watch<SettingsProvider>().isArabic;
    final ratio = budget == 0 ? 0.0 : spent / budget;
    final progress = ratio.clamp(0.0, 1.0);
    final isOver = spent > budget;
    final left = budget - spent;
    final color = ratio >= 1
        ? Colors.red
        : ratio >= 0.9
            ? Colors.orange
            : ratio >= 0.7
                ? Colors.amber
                : Colors.green;

    return Container(
      width: 108,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withAlpha(50),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 50,
                height: 50,
                child: CircularProgressIndicator(
                  value: progress,
                  backgroundColor:
                      Theme.of(context).colorScheme.onSurface.withAlpha(50),
                  color: color,
                  strokeWidth: 6,
                  strokeCap: StrokeCap.round,
                ),
              ),
              Text(
                '${(ratio * 100).round()}%',
                style: TextStyle(
                  fontSize: ratio >= 10 ? 10 : 12,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            S.category(ar, label),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            isOver
                ? '⚠ ${_compact(left)} ${S.tr(ar, 'overBy')}'
                : '${_compact(left)} ${S.tr(ar, 'leftAmount')}',
            maxLines: 1,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isOver ? Colors.red : Colors.green,
            ),
          ),
        ],
      ),
    );
  }
}
