import 'package:flutter/material.dart';
import '../utils/formatters.dart';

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
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goldValue = _v(_goldGrams) * _v(_goldPrice);
    final silverValue = _v(_silverGrams) * _v(_silverPrice);
    final total =
        _v(_cash) + goldValue + silverValue + _v(_business) - _v(_debts);
    final nisab = 85 * _v(_goldPrice);
    final due = nisab > 0 && total >= nisab;
    final zakat = due ? total * 0.025 : 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Zakat Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _field('Cash & bank balance (AED)', _cash),
          _field('Gold you own (grams)', _goldGrams),
          _field('Gold price today (AED per gram)', _goldPrice),
          _field('Silver you own (grams)', _silverGrams),
          _field('Silver price today (AED per gram)', _silverPrice),
          _field('Business goods / investments (AED)', _business),
          _field('Debts you owe (AED)', _debts),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Zakatable wealth: AED ${formatMoney(total)}'),
                  const SizedBox(height: 6),
                  Text(nisab > 0
                      ? 'Nisab (85g gold): AED ${formatMoney(nisab)}'
                      : 'Enter gold price to see nisab'),
                  const SizedBox(height: 12),
                  Text(
                    due
                        ? 'Zakat due (2.5%): AED ${formatMoney(zakat)}'
                        : 'No zakat due — wealth below nisab',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Estimate only. Zakat is due after wealth stays above nisab for one lunar year (hawl).',
                    style: TextStyle(fontSize: 12),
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
