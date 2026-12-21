import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/local_db.dart';
import '../models/budget.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
          title: Text(
              '${S.of(context, 'budgetsFor')} ${DateFormat('MMM yyyy', context.watch<SettingsProvider>().language).format(now)}')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: db.categories.length,
        itemBuilder: (context, i) {
          final cat = db.categories[i];
          // FIXED: Changed to getBudgetForMonth
          final currentBudget = db.getBudgetForMonth(cat, now);

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              title: Text(
                  S.category(context.watch<SettingsProvider>().isArabic, cat),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(currentBudget == null
                  ? S.of(context, 'noBudgetSet')
                  : 'AED ${currentBudget.monthlyLimit.toStringAsFixed(2)} ${S.of(context, 'perMonth')}'),
              trailing: IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () =>
                    _showSetBudgetDialog(context, db, cat, currentBudget),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showSetBudgetDialog(
      BuildContext context, LocalDb db, String category, Budget? existing) {
    final ctrl = TextEditingController(
        text: existing?.monthlyLimit.toStringAsFixed(2) ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
            '${S.of(context, 'setBudget')}: ${S.category(context.watch<SettingsProvider>().isArabic, category)}'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
              prefixText: 'AED ', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(S.of(context, 'cancel'))),
          FilledButton(
            onPressed: () {
              final amt = double.tryParse(ctrl.text);
              if (amt != null && amt >= 0) {
                final start = db.cycleStart(DateTime.now());
                db.setBudget(Budget(
                  category: category,
                  monthlyLimit: amt,
                  year: start.year,
                  month: start.month,
                  walletId: db.activeWalletId,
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
