import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive/hive.dart';
import '../services/settings_provider.dart';
import '../utils/formatters.dart';
import '../utils/strings.dart';
import '../services/notification_service.dart';

class CreditCardsScreen extends StatefulWidget {
  const CreditCardsScreen({super.key});
  @override
  State<CreditCardsScreen> createState() => _CreditCardsScreenState();
}

class _CreditCardsScreenState extends State<CreditCardsScreen> {
  List<Map<String, dynamic>> _cards = [];
  Box? _box;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _box = await Hive.openBox('app_settings');
    final raw = _box!.get('creditCards', defaultValue: '[]') as String;
    setState(() => _cards = (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList());
  }

  Future<void> _save() async => _box!.put('creditCards', jsonEncode(_cards));

  void _add(bool ar, [int? index]) {
    final existing = index != null ? _cards[index] : null;
    final name = TextEditingController(text: existing?['name'] ?? '');
    final limit = TextEditingController(
        text: existing != null ? '${existing['limit']}' : '');
    final used = TextEditingController(
        text: existing != null ? '${existing['used']}' : '');
    final due = TextEditingController(
        text: existing != null ? '${existing['due']}' : '1');
    double remindAt = (existing?['remindAt'] as num?)?.toDouble() ?? 80;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.tr(ar, 'addCard')),
        content: StatefulBuilder(
            builder: (ctx, setLocal) => SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: name,
                      decoration: InputDecoration(
                          labelText: S.tr(ar, 'personName'),
                          border: const OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(
                      controller: limit,
                      keyboardType: TextInputType.number,
                      inputFormatters: [AmountLimitFormatter()],
                      decoration: InputDecoration(
                          labelText: S.tr(ar, 'cardLimit'),
                          prefixText: '\u20C3 ',
                          border: const OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(
                      controller: used,
                      keyboardType: TextInputType.number,
                      inputFormatters: [AmountLimitFormatter()],
                      decoration: InputDecoration(
                          labelText: S.tr(ar, 'usedAmount'),
                          prefixText: '\u20C3 ',
                          border: const OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(
                      controller: due,
                      keyboardType: TextInputType.number,
                      inputFormatters: [AmountLimitFormatter()],
                      decoration: InputDecoration(
                          labelText: S.tr(ar, 'dueDay'),
                          border: const OutlineInputBorder())),
                  const SizedBox(height: 12),
                  Text('${S.tr(ar, 'remindAt')} ${remindAt.round()}%',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Slider(
                    value: remindAt,
                    min: 50,
                    max: 100,
                    divisions: 5,
                    label: '${remindAt.round()}%',
                    onChanged: (v) => setLocal(() => remindAt = v),
                  ),
                ]))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(S.tr(ar, 'cancel'))),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isEmpty) return;
              final card = {
                'name': name.text.trim(),
                'limit': double.tryParse(limit.text) ?? 0,
                'used': double.tryParse(used.text) ?? 0,
                'due': (int.tryParse(due.text) ?? 1).clamp(1, 31),
                'remindAt': remindAt.round(),
              };
              setState(() {
                if (index != null) {
                  _cards[index] = card;
                } else {
                  _cards.add(card);
                }
              });
              _save();
              final lim = card['limit'] as double;
              final usd = card['used'] as double;
              if (lim > 0 && usd / lim * 100 >= remindAt) {
                NotificationService.showNow(
                  'Dirhami',
                  '${card['name']}: ${(usd / lim * 100).round()}%',
                );
              }
              Navigator.pop(ctx);
            },
            child: Text(S.tr(ar, 'save')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<SettingsProvider>();
    final ar = context.read<SettingsProvider>().isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(S.tr(ar, 'creditCards'))),
      floatingActionButton: FloatingActionButton(
          onPressed: () => _add(ar), child: const Icon(Icons.add)),
      body: _cards.isEmpty
          ? Center(child: Text(S.tr(ar, 'noData')))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
              itemCount: _cards.length,
              itemBuilder: (context, i) {
                final c = _cards[i];
                final limit = (c['limit'] as num).toDouble();
                final used = (c['used'] as num).toDouble();
                final ratio = limit > 0 ? (used / limit).clamp(0.0, 1.0) : 0.0;
                final color = ratio >= 0.9
                    ? Colors.red
                    : ratio >= 0.7
                        ? Colors.orange
                        : Colors.green;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _add(ar, i),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Expanded(
                                  child: Text(c['name'],
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16))),
                              Text('${S.tr(ar, 'dueDay')} ${c['due']}',
                                  style: const TextStyle(color: Colors.grey)),
                              IconButton(
                                  icon: const Icon(Icons.delete,
                                      size: 18, color: Colors.grey),
                                  onPressed: () {
                                    setState(() => _cards.removeAt(i));
                                    _save();
                                  }),
                            ]),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                                value: ratio,
                                minHeight: 10,
                                borderRadius: BorderRadius.circular(8),
                                color: color),
                            const SizedBox(height: 8),
                            Text(
                                '${S.tr(ar, 'usedAmount')}: \u20C3 ${formatMoney(used)} / ${formatMoney(limit)}'),
                            const SizedBox(height: 2),
                            Text(
                                '${S.tr(ar, 'available')}: \u20C3 ${formatMoney(limit - used)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                          ]),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
