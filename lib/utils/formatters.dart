import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final NumberFormat _currencyFormatter = NumberFormat('#,##0.00', 'en_US');

/// When true, all amounts show as •••• (shake to hide).
bool amountsHidden = false;

const double maxAmount = 1000000000;

class AmountLimitFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) return newValue;
    if (!RegExp(r'^-?\d*\.?\d{0,2}$').hasMatch(newValue.text)) {
      return oldValue;
    }
    final value = double.tryParse(newValue.text);
    if (value != null && value.abs() > maxAmount) return oldValue;
    return newValue;
  }
}

String formatMoney(double amount) {
  if (!amountsHidden && amount.abs() >= 1000000) {
    final sign = amount < 0 ? '-' : '';
    final abs = amount.abs();
    String scaled(double v, String suffix) {
      var s = v.toStringAsFixed(v >= 100 ? 0 : 2);
      if (s.contains('.')) s = s.replaceAll(RegExp(r'\.?0+$'), '');
      return sign + s + suffix;
    }
    if (abs >= 1000000000000000) return scaled(abs / 1000000000000000, 'Q');
    if (abs >= 1000000000000) return scaled(abs / 1000000000000, 'T');
    if (abs >= 1000000000) return scaled(abs / 1000000000, 'B');
    return scaled(abs / 1000000, 'M');
  }
  if (amountsHidden) return '••••';
  return _currencyFormatter.format(amount);
}

const Map<String, String> currencyFlags = {
  'AED': '🇦🇪',
  'USD': '🇺🇸',
  'EUR': '🇪🇺',
  'GBP': '🇬🇧',
  'SAR': '🇸🇦',
  'KWD': '🇰🇼',
  'QAR': '🇶🇦',
  'OMR': '🇴🇲',
  'BHD': '🇧🇭',
  'PKR': '🇵🇰',
  'INR': '🇮🇳',
  'PHP': '🇵🇭',
  'BDT': '🇧🇩',
  'EGP': '🇪🇬',
  'JOD': '🇯🇴',
  'LKR': '🇱🇰',
  'NPR': '🇳🇵',
  'IDR': '🇮🇩',
};

const String dirhamSign = '\u20C3';

String currencyLabel(String code) => code == 'AED' ? dirhamSign : code;
