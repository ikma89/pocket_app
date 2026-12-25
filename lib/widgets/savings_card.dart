import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/savings_goal.dart';
import '../services/local_db.dart';
import '../utils/formatters.dart';
import '../utils/strings.dart';

class SavingsCard extends StatelessWidget {
  final SavingsGoal goal;
  final Function(double, String) onAdd;
  final VoidCallback onDelete;
  final Function(SavingsGoal, double, String) onEdit;

  const SavingsCard({
    super.key,
    required this.goal,
    required this.onAdd,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    goal.name,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => _showEditDialog(context),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.red, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(S.of(context, 'deleteGoal')),
                        content: Text(
                            '${S.of(context, 'deleteGoalBody')} "${goal.name}"?'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(S.of(context, 'cancel'))),
                          FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor: Colors.red),
                              onPressed: () {
                                Navigator.pop(context);
                                onDelete();
                              },
                              child: Text(S.of(context, 'delete'))),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
                '\u20C3 ${formatMoney(goal.currentAmount)} / \u20C3 ${formatMoney(goal.targetAmount)}'),
            if (goal.remarks.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '${S.of(context, 'note')}: ${goal.remarks}',
                style: TextStyle(
                    fontSize: 12,
                    color:
                        Theme.of(context).colorScheme.onSurface.withAlpha(150)),
              ),
            ],
            const SizedBox(height: 12),
            _LiquidFill(
              progress: goal.progress.clamp(0.0, 1.0),
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _showAddDialog(context),
                icon: const Icon(Icons.add),
                label: Text(S.of(context, 'addSavings')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    final controller = TextEditingController();
    String selectedCategory = 'Savings';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text('${S.of(context, 'addTo')} ${goal.name}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
                  decoration: InputDecoration(
                      prefixText: '\u20C3 ',
                      labelText: S.of(context, 'amount'),
                      border: const OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  decoration: InputDecoration(
                      labelText: S.of(context, 'deductFromCategory'),
                      border: const OutlineInputBorder()),
                  // FIXED: Uses dynamic categories
                  items: context
                      .read<LocalDb>()
                      .categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) => setState(() => selectedCategory = val!),
                ),
                const SizedBox(height: 8),
                Text(
                  S.of(context, 'savingsExpenseNote'),
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                )
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(S.of(context, 'cancel'))),
              FilledButton(
                onPressed: () {
                  final amt = double.tryParse(controller.text);
                  if (amt != null && amt > 0) {
                    onAdd(amt, selectedCategory);
                    Navigator.pop(context);
                  }
                },
                child: Text(S.of(context, 'save')),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditDialog(BuildContext context) {
    final nameCtrl = TextEditingController(text: goal.name);
    final targetCtrl =
        TextEditingController(text: goal.targetAmount.toStringAsFixed(2));
    final currentCtrl =
        TextEditingController(text: goal.currentAmount.toStringAsFixed(2));
    final remarksCtrl = TextEditingController(text: goal.remarks);
    String selectedCategory = 'Savings';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setState) {
        final double currentVal = double.tryParse(currentCtrl.text) ?? 0;
        final difference = currentVal - goal.currentAmount;

        return AlertDialog(
          title: Text(S.of(context, 'editGoal')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameCtrl,
                    decoration:
                        InputDecoration(labelText: S.of(context, 'goalName'))),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: targetCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true), inputFormatters: [AmountLimitFormatter()],
                            decoration: InputDecoration(
                                labelText: S.of(context, 'target'),
                                prefixText: '\u20C3 '))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: TextField(
                      controller: currentCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
                      decoration: InputDecoration(
                          labelText: S.of(context, 'saved'),
                          prefixText: '\u20C3 '),
                      onChanged: (_) => setState(() {}),
                    )),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: remarksCtrl,
                  decoration:
                      InputDecoration(labelText: S.of(context, 'remarksNotes')),
                  maxLines: 2,
                ),
                if (difference > 0) ...[
                  const SizedBox(height: 16),
                  Text(S.of(context, 'addingExtra'),
                      style: const TextStyle(fontSize: 12, color: Colors.blue)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: selectedCategory,
                    decoration: InputDecoration(
                        labelText: S.of(context, 'deductFromCategory'),
                        border: const OutlineInputBorder()),
                    // FIXED: Uses dynamic categories
                    items: context
                        .read<LocalDb>()
                        .categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) => setState(() => selectedCategory = val!),
                  ),
                ] else if (difference < 0) ...[
                  const SizedBox(height: 16),
                  Text(S.of(context, 'withdrawing'),
                      style:
                          const TextStyle(fontSize: 12, color: Colors.green)),
                ]
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(S.of(context, 'cancel'))),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                final target = double.tryParse(targetCtrl.text);
                final current = double.tryParse(currentCtrl.text);

                if (name.isNotEmpty && target != null && current != null) {
                  final updated = SavingsGoal(
                    id: goal.id,
                    name: name,
                    targetAmount: target,
                    currentAmount: current,
                    deadline: goal.deadline,
                    remarks: remarksCtrl.text.trim(),
                  );
                  onEdit(updated, difference, selectedCategory);
                }
                Navigator.pop(context);
              },
              child: Text(S.of(context, 'saveChanges')),
            ),
          ],
        );
      }),
    );
  }
}


class _LiquidFill extends StatefulWidget {
  final double progress;
  final Color color;
  const _LiquidFill({required this.progress, required this.color});

  @override
  State<_LiquidFill> createState() => _LiquidFillState();
}

class _LiquidFillState extends State<_LiquidFill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave;

  @override
  void initState() {
    super.initState();
    _wave = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat();
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: widget.progress),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return AnimatedBuilder(
          animation: _wave,
          builder: (context, _) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 56,
                width: double.infinity,
                child: Stack(
                  children: [
                    Container(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: 0.5),
                    ),
                    CustomPaint(
                      size: Size.infinite,
                      painter: _WavePainter(
                        progress: value,
                        phase: _wave.value * 2 * math.pi,
                        color: widget.color,
                      ),
                    ),
                    Center(
                      child: Text(
                        '${(value * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _WavePainter extends CustomPainter {
  final double progress;
  final double phase;
  final Color color;
  _WavePainter(
      {required this.progress, required this.phase, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final baseY = size.height * (1 - progress);
    final amp = progress >= 1 ? 0.0 : 3.0;
    final path = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 4) {
      final y = baseY + math.sin(x / 28 + phase) * amp;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
        path, Paint()..color = color.withValues(alpha: 0.75));
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.progress != progress || old.phase != phase || old.color != color;
}
