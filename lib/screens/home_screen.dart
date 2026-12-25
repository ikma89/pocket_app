import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:provider/provider.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';
import '../services/local_db.dart';
import '../services/auth_provider.dart';
import '../services/settings_provider.dart';
import '../services/bank_notification_service.dart';
import '../widgets/bank_review_dialog.dart';
import '../widgets/budget_ring.dart';
import '../widgets/savings_card.dart';
import '../widgets/spending_pie_chart.dart';
import '../widgets/quick_add_sheet.dart';
import '../widgets/calculator_sheet.dart';
import '../widgets/tips_card.dart';
import '../widgets/shortcut_wheel.dart';
import 'stats_screen.dart';
import 'money_advisor_screen.dart';
import 'credit_cards_screen.dart';
import '../utils/category_style.dart';
import '../widgets/pocket_icon.dart';
import '../models/savings_goal.dart';
import '../models/expense.dart';
import '../utils/formatters.dart';
import '../utils/voice_parser.dart';
import 'add_expense_screen.dart';
import 'add_income_screen.dart';
import 'budget_screen.dart';
import 'recurring_screen.dart';
import 'bill_detail_screen.dart';
import 'settings_screen.dart';
import '../utils/strings.dart';
import '../services/rent_cheques.dart';

class HomeScreen extends StatefulWidget {
  final Function(int) onTabChange;
  const HomeScreen({super.key, required this.onTabChange});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _selectedMonth = DateTime.now();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _upcomingOpen = true;
  bool _recentOpen = true;
  String _liveText = "";

