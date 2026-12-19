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
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: pending.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final p = pending[i];
                    final amount = (p['amount'] as num).toDouble();
                    final isIncome = p['isIncome'] as bool;
                    final isTransfer = p['isTransfer'] as bool? ?? false;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                        color: isIncome ? Colors.green : Colors.red,
                      ),
                      title: Text(
                          '${isIncome ? '+' : '-'} AED ${formatMoney(amount)}'),
                      subtitle: Text(isTransfer
                          ? '${p['merchant']}\nTransfer — dismiss if between your own accounts'
                          : isIncome
                              ? '${p['merchant']}\nIncome'
                              : '${p['merchant']}\n${guessCategory(p['merchant'] as String, db.categories)}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () => alerts.dismiss(p['id'] as String),
                          ),
                          IconButton(
                            icon: const Icon(Icons.check, color: Colors.green),
                            onPressed: () => alerts.confirm(
                              db,
                              p['id'] as String,
                              guessCategory(
                                  p['merchant'] as String, db.categories),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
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
