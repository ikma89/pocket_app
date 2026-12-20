import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';
import 'local_db.dart';
import '../utils/formatters.dart';

/// Pushes "Left to spend" to the Android home-screen widget.
Future<void> updatePocketWidget(LocalDb db) async {
  try {
    final now = DateTime.now();
    final budget = db.getTotalBudgetForMonth(now);
    final spent = db.getTotalExpensesForMonth(now);
    final left = budget - spent;

    await HomeWidget.saveWidgetData<String>(
        'widget_amount', 'AED ${formatMoney(left)}');
    await HomeWidget.saveWidgetData<String>(
        'widget_month', DateFormat('MMMM yyyy').format(now));
    await HomeWidget.updateWidget(
      name: 'PocketWidgetProvider',
      androidName: 'PocketWidgetProvider',
      qualifiedAndroidName: 'com.ikma89.pocket.PocketWidgetProvider',
    );
  } catch (_) {
    // Widget is optional; never crash the app over it.
  }
}
