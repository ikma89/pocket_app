import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/remittances.dart';
import '../utils/formatters.dart';
import '../services/local_db.dart';
import '../models/expense.dart';

class RemittancesScreen extends StatelessWidget {
  const RemittancesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<RemittancesService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Money Sent Abroad')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _add(context),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              title: Text(
                  'Sent this year: AED ${formatMoney(svc.totalSentThisYear)}'),
              subtitle: const Text('Including fees'),
            ),
          ),
          const SizedBox(height: 12),
          if (svc.items.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: Text('No remittances logged yet')),
            ),
          for (final r in svc.items)
            Card(
              child: ListTile(
                leading: const Icon(Icons.send_outlined),
                title: Text(
                    'AED ${formatMoney(r.sentAed)} → ${r.currency} ${formatMoney(r.received)}'),
                subtitle: Text(
                    '${r.recipient} • ${DateFormat('d MMM yyyy').format(r.date)}\nRate ${r.rate.toStringAsFixed(4)} • Fee AED ${formatMoney(r.fee)}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => svc.delete(r.id),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _add(BuildContext context) async {
    final sent = TextEditingController();
    final received = TextEditingController();
    final currency = TextEditingController(text: 'PKR');
    final fee = TextEditingController();
    final recipient = TextEditingController();
    var rateNote = 'Manual rate — not fetched';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Log remittance'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: sent,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Amount sent (AED)'),
                ),
                TextField(
                  controller: received,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Amount received'),
                ),
                DropdownButtonFormField<String>(
                  value: currency.text,
                  decoration: const InputDecoration(labelText: 'Currency'),
                  items: [
                    'PKR',
                    'INR',
                    'PHP',
                    'EGP',
                    'BDT',
                    'LKR',
                    'NPR',
                    'IDR',
                    'USD',
                    'EUR',
                    'GBP',
                    'SAR',
                    'QAR',
                    'KWD',
                    'OMR',
                    'BHD',
                    'MAD',
                    'JOD',
                    'LBP',
                    'SYP',
                    'YER',
                    'SDG',
                    'ETB',
                    'KES',
                    'NGN',
                    'GHS',
                  ]
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setLocal(() => currency.text = v ?? 'PKR'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.cloud_download_outlined),
                      label: const Text('Fetch rate'),
                      onPressed: () async {
                        final box = await Hive.openBox('remittances');
                        if (box.get('fetchWarned', defaultValue: false) !=
                            true) {
                          var dontShow = false;
                          final go = await showDialog<bool>(
                            context: ctx,
                            builder: (dctx) => StatefulBuilder(
                              builder: (dctx, setD) => AlertDialog(
                                title: const Text('Fetch exchange rate?'),
                                content: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                        'Pocket will connect to the internet once to get today\'s rate. Nothing about you or your money is sent.'),
                                    CheckboxListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: const Text('Don\'t show again'),
                                      value: dontShow,
                                      onChanged: (v) =>
                                          setD(() => dontShow = v ?? false),
                                    ),
                                  ],
                                ),
                                actions: [
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dctx, false),
                                      child: const Text('Cancel')),
                                  FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(dctx, true),
                                      child: const Text('Fetch')),
                                ],
                              ),
                            ),
                          );
                          if (go != true) return;
                          if (dontShow) await box.put('fetchWarned', true);
                        }
                        setLocal(() => rateNote = 'Fetching...');
                        try {
                          final res = await http.get(Uri.parse(
                              'https://open.er-api.com/v6/latest/AED'));
                          final data = jsonDecode(res.body) as Map;
                          final rates = data['rates'] as Map;
                          final code = currency.text.trim().toUpperCase();
                          final rate = (rates[code] as num?)?.toDouble();
                          final sentVal = double.tryParse(sent.text);
                          if (rate != null && sentVal != null) {
                            received.text = (sentVal * rate).toStringAsFixed(2);
                            setLocal(() => rateNote =
                                'Fetched ${DateFormat('HH:mm').format(DateTime.now())} • 1 AED = $rate $code');
                          } else {
                            setLocal(() => rateNote =
                                'Enter amount + valid currency first');
                          }
                        } catch (_) {
                          setLocal(
                              () => rateNote = 'Fetch failed — manual rate');
                        }
                      },
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(rateNote, style: const TextStyle(fontSize: 12)),
                ),
                TextField(
                  controller: fee,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Fee (AED)'),
                ),
                TextField(
                  controller: recipient,
                  decoration:
                      const InputDecoration(labelText: 'Sent to (name)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save')),
          ],
        ),
      ),
    );
    final sentVal = double.tryParse(sent.text);
    final receivedVal = double.tryParse(received.text);
    if (ok == true &&
        sentVal != null &&
        receivedVal != null &&
        context.mounted) {
      await context.read<RemittancesService>().add(Remittance(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            date: DateTime.now(),
            sentAed: sentVal,
            received: receivedVal,
            currency: currency.text.trim().toUpperCase(),
            fee: double.tryParse(fee.text) ?? 0,
            recipient: recipient.text.trim(),
          ));
      if (!context.mounted) return;
      final db = context.read<LocalDb>();
      var walletId = db.activeWalletId;
      final deduct = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            title: const Text('Deduct from budget?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                    'Add this as an expense so it counts in Spent and your budget.'),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: walletId,
                  decoration: const InputDecoration(labelText: 'Wallet'),
                  items: db.wallets
                      .map((w) =>
                          DropdownMenuItem(value: w.id, child: Text(w.name)))
                      .toList(),
                  onChanged: (v) => setLocal(() => walletId = v ?? walletId),
                ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Skip')),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Deduct')),
            ],
          ),
        ),
      );
      if (deduct == true) {
        if (!db.categories.contains('Remittance')) {
          await db.addCategory('Remittance');
        }
        await db.addExpense(Expense(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          amount: sentVal + (double.tryParse(fee.text) ?? 0),
          category: 'Remittance',
          note:
              'Sent abroad to ${recipient.text.trim()} (${currency.text.trim().toUpperCase()})',
          date: DateTime.now(),
          walletId: walletId,
        ));
      }
    }
  }
}
