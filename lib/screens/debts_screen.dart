import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/debts.dart';
import '../services/settings_provider.dart';
import '../utils/formatters.dart';
import '../utils/strings.dart';
import '../widgets/pocket_icon.dart';

class DebtsScreen extends StatelessWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final debts = context.watch<DebtsService>();
    final ar = context.watch<SettingsProvider>().isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(S.tr(ar, 'debts'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAdd(context, ar),
        icon: const Icon(Icons.add),
        label: Text(S.tr(ar, 'addDebt')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(S.tr(ar, 'totalIOwe'),
                            style: const TextStyle(fontSize: 12)),
                        const SizedBox(height: 6),
                        Text('\u20C3 ${formatMoney(debts.totalIOwe)}',
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.red)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(S.tr(ar, 'totalOwedToMe'),
                            style: const TextStyle(fontSize: 12)),
                        const SizedBox(height: 6),
                        Text('\u20C3 ${formatMoney(debts.totalOwedToMe)}',
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.green)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (debts.items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Column(children: [
                PocketIcon('scale',
                    size: 72,
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withAlpha(140)),
                const SizedBox(height: 12),
                Text(S.tr(ar, 'noDebts')),
              ]),
            ),
          for (final d in debts.items)
            Card(
              child: ListTile(
                leading: Icon(
                  d.iOwe ? Icons.arrow_upward : Icons.arrow_downward,
                  color: d.settled
                      ? Colors.grey
                      : (d.iOwe ? Colors.red : Colors.green),
                ),
                title: Text(
                  d.person,
                  style: TextStyle(
                    decoration:
                        d.settled ? TextDecoration.lineThrough : null,
                  ),
                ),
                subtitle: Text(
                  '${d.reason.isEmpty ? '' : '${d.reason} • '}${DateFormat('d MMM yyyy', ar ? 'ar' : 'en').format(d.date)}${d.settled ? ' • ${S.tr(ar, 'settled')}' : ''}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('\u20C3 ${formatMoney(d.amount)}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: Icon(d.settled
                          ? Icons.undo
                          : Icons.check_circle_outline),
                      tooltip: S.tr(ar, 'markSettled'),
                      onPressed: () => debts.toggleSettled(d.id),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.red),
                      onPressed: () => debts.delete(d.id),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showAdd(BuildContext context, bool ar) {
    final personCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    bool iOwe = true;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(S.tr(ar, 'addDebt')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: true, label: Text(S.tr(ar, 'iOwe'))),
                  ButtonSegment(
                      value: false, label: Text(S.tr(ar, 'owedToMe'))),
                ],
                selected: {iOwe},
                onSelectionChanged: (s) =>
                    setState(() => iOwe = s.first),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: personCtrl,
                decoration: InputDecoration(
                    labelText: S.tr(ar, 'personName'),
                    border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
                decoration: InputDecoration(
                    labelText: S.tr(ar, 'amount'),
                    prefixText: '\u20C3 ',
                    border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                decoration: InputDecoration(
                    labelText: S.tr(ar, 'reasonOptional'),
                    border: const OutlineInputBorder()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(S.tr(ar, 'cancel')),
            ),
            FilledButton(
              onPressed: () {
                final amount = double.tryParse(amountCtrl.text);
                if (personCtrl.text.trim().isEmpty ||
                    amount == null ||
                    amount <= 0) {
                  return;
                }
                context.read<DebtsService>().add(Debt(
                      id: DateTime.now()
                          .millisecondsSinceEpoch
                          .toString(),
                      person: personCtrl.text.trim(),
                      amount: amount,
                      reason: reasonCtrl.text.trim(),
                      date: DateTime.now(),
                      iOwe: iOwe,
                    ));
                Navigator.pop(ctx);
              },
              child: Text(S.tr(ar, 'save')),
            ),
          ],
        ),
      ),
    );
  }
}
