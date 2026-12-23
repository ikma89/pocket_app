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
// "Transfer of 1.00 AED to NAME from account ending with 1234"
  static final _transferToPattern = RegExp(
    r'Transfer of ([\d,]+\.\d{2})\s*AED to (.+?) from account ending with (\d{4})',
    caseSensitive: false,
  );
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
  // Common phrasings across UAE banks.
  static final _purchasePattern = RegExp(
    r'(?:POS )?[Pp]urchase of (?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)? at (.+?)(?:\.| Balance|$)',
    caseSensitive: false,
  );
  static final _chargedPattern = RegExp(
    r'card ending (?:with )?(\d{4}) was charged (?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)? at (.+?)(?:\.| Balance|$)',
    caseSensitive: false,
  );
  static final _paymentToPattern = RegExp(
    r'Payment of (?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)? to (.+?)(?: successful| completed|\.|$)',
    caseSensitive: false,
  );
  static final _salaryPattern = RegExp(
    r'Salary of (?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)? (?:has been )?credited',
    caseSensitive: false,
  );
  static final _refundPattern = RegExp(
    r'Refund of (?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)? from (.+?)(?:\.| Balance|$)',
    caseSensitive: false,
  );
  static final _atmPattern = RegExp(
    r'ATM (?:cash )?withdrawal of (?:AED\s*)?([\d,]+\.\d{2})',
    caseSensitive: false,
  );
  static final _transactionAtPattern = RegExp(
    r'(?:Online )?[Tt]ransaction of (?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)? at (.+?)(?: using| on card|\.| Balance|$)',
    caseSensitive: false,
  );
  static final _deductedPattern = RegExp(
    r'(?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)? deducted from your account(?: for (.+?))?(?:\.| Balance|$)',
    caseSensitive: false,
  );
  static final _directDebitPattern = RegExp(
    r'(?:Direct debit|Standing order payment) of (?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)? to (.+?)(?:\.| Balance|$)',
    caseSensitive: false,
  );
  static final _aaniSentPattern = RegExp(
    r'Aani payment sent (?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)? to (.+?)(?:\.|$)',
    caseSensitive: false,
  );
  static final _receivedPattern = RegExp(
    r'(?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)? (?:received from|deposited (?:into|to) your account)',
    caseSensitive: false,
  );
  static final _aaniReceivedPattern = RegExp(
    r'Aani payment received (?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)? from (.+?)(?:\.|$)',
    caseSensitive: false,
  );
  static final _cashbackPattern = RegExp(
    r'(?:Cashback|Profit|Interest) of (?:AED\s*)?([\d,]+\.\d{2})\s*(?:AED)? credited',
    caseSensitive: false,
  );
  static final _reversalPattern = RegExp(
    r'Reversal of (?:AED\s*)?([\d,]+\.\d{2})',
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

    // Never treat security messages, holds, declines, reminders,
// or promos as transactions.
    const ignorePhrases = [
      'otp',
      'verification code',
      'do not share',
      'authorization hold',
      'pre-authorization',
      'preauthorization',
      'declined',
      'payment due',
      'minimum amount due',
      'statement is ready',
      'balance is below',
      'spend and win',
      'chance to win',
      'limited offer',
      'special offer',
      'exclusive offer',
      'get % off',
      '% discount',
      'cashback offer',
    ];
    if (ignorePhrases.any(lower.contains)) return null;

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

    final transferTo = _transferToPattern.firstMatch(text);
    if (transferTo != null) {
      return ParsedBankAlert(
        amount: _amount(transferTo.group(1)!),
        merchant: 'Transfer to ${_cleanMerchant(transferTo.group(2)!)}',
        isIncome: false,
        accountLast4: transferTo.group(3)!,
        isTransfer: true,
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
    // Common phrasings across UAE banks.
    final purchase = _purchasePattern.firstMatch(text);
    if (purchase != null) {
      return ParsedBankAlert(
        amount: _amount(purchase.group(1)!),
        merchant: _cleanMerchant(purchase.group(2)!),
        isIncome: false,
        accountLast4: last4,
      );
    }
    final charged = _chargedPattern.firstMatch(text);
    if (charged != null) {
      return ParsedBankAlert(
        amount: _amount(charged.group(2)!),
        merchant: _cleanMerchant(charged.group(3)!),
        isIncome: false,
        accountLast4: charged.group(1)!,
      );
    }
    final paymentTo = _paymentToPattern.firstMatch(text);
    if (paymentTo != null) {
      return ParsedBankAlert(
        amount: _amount(paymentTo.group(1)!),
        merchant: _cleanMerchant(paymentTo.group(2)!),
        isIncome: false,
        accountLast4: last4,
      );
    }
    final transactionAt = _transactionAtPattern.firstMatch(text);
    if (transactionAt != null) {
      return ParsedBankAlert(
        amount: _amount(transactionAt.group(1)!),
        merchant: _cleanMerchant(transactionAt.group(2)!),
        isIncome: false,
        accountLast4: last4,
      );
    }
    final deducted = _deductedPattern.firstMatch(text);
    if (deducted != null) {
      return ParsedBankAlert(
        amount: _amount(deducted.group(1)!),
        merchant: _cleanMerchant(deducted.group(2) ?? 'Bank deduction'),
        isIncome: false,
        accountLast4: last4,
      );
    }
    final directDebit = _directDebitPattern.firstMatch(text);
    if (directDebit != null) {
      return ParsedBankAlert(
        amount: _amount(directDebit.group(1)!),
        merchant: _cleanMerchant(directDebit.group(2)!),
        isIncome: false,
        accountLast4: last4,
      );
    }
    final atm = _atmPattern.firstMatch(text);
    if (atm != null) {
      return ParsedBankAlert(
        amount: _amount(atm.group(1)!),
        merchant: 'ATM withdrawal',
        isIncome: false,
        accountLast4: last4,
      );
    }
    final aaniSent = _aaniSentPattern.firstMatch(text);
    if (aaniSent != null) {
      return ParsedBankAlert(
        amount: _amount(aaniSent.group(1)!),
        merchant: 'Aani to ${_cleanMerchant(aaniSent.group(2)!)}',
        isIncome: false,
        accountLast4: last4,
        isTransfer: true,
      );
    }
    final salary = _salaryPattern.firstMatch(text);
    if (salary != null) {
      return ParsedBankAlert(
        amount: _amount(salary.group(1)!),
        merchant: 'Salary',
        isIncome: true,
        accountLast4: last4,
      );
    }
    final refund = _refundPattern.firstMatch(text);
    if (refund != null) {
      return ParsedBankAlert(
        amount: _amount(refund.group(1)!),
        merchant: 'Refund from ${_cleanMerchant(refund.group(2)!)}',
        isIncome: true,
        accountLast4: last4,
      );
    }
    final aaniReceived = _aaniReceivedPattern.firstMatch(text);
    if (aaniReceived != null) {
      return ParsedBankAlert(
        amount: _amount(aaniReceived.group(1)!),
        merchant: 'Aani from ${_cleanMerchant(aaniReceived.group(2)!)}',
        isIncome: true,
        accountLast4: last4,
        isTransfer: true,
      );
    }
    final received = _receivedPattern.firstMatch(text);
    if (received != null) {
      return ParsedBankAlert(
        amount: _amount(received.group(1)!),
        merchant: 'Bank credit',
        isIncome: true,
        accountLast4: last4,
      );
    }
    final cashback = _cashbackPattern.firstMatch(text);
    if (cashback != null) {
      return ParsedBankAlert(
        amount: _amount(cashback.group(1)!),
        merchant: 'Cashback / profit',
        isIncome: true,
        accountLast4: last4,
      );
    }
    final reversal = _reversalPattern.firstMatch(text);
    if (reversal != null) {
      return ParsedBankAlert(
        amount: _amount(reversal.group(1)!),
        merchant: 'Reversal',
        isIncome: true,
        accountLast4: last4,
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
      'shawarma',
      'biryani',
      'karak',
      'starbucks',
      'costa',
      'tim hortons',
      'hardees',
      'subway',
      'dominos',
      'papa john',
      'five guys',
      'shake shack',
      'jollibee',
      'max burger',
      'operation falafel',
      'al baik',
      'union coop',
      'west zone',
      'viva',
      'nesto',
      'safari hypermarket',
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
      'rta',
      'darb',
      'mawaqif',
      'emarat',
      'adnoc distribution',
      'hala',
      'bolt',
      'yango',
      'bus',
      'tram',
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
      'aadc',
      'sharjah electricity',
      'empower',
      'emicool',
      'district cooling',
      'tabreed',
      'ejari',
      'dubai municipality',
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
      'shein',
      'temu',
      'aliexpress',
      'ebay',
      'sharaf dg',
      'emax',
      'jumbo',
      'lifestyle',
      'centrepoint',
      'max fashion',
      'h&m',
      'zara',
      'adidas',
      'nike',
      'home centre',
      'ace hardware',
    ],
    'Health': [
      'pharmacy',
      'clinic',
      'hospital',
      'medical',
      'dental',
      'aster',
      'nmc',
      'mediclinic',
      'burjeel',
      'life pharmacy',
      'bin sina',
      'super care',
      'optical',
      'lab',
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
      'osn',
      'shahid',
      'anghami',
      'deezer',
      'nintendo',
      'epic games',
      'global village',
      'img worlds',
      'motiongate',
      'ski dubai',
    ],
    'Subscriptions': [
      'subscription',
      'membership',
      'icloud',
      'microsoft',
      'adobe',
      'chatgpt',
      'openai',
      'canva',
      'notion',
      'gym',
      'fitness first',
      'gymnation',
    ],
    'Charity': [
      'charity',
      'zakat',
      'donation',
      'red crescent',
      'dar al ber',
      'beit al khair',
      'dubai cares',
    ],
    'Remittance': [
      'al ansari',
      'uae exchange',
      'lulu exchange',
      'western union',
      'moneygram',
      'remittance',
      'wise',
    ],
  };
  for (final entry in rules.entries) {
    if (!categories.contains(entry.key)) continue;
    if (entry.value.any((k) => m.contains(k))) return entry.key;
  }
  return categories.contains('Other') ? 'Other' : categories.first;
}
