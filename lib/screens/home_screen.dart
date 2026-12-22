import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
import '../models/savings_goal.dart';
import '../utils/formatters.dart';
import '../utils/voice_parser.dart';
import 'add_expense_screen.dart';
import 'add_income_screen.dart';
import 'budget_screen.dart';
import 'recurring_screen.dart';
import 'bill_detail_screen.dart';
import 'settings_screen.dart';
import '../utils/strings.dart';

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
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red));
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
                  decoration: InputDecoration(
                      prefixText: 'AED ',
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
        toolbarHeight: 92,
        title: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                auth.userName.isEmpty
                    ? '?'
                    : auth.userName[0].toUpperCase(),
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onPrimary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('${S.of(context, 'hi')}, ${auth.userName} 👋',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _showWalletMenu(context, db),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.account_balance_wallet, size: 14),
                            const SizedBox(width: 4),
                            Text(currentWallet.name,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold)),
                            const Icon(Icons.arrow_drop_down, size: 16),
                          ]),
                        ),
                      ),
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
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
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
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold)),
                            const Icon(Icons.arrow_drop_down, size: 16),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.pie_chart, size: 26),
            tooltip: S.of(context, 'budgets'),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const BudgetScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.calculate_outlined, size: 26),
            tooltip: S.of(context, 'calculator'),
            onPressed: () => showCalculatorSheet(context),
          ),
          IconButton(
            icon: const Icon(Icons.settings, size: 26),
            tooltip: S.of(context, 'settings'),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SettingsScreen())),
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
          padding: const EdgeInsets.all(16),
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
                      '${bankAlerts.pending.length} bank transaction(s) waiting',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    subtitle: const Text(
                      'Tap to review and add to Pocket',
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
              final daysLeft =
                  db.cycleEnd(now).difference(DateTime(now.year, now.month, now.day)).inDays.clamp(1, 62);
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
                            style: const TextStyle(
                                fontWeight: FontWeight.bold)),
                        Text('$daysLeft ${S.of(context, 'daysLeft')}',
                            style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('AED ${formatMoney(perDay)}',
                        style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color:
                                Theme.of(context).colorScheme.primary)),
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
                        '${S.of(context, 'spentToday')}: AED ${formatMoney(spentToday)}',
                        style: const TextStyle(fontSize: 12)),
                  ],
                ),
              );
            }),
            Row(children: [
              _summaryCard(
                  context,
                  S.tr(context.watch<SettingsProvider>().isArabic, 'spent'),
                  'AED ${formatMoney(totalSpent)}',
                  const Color(0xFFD62828)),
              const SizedBox(width: 12),
              _summaryCard(
                  context,
                  S.tr(context.watch<SettingsProvider>().isArabic,
                      'leftInBudget'),
                  'AED ${formatMoney(remaining)}',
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
                          Text('AED ${formatMoney(actualIncome)}',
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
                          Text('AED ${formatMoney(carriedOver)}',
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
                            'AED ${formatMoney(db.totalPaidBills(_selectedMonth))}',
                            style: const TextStyle(
                                color: Colors.red, fontWeight: FontWeight.bold))
                      ]),
                  const SizedBox(height: 8),
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(S.of(context, 'dailyExpenses')),
                        Text('AED ${formatMoney(totalSpent)}',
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
                        Text('AED ${formatMoney(netCash)}',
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
                          onTap: () => _showBudgetZoom(context, db),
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
            const TipsCard(),
            const SizedBox(height: 20),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(S.of(context, 'upcoming'),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: const Icon(Icons.arrow_forward, size: 16),
                              onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const RecurringScreen()))),
                        ]),
                    const SizedBox(height: 8),
                    if (upcomingItems.isEmpty)
                      Text(S.of(context, 'nothingDue'),
                          style: TextStyle(color: Colors.grey, fontSize: 13))
                    else
                      ...upcomingItems.map((b) => InkWell(
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => BillDetailScreen(item: b))),
                          child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                  color: b.isIncome
                                      ? Colors.green.withAlpha(20)
                                      : Colors.orange.withAlpha(20),
                                  borderRadius: BorderRadius.circular(8)),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(b.description,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis),
                                    Text(
                                        'Next: ${DateFormat('MMM dd').format(db.getNextDueDate(b))} • AED ${formatMoney(b.amount)}',
                                        style: TextStyle(
                                            color: b.isIncome
                                                ? Colors.green
                                                : Colors.orange,
                                            fontSize: 12)),
                                    if (b.paymentCount != null)
                                      Text(
                                          '${b.paymentsMade}/${b.paymentCount} Paid',
                                          style: TextStyle(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface
                                                  .withAlpha(150),
                                              fontSize: 11)),
                                    if (b.isIncome && b.paymentCount == null)
                                      Align(
                                          alignment: Alignment.centerRight,
                                          child: b.autoRecord
                                              ? const Text('⚡ Auto-recording',
                                                  style: TextStyle(
                                                      fontSize: 10,
                                                      color: Colors.grey,
                                                      fontStyle:
                                                          FontStyle.italic))
                                              : TextButton.icon(
                                                  style: TextButton.styleFrom(
                                                      padding: EdgeInsets.zero,
                                                      minimumSize:
                                                          const Size(0, 20),
                                                      tapTargetSize:
                                                          MaterialTapTargetSize
                                                              .shrinkWrap),
                                                  onPressed: () {
                                                    db.togglePaidStatus(b);
                                                    ScaffoldMessenger
                                                            .of(context)
                                                        .showSnackBar(SnackBar(
                                                            content: const Text(
                                                                'Income confirmed'),
                                                            action: SnackBarAction(
                                                                label: 'Undo',
                                                                onPressed: () =>
                                                                    db.togglePaidStatus(
                                                                        b))));
                                                  },
                                                  icon: const Icon(
                                                      Icons.check_circle,
                                                      size: 14,
                                                      color: Colors.green),
                                                  label: Text(
                                                      S.of(context, 'confirm'),
                                                      style: TextStyle(
                                                          fontSize: 11,
                                                          color:
                                                              Colors.green)))),
                                  ])))),
                    const Divider(),
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(S.of(context, 'total'),
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13)),
                          Text('AED ${formatMoney(db.totalUnpaidBills())}',
                              style: const TextStyle(
                                  color: Colors.orange,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13))
                        ]),
                  ])),
              const SizedBox(width: 16),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(S.of(context, 'recent'),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: const Icon(Icons.arrow_forward, size: 16),
                              onPressed: () => widget.onTabChange(1)),
                        ]),
                    const SizedBox(height: 8),
                    if (recent.isEmpty)
                      Text(S.of(context, 'noExpensesYet'),
                          style: TextStyle(color: Colors.grey, fontSize: 13))
                    else
                      ...recent.map((e) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                              color: Colors.red.withAlpha(20),
                              borderRadius: BorderRadius.circular(8)),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.note.isEmpty ? e.category : e.note,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                                Text('AED ${formatMoney(e.amount)}',
                                    style: const TextStyle(
                                        color: Colors.red, fontSize: 12)),
                              ]))),
                    const Divider(),
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(S.of(context, 'total'),
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13)),
                          Text('AED ${formatMoney(totalSpent)}',
                              style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13))
                        ]),
                  ])),
            ]),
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

  void _showBudgetZoom(BuildContext context, LocalDb db) {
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
        final curved =
            CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(scale: curved, child: child),
        );
      },
      pageBuilder: (ctx, _, __) {
        return Center(
          child: SizedBox(
            height: 420,
            child: PageView.builder(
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
                                width: 170,
                                height: 170,
                                child: CircularProgressIndicator(
                                  value: progress,
                                  backgroundColor: (isOver
                                          ? Colors.red
                                          : Theme.of(ctx)
                                              .colorScheme
                                              .primary)
                                      .withValues(alpha: 0.15),
                                  color: isOver
                                      ? Colors.red
                                      : Theme.of(ctx).colorScheme.primary,
                                  strokeWidth: 16,
                                  strokeCap: StrokeCap.round,
                                ),
                              ),
                              Text('${(progress * 100).toInt()}%',
                                  style: const TextStyle(
                                      fontSize: 36,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(cat,
                              style: const TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(
                              'AED ${formatMoney(spent)} / AED ${formatMoney(budget.monthlyLimit)}',
                              style: const TextStyle(fontSize: 16)),
                          const SizedBox(height: 4),
                          Text(
                            isOver
                                ? 'AED ${formatMoney(-left)} over'
                                : 'AED ${formatMoney(left)} left',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isOver ? Colors.red : Colors.green),
                          ),
                          const SizedBox(height: 12),
                          Builder(builder: (ctx) {
                            final now = DateTime.now();
                            final start = db.cycleStart(now);
                            final end = db.cycleEnd(now);
                            final cycleProgress = end
                                    .difference(start)
                                    .inDays <=
                                0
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
                            return Text(S.of(ctx, key),
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: msgColor));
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
            Text(label,
                style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 26,
                    fontWeight: FontWeight.bold)),
          ),
        ]),
      ),
    );
  }
}
