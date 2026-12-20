import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

class RentCheque {
  final DateTime date;
  final double amount;
  bool cleared;
  RentCheque({required this.date, required this.amount, this.cleared = false});

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'amount': amount,
        'cleared': cleared,
      };

  factory RentCheque.fromJson(Map<dynamic, dynamic> j) => RentCheque(
        date: DateTime.parse(j['date'] as String),
        amount: (j['amount'] as num).toDouble(),
        cleared: j['cleared'] as bool? ?? false,
      );
}

class RentChequesService extends ChangeNotifier {
  late Box _box;
  double annualRent = 0;
  List<RentCheque> cheques = [];

  Future<void> init() async {
    _box = await Hive.openBox('rent_cheques');
    annualRent = (_box.get('annualRent', defaultValue: 0) as num).toDouble();
    final raw = _box.get('cheques', defaultValue: []) as List;
    cheques = raw
        .map((e) => RentCheque.fromJson(Map<dynamic, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  double get monthlySetAside => annualRent / 12;

  RentCheque? get nextCheque {
    final now = DateTime.now();
    for (final c in cheques) {
      if (!c.cleared &&
          !c.date.isBefore(DateTime(now.year, now.month, now.day))) {
        return c;
      }
    }
    return null;
  }

  Future<void> setup({
    required double rent,
    required int count,
    required DateTime firstDate,
  }) async {
    annualRent = rent;
    final gapMonths = 12 ~/ count;
    cheques = List.generate(count, (i) {
      final d = DateTime(
          firstDate.year, firstDate.month + gapMonths * i, firstDate.day);
      return RentCheque(date: d, amount: rent / count);
    });
    await _save();
  }

  Future<void> toggleCleared(int index) async {
    cheques[index].cleared = !cheques[index].cleared;
    await _save();
  }

  Future<void> clear() async {
    annualRent = 0;
    cheques = [];
    await _save();
  }

  Future<void> _save() async {
    await _box.put('annualRent', annualRent);
    await _box.put('cheques', cheques.map((c) => c.toJson()).toList());
    notifyListeners();
  }
}
