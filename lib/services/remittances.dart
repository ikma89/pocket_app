import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

class Remittance {
  final String id;
  final DateTime date;
  final double sentAed;
  final double received;
  final String currency;
  final double fee;
  final String recipient;

  Remittance({
    required this.id,
    required this.date,
    required this.sentAed,
    required this.received,
    required this.currency,
    required this.fee,
    required this.recipient,
  });

  double get rate => sentAed == 0 ? 0 : received / sentAed;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'sentAed': sentAed,
        'received': received,
        'currency': currency,
        'fee': fee,
        'recipient': recipient,
      };

  factory Remittance.fromJson(Map<dynamic, dynamic> j) => Remittance(
        id: j['id'] as String,
        date: DateTime.parse(j['date'] as String),
        sentAed: (j['sentAed'] as num).toDouble(),
        received: (j['received'] as num).toDouble(),
        currency: j['currency'] as String? ?? '',
        fee: (j['fee'] as num?)?.toDouble() ?? 0,
        recipient: j['recipient'] as String? ?? '',
      );
}

class RemittancesService extends ChangeNotifier {
  late Box _box;
  List<Remittance> items = [];

  Future<void> init() async {
    _box = await Hive.openBox('remittances');
    final raw = _box.get('items', defaultValue: []) as List;
    items = raw
        .map((e) => Remittance.fromJson(Map<dynamic, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  double get totalSentThisYear {
    final year = DateTime.now().year;
    return items
        .where((r) => r.date.year == year)
        .fold(0.0, (s, r) => s + r.sentAed + r.fee);
  }

  Future<void> add(Remittance r) async {
    items = [r, ...items];
    await _save();
  }

  Future<void> delete(String id) async {
    items.removeWhere((r) => r.id == id);
    await _save();
  }

  Future<void> _save() async {
    await _box.put('items', items.map((r) => r.toJson()).toList());
    notifyListeners();
  }
}
