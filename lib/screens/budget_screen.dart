import 'package:flutter/material.dart';
import '../utils/formatters.dart';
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
              '${S.of(context, 'budgetsFor')} ${DateFormat('MMM yyyy', context.watch<SettingsProvider>().language).format(now)}'),
          actions: [
            IconButton(
              icon: const Icon(Icons.swap_horiz),
              tooltip: S.of(context, 'moveBudget'),
              onPressed: () => _showMoveDialog(context, db),
            ),
          ]),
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
                  : '\u20C3 ${currentBudget.monthlyLimit.toStringAsFixed(2)} ${S.of(context, 'perMonth')}'),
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

  void _showMoveDialog(BuildContext context, LocalDb db) {
    final ar = context.read<SettingsProvider>().isArabic;
    final cats = db.categories;
    String from = cats.first;
    String to = cats.length > 1 ? cats[1] : cats.first;
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Text(S.tr(ar, 'moveBudget')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: from,
              decoration: InputDecoration(labelText: S.tr(ar, 'fromCategory')),
              items: [for (final c in cats) DropdownMenuItem(value: c, child: Text(S.category(ar, c)))],
              onChanged: (v) => setSt(() => from = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: to,
              decoration: InputDecoration(labelText: S.tr(ar, 'toCategory')),
              items: [for (final c in cats) DropdownMenuItem(value: c, child: Text(S.category(ar, c)))],
              onChanged: (v) => setSt(() => to = v!),
            ),
            const SizedBox(height: 12),
            TextField(controller: ctrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
              decoration: InputDecoration(prefixText: '\u20C3 ', labelText: S.tr(ar, 'amount'), border: const OutlineInputBorder())),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(S.tr(ar, 'cancel'))),
            FilledButton(
              onPressed: () {
                final amt = double.tryParse(ctrl.text) ?? 0;
                if (amt > 0 && from != to) {
                  final now = DateTime.now();
                  final start = db.cycleStart(now);
                  final fromB = db.getBudgetForMonth(from, now);
                  final toB = db.getBudgetForMonth(to, now);
                  final move = amt.clamp(0, fromB?.monthlyLimit ?? 0).toDouble();
                  if (move > 0) {
                    db.setBudget(Budget(category: from, monthlyLimit: (fromB?.monthlyLimit ?? 0) - move, year: start.year, month: start.month, walletId: db.activeWalletId));
                    db.setBudget(Budget(category: to, monthlyLimit: (toB?.monthlyLimit ?? 0) + move, year: start.year, month: start.month, walletId: db.activeWalletId));
                  }
                }
                Navigator.pop(ctx);
              },
              child: Text(S.tr(ar, 'save')),
            ),
          ],
        ),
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
          keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
          decoration: const InputDecoration(
              prefixText: '\u20C3 ', border: OutlineInputBorder()),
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
