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
import '../services/settings_provider.dart';
import '../utils/strings.dart';

class RemittancesScreen extends StatelessWidget {
  const RemittancesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<RemittancesService>();
    context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'moneySentAbroad'))),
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
                  '${S.of(context, 'sentThisYear')}: \u20C3 ${formatMoney(svc.totalSentThisYear)}'),
              subtitle: Text(S.of(context, 'includingFees')),
            ),
          ),
          const SizedBox(height: 12),
          if (svc.items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(child: Text(S.of(context, 'noRemittances'))),
            ),
          for (final r in svc.items)
            Card(
              child: ListTile(
                leading: const Icon(Icons.send_outlined),
                title: Text(
                    '\u20C3 ${formatMoney(r.sentAed)} → ${r.currency} ${formatMoney(r.received)}'),
                subtitle: Text(
                    '${r.recipient} • ${DateFormat('d MMM yyyy', context.watch<SettingsProvider>().language).format(r.date)}\n${S.of(context, 'rate')} ${r.rate.toStringAsFixed(4)} • ${S.of(context, 'fee')} \u20C3 ${formatMoney(r.fee)}'),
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
    var rateNote = S.tr(context.read<SettingsProvider>().isArabic, 'manualRate');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(S.tr(context.read<SettingsProvider>().isArabic, 'logRemittance')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: sent,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      InputDecoration(labelText: S.tr(context.read<SettingsProvider>().isArabic, 'amountSent')),
                ),
                TextField(
                  controller: received,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      InputDecoration(labelText: S.tr(context.read<SettingsProvider>().isArabic, 'amountReceived')),
                ),
                DropdownButtonFormField<String>(
                  value: currency.text,
                  decoration: InputDecoration(labelText: S.tr(context.read<SettingsProvider>().isArabic, 'currency')),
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
                      label: Text(S.tr(context.read<SettingsProvider>().isArabic, 'fetchRate')),
                      onPressed: () async {
                        final box = await Hive.openBox('remittances');
                        if (box.get('fetchWarned', defaultValue: false) !=
                            true) {
                          var dontShow = false;
                          final go = await showDialog<bool>(
                            context: ctx,
                            builder: (dctx) => StatefulBuilder(
                              builder: (dctx, setD) => AlertDialog(
                                title: Text(S.tr(context.read<SettingsProvider>().isArabic, 'fetchRateTitle')),
                                content: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(S.tr(context.read<SettingsProvider>().isArabic, 'fetchRateBody')),
                                    CheckboxListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(S.tr(context.read<SettingsProvider>().isArabic, 'dontShowAgain')),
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
                                      child: Text(S.tr(context.read<SettingsProvider>().isArabic, 'cancel'))),
                                  FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(dctx, true),
                                      child: Text(S.tr(context.read<SettingsProvider>().isArabic, 'fetch'))),
                                ],
                              ),
                            ),
                          );
                          if (go != true) return;
                          if (dontShow) await box.put('fetchWarned', true);
                        }
                        setLocal(() => rateNote = S.tr(context.read<SettingsProvider>().isArabic, 'fetching'));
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
                                '${S.tr(context.read<SettingsProvider>().isArabic, 'fetched')} ${DateFormat('HH:mm').format(DateTime.now())} • 1 AED = $rate $code');
                          } else {
                            setLocal(() => rateNote =
                                S.tr(context.read<SettingsProvider>().isArabic, 'enterAmountFirst'));
                          }
                        } catch (_) {
                          setLocal(
                              () => rateNote = S.tr(context.read<SettingsProvider>().isArabic, 'fetchFailed'));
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
                  decoration: InputDecoration(labelText: S.tr(context.read<SettingsProvider>().isArabic, 'feeAed')),
                ),
                TextField(
                  controller: recipient,
                  decoration:
                      InputDecoration(labelText: S.tr(context.read<SettingsProvider>().isArabic, 'sentTo')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(S.tr(context.read<SettingsProvider>().isArabic, 'cancel'))),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(S.tr(context.read<SettingsProvider>().isArabic, 'save'))),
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
            title: Text(S.tr(context.read<SettingsProvider>().isArabic, 'deductTitle')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(S.tr(context.read<SettingsProvider>().isArabic, 'deductBody')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: walletId,
                  decoration: InputDecoration(labelText: S.tr(context.read<SettingsProvider>().isArabic, 'walletName')),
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
                  child: Text(S.tr(context.read<SettingsProvider>().isArabic, 'skip'))),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(S.tr(context.read<SettingsProvider>().isArabic, 'deduct'))),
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
