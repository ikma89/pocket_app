import 'package:flutter/material.dart';

/// One color per category, used for icon circles and charts.
Color categoryColor(String category) {
  switch (category) {
    case 'Food':
      return const Color(0xFFE4572E);
    case 'Transport':
      return const Color(0xFF3A86FF);
    case 'Rent / Housing':
      return const Color(0xFF7B5EA7);
    case 'Utilities':
      return const Color(0xFFF2A104);
    case 'Shopping':
      return const Color(0xFFEF476F);
    case 'Health':
      return const Color(0xFF06D6A0);
    case 'Entertainment':
      return const Color(0xFF9B5DE5);
    case 'Subscriptions':
      return const Color(0xFF00BBF9);
    case 'Savings':
      return const Color(0xFF2D6A4F);
    case 'Charity':
      return const Color(0xFFD4A017);
    default:
      // Custom categories: stable color from the name itself.
      final hues = [0xFF118AB2, 0xFFEF476F, 0xFFFFD166, 0xFF06D6A0, 0xFF9B5DE5];
      return Color(hues[category.hashCode.abs() % hues.length]);
  }
}

/// Fixed icon per default category. Custom categories pick their own.
IconData categoryIcon(String category) {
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
    case 'Remittance':
      return Icons.send;
    default:
      return Icons.category;
  }
}

const defaultCategories = {
  'Savings',
  'Food',
  'Transport',
  'Rent / Housing',
  'Utilities',
  'Shopping',
  'Health',
  'Entertainment',
  'Subscriptions',
  'Charity',
  'Remittance',
  'Other',
};
