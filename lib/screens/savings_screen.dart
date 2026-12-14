import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/local_db.dart';
import '../models/savings_goal.dart';
import '../widgets/savings_card.dart';

class SavingsScreen extends StatelessWidget {
  const SavingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();
    final goals = db.allGoals();

    return Scaffold(
      appBar: AppBar(title: const Text('Savings Goals')),
      body: goals.isEmpty
          ? const Center(child: Text('No savings goals yet. Tap + to add one!'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: goals.length,
              itemBuilder: (context, i) {
                final g = goals[i];
                return SavingsCard(
                  goal: g,
                  onAdd: (double amt, String cat) =>
                      db.addSavings(g.id, amt, cat),
                  onDelete: () => db.deleteGoal(g.id),
                  onEdit: (SavingsGoal updated, double diff, String cat) =>
                      db.editSavingsGoal(updated, diff, cat),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddGoalDialog(context, db),
        icon: const Icon(Icons.add),
        label: const Text('New Goal'),
      ),
    );
  }

  void _showAddGoalDialog(BuildContext context, LocalDb db) {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final remarksCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Savings Goal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration:
                  const InputDecoration(labelText: 'Goal Name (e.g. Vacation)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'Target Amount', prefixText: 'AED '),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: remarksCtrl,
              decoration:
                  const InputDecoration(labelText: 'Remarks (Optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final target = double.tryParse(amountCtrl.text);
              if (name.isNotEmpty && target != null && target > 0) {
                db.addGoal(SavingsGoal(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: name,
                  targetAmount: target,
                  remarks: remarksCtrl.text.trim(),
                ));
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
