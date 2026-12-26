import 'package:flutter/foundation.dart';
import '../utils/ids.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/expense.dart';
import '../models/savings_goal.dart';
import '../models/budget.dart';
import '../models/recurring_item.dart';
import '../models/income.dart';
import '../models/reminder.dart';
import '../models/wallet.dart';
import 'notification_service.dart';

class LocalDb extends ChangeNotifier {
  late Box<Expense> _expenses;
  late Box<SavingsGoal> _goals;
  late Box<Budget> _budgets;
  late Box<RecurringItem> _recurring;
  late Box<Income> _incomes;
  late Box<Reminder> _reminders;
  late Box<String> _categories;
  late Box<Wallet> _wallets;
  late Box<int> _categoryIcons;
  late Box _state;
  String _activeWalletId = 'main';

  String get activeWalletId => _activeWalletId;

  Future<void> init() async {
    await Hive.initFlutter();

    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(ExpenseAdapter());
    if (!Hive.isAdapterRegistered(1))
      Hive.registerAdapter(SavingsGoalAdapter());
    if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(BudgetAdapter());
    if (!Hive.isAdapterRegistered(3))
      Hive.registerAdapter(RecurringItemAdapter());
    if (!Hive.isAdapterRegistered(4)) Hive.registerAdapter(IncomeAdapter());
    if (!Hive.isAdapterRegistered(5)) Hive.registerAdapter(ReminderAdapter());
    if (!Hive.isAdapterRegistered(6)) Hive.registerAdapter(WalletAdapter());

    _expenses = await Hive.openBox<Expense>('expenses_v2');
    _goals = await Hive.openBox<SavingsGoal>('goals_v2');
    _budgets = await Hive.openBox<Budget>('budgets');
    _recurring = await Hive.openBox<RecurringItem>('recurring_v6');
    _incomes = await Hive.openBox<Income>('incomes_v3');
    _reminders = await Hive.openBox<Reminder>('reminders');
    _categories = await Hive.openBox<String>('custom_categories');
    _wallets = await Hive.openBox<Wallet>('wallets');
    _categoryIcons = await Hive.openBox<int>('category_icons');
    _state = await Hive.openBox('local_db_state');

    if (_categories.isEmpty) {
      final defaults = [
        'Savings',
        'Food',
        'Transport',
        'Rent / Housing',
        'Utilities',
        'Shopping',
        'Health',
        'Entertainment',
        'Subscriptions',
        'Charity',
        'Other'
      ];
      for (var c in defaults) {
        await _categories.add(c);
      }
    }
    if (!_state.get('charityAdded', defaultValue: false)) {
      if (!_categories.values.contains('Charity')) {
        await _categories.add('Charity');
      }
      await _state.put('charityAdded', true);
    }
    if (_wallets.isEmpty) {
      await _wallets.put('main', Wallet(id: 'main', name: 'Main Account'));
    }

    _activeWalletId = _state.get('activeWalletId', defaultValue: 'main');
    if (!_wallets.containsKey(_activeWalletId)) {
      _activeWalletId = 'main';
    }

    await syncAutoPayments();
  }

  // --- WALLETS ---
  /// Delete all numbers: expenses, income, budgets, goals,
  /// recurring items and reminders. Wallets and categories stay.
  Future<void> resetNumbers() async {
    await _expenses.clear();
    await _incomes.clear();
    await _budgets.clear();
    await _goals.clear();
    await _recurring.clear();
    await _reminders.clear();
    for (final k in _state.keys.toList()) {
      final key = k.toString();
      if (key.startsWith('labels_') ||
          key.startsWith('incomeReceived_') ||
          k.toString().startsWith('payHistory_') ||
          key.startsWith('receipt_') ||
          key == 'subscriptionIds') {
        await _state.delete(k);
      }
    }
    if (Hive.isBoxOpen('debts')) await Hive.box('debts').put('items', []);
    if (Hive.isBoxOpen('remittances')) {
      await Hive.box('remittances').put('items', []);
    }
    if (Hive.isBoxOpen('rent_cheques')) {
      await Hive.box('rent_cheques').put('annualRent', 0);
      await Hive.box('rent_cheques').put('cheques', []);
    }
    if (Hive.isBoxOpen('app_settings')) {
      await Hive.box('app_settings').put('creditCards', '[]');
    }
    notifyListeners();
  }

  /// Factory reset of app data: numbers, custom categories,
  /// extra wallets and category icons. Defaults are recreated.
  Future<void> resetAllData() async {
    await resetNumbers();
    await _categories.clear();
    await _categoryIcons.clear();
    await _wallets.clear();
    const defaults = [
      'Savings',
      'Food',
      'Transport',
      'Rent / Housing',
      'Utilities',
      'Shopping',
      'Health',
      'Entertainment',
      'Subscriptions',
      'Charity',
      'Other'
    ];
    for (final c in defaults) {
      await _categories.add(c);
    }
    await _wallets.put('main', Wallet(id: 'main', name: 'Main Account'));
    setActiveWallet('main');
    notifyListeners();
  }

  List<Wallet> get wallets => _wallets.values.toList();
  void setActiveWallet(String id) {
    _state.put('activeWalletId', id);
    _activeWalletId = id;
    notifyListeners();
  }

  Future<void> renameWallet(String id, String name) async {
    final w = _wallets.get(id);
    if (w == null || name.trim().isEmpty) return;
    w.name = name.trim();
    await w.save();
    notifyListeners();
  }

