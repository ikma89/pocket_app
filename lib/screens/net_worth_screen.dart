import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import '../services/local_db.dart';
import '../services/debts.dart';
import '../services/settings_provider.dart';
import '../utils/formatters.dart';
import '../utils/strings.dart';
import '../widgets/pocket_icon.dart';

class NetWorthScreen extends StatefulWidget {
  const NetWorthScreen({super.key});
  @override
  State<NetWorthScreen> createState() => _NetWorthScreenState();
}

class _NetWorthScreenState extends State<NetWorthScreen> {
  bool _hidden = false;
  String _base = 'AED';
  Map<String, double> _rates = {};
  String _m(double v) => _hidden ? '••••' : '${currencyLabel(_base)} ${formatMoney(v)}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final box = await Hive.openBox('app_settings');
    setState(() {
      _base = box.get('baseCurrency', defaultValue: 'AED') as String;
      final raw = box.get('fxRates', defaultValue: '{}') as String;
      _rates = (jsonDecode(raw) as Map).map((k, v) => MapEntry(k as String, (v as num).toDouble()));
    });
  }

  Future<void> _fetch() async {
    final res = await http.get(Uri.parse('https://open.er-api.com/v6/latest/$_base'));
    if (res.statusCode != 200) return;
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final rates = (data['rates'] as Map).map((k, v) => MapEntry(k as String, (v as num).toDouble()));
    final box = await Hive.openBox('app_settings');
    await box.put('fxRates', jsonEncode(rates));
    await box.put('baseCurrency', _base);
    setState(() => _rates = rates);
  }

  double _convert(double amount, String from) {
    if (from == _base) return amount;
    final rate = _rates[from];
    if (rate == null || rate == 0) return amount;
    return amount / rate;
  }

  @override
  Widget build(BuildContext context) {
    context.watch<SettingsProvider>();
    final db = context.watch<LocalDb>();
    final debts = context.watch<DebtsService>();
    final ar = context.read<SettingsProvider>().isArabic;

    double walletTotal = 0;
    final walletRows = <(String, double)>[];
    for (final w in db.wallets) {
      final bal = db.allIncomes().where((i) => i.walletId == w.id).fold(0.0, (s, i) => s + i.amount)
          - db.allExpenses().where((e) => e.walletId == w.id).fold(0.0, (s, e) => s + e.amount);
      final converted = _convert(bal, db.walletCurrency(w.id));
      walletTotal += converted;
      walletRows.add(('${w.name} (${db.walletCurrency(w.id)})', converted));
    }
    final goalsTotal = db.allGoals().fold(0.0, (s, g) => s + g.currentAmount);
    final assets = walletTotal + goalsTotal + debts.totalOwedToMe;
    final liabilities = debts.totalIOwe;
    final net = assets - liabilities;

    Widget row(String label, double v, {bool bold = false, Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Expanded(child: Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal))),
            Text(_m(v), style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal, color: color)),
          ]),
        );

    return Scaffold(
      appBar: AppBar(title: Text(S.tr(ar, 'netWorth')), actions: [
        IconButton(icon: Icon(_hidden ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _hidden = !_hidden)),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), children: [
        Row(children: [
          Expanded(child: DropdownButtonFormField<String>(
            value: _base,
            decoration: InputDecoration(labelText: S.tr(ar, 'baseCurrency'), border: const OutlineInputBorder()),
            items: currencyFlags.keys.map((c) => DropdownMenuItem(value: c, child: Text('${currencyFlags[c]} $c'))).toList(),
            onChanged: (v) => setState(() => _base = v ?? 'AED'),
          )),
          const SizedBox(width: 12),
          FilledButton(onPressed: _fetch, child: Text(S.tr(ar, 'fetchRates'))),
        ]),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
          const PocketIcon('growth', size: 48),
          const SizedBox(height: 8),
          Text(S.tr(ar, 'netWorth'), style: const TextStyle(color: Colors.grey)),
          Text(_m(net), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
        ]))),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(S.tr(ar, 'assets'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
          for (final r in walletRows) row(r.$1, r.$2),
          row(S.tr(ar, 'savings'), goalsTotal),
          row(S.tr(ar, 'totalOwedToMe'), debts.totalOwedToMe),
          const Divider(),
          row(S.tr(ar, 'assets'), assets, bold: true, color: Colors.green),
        ]))),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(S.tr(ar, 'liabilities'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
          row(S.tr(ar, 'totalIOwe'), liabilities),
          const Divider(),
          row(S.tr(ar, 'liabilities'), liabilities, bold: true, color: Colors.red),
        ]))),
      ]),
    );
  }
}
