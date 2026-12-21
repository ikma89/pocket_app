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
                            'Are you sure you want to delete "${goal.name}"? This cannot be undone.'),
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
                'AED ${formatMoney(goal.currentAmount)} / AED ${formatMoney(goal.targetAmount)}'),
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
            LinearProgressIndicator(
                value: goal.progress,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4)),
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
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                      prefixText: 'AED ',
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
                                decimal: true),
                            decoration: InputDecoration(
                                labelText: S.of(context, 'target'),
                                prefixText: 'AED '))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: TextField(
                      controller: currentCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                          labelText: S.of(context, 'saved'),
                          prefixText: 'AED '),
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