  Future<void> addWallet(String name) async {
    final id = newId();
    await _wallets.put(id, Wallet(id: id, name: name));
    notifyListeners();
  }

  Future<void> setWalletAccountLast4(String walletId, String last4) async {
    final w = _wallets.get(walletId);
    if (w == null) return;
    w.accountLast4 = last4;
    await w.save();
    notifyListeners();
  }

  Future<void> deleteWallet(String id, {required bool moveDataToMain}) async {
    if (id == 'main') return;

    for (var e in _expenses.values.where((e) => e.walletId == id).toList()) {
      if (moveDataToMain) {
        e.walletId = 'main';
        await _expenses.put(e.id, e);
      } else {
        await _expenses.delete(e.id);
      }
    }
    for (var i in _incomes.values.where((i) => i.walletId == id).toList()) {
      if (moveDataToMain) {
        i.walletId = 'main';
        await _incomes.put(i.id, i);
      } else {
        await _incomes.delete(i.id);
      }
    }
    for (var r in _recurring.values.where((r) => r.walletId == id).toList()) {
      if (moveDataToMain) {
        r.walletId = 'main';
        await _recurring.put(r.id, r);
      } else {
        await _recurring.delete(r.id);
      }
    }

    for (var b in _budgets.values.where((b) => b.walletId == id).toList()) {
      await _budgets.delete('${b.walletId}_${b.category}_${b.year}_${b.month}');
      if (moveDataToMain) {
        b.walletId = 'main';
        final key = '${b.walletId}_${b.category}_${b.year}_${b.month}';
        if (!_budgets.containsKey(key)) {
          await _budgets.put(key, b);
        }
      }
    }

    await _wallets.delete(id);
    if (_activeWalletId == id) setActiveWallet('main');
    notifyListeners();
  }

  // --- CATEGORIES ---
  List<String> get categories {
    final list = _categories.values.toList();
    list.sort((a, b) {
      if (a == 'Other') return 1;
      if (b == 'Other') return -1;
      return 0;
    });
    return list;
  }

  Future<void> addCategory(String cat) async {
    await _categories.add(cat);
    notifyListeners();
  }

  Future<void> deleteCategory(String cat) async {
    // Expenses need somewhere to go: recreate "Other" if it was deleted.
    if (cat != 'Other' && !categories.contains('Other')) {
      await _categories.add('Other');
    }

    // Move linked expenses to Other so none are orphaned.
    for (var e in _expenses.values.where((e) => e.category == cat).toList()) {
      e.category = 'Other';
      await _expenses.put(e.id, e);
    }

    // Move linked budgets to Other, unless Other already has a budget
    // for the same wallet and month (the existing one wins).
    for (var b in _budgets.values.where((b) => b.category == cat).toList()) {
      await _budgets.delete('${b.walletId}_${b.category}_${b.year}_${b.month}');
      if (cat != 'Other') {
        b.category = 'Other';
        final key = '${b.walletId}_${b.category}_${b.year}_${b.month}';
        if (!_budgets.containsKey(key)) {
          await _budgets.put(key, b);
        }
      }
    }

    await _categoryIcons.delete(cat);

    final index = _categories.values.toList().indexOf(cat);
    if (index != -1) {
      await _categories.deleteAt(index);
    }
    notifyListeners();
  }

  // NEW: Rename Category and update all linked data
  Future<void> renameCategory(String oldName, String newName) async {
    // 1. Update the category list
    final values = _categories.values.toList();
    final index = values.indexOf(oldName);
    if (index != -1) {
      await _categories.putAt(index, newName);
    }

    // 2. Move the custom icon to the new name
    final iconCode = _categoryIcons.get(oldName);
    if (iconCode != null) {
      await _categoryIcons.delete(oldName);
      await _categoryIcons.put(newName, iconCode);
    }

    final type = _state.get('catType_$oldName');
    if (type != null) {
      await _state.delete('catType_$oldName');
      await _state.put('catType_$newName', type);
    }

    // 3. Update all past expenses
    for (var e in _expenses.values) {
      if (e.category == oldName) {
        e.category = newName;
        await _expenses.put(e.id, e);
      }
    }

    // 4. Update all budgets
    for (var b in _budgets.values.toList()) {
      if (b.category == oldName) {
        await _budgets
            .delete('${b.walletId}_${b.category}_${b.year}_${b.month}');
        b.category = newName;
        await _budgets.put(
            '${b.walletId}_${b.category}_${b.year}_${b.month}', b);
      }
    }

    notifyListeners();
  }

// --- SALARY CYCLE ---
  int get salaryDay => _state.get('salaryDay', defaultValue: 1) as int;

  Future<void> setSalaryDay(int day) async {
    await _state.put('salaryDay', day.clamp(1, 31));
    notifyListeners();
  }

