class VoiceParser {
  static Map<String, dynamic> parse(String text) {
    final lowerText = text.toLowerCase();
    double amount = 0.0;
    String note = text;
    String category = 'Other';

    // 1. Find the amount. Prefer a number next to a currency word or
    // after "for" ("2 burgers for 50" -> 50, "paid 50 dirhams" -> 50);
    // otherwise take the largest number mentioned.
    final numbers = RegExp(r'\d+(?:\.\d+)?')
        .allMatches(lowerText)
        .map((m) => (value: double.parse(m.group(0)!), start: m.start))
        .toList();
    if (numbers.isNotEmpty) {
      final currencyMatch = RegExp(
              r'(?:aed|dirhams?|dhs)\s*(\d+(?:\.\d+)?)|(\d+(?:\.\d+)?)\s*(?:aed|dirhams?|dhs)')
          .firstMatch(lowerText);
      final forMatch = RegExp(r'\bfor\s+(\d+(?:\.\d+)?)').firstMatch(lowerText);
      if (currencyMatch != null) {
        amount =
            double.parse(currencyMatch.group(1) ?? currencyMatch.group(2)!);
      } else if (forMatch != null && numbers.length > 1) {
        amount = double.parse(forMatch.group(1)!);
      } else {
        amount = numbers.map((n) => n.value).reduce((a, b) => a > b ? a : b);
      }
      note = text
          .replaceFirst(
              RegExp(RegExp.escape(amount
                  .toStringAsFixed(amount == amount.roundToDouble() ? 0 : 2))),
              '')
          .trim();
    }

    // 2. Guess the category. \b word boundaries stop "du" matching
    // inside "during", "car" inside "card", "app" inside "apple".
    bool has(String pattern) => RegExp('\\b($pattern)\\b').hasMatch(lowerText);

    if (has(
        'food|lunch|dinner|breakfast|burgers?|pizza|grocer(y|ies)?|carrefour|lulu|restaurant|cafe|coffee|mcdonald|kfc')) {
      category = 'Food';
    } else if (has('taxi|uber|careem|bus|metro|fuel|petrol|gas|car|parking|salik|darb|adnoc|enoc|eppco|rta')) {
      category = 'Transport';
    } else if (has('rent|housing|villa|apartment')) {
      category = 'Rent / Housing';
    } else if (has('electric|water|bill|du|etisalat|internet|dewa|addc|sewa|fewa')) {
      category = 'Utilities';
    } else if (has('clothes|shirt|shoes?|amazon|noon|mall|shop')) {
      category = 'Shopping';
    } else if (has('medicine|pharmacy|doctor|hospital|clinic')) {
      category = 'Health';
    } else if (has('movie|cinema|game|entertainment')) {
      category = 'Entertainment';
    } else if (has('netflix|spotify|subscription|app')) {
      category = 'Subscriptions';
    } else if (has('save|saving|invest')) {
      category = 'Savings';
    } else if (has('charity|zakat|donation|sadaqah')) {
      category = 'Charity';
    } else if (has('remittance|sent home|transfer home')) {
      category = 'Remittance';
    }

    // 3. Clean up the note
    note = note
        .replaceAll(
            RegExp(r'\b(spent|paid|bought|on|for|at|aed|dirhams?)\b',
                caseSensitive: false),
            '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return {
      'amount': amount,
      'category': category,
      'note': note,
    };
  }
}
