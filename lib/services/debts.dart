import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

class Debt {
  final String id;
  final String person;
  final double amount;
  final String reason;
  final DateTime date;
  final bool iOwe;
  bool settled;

  Debt({
    required this.id,
    required this.person,
    required this.amount,
    required this.reason,
    required this.date,
    required this.iOwe,
    this.settled = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'person': person,
        'amount': amount,
        'reason': reason,
        'date': date.toIso8601String(),
        'iOwe': iOwe,
        'settled': settled,
      };

  factory Debt.fromJson(Map<dynamic, dynamic> j) => Debt(
        id: j['id'] as String,
        person: j['person'] as String? ?? '',
        amount: (j['amount'] as num).toDouble(),
        reason: j['reason'] as String? ?? '',
        date: DateTime.parse(j['date'] as String),
        iOwe: j['iOwe'] as bool? ?? true,
        settled: j['settled'] as bool? ?? false,
      );
}

class DebtsService extends ChangeNotifier {
  late Box _box;
  List<Debt> items = [];

  Future<void> init() async {
    _box = await Hive.openBox('debts');
    final raw = _box.get('items', defaultValue: []) as List;
    items = raw
        .map((e) => Debt.fromJson(Map<dynamic, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  double get totalIOwe => items
      .where((d) => d.iOwe && !d.settled)
      .fold(0.0, (s, d) => s + d.amount);

  double get totalOwedToMe => items
      .where((d) => !d.iOwe && !d.settled)
      .fold(0.0, (s, d) => s + d.amount);

  Future<void> _save() async {
    await _box.put('items', items.map((d) => d.toJson()).toList());
    notifyListeners();
  }

  Future<void> add(Debt d) async {
    items.insert(0, d);
    await _save();
  }

  Future<void> toggleSettled(String id) async {
    final d = items.firstWhere((x) => x.id == id);
    d.settled = !d.settled;
    await _save();
  }

  Future<void> delete(String id) async {
    items.removeWhere((x) => x.id == id);
    await _save();
  }
}