  DateTime _cycleStartOf(int year, int month) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, salaryDay.clamp(1, lastDay));
  }

  /// Start of the salary cycle containing [date].
  /// Salary day 26: 20 Dec belongs to cycle starting 26 Nov.
  DateTime cycleStart(DateTime date) {
    final thisMonth = _cycleStartOf(date.year, date.month);
    if (!date.isBefore(thisMonth)) return thisMonth;
    return _cycleStartOf(date.year, date.month - 1);
  }

  /// Exclusive end of that cycle.
  DateTime cycleEnd(DateTime date) {
    final s = cycleStart(date);
    return _cycleStartOf(s.year, s.month + 1);
  }

  bool inCycle(DateTime d, DateTime date) =>
      !d.isBefore(cycleStart(date)) && d.isBefore(cycleEnd(date));

  /// Like [inCycle], but a transaction flagged countNextCycle
  /// belongs to the cycle after its real date.
  bool inCycleFlagged(DateTime d, bool countNextCycle, DateTime date) {
    if (!countNextCycle) return inCycle(d, date);
    final nextStart = cycleEnd(d);
    return cycleStart(date) == nextStart;
  }

  // --- CATEGORY ICONS ---
  int getCategoryIcon(String cat) =>
      _categoryIcons.get(cat, defaultValue: 0xe25b) ?? 0xe25b;
  Future<void> setCategoryIcon(String cat, int codePoint) async {
    await _categoryIcons.put(cat, codePoint);
    notifyListeners();
  }

  String getCategoryType(String cat) {
    final saved = _state.get('catType_$cat') as String?;
    if (saved != null) return saved;
    const needs = {
      'Food',
      'Transport',
      'Rent / Housing',
      'Utilities',
      'Health',
      'Remittance'
    };
    if (needs.contains(cat)) return 'needs';
    if (cat == 'Savings') return 'savings';
    return 'wants';
  }

  String? receiptFor(String expenseId) =>
      _state.get('receipt_$expenseId') as String?;

  Future<void> setReceipt(String expenseId, String? path) async {
    if (path == null) {
      await _state.delete('receipt_$expenseId');
    } else {
      await _state.put('receipt_$expenseId', path);
    }
    notifyListeners();
  }

  String walletCurrency(String walletId) =>
      _state.get('walletCur_$walletId', defaultValue: 'AED') as String;
  void setWalletCurrency(String walletId, String code) {
    _state.put('walletCur_$walletId', code);
    notifyListeners();
  }

  String get activeCurrency => walletCurrency(_activeWalletId);

  List<String> labelsFor(String expenseId) => List<String>.from(
      _state.get('labels_$expenseId', defaultValue: []) as List);

  Future<void> setLabels(String expenseId, List<String> labels) async {
    if (labels.isEmpty) {
      await _state.delete('labels_$expenseId');
    } else {
      await _state.put('labels_$expenseId', labels);
    }
    notifyListeners();
  }

  List<String> get allLabels {
    final set = <String>{};
    for (final e in _expenses.values) {
      set.addAll(labelsFor(e.id));
    }
    return set.toList()..sort();
  }

  bool isSubscription(String id) =>
      ((_state.get('subscriptionIds', defaultValue: []) as List).contains(id));

  Future<void> setSubscription(String id, bool value) async {
    final ids = List<String>.from(
        _state.get('subscriptionIds', defaultValue: []) as List);
    if (value && !ids.contains(id)) ids.add(id);
    if (!value) ids.remove(id);
    await _state.put('subscriptionIds', ids);
    notifyListeners();
  }

  List<RecurringItem> get subscriptionItems => _recurring.values
      .where((i) => !i.isIncome && isSubscription(i.id))
      .toList();

  Future<void> setCategoryType(String cat, String type) async {
    await _state.put('catType_$cat', type);
    notifyListeners();
  }

  // --- BALANCE ADJUSTMENT ---
  Future<void> adjustBalance(double targetNetCash, DateTime date) async {
    double currentIncome = getTotalIncomeForMonth(date);
    double currentExpenses = getTotalExpensesForMonth(date);
    double currentBills = totalPaidBills(date);
    double currentNetCash = currentIncome - currentBills - currentExpenses;
    double difference = targetNetCash - currentNetCash;

    if (difference == 0) return;
    DateTime adjustmentDate =
        (date.year == DateTime.now().year && date.month == DateTime.now().month)
            ? DateTime.now()
            : DateTime(date.year, date.month, 1);

    if (difference > 0) {
      final income = Income(
          id: newId(),
          amount: difference,
          source: 'Balance Adjustment',
          date: adjustmentDate,
          walletId: _activeWalletId);
      await _incomes.put(income.id, income);
    } else {
      final expense = Expense(
          id: newId(),
          amount: difference.abs(),
          category: 'Other',
          note: 'Balance Adjustment',
          date: adjustmentDate,
          walletId: _activeWalletId);
      await _expenses.put(expense.id, expense);
    }
    notifyListeners();
  }

  // --- EXPENSES ---
  List<Expense> allExpenses() => _expenses.values
      .where((e) =>
          e.walletId == _activeWalletId && e.note != 'Balance Adjustment')
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));
  List<Expense> _mathExpenses() =>
      _expenses.values.where((e) => e.walletId == _activeWalletId).toList();

  List<Expense> getExpensesForMonth(DateTime date) => allExpenses()
      .where((e) => inCycleFlagged(e.date, e.countNextCycle, date))
      .toList();
  List<Expense> _getMathExpensesForMonth(DateTime date) => _mathExpenses()
      .where((e) => inCycleFlagged(e.date, e.countNextCycle, date))
      .toList();

  double getTotalExpensesForMonth(DateTime date) =>
      _getMathExpensesForMonth(date).fold(0.0, (sum, e) => sum + e.amount);
  double getSpentInCategoryForMonth(String cat, DateTime date) =>
      getExpensesForMonth(date)
          .where((e) => e.category == cat)
          .fold(0.0, (sum, e) => sum + e.amount);

  Future<void> addExpense(Expense e) async {
    // Spent in this category before adding, to detect crossing 80%/100%.
    final spentBefore = _expenses.values
        .where((x) =>
            x.walletId == e.walletId &&
            x.category == e.category &&
            x.date.year == e.date.year &&
            x.date.month == e.date.month)
        .fold(0.0, (s, x) => s + x.amount);
    await _expenses.put(e.id, e);
    notifyListeners();
    _checkBudgetAlert(e, spentBefore);
  }

  void _checkBudgetAlert(Expense e, double spentBefore) {
    final budget = _budgets.values
        .where((b) =>
            b.walletId == e.walletId &&
            b.category == e.category &&
            b.year == e.date.year &&
            b.month == e.date.month)
        .firstOrNull;
    if (budget == null || budget.monthlyLimit <= 0) return;
    final limit = budget.monthlyLimit;
    final spentAfter = spentBefore + e.amount;
    if (spentBefore < limit && spentAfter >= limit) {
      NotificationService.showNow(
        'Budget reached: ${e.category}',
        'You have spent AED ${spentAfter.toStringAsFixed(0)} of your '
            'AED ${limit.toStringAsFixed(0)} ${e.category} budget.',
      );
    } else if (spentBefore < limit * 0.8 && spentAfter >= limit * 0.8) {
      NotificationService.showNow(
        'Budget warning: ${e.category}',
        'You have used 80% of your AED ${limit.toStringAsFixed(0)} '
            '${e.category} budget.',
      );
    }
  }

  Future<void> updateExpense(Expense e) async {
    await _expenses.put(e.id, e);
    notifyListeners();
  }

  Future<void> deleteExpense(String id) async {
    await _expenses.delete(id);
    notifyListeners();
  }

  // --- INCOMES ---
  List<Income> allIncomes() => _incomes.values
      .where((i) =>
          i.walletId == _activeWalletId && i.source != 'Balance Adjustment')
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));
  List<Income> _mathIncomes() =>
      _incomes.values.where((i) => i.walletId == _activeWalletId).toList();

  List<Income> getIncomesForMonth(DateTime date) => allIncomes()
      .where((i) => inCycleFlagged(i.date, i.countNextCycle, date))
      .toList();
  List<Income> _getMathIncomesForMonth(DateTime date) => _mathIncomes()
      .where((i) => inCycleFlagged(i.date, i.countNextCycle, date))
      .toList();

  bool isIncomeReceived(Income i) {
    final saved = _state.get('incomeReceived_${i.id}');
    if (saved != null) return saved == true;
    return !i.isRecurring;
  }

  Future<void> toggleIncomeReceived(Income i) async {
    await _state.put('incomeReceived_${i.id}', !isIncomeReceived(i));
    notifyListeners();
  }

  double getTotalIncomeForMonth(DateTime date) =>
      _getMathIncomesForMonth(date)
          .where(isIncomeReceived)
          .fold(0.0, (sum, i) => sum + i.amount) +
      getRecurringIncomeForMonth(date);

  Future<void> addIncome(Income i) async {
    await _incomes.put(i.id, i);
    notifyListeners();
  }

  Future<void> updateIncome(Income i) async {
    await _incomes.put(i.id, i);
    notifyListeners();
  }

  Future<void> deleteIncome(String id) async {
    await _incomes.delete(id);
    notifyListeners();
  }

  Future<void> resetIncomeForMonth(DateTime date) async {
    for (var i in _getMathIncomesForMonth(date)) {
      await _incomes.delete(i.id);
    }
    for (var item in _recurring.values) {
      if (item.isIncome && item.isPaid && item.walletId == _activeWalletId) {
        item.isPaid = false;
        await _recurring.put(item.id, item);
      }
    }
    notifyListeners();
  }

  // --- RECURRING ---
  List<RecurringItem> allRecurringItems() =>
      _recurring.values.where((i) => i.walletId == _activeWalletId).toList();

  // Actual value of a recurring item in a given month.
  double valueForMonth(RecurringItem item, DateTime date) {
    final monthStart = DateTime(date.year, date.month, 1);
    final monthEnd = DateTime(date.year, date.month + 1, 0);
    if (item.startDate != null) {
      final start = DateTime(
          item.startDate!.year, item.startDate!.month, item.startDate!.day);
      if (monthEnd.isBefore(start)) return 0;
    }
    if (item.endDate != null) {
      final end =
          DateTime(item.endDate!.year, item.endDate!.month, item.endDate!.day);
      if (monthStart.isAfter(end)) return 0;
    }
    switch (item.frequency) {
      case 'Daily':
        return item.amount * monthEnd.day;
      case 'Weekly':
        final weekday = item.startDate?.weekday ?? DateTime.monday;
        var count = 0;
        for (var d = 1; d <= monthEnd.day; d++) {
          if (DateTime(date.year, date.month, d).weekday == weekday) count++;
        }
        return item.amount * count;
      case 'Yearly':
        final dueMonth = item.startDate?.month ?? 1;
        return date.month == dueMonth ? item.amount : 0;
      default: // Monthly
        return item.amount;
    }
  }

