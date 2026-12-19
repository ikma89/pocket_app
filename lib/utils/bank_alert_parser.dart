/// Parses bank transaction alert text into structured data.
/// Returns null for anything that is not a recognized transaction
/// (OTPs, promos, balance-only alerts, login alerts).
class ParsedBankAlert {
  final double amount;
  final String merchant;
  final bool isIncome;

  const ParsedBankAlert({
    required this.amount,
    required this.merchant,
    required this.isIncome,
  });
}

class BankAlertParser {
  // Al Hilal card purchase:
  // "65.63 AED debited from account ending with 9003 at Noon Food LLC Dubai AE. Balance: ..."
  static final _debitPattern = RegExp(
    r'([\d,]+\.\d{2})\s*AED debited from account ending with \d+ at (.+?)(?:\. Balance:|\.$|$)',
    caseSensitive: false,
  );

  // Al Hilal bill payment:
  // "Bill payment of 106.26 AED to DU Monthly Plan from account ending with 9003. Balance: ..."
  static final _billPattern = RegExp(
    r'Bill payment of ([\d,]+\.\d{2})\s*AED to (.+?) from account ending with \d+',
    caseSensitive: false,
  );

  // Al Hilal credit (salary / transfer in) — wording to confirm from a real push:
  // "5,000.00 AED credited to account ending with 9003 ..."
  static final _creditPattern = RegExp(
    r'([\d,]+\.\d{2})\s*AED credited (?:to|into) (?:your )?account',
    caseSensitive: false,
  );

  static ParsedBankAlert? parse(String title, String content) {
    final text = '$title $content'.replaceAll(RegExp(r'\s+'), ' ').trim();
    final lower = text.toLowerCase();

    // Never treat security messages as transactions.
    if (lower.contains('otp') ||
        lower.contains('verification code') ||
        lower.contains('do not share')) {
      return null;
    }

    final debit = _debitPattern.firstMatch(text);
    if (debit != null) {
      return ParsedBankAlert(
        amount: _amount(debit.group(1)!),
        merchant: _cleanMerchant(debit.group(2)!),
        isIncome: false,
      );
    }

    final bill = _billPattern.firstMatch(text);
    if (bill != null) {
      return ParsedBankAlert(
        amount: _amount(bill.group(1)!),
        merchant: _cleanMerchant(bill.group(2)!),
        isIncome: false,
      );
    }

    final credit = _creditPattern.firstMatch(text);
    if (credit != null) {
      return ParsedBankAlert(
        amount: _amount(credit.group(1)!),
        merchant: 'Bank credit',
        isIncome: true,
      );
    }

    return null;
  }

  static double _amount(String s) => double.parse(s.replaceAll(',', ''));

  static String _cleanMerchant(String raw) {
    var m = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    // Strip trailing country/city noise: "... Dubai AE", "... ABUDHABI AE"
    m = m.replaceAll(
        RegExp(r'\s+(Dubai|Abu Dhabi|ABUDHABI|Sharjah|Ajman|AE)\.?$',
            caseSensitive: false),
        '');
    m = m.replaceAll(
        RegExp(r'\s+(Dubai|Abu Dhabi|ABUDHABI|Sharjah|Ajman)\.?$',
            caseSensitive: false),
        '');
    return m.trim();
  }
}