  void _listen() async {
    var status = await Permission.microphone.request();
    if (status.isGranted) {
      if (_isListening) {
        _cancelVoice();
        return;
      }
      setState(() {
        _isListening = true;
        _liveText = "Listening...";
      });
      bool available = await _speech.initialize(
        onError: (val) => setState(() => _isListening = false),
        onStatus: (val) {
          if (val == 'done' || val == 'notListening')
            setState(() => _isListening = false);
        },
      );
      if (available) {
        _speech.listen(
          onResult: (val) => setState(() => _liveText = val.recognizedWords),
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 5),
          partialResults: true,
        );
      } else {
        setState(() => _isListening = false);
      }
    }
  }

  void _cancelVoice() {
    _speech.stop();
    setState(() {
      _isListening = false;
      _liveText = "";
    });
  }

  void _processVoiceResult() {
    if (_liveText.isEmpty || _liveText == "Listening...") {
      _cancelVoice();
      return;
    }
    String finalText = _liveText;
    setState(() {
      _isListening = false;
      _liveText = "";
    });
    _speech.stop();
    try {
      final parsed = VoiceParser.parse(finalText);
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => AddExpenseScreen(
                    initialAmount: parsed['amount'],
                    initialNote: parsed['note'],
                    initialCategory: parsed['category'],
                  )));
    } catch (e) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(
            content: Text('❌ Error: $e'), backgroundColor: Colors.red));
    }
  }

  void _showAdjustBalanceDialog(LocalDb db, double currentNetCash) {
    final ctrl = TextEditingController(text: currentNetCash.toStringAsFixed(2));
    showDialog(
        context: context,
        builder: (context) => AlertDialog(
              title: Text(S.of(context, 'adjustCashBalance')),
              content: TextField(
                  controller: ctrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [AmountLimitFormatter()],
                  decoration: InputDecoration(
                      prefixText: '\u20C3 ',
                      border: const OutlineInputBorder(),
                      labelText: S.of(context, 'actualBalance'))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(S.of(context, 'cancel'))),
                FilledButton(
                    onPressed: () {
                      final amt = double.tryParse(ctrl.text);
                      if (amt != null) {
                        db.adjustBalance(amt, _selectedMonth);
                        Navigator.pop(context);
                      }
                    },
                    child: Text(S.of(context, 'adjust'))),
              ],
            ));
  }

  void _showWalletMenu(BuildContext context, LocalDb db) {
    showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (context) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(S.of(context, 'selectWallet'),
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                ),
                ...db.wallets.map((w) => ListTile(
                      leading: Icon(
                        Icons.account_balance_wallet,
                        color: w.id == db.activeWalletId
                            ? Theme.of(context).colorScheme.primary
                            : Colors.grey,
                      ),
                      title: Text(w.name,
                          style: TextStyle(
                            fontWeight: w.id == db.activeWalletId
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: w.id == db.activeWalletId
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          )),
                      trailing: w.id == db.activeWalletId
                          ? Icon(Icons.check,
                              color: Theme.of(context).colorScheme.primary)
                          : null,
                      onTap: () {
                        db.setActiveWallet(w.id);
                        Navigator.pop(context);
                      },
                    )),
                const SizedBox(height: 20),
              ],
            ),
          );
        });
  }

  void _showAddMenu(BuildContext context, double currentNetCash) {
    showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (context) {
          return SafeArea(
              child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                          leading: CircleAvatar(
                              backgroundColor: Colors.red.withAlpha(30),
                              child:
                                  const Icon(Icons.receipt, color: Colors.red)),
                          title: Text(S.of(context, 'quickExpense')),
                          onTap: () {
                            Navigator.pop(context);
                            showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(20))),
                                builder: (_) => const QuickAddSheet());
                          }),
                      ListTile(
                          leading: CircleAvatar(
                              backgroundColor: Colors.red.withAlpha(30),
                              child: const Icon(Icons.mic, color: Colors.red)),
                          title: Text(S.of(context, 'voiceExpense')),
                          onTap: () {
                            Navigator.pop(context);
                            _listen();
                          }),
                      ListTile(
                          leading: CircleAvatar(
                              backgroundColor: Colors.green.withAlpha(30),
                              child: const Icon(Icons.arrow_downward,
                                  color: Colors.green)),
                          title: Text(S.of(context, 'income')),
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const AddIncomeScreen()));
                          }),
                      ListTile(
                          leading: CircleAvatar(
                              backgroundColor: Colors.blue.withAlpha(30),
                              child: const Icon(Icons.balance,
                                  color: Colors.blue)),
                          title: Text(S.of(context, 'adjustBalance')),
                          onTap: () {
                            Navigator.pop(context);
                            _showAdjustBalanceDialog(
                                context.read<LocalDb>(), currentNetCash);
                          }),
                    ],
                  )));
        });
  }

  @override
  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();
    final auth = context.watch<AuthProvider>();
    context.watch<SettingsProvider>();
    final monthName = db.salaryDay == 1
        ? DateFormat('MMM yyyy').format(_selectedMonth)
        : '${DateFormat('d MMM').format(db.cycleStart(_selectedMonth))} – ${DateFormat('d MMM').format(db.cycleEnd(_selectedMonth).subtract(const Duration(days: 1)))}';
    final totalSpent = db.getTotalExpensesForMonth(_selectedMonth);
    final totalBudget = db.getTotalBudgetForMonth(_selectedMonth);
    final remaining = (totalBudget - totalSpent).clamp(0.0, 999999999.0);
    final goals = db.allGoals();
    final recent = db.getExpensesForMonth(_selectedMonth).take(5).toList();
    final upcomingItems = db.getUpcomingItems().take(5).toList();
    final actualIncome = db.getTotalIncomeForMonth(_selectedMonth);
    final prevCycle =
        db.cycleStart(_selectedMonth).subtract(const Duration(days: 1));
    final carriedOver = db.getTotalIncomeForMonth(prevCycle) -
        db.totalPaidBills(prevCycle) -
        db.getTotalExpensesForMonth(prevCycle);
    final netCash = carriedOver +
        actualIncome -
        db.totalPaidBills(_selectedMonth) -
        totalSpent;

    final currentWallet = db.wallets.firstWhere(
        (w) => w.id == db.activeWalletId,
        orElse: () => db.wallets.first);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 196,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(children: [
              GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen())),
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  backgroundImage: context
                                  .watch<SettingsProvider>()
                                  .avatarPath !=
                              null &&
                          File(context.watch<SettingsProvider>().avatarPath!)
                              .existsSync()
                      ? FileImage(
                          File(context.watch<SettingsProvider>().avatarPath!))
                      : null,
                  child: context.watch<SettingsProvider>().avatarPath != null
                      ? null
                      : Text(
                          auth.userName.isEmpty
                              ? '?'
                              : auth.userName[0].toUpperCase(),
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onPrimary),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${S.of(context, 'hi')}, ${auth.userName} 👋',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    Text(
                        DateFormat('EEE, d MMM',
                                context.watch<SettingsProvider>().language)
                            .format(DateTime.now()),
                        maxLines: 1,
                        style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _showWalletMenu(context, db),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(currencyFlags[db.activeCurrency] ?? '',
                        style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 4),
                    Flexible(
                        child: Text(currentWallet.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.bold))),
                    const Icon(Icons.arrow_drop_down, size: 16),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () async {
                  final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedMonth,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030));
                  if (picked != null) {
                    setState(() => _selectedMonth = picked);
                  }
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(monthName,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.bold)),
                    const Icon(Icons.arrow_drop_down, size: 16),
                  ]),
                ),
              ),
            ]),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.apps, size: 26),
            onPressed: () {
              final ar = context.read<SettingsProvider>().isArabic;
              showShortcutWheel(context, [
                WheelItem(
                    'pie',
                    S.tr(ar, 'budgets'),
                    () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const BudgetScreen()))),
                WheelItem('calculator', S.tr(ar, 'calculator'),
                    () => showCalculatorSheet(context)),
                WheelItem(
                    'receipt',
                    S.tr(ar, 'incomeBills'),
                    () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const RecurringScreen()))),
                WheelItem(
                    'card',
                    S.tr(ar, 'creditCards'),
                    () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const CreditCardsScreen()))),
                WheelItem(
                    'growth',
                    S.tr(ar, 'stats'),
                    () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const StatsScreen()))),
                WheelItem(
                    'shield',
                    S.tr(ar, 'moneyAdvisor'),
                    () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const MoneyAdvisorScreen()))),
              ]);
            },
          ),
        ],
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.delayed(const Duration(milliseconds: 800));
          db.syncAutoPayments();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
          children: [
            Consumer<BankNotificationService>(
              builder: (context, bankAlerts, _) {
                if (bankAlerts.pending.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Card(
                  color: Colors.teal.shade700,
                  margin: const EdgeInsets.only(bottom: 16),
                  child: ListTile(
                    leading: const Icon(Icons.notifications_active,
                        color: Colors.white),
                    title: Text(
                      '${bankAlerts.pending.length} ${S.of(context, 'bankWaiting')}',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      S.of(context, 'tapReview'),
                      style: TextStyle(color: Colors.white70),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios,
                        color: Colors.white, size: 16),
                    onTap: () => showBankReviewDialog(context),
                  ),
                );
              },
            ),
            if (_isListening)
              Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(children: [
                    Row(children: [
                      const Icon(Icons.mic, color: Colors.red),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(_liveText,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 18)))
                    ]),
                    const SizedBox(height: 16),
                    Row(children: [
                      Expanded(
                          child: OutlinedButton(
                              onPressed: _cancelVoice,
                              child: Text(S.of(context, 'cancel')))),
                      const SizedBox(width: 12),
                      Expanded(
                          flex: 2,
                          child: FilledButton(
                              onPressed: _liveText != "Listening..."
                                  ? _processVoiceResult
                                  : null,
                              style: FilledButton.styleFrom(
                                  backgroundColor: Colors.green),
                              child: Text(S.of(context, 'done'),
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))))
                    ]),
                  ])),
            Builder(builder: (context) {
              final now = DateTime.now();
              final daysLeft = db
                  .cycleEnd(now)
                  .difference(DateTime(now.year, now.month, now.day))
                  .inDays
                  .clamp(1, 62);
              final perDay = (netCash / daysLeft).clamp(0.0, 999999999.0);
              final spentToday = db
                  .getExpensesForMonth(now)
                  .where((e) =>
                      e.date.year == now.year &&
                      e.date.month == now.month &&
                      e.date.day == now.day)
                  .fold(0.0, (sum, e) => sum + e.amount);
              final progress =
                  perDay <= 0 ? 1.0 : (spentToday / perDay).clamp(0.0, 1.0);
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surface
                        .withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(S.of(context, 'safeToday'),
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        Text('$daysLeft ${S.of(context, 'daysLeft')}',
                            style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                        '${currencyLabel(db.activeCurrency)} ${formatMoney(perDay)}',
                        style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary)),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        color: spentToday > perDay && perDay > 0
                            ? Colors.red
                            : Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                        '${S.of(context, 'spentToday')}: \u20C3 ${formatMoney(spentToday)}',
                        style: const TextStyle(fontSize: 12)),
                  ],
                ),
              );
            }),
            Row(children: [
              _summaryCard(
                  context,
                  S.tr(context.watch<SettingsProvider>().isArabic, 'spent'),
                  '${currencyLabel(db.activeCurrency)} ${formatMoney(totalSpent)}',
                  const Color(0xFFD62828)),
              const SizedBox(width: 12),
              _summaryCard(
                  context,
                  S.tr(context.watch<SettingsProvider>().isArabic,
                      'leftInBudget'),
                  '${currencyLabel(db.activeCurrency)} ${formatMoney(remaining)}',
                  const Color(0xFF2D6A4F)),
            ]),
            const SizedBox(height: 20),
            Text(S.tr(context.watch<SettingsProvider>().isArabic, 'cashFlow'),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surface
                        .withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(20)),
                child: Column(children: [
                  // RESTORED: Undo button next to Actual Income Logged
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(S.of(context, 'actualIncomeLogged')),
                      Row(
                        children: [
                          Text(
                              '${currencyLabel(db.activeCurrency)} ${formatMoney(actualIncome)}',
                              style: const TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () {
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: Text(S.of(context, 'resetIncome')),
                                  content: Text(
                                      '${S.of(context, 'resetIncomeBody')} ${DateFormat('MMMM', context.watch<SettingsProvider>().language).format(_selectedMonth)} ${S.of(context, 'resetIncomeBody2')}'),
                                  actions: [
                                    TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: Text(S.of(context, 'cancel'))),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                          backgroundColor: Colors.red),
                                      onPressed: () {
                                        db.resetIncomeForMonth(_selectedMonth);
                                        Navigator.pop(context);
                                      },
                                      child: Text(S.of(context, 'reset')),
                                    ),
                                  ],
                                ),
                              );
                            },
                            child: const Icon(Icons.undo,
                                color: Colors.green, size: 18),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (carriedOver != 0) ...[
                    const SizedBox(height: 8),
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(S.of(context, 'carriedOver')),
                          Text(
                              '${currencyLabel(db.activeCurrency)} ${formatMoney(carriedOver)}',
                              style: TextStyle(
                                  color: carriedOver < 0
                                      ? Colors.red
                                      : Colors.green,
                                  fontWeight: FontWeight.bold))
                        ]),
                  ],
                  const SizedBox(height: 8),
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(S.of(context, 'billsPaid')),
                        Text(
                            '${currencyLabel(db.activeCurrency)} ${formatMoney(db.totalPaidBills(_selectedMonth))}',
                            style: const TextStyle(
                                color: Colors.red, fontWeight: FontWeight.bold))
                      ]),
                  const SizedBox(height: 8),
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(S.of(context, 'dailyExpenses')),
                        Text(
                            '${currencyLabel(db.activeCurrency)} ${formatMoney(totalSpent)}',
                            style: const TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.bold))
                      ]),
                  const Divider(),
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(S.of(context, 'netCash'),
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(
                            '${currencyLabel(db.activeCurrency)} ${formatMoney(netCash)}',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: netCash < 0
                                    ? Colors.red
                                    : Theme.of(context).colorScheme.onSurface))
                      ]),
                ])),
            const SizedBox(height: 20),
            if (db.getBudgetsForMonth(_selectedMonth).isNotEmpty) ...[
              Text(S.of(context, 'budgets'),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              SizedBox(
                  height: 150,
                  child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: db.categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, i) {
                        final cat = db.categories[i];
                        final budget =
                            db.getBudgetForMonth(cat, _selectedMonth);
                        if (budget == null) return const SizedBox.shrink();
                        return GestureDetector(
                          onTap: () => _showBudgetZoom(context, db, cat),
                          child: BudgetRing(
                              label: cat,
                              budget: budget.monthlyLimit,
                              spent: db.getSpentInCategoryForMonth(
                                  cat, _selectedMonth)),
                        );
                      })),
              const SizedBox(height: 20),
            ],
            if (totalSpent > 0) ...[
              Text(
                  S.tr(context.watch<SettingsProvider>().isArabic,
                      'spendingBreakdown'),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withAlpha(50),
                      borderRadius: BorderRadius.circular(16)),
                  child:
                      SpendingPieChart(db: db, selectedMonth: _selectedMonth)),
              const SizedBox(height: 20),
            ],
            if (goals.isNotEmpty) ...[
              Text(S.of(context, 'savingsGoals'),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ...goals.map((g) => SavingsCard(
                  goal: g,
                  onAdd: (double amt, String cat) =>
                      db.addSavings(g.id, amt, cat),
                  onDelete: () => db.deleteGoal(g.id),
                  onEdit: (SavingsGoal updated, double diff, String cat) =>
                      db.editSavingsGoal(updated, diff, cat))),
              const SizedBox(height: 16),
            ],
            Builder(builder: (context) {
              final cheque = context.watch<RentChequesService>().nextCheque;
              if (cheque == null) return const SizedBox.shrink();
              final daysLeft = cheque.date.difference(DateTime.now()).inDays;
              if (daysLeft > 30) return const SizedBox.shrink();
              final perDay =
                  daysLeft <= 0 ? cheque.amount : cheque.amount / daysLeft;
              return Card(
                color: Colors.orange.withValues(alpha: 0.15),
                child: ListTile(
                  leading:
                      const PocketIcon('house', color: Colors.orange, size: 30),
                  title: Text(
                      '${S.of(context, 'rentChequeDue')} $daysLeft ${S.of(context, 'days')}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      '${S.of(context, 'setAsidePerDay')}: \u20C3 ${formatMoney(perDay)}'),
                  trailing: Text(
                      '${currencyLabel(db.activeCurrency)} ${formatMoney(cheque.amount)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.orange)),
                ),
              );
            }),
            const SizedBox(height: 16),
            Builder(builder: (context) {
              if (netCash < 500) return const SizedBox.shrink();
              final openGoals =
                  goals.where((g) => g.currentAmount < g.targetAmount).toList();
              if (openGoals.isEmpty) return const SizedBox.shrink();
              final goal = openGoals.first;
              final remaining = goal.targetAmount - goal.currentAmount;
              var suggest = (netCash * 0.1).floorToDouble();
              if (suggest > remaining) suggest = remaining;
              if (suggest < 10) return const SizedBox.shrink();
              return Card(
                color: Colors.green.withValues(alpha: 0.12),
                child: ListTile(
                  leading:
                      const PocketIcon('target', color: Colors.green, size: 30),
                  title: Text('${S.of(context, 'savingsNudge')}: ${goal.name}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(S.of(context, 'moveToSavings')),
                  trailing: Text(
                      '${currencyLabel(db.activeCurrency)} ${formatMoney(suggest)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.green)),
                ),
              );
            }),
            const SizedBox(height: 16),
            Builder(builder: (context) {
              final now = DateTime.now();
              final cycleStart = db.cycleStart(now);
              final dayInCycle = now.difference(cycleStart).inDays;
              if (dayInCycle > 4) return const SizedBox.shrink();
              final lastEnd = cycleStart;
              final lastStart =
                  db.cycleStart(lastEnd.subtract(const Duration(days: 1)));
              final beforeStart =
                  db.cycleStart(lastStart.subtract(const Duration(days: 1)));
              double spentBetween(DateTime a, DateTime b) => db
                  .allExpenses()
                  .where((e) =>
                      e.walletId == db.activeWalletId &&
                      !e.date.isBefore(a) &&
                      e.date.isBefore(b))
                  .fold(0.0, (sum, e) => sum + e.amount);
              final lastSpent = spentBetween(lastStart, lastEnd);
              if (lastSpent <= 0) return const SizedBox.shrink();
              final beforeSpent = spentBetween(beforeStart, lastStart);
              final byCat = <String, double>{};
              for (final e in db.allExpenses()) {
                if (e.walletId == db.activeWalletId &&
                    !e.date.isBefore(lastStart) &&
                    e.date.isBefore(lastEnd)) {
                  byCat[e.category] = (byCat[e.category] ?? 0) + e.amount;
                }
              }
              final biggestCat = byCat.entries.isEmpty
                  ? null
                  : (byCat.entries.toList()
                        ..sort((a, b) => b.value.compareTo(a.value)))
                      .first;
              final ar = context.watch<SettingsProvider>().isArabic;
              final diffPct = beforeSpent <= 0
                  ? null
                  : ((lastSpent - beforeSpent) / beforeSpent * 100).round();
              return Card(
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: 0.12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        PocketIcon('growth',
                            size: 24,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 8),
                        Text(S.of(context, 'cycleReport'),
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ]),
                      const SizedBox(height: 10),
                      Text(
                          '${S.of(context, 'totalSpent')}: \u20C3 ${formatMoney(lastSpent)}',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      if (biggestCat != null)
                        Text(
                            '${S.of(context, 'biggestCategory')}: ${S.category(ar, biggestCat.key)} — \u20C3 ${formatMoney(biggestCat.value)}'),
                      if (diffPct != null)
                        Text(
                          '${diffPct.abs()}% ${S.of(context, diffPct <= 0 ? 'vsBeforeLess' : 'vsBeforeMore')}',
                          style: TextStyle(
                              color: diffPct <= 0 ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold),
                        ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            Builder(builder: (context) {
              final monthExpenses = db.getExpensesForMonth(_selectedMonth);
              if (monthExpenses.length < 4) {
                return const SizedBox.shrink();
              }
              Expense? biggest;
              double avg = 0;
              double bestRatio = 3;
              for (final e in monthExpenses) {
                if (e.amount < 200) continue;
                final sameCat = monthExpenses
                    .where((x) => x.category == e.category && x.id != e.id)
                    .toList();
                if (sameCat.length < 3) continue;
                final a = sameCat.fold<double>(0, (sum, x) => sum + x.amount) /
                    sameCat.length;
                if (a > 0 && e.amount / a > bestRatio) {
                  bestRatio = e.amount / a;
                  biggest = e;
                  avg = a;
                }
              }
              if (biggest == null) return const SizedBox.shrink();
              return Card(
                color: Colors.purple.withValues(alpha: 0.14),
                child: ListTile(
                  leading: const PocketIcon('shield',
                      color: Colors.purple, size: 30),
                  title: Text(
                      '${S.of(context, 'unusualSpend')}: ${biggest!.note.isEmpty ? S.category(context.watch<SettingsProvider>().isArabic, biggest!.category) : biggest!.note}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      '${currencyLabel(db.activeCurrency)} ${formatMoney(avg)} ${S.of(context, 'usualFor')} ${S.category(context.watch<SettingsProvider>().isArabic, biggest!.category)}'),
                  trailing: Text(
                      '${currencyLabel(db.activeCurrency)} ${formatMoney(biggest!.amount)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.purple)),
                ),
              );
            }),
            const SizedBox(height: 16),
            Builder(builder: (context) {
              if (!Hive.isBoxOpen('app_settings'))
                return const SizedBox.shrink();
              final raw = Hive.box('app_settings')
                  .get('creditCards', defaultValue: '[]') as String;
              final cards = (jsonDecode(raw) as List)
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
              final warnings = <String>[];
              final today = DateTime.now().day;
              for (final c in cards) {
                final limit = (c['limit'] as num).toDouble();
                final used = (c['used'] as num).toDouble();
                final due = c['due'] as int;
                final daysToDue = due >= today ? due - today : due + 30 - today;
                if (limit > 0 && used / limit >= 0.8) {
                  warnings
                      .add('${c['name']}: ${(used / limit * 100).round()}%');
                } else if (daysToDue <= 7 && used > 0) {
                  warnings.add('${c['name']}: ${S.of(context, 'dueDay')} $due');
                }
              }
              if (warnings.isEmpty) return const SizedBox.shrink();
              return Card(
                color: Colors.red.withValues(alpha: 0.14),
                child: ListTile(
                  leading:
                      const PocketIcon('card', color: Colors.red, size: 30),
                  title: Text(S.of(context, 'creditCards'),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(warnings.join('  •  ')),
                ),
              );
            }),
            const SizedBox(height: 16),
            const TipsCard(),
            const SizedBox(height: 20),
            InkWell(
              onTap: () => setState(() => _upcomingOpen = !_upcomingOpen),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(children: [
                      Text(S.of(context, 'upcoming'),
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: _upcomingOpen ? 0.5 : 0,
                        duration: const Duration(milliseconds: 250),
                        child: const Icon(Icons.keyboard_arrow_down, size: 20),
                      ),
                    ]),
                    IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.arrow_forward, size: 18),
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const RecurringScreen()))),
                  ]),
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 300),
              crossFadeState: _upcomingOpen
                  ? CrossFadeState.showFirst
                  : CrossFadeState.showSecond,
              secondChild: const SizedBox.shrink(),
              firstChild: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  if (upcomingItems.isEmpty)
                    Text(S.of(context, 'nothingDue'),
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 13))
                  else
                    Card(
                      child: Column(
                        children: [
                          for (final b in upcomingItems.take(3))
                            ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    (b.isIncome ? Colors.green : Colors.orange)
                                        .withValues(alpha: 0.15),
                                child: Icon(
                                    b.isIncome
                                        ? Icons.arrow_downward
                                        : Icons.receipt_long_outlined,
                                    color: b.isIncome
                                        ? Colors.green
                                        : Colors.orange,
                                    size: 20),
                              ),
                              title: Text(b.description,
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text(
                                  '${DateFormat('MMM dd').format(db.getNextDueDate(b))}${b.paymentCount != null ? ' • ${b.paymentsMade}/${b.paymentCount}' : ''}'),
                              trailing: Text(
                                  '${currencyLabel(db.activeCurrency)} ${formatMoney(b.amount)}',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: b.isIncome
                                          ? Colors.green
                                          : Colors.orange)),
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          BillDetailScreen(item: b))),
                            ),
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(S.of(context, 'total'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  Text(
                                      '${currencyLabel(db.activeCurrency)} ${formatMoney(db.totalUnpaidBills())}',
                                      style: const TextStyle(
                                          color: Colors.orange,
                                          fontWeight: FontWeight.bold))
                                ]),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: () => setState(() => _recentOpen = !_recentOpen),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(children: [
                      Text(S.of(context, 'recent'),
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: _recentOpen ? 0.5 : 0,
                        duration: const Duration(milliseconds: 250),
                        child: const Icon(Icons.keyboard_arrow_down, size: 20),
                      ),
                    ]),
                    IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.arrow_forward, size: 18),
                        onPressed: () => widget.onTabChange(1)),
                  ]),
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 300),
              crossFadeState: _recentOpen
                  ? CrossFadeState.showFirst
                  : CrossFadeState.showSecond,
              secondChild: const SizedBox.shrink(),
              firstChild: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  if (recent.isEmpty)
                    Text(S.of(context, 'noExpensesYet'),
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 13))
                  else
                    Card(
                      child: Column(
                        children: [
                          for (final e in recent)
                            ListTile(
                              leading: CircleAvatar(
                                backgroundColor: categoryColor(e.category)
                                    .withValues(alpha: 0.15),
                                child: Icon(
                                    IconData(db.getCategoryIcon(e.category),
                                        fontFamily: 'MaterialIcons'),
                                    color: categoryColor(e.category),
                                    size: 20),
                              ),
                              title: Text(e.note.isEmpty ? e.category : e.note,
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle:
                                  Text(DateFormat('MMM dd').format(e.date)),
                              trailing: Text(
                                  '${currencyLabel(db.activeCurrency)} ${formatMoney(e.amount)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red)),
                            ),
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(S.of(context, 'total'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  Text(
                                      '${currencyLabel(db.activeCurrency)} ${formatMoney(totalSpent)}',
                                      style: const TextStyle(
                                          color: Colors.red,
                                          fontWeight: FontWeight.bold))
                                ]),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddMenu(context, netCash),
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).colorScheme.surface.withAlpha(180),
                border: Border.all(
                    color: Theme.of(context).colorScheme.primary.withAlpha(100),
                    width: 2),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withAlpha(50),
                      blurRadius: 10,
                      offset: const Offset(0, 4))
                ]),
            child: Icon(Icons.add,
                color: Theme.of(context).colorScheme.primary, size: 30)),
      ),
    );
  }

  Widget _headerAction(
      BuildContext context, Widget icon, String label, VoidCallback onPressed) {
    return SizedBox(
      width: 84,
      child: Column(children: [
        Tooltip(
          message: label,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: onPressed,
            child: Container(
              width: 48,
              height: 40,
              child: Center(child: icon),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(fontSize: 11)),
      ]),
    );
  }

  void _showBudgetZoom(BuildContext context, LocalDb db, String tappedCat) {
    final cats = db.categories
        .where((c) => db.getBudgetForMonth(c, _selectedMonth) != null)
        .toList();
    if (cats.isEmpty) return;
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'budget',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 350),
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(scale: curved, child: child),
        );
      },
      pageBuilder: (ctx, _, __) {
        return Center(
          child: SizedBox(
            height: 540,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(ctx).copyWith(
                dragDevices: {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.trackpad,
                },
              ),
              child: PageView.builder(
                controller: PageController(
                    initialPage:
                        cats.indexOf(tappedCat).clamp(0, cats.length - 1)),
                itemCount: cats.length,
                itemBuilder: (ctx, i) {
                  final cat = cats[i];
                  final budget = db.getBudgetForMonth(cat, _selectedMonth)!;
                  final spent =
                      db.getSpentInCategoryForMonth(cat, _selectedMonth);
                  final progress = budget.monthlyLimit == 0
                      ? 0.0
                      : (spent / budget.monthlyLimit).clamp(0.0, 1.0);
                  final left = budget.monthlyLimit - spent;
                  final isOver = spent > budget.monthlyLimit;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: 140,
                                  height: 140,
                                  child: CircularProgressIndicator(
                                    value: progress,
                                    backgroundColor: (isOver
                                            ? Colors.red
                                            : Theme.of(ctx).colorScheme.primary)
                                        .withValues(alpha: 0.15),
                                    color: isOver
                                        ? Colors.red
                                        : Theme.of(ctx).colorScheme.primary,
                                    strokeWidth: 16,
                                    strokeCap: StrokeCap.round,
                                  ),
                                ),
                                Text(
                                    '${budget.monthlyLimit == 0 ? 0 : (spent / budget.monthlyLimit * 100).round()}%',
                                    style: const TextStyle(
                                        fontSize: 36,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Text(
                                S.category(
                                    ctx.watch<SettingsProvider>().isArabic,
                                    cat),
                                style: const TextStyle(
                                    fontSize: 22, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 16),
                            Builder(builder: (ctx) {
                              Widget row(String label, String value,
                                  [Color? color]) {
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 3),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                          child: Text(label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis)),
                                      const SizedBox(width: 12),
                                      Flexible(
                                          child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: AlignmentDirectional
                                                  .centerEnd,
                                              child: Text(value,
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: color)))),
                                    ],
                                  ),
                                );
                              }

                              final now = DateTime.now();
                              final daysLeft = db
                                  .cycleEnd(now)
                                  .difference(
                                      DateTime(now.year, now.month, now.day))
                                  .inDays
                                  .clamp(1, 62);
                              return Column(children: [
                                row(S.of(ctx, 'spent'),
                                    '${currencyLabel(db.activeCurrency)} ${formatMoney(spent)}'),
                                row(S.of(ctx, 'budgets'),
                                    '${currencyLabel(db.activeCurrency)} ${formatMoney(budget.monthlyLimit)}'),
                                row(
                                    S.of(ctx, isOver ? 'overBy' : 'leftAmount'),
                                    '${currencyLabel(db.activeCurrency)} ${formatMoney(left.abs())}',
                                    isOver ? Colors.red : Colors.green),
                                const Divider(height: 20),
                                row(S.of(ctx, 'daysLeft'), '$daysLeft'),
                                if (!isOver)
                                  row(
                                      S.of(ctx, 'safeToday'),
                                      '${currencyLabel(db.activeCurrency)} ${formatMoney(left / daysLeft)} ${S.of(ctx, 'perDay')}',
                                      Colors.green),
                              ]);
                            }),
                            const SizedBox(height: 12),
                            Builder(builder: (ctx) {
                              final now = DateTime.now();
                              final start = db.cycleStart(now);
                              final end = db.cycleEnd(now);
                              final cycleProgress =
                                  end.difference(start).inDays <= 0
                                      ? 1.0
                                      : (now.difference(start).inDays /
                                              end.difference(start).inDays)
                                          .clamp(0.0, 1.0);
                              final String key;
                              final Color msgColor;
                              if (isOver) {
                                key = 'budgetOver';
                                msgColor = Colors.red;
                              } else if (progress >= 0.85) {
                                key = 'budgetNear';
                                msgColor = Colors.orange;
                              } else if (progress > cycleProgress + 0.2) {
                                key = 'budgetFast';
                                msgColor = Colors.orange;
                              } else {
                                key = 'budgetGood';
                                msgColor = Colors.green;
                              }
                              final elapsed =
                                  now.difference(start).inDays.clamp(1, 62);
                              final daily = spent / elapsed;
                              final runOut = (!isOver && daily > 0)
                                  ? now.add(
                                      Duration(days: (left / daily).floor()))
                                  : null;
                              final runsOutEarly =
                                  runOut != null && runOut.isBefore(end);
                              return Column(children: [
                                Text(S.of(ctx, key),
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: msgColor)),
                                if (!isOver && spent > 0) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    runsOutEarly
                                        ? '${S.of(ctx, 'forecastRunsOut')} ${DateFormat('d MMM', ctx.watch<SettingsProvider>().language).format(runOut)}'
                                        : S.of(ctx, 'forecastOnTrack'),
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: runsOutEarly
                                            ? Colors.orange
                                            : Colors.green),
                                  ),
                                ],
                              ]);
                            }),
                            if (cats.length > 1) ...[
                              const SizedBox(height: 16),
                              Text('${i + 1} / ${cats.length}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.grey)),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _summaryCard(
      BuildContext context, String label, String value, Color color) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: scheme.surface.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(value,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 26,
                      fontWeight: FontWeight.bold)),
            ),
          ),
        ]),
      ),
    );
  }
}