// Whether an item counts as settled in a given month: past months are
// settled, the current month follows the paid flag, future months are not.
  bool _countsAsPaid(RecurringItem item, DateTime date) {
    final now = DateTime.now();
    final viewed = date.year * 12 + date.month;
    final current = now.year * 12 + now.month;
    if (viewed < current) return true;
    if (viewed > current) return false;
    return item.isPaid;
  }

  double getRecurringIncomeForMonth(DateTime date) => allRecurringItems()
      .where((i) => i.isIncome && _countsAsPaid(i, date))
      .fold(0.0, (sum, i) => sum + valueForMonth(i, date));
  double totalPaidBills(DateTime date) => allRecurringItems()
      .where((i) => !i.isIncome && _countsAsPaid(i, date))
      .fold(0.0, (sum, i) => sum + valueForMonth(i, date));
  double totalUnpaidBills() {
    final now = DateTime.now();
    return allRecurringItems()
        .where((i) => !i.isIncome && !i.isPaid)
        .fold(0.0, (sum, i) => sum + valueForMonth(i, now));
  }

  Future<void> addRecurringItem(RecurringItem item) async {
    await _recurring.put(item.id, item);
    notifyListeners();
  }

  Future<void> updateRecurringItem(RecurringItem item) async {
    await _recurring.put(item.id, item);
    notifyListeners();
  }

  List<String> paymentHistory(String id) =>
      List<String>.from(_state.get('payHistory_$id', defaultValue: []) as List);

  Future<void> _addHistory(RecurringItem item) async {
    final list = paymentHistory(item.id);
    list.add('${DateTime.now().toIso8601String()}|${item.amount}');
    await _state.put('payHistory_${item.id}', list);
  }

  Future<void> _removeLastHistory(RecurringItem item) async {
    final list = paymentHistory(item.id);
    if (list.isNotEmpty) list.removeLast();
    await _state.put('payHistory_${item.id}', list);
  }

  Future<void> togglePaidStatus(RecurringItem item) async {
    item.isPaid = !item.isPaid;
    if (item.isPaid) {
      await _addHistory(item);
    } else {
      await _removeLastHistory(item);
    }
    await _recurring.put(item.id, item);
    notifyListeners();
  }

  Future<void> deleteRecurringItem(String id) async {
    await _recurring.delete(id);
    notifyListeners();
  }

  Future<void> recordPayment(RecurringItem item) async {
    item.paymentsMade += 1;
    if (item.paymentsMade >= (item.paymentCount ?? 9999))
      item.isPaid = true;
    else
      item.isPaid = true;
    await _addHistory(item);
    await _recurring.put(item.id, item);
    notifyListeners();
  }

  Future<void> undoPayment(RecurringItem item) async {
    if (item.paymentsMade > 0) {
      item.paymentsMade -= 1;
      item.isPaid = false;
      await _removeLastHistory(item);
      await _recurring.put(item.id, item);
      notifyListeners();
    }
  }

  Future<void> resetPayments(RecurringItem item) async {
    item.paymentsMade = 0;
    item.isPaid = false;
    await _state.delete('payHistory_${item.id}');
    await _recurring.put(item.id, item);
    notifyListeners();
  }

  Future<void> syncAutoPayments() async {
    bool changed = false;
    final today =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    for (var item in _recurring.values) {
      if (item.autoRecord && item.startDate != null) {
        if (item.paymentCount != null) {
          int expectedPayments = 0;
          DateTime checkDate = DateTime(
              item.startDate!.year, item.startDate!.month, item.startDate!.day);
          while (checkDate.isBefore(today)) {
            expectedPayments++;
            checkDate =
                DateTime(checkDate.year, checkDate.month + 1, checkDate.day);
          }
          int clampedPayments =
              expectedPayments.clamp(0, item.paymentCount!).toInt();
          if (clampedPayments > item.paymentsMade) {
            item.paymentsMade = clampedPayments;
            if (item.paymentsMade >= item.paymentCount!) item.isPaid = true;
            await _recurring.put(item.id, item);
            changed = true;
          }
        } else {
          DateTime nextDate =
              DateTime(today.year, today.month, item.triggerDay);
          if (item.isPaid && today.day < item.triggerDay) {
            item.isPaid = false;
            changed = true;
          }
          if (today.isAfter(nextDate) && !item.isPaid) {
            item.isPaid = true;
            changed = true;
          }
          if (changed) await _recurring.put(item.id, item);
        }
      }
    }
    if (changed) notifyListeners();
  }

  // --- GOALS, BUDGETS ---
  List<SavingsGoal> allGoals() => _goals.values.toList();
  Future<void> addGoal(SavingsGoal g) async {
    await _goals.put(g.id, g);
    notifyListeners();
  }

  Future<void> editSavingsGoal(
      SavingsGoal g, double difference, String category) async {
    await _goals.put(g.id, g);
    if (difference > 0) {
      final expense = Expense(
          id: newId(),
          amount: difference,
          category: category,
          note: 'Added to: ${g.name}',
          date: DateTime.now(),
          walletId: _activeWalletId);
      await _expenses.put(expense.id, expense);
    } else if (difference < 0) {
      final income = Income(
          id: newId(),
          amount: difference.abs(),
          source: 'Withdrawn from: ${g.name}',
          date: DateTime.now(),
          walletId: _activeWalletId);
      await _incomes.put(income.id, income);
    }
    notifyListeners();
  }

  Future<void> addSavings(String goalId, double amount, String category) async {
    final g = _goals.get(goalId);
    if (g != null) {
      g.currentAmount += amount;
      await _goals.put(g.id, g);
      final expense = Expense(
          id: newId(),
          amount: amount,
          category: category,
          note: 'Saved for: ${g.name}',
          date: DateTime.now(),
          walletId: _activeWalletId);
      await _expenses.put(expense.id, expense);
      notifyListeners();
    }
  }

  Future<void> deleteGoal(String id) async {
    await _goals.delete(id);
    notifyListeners();
  }

  Budget? getBudgetForMonth(String cat, DateTime date) {
    final s = cycleStart(date);
    return _budgets.values
        .where((b) =>
            b.walletId == _activeWalletId &&
            b.category == cat &&
            b.year == s.year &&
            b.month == s.month)
        .firstOrNull;
  }

  List<Budget> getBudgetsForMonth(DateTime date) {
    final s = cycleStart(date);
    return _budgets.values
        .where((b) =>
            b.walletId == _activeWalletId &&
            b.year == s.year &&
            b.month == s.month)
        .toList();
  }

  double getTotalBudgetForMonth(DateTime date) =>
      getBudgetsForMonth(date).fold(0.0, (s, b) => s + b.monthlyLimit);
  Future<void> setBudget(Budget b) async {
    await _budgets.put('${b.walletId}_${b.category}_${b.year}_${b.month}', b);
    notifyListeners();
  }

  // --- REMINDERS & CALENDAR ---
  List<Reminder> getRemindersForDay(DateTime day) => _reminders.values
      .where((r) =>
          r.dateTime.year == day.year &&
          r.dateTime.month == day.month &&
          r.dateTime.day == day.day)
      .toList();
  List<Reminder> allReminders() => _reminders.values.toList();
  Future<void> addReminder(Reminder r) async {
    await _reminders.put(r.id, r);
    await NotificationService.scheduleNotification(
        r.id.hashCode, 'Dirhami Reminder', r.title, r.dateTime);
    notifyListeners();
  }

  Future<void> rescheduleAllReminders() async {
    for (final r in _reminders.values) {
      if (r.dateTime.isAfter(DateTime.now())) {
        await NotificationService.scheduleNotification(
            r.id.hashCode, 'Dirhami Reminder', r.title, r.dateTime);
      }
    }
    for (final item in _recurring.values) {
      await NotificationService.scheduleRecurringItem(item);
    }
  }

  Future<void> deleteReminder(String id) async {
    await _reminders.delete(id);
    await NotificationService.cancelNotification(id.hashCode);
    notifyListeners();
  }

  List<RecurringItem> getRecurringItemsForDay(DateTime day) =>
      allRecurringItems().where((item) {
        final date = DateTime(day.year, day.month, day.day);
        if (item.startDate != null) {
          final start = DateTime(
              item.startDate!.year, item.startDate!.month, item.startDate!.day);
          if (date.isBefore(start)) return false;
        }
        if (item.endDate != null) {
          final end = DateTime(
              item.endDate!.year, item.endDate!.month, item.endDate!.day);
          if (date.isAfter(end)) return false;
        }
        final lastDay = DateTime(day.year, day.month + 1, 0).day;
        final dueDay = item.triggerDay > lastDay ? lastDay : item.triggerDay;
        switch (item.frequency) {
          case 'Daily':
            return true;
          case 'Weekly':
            return item.startDate != null &&
                date.weekday == item.startDate!.weekday;
          case 'Yearly':
            return item.startDate != null &&
                date.month == item.startDate!.month &&
                date.day == dueDay;
          default: // Monthly
            return date.day == dueDay;
        }
      }).toList();
  List<RecurringItem> getUpcomingItems() {
    final today =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final items = allRecurringItems().where((i) {
      if (i.endDate != null && today.isAfter(i.endDate!)) return false;
      if (i.paymentCount != null) return i.paymentsMade < i.paymentCount!;
      return !i.isPaid;
    }).toList();
    items.sort((a, b) => getNextDueDate(a).compareTo(getNextDueDate(b)));
    return items;
  }

  DateTime getNextDueDate(RecurringItem item) {
    final today =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    if (item.startDate != null)
      return DateTime(item.startDate!.year,
          item.startDate!.month + item.paymentsMade, item.startDate!.day);
    else {
      DateTime nextDate = DateTime(today.year, today.month, item.triggerDay);
      if (nextDate.isBefore(today))
        nextDate = DateTime(today.year, today.month + 1, item.triggerDay);
      return nextDate;
    }
  }

  // --- BACKUP & RESTORE (Kept from previous step) ---
  void _validateBackup(Map<String, dynamic> data) {
    final version = data['version'];
    if (version != null && (version is! int || version > 1)) {
      throw FormatException('Unsupported backup version: $version');
    }

    const sections = [
      'expenses',
      'goals',
      'budgets',
      'recurring',
      'incomes',
      'reminders',
      'categories',
      'wallets',
    ];

    if (!sections.any(data.containsKey)) {
      throw FormatException('This file is not a Dirhami backup.');
    }

    for (final section in sections) {
      final value = data[section];
      if (value != null && value is! List) {
        throw FormatException('Invalid backup: "$section" must be a list.');
      }
    }

    for (final c in data['categories'] as List? ?? []) {
      if (c is! String) {
        throw FormatException('Invalid category in backup.');
      }
    }

    void checkItems(String section, List<String> requiredFields) {
      final items = data[section] as List? ?? [];
      for (final item in items) {
        if (item is! Map) {
          throw FormatException('Invalid item in "$section".');
        }
        for (final field in requiredFields) {
          if (!item.containsKey(field) || item[field] == null) {
            throw FormatException('Missing "$field" in "$section".');
          }
        }
      }
    }

    checkItems('expenses', ['id', 'amount', 'category', 'note', 'date']);
    checkItems('incomes', ['id', 'amount', 'source', 'date']);
    checkItems('goals', ['id', 'name', 'targetAmount', 'currentAmount']);
    checkItems('budgets', ['category', 'monthlyLimit', 'year', 'month']);
    checkItems('recurring', [
      'id',
      'description',
      'amount',
      'isIncome',
      'frequency',
      'isPaid',
      'triggerDay'
    ]);
    checkItems('reminders', ['id', 'title', 'dateTime']);
    checkItems('wallets', ['id', 'name']);

    for (final section in ['expenses', 'incomes']) {
      for (final item in data[section] as List? ?? []) {
        (item['amount'] as num).toDouble();
        DateTime.parse(item['date'] as String);
      }
    }
    for (final item in data['reminders'] as List? ?? []) {
      DateTime.parse(item['dateTime'] as String);
    }
  }

  Map<String, dynamic> generateBackup() {
    return {
      'version': 1,
      'expenses': _expenses.values
          .map((e) => {
                'id': e.id,
                'amount': e.amount,
                'category': e.category,
                'note': e.note,
                'date': e.date.toIso8601String(),
                'walletId': e.walletId,
                'countNextCycle': e.countNextCycle
              })
          .toList(),
      'goals': _goals.values
          .map((g) => {
                'id': g.id,
                'name': g.name,
                'targetAmount': g.targetAmount,
                'currentAmount': g.currentAmount,
                'deadline': g.deadline?.toIso8601String(),
                'remarks': g.remarks
              })
          .toList(),
      'budgets': _budgets.values
          .map((b) => {
                'category': b.category,
                'monthlyLimit': b.monthlyLimit,
                'year': b.year,
                'month': b.month,
                'walletId': b.walletId
              })
          .toList(),
      'recurring': _recurring.values
          .map((r) => {
                'id': r.id,
                'description': r.description,
                'amount': r.amount,
                'isIncome': r.isIncome,
                'frequency': r.frequency,
                'isPaid': r.isPaid,
                'triggerDay': r.triggerDay,
                'endDate': r.endDate?.toIso8601String(),
                'principal': r.principal,
                'interestRate': r.interestRate,
                'paymentCount': r.paymentCount,
                'startDate': r.startDate?.toIso8601String(),
                'totalAmount': r.totalAmount,
                'paymentsMade': r.paymentsMade,
                'autoRecord': r.autoRecord,
                'walletId': r.walletId
              })
          .toList(),
      'incomes': _incomes.values
          .map((i) => {
                'id': i.id,
                'amount': i.amount,
                'source': i.source,
                'date': i.date.toIso8601String(),
                'isRecurring': i.isRecurring,
                'frequency': i.frequency,
                'endDate': i.endDate?.toIso8601String(),
                'walletId': i.walletId,
                'countNextCycle': i.countNextCycle
              })
          .toList(),
      'reminders': _reminders.values
          .map((r) => {
                'id': r.id,
                'title': r.title,
                'dateTime': r.dateTime.toIso8601String()
              })
          .toList(),
      'categories': _categories.values.toList(),
      'wallets': _wallets.values
          .map((w) => {
                'id': w.id,
                'name': w.name,
                'accountLast4': w.accountLast4,
              })
          .toList(),
      'extras': {
        for (final k in _state.keys)
          if (k.toString().startsWith('labels_') ||
              k.toString().startsWith('incomeReceived_') ||
              k.toString().startsWith('payHistory_') ||
              k.toString().startsWith('catType_') ||
              k.toString().startsWith('walletCur_') ||
              k == 'subscriptionIds' ||
              k == 'salaryDay')
            k.toString(): _state.get(k),
      },
      'debts': Hive.isBoxOpen('debts')
          ? Hive.box('debts').get('items', defaultValue: [])
          : [],
      'rentCheques': Hive.isBoxOpen('rent_cheques')
          ? {
              'annualRent':
                  Hive.box('rent_cheques').get('annualRent', defaultValue: 0),
              'cheques':
                  Hive.box('rent_cheques').get('cheques', defaultValue: []),
            }
          : null,
      'remittances': Hive.isBoxOpen('remittances')
          ? Hive.box('remittances').get('items', defaultValue: [])
          : [],
      'creditCards': Hive.isBoxOpen('app_settings')
          ? Hive.box('app_settings').get('creditCards', defaultValue: '[]')
          : '[]',
      'categoryIcons': {
        for (final k in _categoryIcons.keys)
          k.toString(): _categoryIcons.get(k),
      },
      'activeWalletId': _activeWalletId,
    };
  }

  Future<void> restoreBackup(Map<String, dynamic> data) async {
    _validateBackup(data);
    await _expenses.clear();
    await _goals.clear();
    await _budgets.clear();
    await _recurring.clear();
    await _incomes.clear();
    await _reminders.clear();
    await _categories.clear();
    await _wallets.clear();
    if (data['categories'] != null) {
      for (var c in data['categories']) {
        await _categories.add(c as String);
      }
    }
    if (data['wallets'] != null) {
      for (var w in data['wallets']) {
        await _wallets.put(
            w['id'],
            Wallet(
                id: w['id'],
                name: w['name'],
                accountLast4: w['accountLast4'] ?? ''));
      }
    }
    if (data['expenses'] != null) {
      for (var e in data['expenses']) {
        await _expenses.put(
            e['id'],
            Expense(
                id: e['id'],
                amount: (e['amount'] as num).toDouble(),
                category: e['category'],
                note: e['note'],
                date: DateTime.parse(e['date']),
                walletId: e['walletId'] ?? 'main',
                countNextCycle: e['countNextCycle'] ?? false));
      }
    }
    if (data['goals'] != null) {
      for (var g in data['goals']) {
        await _goals.put(
            g['id'],
            SavingsGoal(
                id: g['id'],
                name: g['name'],
                targetAmount: (g['targetAmount'] as num).toDouble(),
                currentAmount: (g['currentAmount'] as num).toDouble(),
                deadline: g['deadline'] != null
                    ? DateTime.parse(g['deadline'])
                    : null,
                remarks: g['remarks'] ?? ''));
      }
    }
    if (data['budgets'] != null) {
      for (var b in data['budgets']) {
        final walletId = b['walletId'] ?? 'main';
        await _budgets.put(
            '${walletId}_${b['category']}_${b['year']}_${b['month']}',
            Budget(
                category: b['category'],
                monthlyLimit: (b['monthlyLimit'] as num).toDouble(),
                year: b['year'],
                month: b['month'],
                walletId: walletId));
      }
    }
    if (data['recurring'] != null) {
      for (var r in data['recurring']) {
        await _recurring.put(
            r['id'],
            RecurringItem(
                id: r['id'],
                description: r['description'],
                amount: (r['amount'] as num).toDouble(),
                isIncome: r['isIncome'],
                frequency: r['frequency'],
                isPaid: r['isPaid'],
                triggerDay: r['triggerDay'],
                endDate:
                    r['endDate'] != null ? DateTime.parse(r['endDate']) : null,
                principal: r['principal'] != null
                    ? (r['principal'] as num).toDouble()
                    : null,
                interestRate: r['interestRate'] != null
                    ? (r['interestRate'] as num).toDouble()
                    : null,
                paymentCount: r['paymentCount'],
                startDate: r['startDate'] != null
                    ? DateTime.parse(r['startDate'])
                    : null,
                totalAmount: r['totalAmount'] != null
                    ? (r['totalAmount'] as num).toDouble()
                    : null,
                paymentsMade: r['paymentsMade'] ?? 0,
                autoRecord: r['autoRecord'] ?? false,
                walletId: r['walletId'] ?? 'main'));
      }
    }
    if (data['incomes'] != null) {
      for (var i in data['incomes']) {
        await _incomes.put(
            i['id'],
            Income(
                id: i['id'],
                amount: (i['amount'] as num).toDouble(),
                source: i['source'],
                date: DateTime.parse(i['date']),
                isRecurring: i['isRecurring'] ?? false,
                frequency: i['frequency'] ?? 'Monthly',
                endDate:
                    i['endDate'] != null ? DateTime.parse(i['endDate']) : null,
                walletId: i['walletId'] ?? 'main',
                countNextCycle: i['countNextCycle'] ?? false));
      }
    }
    if (data['reminders'] != null) {
      for (var r in data['reminders']) {
        await _reminders.put(
            r['id'],
            Reminder(
                id: r['id'],
                title: r['title'],
                dateTime: DateTime.parse(r['dateTime'])));
      }
    }
    if (_wallets.isEmpty) {
      await _wallets.put('main', Wallet(id: 'main', name: 'Main Account'));
    }
    if (!_wallets.containsKey(_activeWalletId)) {
      _activeWalletId = _wallets.keys.first as String;
    }
    if (_categories.isEmpty) {
      await _categories.addAll(['Food', 'Transport', 'Shopping', 'Other']);
    }
    for (final k in _state.keys.toList()) {
      final key = k.toString();
      if (key.startsWith('labels_') ||
          key.startsWith('incomeReceived_') ||
          k.toString().startsWith('payHistory_') ||
          key.startsWith('catType_') ||
          key.startsWith('walletCur_') ||
          key == 'subscriptionIds') {
        await _state.delete(k);
      }
    }
    if (data['extras'] is Map) {
      for (final entry in (data['extras'] as Map).entries) {
        await _state.put(entry.key, entry.value);
      }
    }
    if (data['debts'] != null && Hive.isBoxOpen('debts')) {
      await Hive.box('debts').put('items', data['debts']);
    }
    if (data['rentCheques'] is Map && Hive.isBoxOpen('rent_cheques')) {
      await Hive.box('rent_cheques')
          .put('annualRent', data['rentCheques']['annualRent'] ?? 0);
      await Hive.box('rent_cheques')
          .put('cheques', data['rentCheques']['cheques'] ?? []);
    }
    if (data['remittances'] != null && Hive.isBoxOpen('remittances')) {
      if (data['creditCards'] != null && Hive.isBoxOpen('app_settings')) {
        await Hive.box('app_settings').put('creditCards', data['creditCards']);
      }
      if (data['categoryIcons'] is Map) {
        await _categoryIcons.clear();
        for (final entry in (data['categoryIcons'] as Map).entries) {
          await _categoryIcons.put(entry.key.toString(), entry.value as int);
        }
      }
      if (data['activeWalletId'] is String &&
          _wallets.containsKey(data['activeWalletId'])) {
        _activeWalletId = data['activeWalletId'] as String;
        await _state.put('activeWalletId', _activeWalletId);
      }
      await Hive.box('remittances').put('items', data['remittances']);
    }
    notifyListeners();
  }
}
