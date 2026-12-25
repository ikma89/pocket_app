import 'package:flutter/material.dart';
import '../utils/formatters.dart';
import 'package:provider/provider.dart';
import '../services/local_db.dart';
import '../models/savings_goal.dart';
import '../widgets/savings_card.dart';
import '../utils/strings.dart';

class SavingsScreen extends StatelessWidget {
  const SavingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();
    final goals = db.allGoals();

    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'savingsGoals'))),
      body: goals.isEmpty
          ? Center(child: Text(S.of(context, 'noGoalsYet')))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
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
        label: Text(S.of(context, 'newGoal')),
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
        title: Text(S.of(context, 'newSavingsGoal')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration:
                  InputDecoration(labelText: S.of(context, 'goalNameExample')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
              decoration: InputDecoration(
                  labelText: S.of(context, 'targetAmount'), prefixText: '\u20C3 '),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: remarksCtrl,
              decoration:
                  InputDecoration(labelText: S.of(context, 'remarksOptional')),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(S.of(context, 'cancel'))),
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
            child: Text(S.of(context, 'save')),
          ),
        ],
      ),
    );
  }
}
