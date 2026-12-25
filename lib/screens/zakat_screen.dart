import 'package:flutter/material.dart';
import '../utils/formatters.dart';
import 'package:provider/provider.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

class ZakatScreen extends StatefulWidget {
  const ZakatScreen({super.key});

  @override
  State<ZakatScreen> createState() => _ZakatScreenState();
}

class _ZakatScreenState extends State<ZakatScreen> {
  final _cash = TextEditingController();
  final _goldGrams = TextEditingController();
  final _goldPrice = TextEditingController();
  final _silverGrams = TextEditingController();
  final _silverPrice = TextEditingController();
  final _business = TextEditingController();
  final _debts = TextEditingController();

  double _v(TextEditingController c) => double.tryParse(c.text) ?? 0;

  @override
  void dispose() {
    for (final c in [
      _cash,
      _goldGrams,
      _goldPrice,
      _silverGrams,
      _silverPrice,
      _business,
      _debts
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(String label, TextEditingController c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<SettingsProvider>();
    final goldValue = _v(_goldGrams) * _v(_goldPrice);
    final silverValue = _v(_silverGrams) * _v(_silverPrice);
    final total =
        _v(_cash) + goldValue + silverValue + _v(_business) - _v(_debts);
    final nisab = 85 * _v(_goldPrice);
    final due = nisab > 0 && total >= nisab;
    final zakat = due ? total * 0.025 : 0.0;

    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'zakatCalculator'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _field(S.of(context, 'cashBankBalance'), _cash),
          _field(S.of(context, 'goldGrams'), _goldGrams),
          _field(S.of(context, 'goldPrice'), _goldPrice),
          _field(S.of(context, 'silverGrams'), _silverGrams),
          _field(S.of(context, 'silverPrice'), _silverPrice),
          _field(S.of(context, 'businessGoods'), _business),
          _field(S.of(context, 'debtsOwe'), _debts),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      '${S.of(context, 'zakatableWealth')}: \u20C3 ${formatMoney(total)}'),
                  const SizedBox(height: 6),
                  Text(nisab > 0
                      ? '${S.of(context, 'nisabGold')}: \u20C3 ${formatMoney(nisab)}'
                      : S.of(context, 'enterGoldPrice')),
                  const SizedBox(height: 12),
                  Text(
                    due
                        ? '${S.of(context, 'zakatDue')}: \u20C3 ${formatMoney(zakat)}'
                        : S.of(context, 'noZakatDue'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    S.of(context, 'zakatNote'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
