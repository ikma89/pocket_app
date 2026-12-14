import 'package:intl/intl.dart';

final NumberFormat _currencyFormatter = NumberFormat('#,##0.00', 'en_US');

String formatMoney(double amount) {
  return _currencyFormatter.format(amount);
}
