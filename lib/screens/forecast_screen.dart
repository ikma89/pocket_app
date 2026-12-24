import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/local_db.dart';
import '../services/rent_cheques.dart';
import '../services/settings_provider.dart';
import '../utils/formatters.dart';
import '../utils/strings.dart';

class ForecastScreen extends StatelessWidget {
  const ForecastScreen({super.key});
  @override
  Widget build(BuildContext context) {
    context.watch<SettingsProvider>();
    final db = context.watch<LocalDb>();
    final rent = context.watch<RentChequesService>();
    final ar = context.read<SettingsProvider>().isArabic;
    final lang = context.read<SettingsProvider>().language;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    double balance = db.allIncomes().where((i) => i.walletId == db.activeWalletId).fold(0.0, (s, i) => s + i.amount)
        - db.allExpenses().where((e) => e.walletId == db.activeWalletId).fold(0.0, (s, e) => s + e.amount);

    final events = <(DateTime, String, double)>[];
    for (final item in db.allRecurringItems()) {
      if (item.frequency != 'Monthly') continue;
      for (var m = 0; m < 2; m++) {
        final base = DateTime(now.year, now.month + m, 1);
        final lastDay = DateTime(base.year, base.month + 1, 0).day;
        final day = item.triggerDay.clamp(1, lastDay);
        final due = DateTime(base.year, base.month, day);
        if (due.isAfter(today) && due.difference(today).inDays <= 30) {
          if (item.endDate != null && due.isAfter(item.endDate!)) continue;
          events.add((due, item.description, item.isIncome ? item.amount : -item.amount));
        }
      }
    }
    final cheque = rent.nextCheque;
    if (cheque != null && cheque.date.isAfter(today) && cheque.date.difference(today).inDays <= 30) {
      events.add((cheque.date, S.tr(ar, 'rentCheques'), -cheque.amount));
    }
    events.sort((a, b) => a.$1.compareTo(b.$1));

    double running = balance;
    double lowest = balance;
    DateTime? lowestDate;
    final rows = <(DateTime, String, double, double)>[];
    for (final e in events) {
      running += e.$3;
      if (running < lowest) { lowest = running; lowestDate = e.$1; }
      rows.add((e.$1, e.$2, e.$3, running));
    }

    return Scaffold(
      appBar: AppBar(title: Text(S.tr(ar, 'cashflowForecast'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), children: [
        Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
          Text(S.tr(ar, 'next30Days'), style: const TextStyle(color: Colors.grey)),
          Text('\u20C3 ${formatMoney(running)}', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: running < 0 ? Colors.red : Colors.green)),
          if (lowestDate != null)
            Text('${S.tr(ar, 'lowestBalance')}: \u20C3 ${formatMoney(lowest)} • ${DateFormat('d MMM', lang).format(lowestDate)}',
                style: TextStyle(color: lowest < 0 ? Colors.red : Colors.grey)),
        ]))),
        const SizedBox(height: 12),
        if (rows.isEmpty)
          Padding(padding: const EdgeInsets.only(top: 40), child: Center(child: Text(S.tr(ar, 'noData'))))
        else
          Card(child: Column(children: [
            for (final r in rows)
              ListTile(
                leading: CircleAvatar(child: Icon(r.$3 >= 0 ? Icons.arrow_downward : Icons.arrow_upward, size: 18)),
                title: Text(r.$2),
                subtitle: Text(DateFormat('EEE d MMM', lang).format(r.$1)),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${r.$3 >= 0 ? '+' : ''}\u20C3 ${formatMoney(r.$3)}', style: TextStyle(color: r.$3 >= 0 ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
                  Text('\u20C3 ${formatMoney(r.$4)}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ]),
              ),
          ])),
      ]),
    );
  }
}
