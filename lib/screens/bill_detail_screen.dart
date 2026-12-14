import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/recurring_item.dart';
import '../services/local_db.dart';
import '../utils/formatters.dart';
import 'add_recurring_screen.dart';

class BillDetailScreen extends StatelessWidget {
  final RecurringItem item;

  const BillDetailScreen({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();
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
            tooltip: 'Edit',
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
              tooltip: 'Reset Progress to 0',
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Reset Progress?'),
                    content: const Text(
                        'This will set your paid installments back to 0.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel')),
                      FilledButton(
                        style:
                            FilledButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () {
                          db.resetPayments(currentItem);
                          Navigator.pop(context);
                        },
                        child: const Text('Reset'),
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
                      'AED ${formatMoney(currentItem.amount)} / ${currentItem.frequency}',
                      style: const TextStyle(fontSize: 16)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (isInstallment) ...[
            Text('Installment Progress',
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
                        Text('${currentItem.paymentsMade} Paid',
                            style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold)),
                        Text(
                            '${currentItem.paymentCount! - currentItem.paymentsMade} Remaining',
                            style: const TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Divider(height: 24),
                    _row(context, 'Total to Pay',
                        'AED ${formatMoney(currentItem.totalAmount ?? 0)}'),
                    _row(context, 'Amount Paid so far',
                        'AED ${formatMoney(currentItem.paymentsMade * currentItem.amount)}',
                        valueColor: Colors.green),
                    _row(context, 'Remaining Balance',
                        'AED ${formatMoney((currentItem.paymentCount! - currentItem.paymentsMade) * currentItem.amount)}',
                        valueColor: Colors.red),
                    const Divider(height: 24),
                    if (currentItem.autoRecord)
                      _row(context, 'Payment Mode', 'Auto-Record On',
                          valueColor: Colors.blue),
                    _row(
                        context,
                        'Start Date',
                        DateFormat('MMM dd, yyyy')
                            .format(currentItem.startDate!)),
                    _row(
                        context,
                        'Final Date',
                        DateFormat('MMM dd, yyyy')
                            .format(currentItem.endDate!)),
                    if (currentItem.interestRate != null &&
                        currentItem.interestRate! > 0)
                      _row(context, 'Interest Rate',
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
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Payment Undone!')));
                      },
                      icon: const Icon(Icons.undo),
                      label: const Text('Undo'),
                    ),
                  ),
                if (currentItem.paymentsMade > 0) const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    style:
                        FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                    onPressed:
                        currentItem.paymentsMade >= currentItem.paymentCount! ||
                                currentItem.autoRecord
                            ? null
                            : () {
                                db.recordPayment(currentItem);
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Payment Recorded!')));
                              },
                    icon: const Icon(Icons.check_circle),
                    label: Text(currentItem.autoRecord
                        ? 'Auto-Recording Enabled'
                        : (currentItem.paymentsMade >= currentItem.paymentCount!
                            ? 'Fully Paid'
                            : 'Record Payment')),
                  ),
                ),
              ],
            ),
          ] else ...[
            Text('Details',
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
                        'Status',
                        currentItem.isPaid
                            ? (currentItem.isIncome ? 'Received' : 'Paid')
                            : (currentItem.isIncome ? 'Pending' : 'Unpaid'),
                        valueColor:
                            currentItem.isPaid ? Colors.green : Colors.red),
                    _row(context, 'Trigger Day',
                        'Day ${currentItem.triggerDay} of the month'),
                    if (currentItem.endDate != null)
                      _row(
                          context,
                          'End Date',
                          DateFormat('MMM dd, yyyy')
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(currentItem.isPaid
                            ? 'Marked as ${currentItem.isIncome ? 'Pending' : 'Unpaid'}'
                            : 'Marked as ${currentItem.isIncome ? 'Received' : 'Paid'}')),
                  );
                },
                icon: Icon(currentItem.isPaid ? Icons.undo : Icons.check_circle,
                    color: currentItem.isPaid ? Colors.red : Colors.green),
                label: Text(
                  currentItem.isPaid
                      ? 'Undo Confirmation'
                      : (currentItem.isIncome
                          ? 'Confirm Received'
                          : 'Mark as Paid'),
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
          ]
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
