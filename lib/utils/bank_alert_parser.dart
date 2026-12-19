/// Parses bank transaction alert text into structured data.
/// Returns null for anything that is not a recognized transaction
/// (OTPs, promos, balance-only alerts, login alerts).
class ParsedBankAlert {
  final double amount;
  final String merchant;
  final bool isIncome;

  /// Last 4 digits of the account/card in the alert, '' if not found.
  final String accountLast4;

  /// True when the alert is a transfer (possibly between own accounts).
  final bool isTransfer;

  const ParsedBankAlert({
    required this.amount,
    required this.merchant,
    required this.isIncome,
    this.accountLast4 = '',
    this.isTransfer = false,
  });
}

class BankAlertParser {
  // Al Hilal card purchase: // "65.63 AED debited from account ending with 1234 at MERCHANT Dubai AE. Balance: ..."
  static final _debitPattern = RegExp(
    r'([\d,]+\.\d{2})\s*AED debited from account ending with \d+ at (.+?)(?:\. Balance:|\.$|$)',
    caseSensitive: false,
  );

  // Al Hilal bill payment: // "Bill payment of 106.26 AED to DU Monthly Plan from account ending with 1234. Balance: ..."
  static final _billPattern = RegExp(
    r'Bill payment of ([\d,]+\.\d{2})\s*AED to (.+?) from account ending with \d+',
    caseSensitive: false,
  );

  // Al Hilal credit (salary / transfer in) — wording to confirm from a real push:
  // "5,000.00 AED credited to account ending with 1234 ..."
  static final _creditPattern = RegExp(
    r'([\d,]+\.\d{2})\s*AED credited (?:to|into) (?:your )?account',
    caseSensitive: false,
  );

  static final _last4Pattern = RegExp(
    r'(?:account|card)(?: number)? ending (?:with )?(\d{4})',
    caseSensitive: false,
  );

// Generic patterns for other UAE banks (wording varies; review step
// protects against misreads).
// Al Hilal transfer out:
// "Transfer of 100.00 AED made from your account ending with 1234. New balance: ..."
  static final _transferOutPattern = RegExp(
    r'Transfer of ([\d,]+\.\d{2})\s*AED made from your account ending with (\d{4})',
    caseSensitive: false,
  );

// Al Hilal transfer in:
// "Transfer, From: NAME of 100.00 AED was credited to your account"
  static final _transferInPattern = RegExp(
    r'Transfer, From: (.+?) of ([\d,]+\.\d{2})\s*AED was credited to your account',
    caseSensitive: false,
  );
  static final _genericDebit = RegExp(
    r'(?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)?\s*(?:debited|spent|paid|purchase)[^.]*(?:at|to|from)\s+(.+?)(?:\.| Balance|$)',
    caseSensitive: false,
  );
  static final _genericCredit = RegExp(
    r'(?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)?\s*(?:credited|received|deposited)',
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

    final last4 = _last4Pattern.firstMatch(text)?.group(1) ?? '';

    final debit = _debitPattern.firstMatch(text);
    if (debit != null) {
      return ParsedBankAlert(
        amount: _amount(debit.group(1)!),
        merchant: _cleanMerchant(debit.group(2)!),
        isIncome: false,
        accountLast4: last4,
      );
    }

    final bill = _billPattern.firstMatch(text);
    if (bill != null) {
      return ParsedBankAlert(
        amount: _amount(bill.group(1)!),
        merchant: _cleanMerchant(bill.group(2)!),
        isIncome: false,
        accountLast4: last4,
      );
    }

    final credit = _creditPattern.firstMatch(text);
    if (credit != null) {
      return ParsedBankAlert(
        amount: _amount(credit.group(1)!),
        merchant: 'Bank credit',
        isIncome: true,
        accountLast4: last4,
      );
    }

    final transferOut = _transferOutPattern.firstMatch(text);
    if (transferOut != null) {
      return ParsedBankAlert(
        amount: _amount(transferOut.group(1)!),
        merchant: 'Transfer out',
        isIncome: false,
        accountLast4: transferOut.group(2)!,
        isTransfer: true,
      );
    }

    final transferIn = _transferInPattern.firstMatch(text);
    if (transferIn != null) {
      return ParsedBankAlert(
        amount: _amount(transferIn.group(2)!),
        merchant: 'Transfer from ${transferIn.group(1)!.trim()}',
        isIncome: true,
        accountLast4: last4,
        isTransfer: true,
      );
    }
    final genericDebit = _genericDebit.firstMatch(text);
    if (genericDebit != null) {
      return ParsedBankAlert(
        amount: _amount(genericDebit.group(1)!),
        merchant: _cleanMerchant(genericDebit.group(2)!),
        isIncome: false,
        accountLast4: last4,
      );
    }

    final genericCredit = _genericCredit.firstMatch(text);
    if (genericCredit != null) {
      return ParsedBankAlert(
        amount: _amount(genericCredit.group(1)!),
        merchant: 'Bank credit',
        isIncome: true,
        accountLast4: last4,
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

/// Guesses an expense category from a merchant name.
/// Only returns a category that actually exists in [categories];
/// falls back to 'Other'.
String guessCategory(String merchant, List<String> categories) {
  final m = merchant.toLowerCase();
  const rules = <String, List<String>>{
    'Food': [
      'talabat',
      'noon food',
      'deliveroo',
      'zomato',
      'carrefour',
      'lulu',
      'spinneys',
      'waitrose',
      'choithrams',
      'restaurant',
      'cafe',
      'coffee',
      'bakery',
      'vending',
      'mcdonald',
      'kfc',
      'burger',
      'pizza',
      'sushi',
      'grill',
      'kitchen',
    ],
    'Transport': [
      'careem',
      'uber',
      'taxi',
      'salik',
      'adnoc',
      'enoc',
      'eppco',
      'petrol',
      'fuel',
      'parking',
      'metro',
      'nol',
    ],
    'Utilities': [
      'du ',
      'du monthly',
      'etisalat',
      'e&',
      'dewa',
      'addc',
      'sewa',
      'fewa',
      'internet',
      'mobile plan',
    ],
    'Shopping': [
      'amazon',
      'noon',
      'namshi',
      'ikea',
      'mall',
      'store',
      'shop',
      'apple.com',
      'google play',
    ],
    'Health': [
      'pharmacy',
      'clinic',
      'hospital',
      'medical',
      'dental',
    ],
    'Entertainment': [
      'cinema',
      'vox',
      'reel',
      'netflix',
      'spotify',
      'youtube',
      'steam',
      'playstation',
      'xbox',
    ],
    'Subscriptions': [
      'subscription',
      'membership',
      'icloud',
      'microsoft',
      'adobe',
    ],
  };
  for (final entry in rules.entries) {
    if (!categories.contains(entry.key)) continue;
    if (entry.value.any((k) => m.contains(k))) return entry.key;
  }
  return categories.contains('Other') ? 'Other' : categories.first;
}
