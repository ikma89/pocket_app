import 'package:flutter/material.dart';

class BudgetRing extends StatelessWidget {
  final String label;
  final double budget;
  final double spent;

  const BudgetRing({super.key, required this.label, required this.budget, required this.spent});

  @override
  Widget build(BuildContext context) {
    final progress = budget == 0 ? 0.0 : (spent / budget).clamp(0.0, 1.0);
    final isOver = spent > budget;

    return Container(
      width: 100,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        // Uses surfaceContainerHighest for better dark mode support
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withAlpha(50),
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
                  backgroundColor: Theme.of(context).colorScheme.onSurface.withAlpha(50),
                  color: isOver ? Colors.red : Theme.of(context).colorScheme.primary,
                  strokeWidth: 6,
                ),
              ),
              Text(
                '${(progress * 100).toInt()}%', 
                style: TextStyle(
                  fontSize: 12, 
                  fontWeight: FontWeight.bold,
                  // FIXED: Uses onSurface so it is always readable
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label, 
            maxLines: 1, 
            overflow: TextOverflow.ellipsis, 
            style: TextStyle(
              fontSize: 12,
              // FIXED: Uses onSurface so it is always readable
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}