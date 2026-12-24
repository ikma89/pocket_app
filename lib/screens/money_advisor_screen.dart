import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/local_db.dart';
import '../services/settings_provider.dart';
import '../services/rent_cheques.dart';
import '../utils/strings.dart';
import '../utils/formatters.dart';
import '../widgets/pocket_icon.dart';

class MoneyAdvisorScreen extends StatelessWidget {
  const MoneyAdvisorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();
    final ar = context.watch<SettingsProvider>().isArabic;
    final now = DateTime.now();
    final start = db.cycleStart(now);
    final end = db.cycleEnd(now);
    final daysLeft = end.difference(now).inDays.clamp(1, 62);
    final expenses = db
        .allExpenses()
        .where((e) =>
            e.walletId == db.activeWalletId &&
            !e.date.isBefore(start) &&
            e.date.isBefore(end))
        .toList();
    final spent = expenses.fold(0.0, (s, e) => s + e.amount);
    final incomes = db
        .allIncomes()
        .where((i) =>
            i.walletId == db.activeWalletId &&
            !i.date.isBefore(start) &&
            i.date.isBefore(end))
        .fold(0.0, (s, i) => s + i.amount);
    final netCash = incomes - spent;
    final perDay = (netCash / daysLeft).clamp(0, double.infinity);
    final cheque = context.watch<RentChequesService>().nextCheque;
    final chequeDays =
        cheque == null ? null : cheque.date.difference(now).inDays;

    // Salary split
    var needs = 0.0, wants = 0.0, savings = 0.0;
    for (final e in expenses) {
      final t = db.getCategoryType(e.category);
      if (t == 'needs') {
        needs += e.amount;
      } else if (t == 'savings') {
        savings += e.amount;
      } else {
        wants += e.amount;
      }
    }
    String pct(double v) =>
        spent == 0 ? '0%' : '${(v / spent * 100).round()}%';

    // Subscriptions monthly total
    var subTotal = 0.0;
    for (final r in db.subscriptionItems) {
      subTotal += switch (r.frequency) {
        'Weekly' => r.amount * 52 / 12,
        'Yearly' => r.amount / 12,
        'Daily' => r.amount * 30,
        _ => r.amount,
      };
    }

    // Unusual spend
    String? unusual;
    for (final e in expenses) {
      final others = expenses
          .where((o) => o.category == e.category && o.id != e.id)
          .toList();
      if (others.length < 3 || e.amount < 200) continue;
      final avg = others.fold(0.0, (s, o) => s + o.amount) / others.length;
      if (avg > 0 && e.amount >= avg * 3) {
        unusual =
            '${e.note} ${currencyLabel(db.activeCurrency)} ${formatMoney(e.amount)}';
        break;
      }
    }

    final cards = <Widget>[
      _card(context, 'shield', S.of(context, 'safeToday'),
          '${currencyLabel(db.activeCurrency)} ${formatMoney(perDay.toDouble())} ${S.of(context, 'perDay')} • $daysLeft ${S.of(context, 'daysLeft')}'),
      if (cheque != null && chequeDays != null && chequeDays <= 30)
        _card(context, 'house', S.of(context, 'rentChequeDue'),
            '$chequeDays ${S.of(context, 'days')} • ${currencyLabel(db.activeCurrency)} ${formatMoney(cheque.amount)}'),
      if (unusual != null)
        _card(context, 'growth', S.of(context, 'unusualSpend'), unusual),
      _card(context, 'coins', S.of(context, 'salarySplit'),
          '${S.of(context, 'needs')} ${pct(needs)} • ${S.of(context, 'wants')} ${pct(wants)} • ${S.of(context, 'savings')} ${pct(savings)}'),
      if (subTotal > 0)
        _card(context, 'receipt', S.of(context, 'subscriptionHunter'),
            '${currencyLabel(db.activeCurrency)} ${formatMoney(subTotal)} / ${S.of(context, 'monthly')}'),
      if (netCash >= 500)
        _card(context, 'target', S.of(context, 'savingsNudge'),
            '${currencyLabel(db.activeCurrency)} ${formatMoney(netCash * 0.1)}'),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'moneyAdvisor'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          if (cards.length <= 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(S.tr(ar, 'advisorAllGood')),
            ),
          ...cards,
        ],
      ),
    );
  }

  Widget _card(
      BuildContext context, String icon, String title, String subtitle) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: PocketIcon(icon,
            size: 28, color: Theme.of(context).colorScheme.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
      ),
    );
  }
}
