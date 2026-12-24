import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/local_db.dart';
import '../services/settings_provider.dart';
import '../utils/formatters.dart';
import '../utils/category_style.dart';
import '../utils/strings.dart';
import '../widgets/pocket_icon.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int _period = 0;

  @override
  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();
    final ar = context.watch<SettingsProvider>().isArabic;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    late DateTime start;
    late DateTime end;
    switch (_period) {
      case 1:
        end = db.cycleStart(now);
        start = db.cycleStart(end.subtract(const Duration(days: 1)));
        break;
      case 2:
        end = db.cycleEnd(now);
        var s = db.cycleStart(now);
        for (var i = 0; i < 2; i++) {
          s = db.cycleStart(s.subtract(const Duration(days: 1)));
        }
        start = s;
        break;
      case 3:
        start = DateTime(now.year, 1, 1);
        end = DateTime(now.year + 1, 1, 1);
        break;
      default:
        start = db.cycleStart(now);
        end = db.cycleEnd(now);
    }

    final expenses = db
        .allExpenses()
        .where((e) =>
            e.walletId == db.activeWalletId &&
            !e.date.isBefore(start) &&
            e.date.isBefore(end))
        .toList();
    final total = expenses.fold(0.0, (s, e) => s + e.amount);
    final days = (end.isAfter(today) ? today.add(const Duration(days: 1)) : end)
        .difference(start)
        .inDays
        .clamp(1, 400);
    final dailyAvg = total / days;

    final byDay = <DateTime, double>{};
    final byCat = <String, double>{};
    for (final e in expenses) {
      final d = DateTime(e.date.year, e.date.month, e.date.day);
      byDay[d] = (byDay[d] ?? 0) + e.amount;
      byCat[e.category] = (byCat[e.category] ?? 0) + e.amount;
    }
    var highestDay = 0.0;
    DateTime? highestDate;
    byDay.forEach((d, v) {
      if (v > highestDay) {
        highestDay = v;
        highestDate = d;
      }
    });
    final cats = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final biggest = [...expenses]
      ..sort((a, b) => b.amount.compareTo(a.amount));

    final labels = ['thisCycle', 'lastCycle', 'last3Cycles', 'thisYear'];

    return Scaffold(
      appBar: AppBar(title: Text(S.tr(ar, 'stats'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (var i = 0; i < labels.length; i++)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(S.tr(ar, labels[i])),
                    selected: _period == i,
                    onSelected: (_) => setState(() => _period = i),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 16),
          if (expenses.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Column(children: [
                PocketIcon('growth',
                    size: 72,
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withAlpha(140)),
                const SizedBox(height: 12),
                Text(S.tr(ar, 'noData')),
              ]),
            )
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S.tr(ar, 'totalSpent'),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text('\u20C3 ${formatMoney(total)}',
                        style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(S.tr(ar, 'dailyAverage')),
                        Text('\u20C3 ${formatMoney(dailyAvg)}',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                            '${S.tr(ar, 'highestDay')}${highestDate == null ? '' : ' (${DateFormat('d MMM', ar ? 'ar' : 'en').format(highestDate!)})'}'),
                        Text('\u20C3 ${formatMoney(highestDay)}',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Builder(builder: (context) {
              var needs = 0.0, wants = 0.0, savings = 0.0;
              for (final e in expenses) {
                final type = db.getCategoryType(e.category);
                if (type == 'needs') {
                  needs += e.amount;
                } else if (type == 'savings') {
                  savings += e.amount;
                } else {
                  wants += e.amount;
                }
              }
              Widget row(String key, double value, double targetPct,
                  Color color) {
                final pct = total <= 0 ? 0.0 : value / total * 100;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(S.tr(ar, key),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                              '${pct.toStringAsFixed(0)}% / ${targetPct.toStringAsFixed(0)}% ${S.tr(ar, 'target')}'),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: total <= 0 ? 0 : value / total,
                          minHeight: 10,
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('\u20C3 ${formatMoney(value)}',
                          style: const TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        PocketIcon('coins',
                            size: 24,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 8),
                        Text(S.tr(ar, 'salarySplit'),
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ]),
                      const SizedBox(height: 16),
                      row('needs', needs, 50, Colors.blue),
                      row('wants', wants, 30, Colors.orange),
                      row('savings', savings, 20, Colors.green),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    for (final c in cats) ...[
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                                color: categoryColor(c.key),
                                shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(S.category(ar, c.key))),
                          Text('\u20C3 ${formatMoney(c.value)}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: total <= 0 ? 0 : c.value / total,
                          minHeight: 8,
                          color: categoryColor(c.key),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),
            Builder(builder: (context) {
              final groups = <String, List<dynamic>>{};
              for (final e in db.allExpenses()) {
                if (e.walletId != db.activeWalletId) continue;
                final note = e.note.trim().toLowerCase();
                if (note.isEmpty) continue;
                final key = '$note|${e.amount.toStringAsFixed(2)}';
                groups.putIfAbsent(key, () => []).add(e);
              }
              final subs = groups.values.where((list) {
                if (list.length < 2) return false;
                final months = list
                    .map((e) => '${e.date.year}-${e.date.month}')
                    .toSet();
                return months.length >= 2;
              }).toList()
                ..sort((a, b) =>
                    (b.first.amount as double).compareTo(a.first.amount));
              final flagged = db.subscriptionItems
                  .where((i) => i.walletId == db.activeWalletId)
                  .toList();
              double monthlyOf(dynamic i) {
                switch (i.frequency) {
                  case 'Weekly':
                    return i.amount * 52 / 12;
                  case 'Yearly':
                    return i.amount / 12;
                  case 'Daily':
                    return i.amount * 30;
                  default:
                    return i.amount;
                }
              }

              if (subs.isEmpty && flagged.isEmpty) {
                return const SizedBox.shrink();
              }
              final monthlyTotal = subs.fold<double>(
                      0, (sum, list) => sum + (list.first.amount as double)) +
                  flagged.fold<double>(0, (sum, i) => sum + monthlyOf(i));
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(S.tr(ar, 'subscriptionHunter'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              Text(
                                  '\u20C3 ${formatMoney(monthlyTotal)} ${S.tr(ar, 'perMonth')}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.orange)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          for (final i in flagged)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                      child: Text(i.description,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis)),
                                  const Icon(Icons.check_circle,
                                      size: 16, color: Colors.green),
                                  const SizedBox(width: 6),
                                  Text(
                                      '\u20C3 ${formatMoney(monthlyOf(i))}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          for (final list in subs.take(6))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                      child: Text(list.first.note,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis)),
                                  Text('×${list.length}  ',
                                      style:
                                          const TextStyle(color: Colors.grey)),
                                  Text(
                                      '\u20C3 ${formatMoney(list.first.amount)}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
            const SizedBox(height: 16),
            Text(S.tr(ar, 'biggestExpenses'),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (final e in biggest.take(5))
              Card(
                child: ListTile(
                  leading: Icon(Icons.receipt_long_outlined,
                      color: categoryColor(e.category)),
                  title: Text(e.note.isEmpty
                      ? S.category(ar, e.category)
                      : e.note),
                  subtitle: Text(DateFormat('d MMM yyyy', ar ? 'ar' : 'en')
                      .format(e.date)),
                  trailing: Text('\u20C3 ${formatMoney(e.amount)}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
