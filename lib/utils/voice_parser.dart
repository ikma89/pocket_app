class VoiceParser {
  static Map<String, dynamic> parse(String text) {
    String lowerText = text.toLowerCase();
    double amount = 0.0;
    String note = text;
    String category = 'Other';

    // 1. Find the amount (looks for the first number)
    final amountRegex = RegExp(r'(\d+(?:\.\d+)?)');
    final match = amountRegex.firstMatch(lowerText);
    if (match != null) {
      amount = double.tryParse(match.group(1)!) ?? 0.0;
      note = text.replaceFirst(match.group(1)!, '').trim();
    }

    // 2. Guess the category based on keywords
    if (lowerText.contains(RegExp(
        r'food|lunch|dinner|breakfast|burger|pizza|grocer|carrefour|lulu|restaurant|cafe|coffee|mcdonald|kfc'))) {
      category = 'Food';
    } else if (lowerText.contains(
        RegExp(r'taxi|uber|careem|bus|metro|fuel|petrol|gas|car|parking'))) {
      category = 'Transport';
    } else if (lowerText.contains(RegExp(r'rent|housing|villa|apartment'))) {
      category = 'Rent / Housing';
    } else if (lowerText
        .contains(RegExp(r'electric|water|bill|du|etisalat|internet'))) {
      category = 'Utilities';
    } else if (lowerText
        .contains(RegExp(r'clothes|shirt|shoe|amazon|noon|mall|shop'))) {
      category = 'Shopping';
    } else if (lowerText
        .contains(RegExp(r'medicine|pharmacy|doctor|hospital|clinic'))) {
      category = 'Health';
    } else if (lowerText
        .contains(RegExp(r'movie|cinema|game|play|entertainment'))) {
      category = 'Entertainment';
    } else if (lowerText
        .contains(RegExp(r'netflix|spotify|subscription|app'))) {
      category = 'Subscriptions';
    } else if (lowerText.contains(RegExp(r'save|saving|invest'))) {
      category = 'Savings';
    }

    // 3. Clean up the note
    // FIXED: Dart doesn't support (?i), we use caseSensitive: false
    note = note
        .replaceAll(
            RegExp(r'\b(spent|paid|bought|on|for|at)\b', caseSensitive: false),
            '')
        .trim();

    return {
      'amount': amount,
      'category': category,
      'note': note,
    };
  }
}
