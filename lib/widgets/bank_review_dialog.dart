import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/bank_notification_service.dart';
import '../services/local_db.dart';
import '../utils/bank_alert_parser.dart';
import '../utils/formatters.dart';

Future<void> showBankReviewDialog(BuildContext context) async {
  final bankAlerts = context.read<BankNotificationService>();
  final granted = await bankAlerts.isPermissionGranted();
  if (!context.mounted) return;
  if (!granted) {
    await bankAlerts.requestPermission();
    return;
  }
  // Category chosen in the dropdown, per pending item id.
  final chosen = <String, String>{};
  final nextCycle = <String, bool>{};
  showDialog(
    context: context,
    builder: (ctx) {
      final alerts = ctx.watch<BankNotificationService>();
      final db = ctx.watch<LocalDb>();
      final pending = alerts.pending;
      return AlertDialog(
        title: const Text('Review Bank Transactions'),
        content: SizedBox(
          width: double.maxFinite,
          child: pending.isEmpty
              ? Text(alerts.alerts.isEmpty
                  ? 'No alerts captured yet. Make a purchase with your bank app and check back.'
                  : 'No transactions waiting. ${alerts.alerts.length} raw alert(s) captured.')
              : StatefulBuilder(
                  builder: (ctx, setLocal) => ListView.separated(
                    shrinkWrap: true,
                    itemCount: pending.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final p = pending[i];
                      final id = p['id'] as String;
                      final amount = (p['amount'] as num).toDouble();
                      final isIncome = p['isIncome'] as bool;
                      final isTransfer = p['isTransfer'] as bool? ?? false;
                      final merchant = p['merchant'] as String;
                      // Learned choice first, then the guess.
                      final learned = alerts.learnedCategory(merchant);
                      final initial =
                          (learned != null && db.categories.contains(learned))
                              ? learned
                              : guessCategory(merchant, db.categories);
                      final selected = chosen[id] ?? initial;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                          color: isIncome ? Colors.green : Colors.red,
                        ),
                        title: Text(
                            '${isIncome ? '+' : '-'} AED ${formatMoney(amount)}'),
                        subtitle: isTransfer
                            ? Text(
                                '$merchant\nTransfer — dismiss if between your own accounts')
                            : isIncome
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('$merchant\nIncome'),
                                      Row(
                                        children: [
                                          const Text('Next cycle',
                                              style: TextStyle(fontSize: 12)),
                                          Switch(
                                            value: nextCycle[id] ?? false,
                                            onChanged: (v) => setLocal(
                                                () => nextCycle[id] = v),
                                          ),
                                        ],
                                      ),
                                    ],
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(merchant),
                                      DropdownButton<String>(
                                        value: selected,
                                        isDense: true,
                                        isExpanded: true,
                                        items: db.categories
                                            .map((c) => DropdownMenuItem(
                                                value: c, child: Text(c)))
                                            .toList(),
                                        onChanged: (v) {
                                          if (v != null) {
                                            setLocal(() => chosen[id] = v);
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () => alerts.dismiss(id),
                            ),
                            IconButton(
                              icon:
                                  const Icon(Icons.check, color: Colors.green),
                              onPressed: () => alerts.confirm(db, id, selected,
                                  countNextCycle: nextCycle[id] ?? false),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        ),
        actions: [
          if (alerts.alerts.isNotEmpty)
            TextButton(
              onPressed: () async {
                await alerts.clear();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Clear raw alerts'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}
