import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/expense.dart';
import '../utils/formatters.dart'; // Added
import '../utils/category_style.dart';

class ExpenseTile extends StatelessWidget {
  final Expense expense;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const ExpenseTile(
      {super.key, required this.expense, required this.onTap, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      onLongPress: onLongPress,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: CircleAvatar(
        backgroundColor:
            categoryColor(expense.category).withValues(alpha: 0.15),
        child: Icon(_getIconForCategory(expense.category),
            color: categoryColor(expense.category)),
      ),
      title: Text(expense.note.isEmpty ? expense.category : expense.note,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
          '${expense.category} • ${DateFormat('MMM dd').format(expense.date)}'),
      trailing: Text(
        '\u20C3 ${formatMoney(expense.amount)}', // Uses formatter
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
    );
  }

  IconData _getIconForCategory(String category) {
    switch (category) {
      case 'Food':
        return Icons.restaurant;
      case 'Transport':
        return Icons.directions_car;
      case 'Rent / Housing':
        return Icons.home;
      case 'Utilities':
        return Icons.bolt;
      case 'Shopping':
        return Icons.shopping_bag;
      case 'Health':
        return Icons.local_hospital;
      case 'Entertainment':
        return Icons.movie;
      case 'Subscriptions':
        return Icons.subscriptions;
      case 'Savings':
        return Icons.savings;
      case 'Charity':
        return Icons.volunteer_activism;
      default:
        return Icons.category;
    }
  }
}
