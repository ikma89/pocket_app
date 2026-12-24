import 'package:intl/intl.dart';

final NumberFormat _currencyFormatter = NumberFormat('#,##0.00', 'en_US');

/// When true, all amounts show as •••• (shake to hide).
bool amountsHidden = false;

String formatMoney(double amount) {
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
