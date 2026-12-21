import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/local_db.dart';
import '../utils/formatters.dart';
import 'add_recurring_screen.dart';
import 'add_income_screen.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

class RecurringScreen extends StatefulWidget {
  const RecurringScreen({super.key});

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {}); // Rebuild to update the FAB label
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();

    return Scaffold(
      appBar: AppBar(
        title: Text(S.of(context, 'incomeBills')),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: S.of(context, 'income')),
            Tab(text: S.of(context, 'bills'))
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildIncomeTab(context, db),
          _buildBillsTab(context, db),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final isIncomeTab = _tabController.index == 0;
          Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      AddRecurringScreen(initialIsIncome: isIncomeTab)));
        },
        icon: const Icon(Icons.add),
        label: Text(_tabController.index == 0
            ? S.of(context, 'addIncome')
            : S.of(context, 'addBill')),
      ),
    );
  }

  // --- INCOME TAB ---
  Widget _buildIncomeTab(BuildContext context, LocalDb db) {
    final recurringIncomes =
        db.allRecurringItems().where((i) => i.isIncome).toList();
    final manualIncomes = db.allIncomes();

    if (recurringIncomes.isEmpty && manualIncomes.isEmpty) {
      return _emptyState(
        icon: Icons.account_balance_wallet,
        title: S.of(context, 'noIncomeYet'),
        subtitle: S.of(context, 'noIncomeSub'),
        buttonLabel: S.of(context, 'addIncome'),
        onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    const AddRecurringScreen(initialIsIncome: true))),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (recurringIncomes.isNotEmpty) ...[
          Text(S.of(context, 'recurringIncomeTitle'),
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 8),
          ...recurringIncomes.map((item) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                      backgroundColor: Colors.green.withAlpha(30),
                      child: const Icon(Icons.arrow_downward,
                          color: Colors.green)),
                  title: Text(item.description,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      '${S.of(context, item.frequency.toLowerCase())} (${S.of(context, 'day')} ${item.triggerDay})'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('AED ${formatMoney(item.amount)}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green)),
                      IconButton(
                          icon: const Icon(Icons.edit,
                              size: 20, color: Colors.blue),
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      AddRecurringScreen(existingItem: item)))),
                      IconButton(
                          icon: const Icon(Icons.delete,
                              size: 20, color: Colors.grey),
                          onPressed: () => db.deleteRecurringItem(item.id)),
                    ],
                  ),
                ),
              )),
          const SizedBox(height: 16),
        ],
        if (manualIncomes.isNotEmpty) ...[
          Text(S.of(context, 'incomeHistory'),
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 8),
          ...manualIncomes.map((income) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                      backgroundColor: Colors.green.withAlpha(30),
                      child: const Icon(Icons.account_balance_wallet,
                          color: Colors.green)),
                  title: Text(income.source,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle:
                      Text(DateFormat('MMM dd, yyyy').format(income.date)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('AED ${formatMoney(income.amount)}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green)),
                      IconButton(
                          icon: const Icon(Icons.edit,
                              size: 20, color: Colors.blue),
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      AddIncomeScreen(income: income)))),
                      IconButton(
                          icon: const Icon(Icons.delete,
                              size: 20, color: Colors.grey),
                          onPressed: () => db.deleteIncome(income.id)),
                    ],
                  ),
                ),
              )),
        ]
      ],
    );
  }

  // --- BILLS TAB ---
  Widget _buildBillsTab(BuildContext context, LocalDb db) {
    final bills = db.allRecurringItems().where((i) => !i.isIncome).toList();

    if (bills.isEmpty) {
      return _emptyState(
        icon: Icons.receipt_long,
        title: S.of(context, 'noBillsYet'),
        subtitle: S.of(context, 'noBillsSub'),
        buttonLabel: S.of(context, 'addBill'),
        onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    const AddRecurringScreen(initialIsIncome: false))),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: bills.length,
      itemBuilder: (context, i) {
        final item = bills[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          color: item.isPaid ? Colors.green.withAlpha(10) : null,
          child: ListTile(
            // Reverted to Checkbox instead of the Chip
            leading: Checkbox(
                value: item.isPaid,
                onChanged: (val) => db.togglePaidStatus(item)),
            title: Text(item.description,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    decoration:
                        item.isPaid ? TextDecoration.lineThrough : null)),
            subtitle: Text(
                '${S.of(context, item.frequency.toLowerCase())} (${S.of(context, 'day')} ${item.triggerDay})'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('AED ${formatMoney(item.amount)}',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: item.isPaid ? Colors.grey : Colors.red)),
                IconButton(
                    icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                AddRecurringScreen(existingItem: item)))),
                IconButton(
                    icon:
                        const Icon(Icons.delete, size: 20, color: Colors.grey),
                    onPressed: () => db.deleteRecurringItem(item.id)),
              ],
            ),
            onTap: () => db.togglePaidStatus(item),
          ),
        );
      },
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 80,
                color: Theme.of(context).colorScheme.primary.withAlpha(100)),
            const SizedBox(height: 16),
            Text(title,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.add),
              label: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}
