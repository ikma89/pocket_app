import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../services/local_db.dart';
import '../models/reminder.dart';
import '../models/recurring_item.dart';
import '../models/expense.dart';
import '../models/income.dart';
import '../utils/formatters.dart';
import '../utils/strings.dart';
import '../services/settings_provider.dart';
import '../services/notification_service.dart';
import 'bill_detail_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  bool _isMonthView = false;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  @override
  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();

    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'calendarReminders'))),
      body: Column(
        children: [
          TableCalendar(
            locale: context.watch<SettingsProvider>().language,
            firstDay: DateTime.utc(2020, 10, 16),
            startingDayOfWeek: StartingDayOfWeek.monday,
            lastDay: DateTime.utc(2030, 3, 14),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            availableGestures: AvailableGestures.none,
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
                _isMonthView = false;
              });
            },
            onPageChanged: (focusedDay) {
              setState(() {
                _focusedDay = focusedDay;
                _selectedDay = focusedDay;
              });
            },
            eventLoader: (day) {
              final expenses = db
                  .allExpenses()
                  .where((e) => isSameDay(e.date, day))
                  .toList();
              final reminders = db.getRemindersForDay(day);
              final recurring = db.getRecurringItemsForDay(day);
              return [...expenses, ...reminders, ...recurring];
            },
            rowHeight: 44,
            headerStyle: const HeaderStyle(
                formatButtonVisible: false, titleCentered: true),
            calendarStyle: CalendarStyle(
              markersMaxCount: 1,
              markerSize: 9,
              markersAlignment: Alignment.bottomCenter,
              markerDecoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Theme.of(context).colorScheme.primary, width: 2)),
              todayDecoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.35),
                  shape: BoxShape.circle),
              selectedDecoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle),
            ),
          ),
          const Divider(height: 1),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Theme.of(context)
                .colorScheme
                .surfaceContainerHighest
                .withAlpha(50),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isMonthView
                      ? '${S.of(context, 'overviewFor')} ${DateFormat('MMMM yyyy', context.watch<SettingsProvider>().language).format(_focusedDay)}'
                      : '${S.of(context, 'eventsFor')} ${DateFormat('MMM dd, yyyy', context.watch<SettingsProvider>().language).format(_selectedDay ?? _focusedDay)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _isMonthView = !_isMonthView;
                    });
                  },
                  icon: Icon(_isMonthView ? Icons.view_day : Icons.view_list),
                  label: Text(_isMonthView
                      ? S.of(context, 'dayView')
                      : S.of(context, 'monthOverview')),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isMonthView
                ? _buildMonthOverview(db)
                : _buildDayView(db, _selectedDay ?? _focusedDay),
          ),
        ],
      ),
      // UPDATED: Only the reminder button is here now
      floatingActionButton: FloatingActionButton(
        heroTag: 'addReminder',
        onPressed: () => _showAddReminderDialog(context, db),
        child: const Icon(Icons.add_alarm),
      ),
    );
  }

  // --- DAY VIEW ---
  Widget _buildDayView(LocalDb db, DateTime day) {
    final expenses =
        db.allExpenses().where((e) => isSameDay(e.date, day)).toList();
    final incomes =
        db.allIncomes().where((i) => isSameDay(i.date, day)).toList();
    final reminders = db.getRemindersForDay(day);
    final recurring = db.getRecurringItemsForDay(day);

    if (expenses.isEmpty &&
        incomes.isEmpty &&
        reminders.isEmpty &&
        recurring.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_available,
                size: 60,
                color: Theme.of(context).colorScheme.primary.withAlpha(100)),
            const SizedBox(height: 16),
            Text(
                '${S.of(context, 'nothingScheduled')} ${DateFormat('MMM dd', context.watch<SettingsProvider>().language).format(day)}',
                style: const TextStyle(color: Colors.grey, fontSize: 16)),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        if (recurring.isNotEmpty) ...[
          _sectionTitle(S.of(context, 'billsRecurring'), Colors.orange),
          ...recurring.map((r) => Card(
                color: Colors.orange.withAlpha(10),
                child: ListTile(
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => BillDetailScreen(item: r))),
                  leading: Icon(
                      r.isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                      color: r.isIncome ? Colors.green : Colors.orange),
                  title: Text(r.description,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(r.frequency),
                  trailing: Text('\u20C3 ${formatMoney(r.amount)}',
                      style: TextStyle(
                          color: r.isIncome ? Colors.green : Colors.orange,
                          fontWeight: FontWeight.bold)),
                ),
              )),
          const SizedBox(height: 16),
        ],
        if (expenses.isNotEmpty) ...[
          _sectionTitle(S.of(context, 'expenses'), Colors.red),
          ...expenses.map((e) => Card(
                child: ListTile(
                  leading: const Icon(Icons.receipt, color: Colors.red),
                  title: Text(e.note.isEmpty ? e.category : e.note),
                  trailing: Text('\u20C3 ${formatMoney(e.amount)}',
                      style: const TextStyle(
                          color: Colors.red, fontWeight: FontWeight.bold)),
                ),
              )),
          const SizedBox(height: 16),
        ],
        if (incomes.isNotEmpty) ...[
          _sectionTitle(S.of(context, 'income'), Colors.green),
          ...incomes.map((i) => Card(
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet,
                      color: Colors.green),
                  title: Text(i.source),
                  trailing: Text('\u20C3 ${formatMoney(i.amount)}',
                      style: const TextStyle(
                          color: Colors.green, fontWeight: FontWeight.bold)),
                ),
              )),
          const SizedBox(height: 16),
        ],
        if (reminders.isNotEmpty) ...[
          _sectionTitle(S.of(context, 'reminders'), Colors.blue),
          ...reminders.map((r) => Card(
                color: Colors.blue.withAlpha(10),
                child: ListTile(
                  leading: const Icon(Icons.alarm, color: Colors.blue),
                  title: Text(r.title),
                  subtitle: Text(DateFormat('hh:mm a').format(r.dateTime)),
                  trailing: IconButton(
                      icon:
                          const Icon(Icons.delete, color: Colors.red, size: 20),
                      onPressed: () => db.deleteReminder(r.id)),
                ),
              )),
        ]
      ],
    );
  }

  // --- MONTH OVERVIEW (Accordions) ---
  Widget _buildMonthOverview(LocalDb db) {
    final int daysInMonth =
        DateUtils.getDaysInMonth(_focusedDay.year, _focusedDay.month);

    final List<RecurringItem> monthBills = [];
    final List<RecurringItem> monthRecurringIncome = [];

    for (var item in db.allRecurringItems()) {
      if (item.endDate != null &&
          item.endDate!
              .isBefore(DateTime(_focusedDay.year, _focusedDay.month, 1)))
        continue;
      if (item.paymentCount != null && item.paymentsMade >= item.paymentCount!)
        continue;

      int targetDay = item.triggerDay;
      if (targetDay > daysInMonth) targetDay = daysInMonth;

      if (item.isIncome) {
        monthRecurringIncome.add(item);
      } else {
        monthBills.add(item);
      }
    }

    final monthExpenses = db.getExpensesForMonth(_focusedDay);
    final monthManualIncomes = db.getIncomesForMonth(_focusedDay);

    final monthReminders = db
        .allReminders()
        .where((r) =>
            r.dateTime.year == _focusedDay.year &&
            r.dateTime.month == _focusedDay.month)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildAccordion(
          title: S.of(context, 'upcomingBills'),
          count: monthBills.length,
          icon: Icons.receipt_long,
          color: Colors.orange,
          children: monthBills
              .map((b) => ListTile(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => BillDetailScreen(item: b))),
                    title: Text(b.description,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        '${S.of(context, 'day')} ${b.triggerDay} • ${S.tr(context.read<SettingsProvider>().isArabic, b.frequency.toLowerCase())}'),
                    trailing: Text('\u20C3 ${formatMoney(b.amount)}',
                        style: const TextStyle(
                            color: Colors.orange, fontWeight: FontWeight.bold)),
                  ))
              .toList(),
        ),
        _buildAccordion(
          title: S.of(context, 'dailyExpenses'),
          count: monthExpenses.length,
          icon: Icons.shopping_bag,
          color: Colors.red,
          children: monthExpenses
              .map((e) => ListTile(
                    title: Text(e.note.isEmpty ? e.category : e.note,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(DateFormat('MMM dd').format(e.date)),
                    trailing: Text('\u20C3 ${formatMoney(e.amount)}',
                        style: const TextStyle(
                            color: Colors.red, fontWeight: FontWeight.bold)),
                  ))
              .toList(),
        ),
        _buildAccordion(
          title: S.of(context, 'incomeSalary'),
          count: monthManualIncomes.length + monthRecurringIncome.length,
          icon: Icons.account_balance_wallet,
          color: Colors.green,
          children: [
            ...monthManualIncomes.map((i) => ListTile(
                  title: Text(i.source,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(DateFormat('MMM dd').format(i.date)),
                  trailing: Text('\u20C3 ${formatMoney(i.amount)}',
                      style: const TextStyle(
                          color: Colors.green, fontWeight: FontWeight.bold)),
                )),
            ...monthRecurringIncome.map((i) => ListTile(
                  title: Text(i.description,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      '${S.of(context, 'recurring')} • ${S.of(context, 'day')} ${i.triggerDay}'),
                  trailing: Text('\u20C3 ${formatMoney(i.amount)}',
                      style: const TextStyle(
                          color: Colors.green, fontWeight: FontWeight.bold)),
                )),
          ],
        ),
        _buildAccordion(
          title: S.of(context, 'reminders'),
          count: monthReminders.length,
          icon: Icons.alarm,
          color: Colors.blue,
          children: monthReminders
              .map((r) => ListTile(
                    title: Text(r.title,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle:
                        Text(DateFormat('MMM dd • hh:mm a').format(r.dateTime)),
                    trailing: IconButton(
                        icon: const Icon(Icons.delete,
                            color: Colors.red, size: 20),
                        onPressed: () => db.deleteReminder(r.id)),
                  ))
              .toList(),
        ),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildAccordion({
    required String title,
    required int count,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        leading: CircleAvatar(
          backgroundColor: color.withAlpha(30),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('$count ${S.of(context, 'items')}'),
        children: children.isEmpty
            ? [
                Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(S.of(context, 'noneThisMonth'),
                        style: const TextStyle(color: Colors.grey)))
              ]
            : children,
      ),
    );
  }

  Widget _sectionTitle(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 8),
      child: Text(title,
          style: TextStyle(fontWeight: FontWeight.bold, color: color)),
    );
  }

  void _showAddReminderDialog(BuildContext context, LocalDb db) {
    final titleCtrl = TextEditingController();
    TimeOfDay selectedTime = TimeOfDay.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(S.of(context, 'addReminder')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                          labelText: S.of(context, 'whatReminder'))),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () async {
                      final time = await showTimePicker(
                          context: context, initialTime: selectedTime);
                      if (time != null) setState(() => selectedTime = time);
                    },
                    child: InputDecorator(
                        decoration:
                            InputDecoration(labelText: S.of(context, 'time')),
                        child: Text(selectedTime.format(context))),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(S.of(context, 'cancel'))),
              FilledButton(
                onPressed: () {
                  final title = titleCtrl.text.trim();
                  if (title.isNotEmpty && _selectedDay != null) {
                    final dt = DateTime(
                        _selectedDay!.year,
                        _selectedDay!.month,
                        _selectedDay!.day,
                        selectedTime.hour,
                        selectedTime.minute);
                    db.addReminder(Reminder(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        title: title,
                        dateTime: dt));
                  }
                  Navigator.pop(context);
                },
                child: Text(S.of(context, 'save')),
              ),
            ],
          );
        },
      ),
    );
  }
}
