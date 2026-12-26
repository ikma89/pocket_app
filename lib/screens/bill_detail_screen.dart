import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/recurring_item.dart';
import '../services/local_db.dart';
import '../utils/formatters.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';
import 'add_recurring_screen.dart';

class BillDetailScreen extends StatelessWidget {
  final RecurringItem item;

  const BillDetailScreen({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();
    final ar = context.watch<SettingsProvider>().isArabic;
    final currentItem = db
        .allRecurringItems()
        .firstWhere((i) => i.id == item.id, orElse: () => item);
    final isInstallment = currentItem.paymentCount != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(currentItem.description),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: S.tr(ar, 'edit'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        AddRecurringScreen(existingItem: currentItem)),
              );
            },
          ),
          if (isInstallment && currentItem.paymentsMade > 0)
            IconButton(
              icon: const Icon(Icons.restart_alt, color: Colors.red),
              tooltip: S.tr(ar, 'resetProgress'),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(S.tr(ar, 'resetProgress')),
                    content: Text(S.tr(ar, 'resetProgressBody')),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(S.tr(ar, 'cancel'))),
                      FilledButton(
                        style:
                            FilledButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () {
                          db.resetPayments(currentItem);
                          Navigator.pop(context);
                        },
                        child: Text(S.tr(ar, 'reset')),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                      isInstallment
                          ? Icons.shopping_bag
                          : (currentItem.isIncome
                              ? Icons.arrow_downward
                              : Icons.receipt_long),
                      size: 48,
                      color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(currentItem.description,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                      '\u20C3 ${formatMoney(currentItem.amount)} / ${S.tr(ar, currentItem.frequency.toLowerCase())}',
                      style: const TextStyle(fontSize: 16)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (isInstallment) ...[
            Text(S.tr(ar, 'installmentProgress'),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    LinearProgressIndicator(
                      value:
                          (currentItem.paymentsMade / currentItem.paymentCount!)
                              .clamp(0.0, 1.0),
                      minHeight: 12,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${currentItem.paymentsMade} ${S.tr(ar, 'paid')}',
                            style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold)),
                        Text(
                            '${currentItem.paymentCount! - currentItem.paymentsMade} ${S.tr(ar, 'remaining')}',
                            style: const TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Divider(height: 24),
                    _row(context, S.tr(ar, 'totalToPay'),
                        '\u20C3 ${formatMoney(currentItem.totalAmount ?? 0)}'),
                    _row(context, S.tr(ar, 'amountPaidSoFar'),
                        '\u20C3 ${formatMoney(currentItem.paymentsMade * currentItem.amount)}',
                        valueColor: Colors.green),
                    _row(context, S.tr(ar, 'remainingBalance'),
                        '\u20C3 ${formatMoney((currentItem.paymentCount! - currentItem.paymentsMade) * currentItem.amount)}',
                        valueColor: Colors.red),
                    const Divider(height: 24),
                    if (currentItem.autoRecord)
                      _row(context, S.tr(ar, 'paymentMode'),
                          S.tr(ar, 'autoRecordOn'),
                          valueColor: Colors.blue),
                    _row(
                        context,
                        S.tr(ar, 'startDate'),
                        DateFormat('MMM dd, yyyy', ar ? 'ar' : 'en')
                            .format(currentItem.startDate!)),
                    _row(
                        context,
                        S.tr(ar, 'finalDate'),
                        DateFormat('MMM dd, yyyy', ar ? 'ar' : 'en')
                            .format(currentItem.endDate!)),
                    if (currentItem.interestRate != null &&
                        currentItem.interestRate! > 0)
                      _row(context, S.tr(ar, 'interestRate'),
                          '${currentItem.interestRate}%'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                if (currentItem.paymentsMade > 0)
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        minimumSize: const Size(0, 50),
                      ),
                      onPressed: () {
                        db.undoPayment(currentItem);
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(SnackBar(
                              content: Text(S.tr(ar, 'paymentUndone'))));
                      },
                      icon: const Icon(Icons.undo),
                      label: Text(S.tr(ar, 'undo')),
                    ),
                  ),
                if (currentItem.paymentsMade > 0) const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    style:
                        FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                    onPressed: currentItem.paymentsMade >=
                                currentItem.paymentCount! ||
                            currentItem.autoRecord
                        ? null
                        : () {
                            db.recordPayment(currentItem);
                            ScaffoldMessenger.of(context)
                              ..clearSnackBars()
                              ..showSnackBar(SnackBar(
                                  content: Text(S.tr(ar, 'paymentRecorded'))));
                          },
                    icon: const Icon(Icons.check_circle),
                    label: Text(currentItem.autoRecord
                        ? S.tr(ar, 'autoRecording')
                        : (currentItem.paymentsMade >= currentItem.paymentCount!
                            ? S.tr(ar, 'fullyPaid')
                            : S.tr(ar, 'recordPayment'))),
                  ),
                ),
              ],
            ),
          ] else ...[
            Text(S.tr(ar, 'details'),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _row(
                        context,
                        S.tr(ar, 'status'),
                        currentItem.isPaid
                            ? (currentItem.isIncome
                                ? S.tr(ar, 'received')
                                : S.tr(ar, 'paid'))
                            : (currentItem.isIncome
                                ? S.tr(ar, 'pending')
                                : S.tr(ar, 'unpaid')),
                        valueColor:
                            currentItem.isPaid ? Colors.green : Colors.red),
                    _row(context, S.tr(ar, 'triggerDay'),
                        '${currentItem.triggerDay} ${S.tr(ar, 'dayOfMonth')}'),
                    if (currentItem.endDate != null)
                      _row(
                          context,
                          S.tr(ar, 'endDate'),
                          DateFormat('MMM dd, yyyy', ar ? 'ar' : 'en')
                              .format(currentItem.endDate!)),
                  ],
                ),
              ),
            ),

            // NEW: Undo Confirmation button for standard items
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () {
                  db.togglePaidStatus(currentItem);
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      SnackBar(
                          content: Text(currentItem.isPaid
                              ? '${S.tr(ar, 'markedAs')} ${currentItem.isIncome ? S.tr(ar, 'pending') : S.tr(ar, 'unpaid')}'
                              : '${S.tr(ar, 'markedAs')} ${currentItem.isIncome ? S.tr(ar, 'received') : S.tr(ar, 'paid')}')),
                    );
                },
                icon: Icon(currentItem.isPaid ? Icons.undo : Icons.check_circle,
                    color: currentItem.isPaid ? Colors.red : Colors.green),
                label: Text(
                  currentItem.isPaid
                      ? S.tr(ar, 'undoConfirmation')
                      : (currentItem.isIncome
                          ? S.tr(ar, 'confirmReceived')
                          : S.tr(ar, 'markAsPaid')),
                  style: TextStyle(
                      color: currentItem.isPaid ? Colors.red : Colors.green,
                      fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                      color: currentItem.isPaid ? Colors.red : Colors.green),
                ),
              ),
            ),
          ],
          if (db.paymentHistory(currentItem.id).isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(S.tr(ar, 'paymentHistory'),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    for (final entry
                        in db.paymentHistory(currentItem.id).reversed)
                      _row(
                        context,
                        DateFormat('MMM dd, yyyy', ar ? 'ar' : 'en')
                            .format(DateTime.parse(entry.split('|').first)),
                        '\u20C3 ${formatMoney(double.tryParse(entry.split('|').last) ?? 0)}',
                        valueColor: Colors.green,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value,
      {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color:
                      valueColor ?? Theme.of(context).colorScheme.onSurface)),
        ],
      ),
    );
  }
}
