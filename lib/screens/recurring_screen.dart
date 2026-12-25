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
                      isIncomeTab ? const AddIncomeScreen() : const AddRecurringScreen(initialIsIncome: false)));
        },
        icon: const Icon(Icons.add),
        label: Text(_tabController.index == 0
            ? S.of(context, 'addIncome')
            : S.of(context, 'addBill')),
      ),
    );
  }

  Future<void> _tapHistoryIncome(
      BuildContext context, LocalDb db, dynamic income) async {
    final ar = context.read<SettingsProvider>().isArabic;
    final wasReceived = db.isIncomeReceived(income);
    await db.toggleIncomeReceived(income);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(SnackBar(persist: false, duration: const Duration(milliseconds: 1500),
      content: Text(
          '${S.tr(ar, wasReceived ? 'logUndone' : 'markedReceived')} ${income.source}'),
      action: SnackBarAction(
          label: S.tr(ar, 'undo'),
          onPressed: () => db.toggleIncomeReceived(income)),
    ));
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
                    const AddIncomeScreen())),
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
                margin: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => db.togglePaidStatus(item),
                  onLongPress: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddRecurringScreen(existingItem: item))),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      CircleAvatar(radius: 24, backgroundColor: Colors.green,
                          child: Text(item.description.isEmpty ? '?' : item.description[0].toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(item.description, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 2),
                        Text('${S.of(context, item.frequency.toLowerCase())} - ${S.of(context, 'day')} ${item.triggerDay}',
                            style: const TextStyle(color: Colors.grey, fontSize: 13)),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text('\u20C3 ${formatMoney(item.amount)}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.green)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: (item.isPaid ? Colors.green : Colors.orange).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                          child: Text(S.of(context, item.isPaid ? 'received' : 'pending'),
                              style: TextStyle(color: item.isPaid ? Colors.green : Colors.orange, fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ]),
                    ]),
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
                margin: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _tapHistoryIncome(context, db, income),
                  onLongPress: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddIncomeScreen(income: income))),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      CircleAvatar(radius: 24, backgroundColor: Colors.green,
                          child: Text(income.source.isEmpty ? '?' : income.source[0].toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(income.source, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 2),
                        Text(DateFormat('MMM dd, yyyy').format(income.date),
                            style: const TextStyle(color: Colors.grey, fontSize: 13)),
                        Text(S.of(context, db.isIncomeReceived(income) ? 'tapToUndo' : 'tapToMarkReceived'),
                            style: TextStyle(color: db.isIncomeReceived(income) ? Colors.green : Colors.orange, fontSize: 12, fontWeight: FontWeight.bold)),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text('\u20C3 ${formatMoney(income.amount)}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.green)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: (db.isIncomeReceived(income) ? Colors.green : Colors.orange).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                          child: Text(S.of(context, db.isIncomeReceived(income) ? 'received' : 'pending'),
                              style: TextStyle(color: db.isIncomeReceived(income) ? Colors.green : Colors.orange, fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ]),
                    ]),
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
        final color = _providerColor(item.description);
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => db.togglePaidStatus(item),
            onLongPress: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddRecurringScreen(existingItem: item))),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                CircleAvatar(radius: 24, backgroundColor: color,
                    child: Text(item.description.isEmpty ? '?' : item.description[0].toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.description, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16,
                          decoration: item.isPaid ? TextDecoration.lineThrough : null)),
                  const SizedBox(height: 2),
                  Text('${S.of(context, item.frequency.toLowerCase())} • ${S.of(context, 'day')} ${item.triggerDay}',
                      style: const TextStyle(color: Colors.grey, fontSize: 13)),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('\u20C3 ${formatMoney(item.amount)}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (item.isPaid ? Colors.green : Colors.red).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(S.of(context, item.isPaid ? 'paid' : 'unpaid'),
                        style: TextStyle(color: item.isPaid ? Colors.green : Colors.red, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ]),
              ]),
            ),
          ),
        );
      },
    );
  }


  Color _providerColor(String name) {
    final n = name.toLowerCase();
    if (n.contains('dewa')) return const Color(0xFF007A3D);
    if (n.contains('taqa')) return const Color(0xFF005EB8);
    if (n.contains('sewa')) return const Color(0xFF009444);
    if (n.contains('etihad')) return const Color(0xFF00A651);
    if (n.contains('e&') || n.contains('etisalat')) return const Color(0xFFE4002B);
    if (n.contains('du')) return const Color(0xFF00B2A9);
    if (n.contains('empower')) return const Color(0xFFED8B00);
    if (n.contains('emicool')) return const Color(0xFF00A9CE);
    if (n.contains('salik')) return const Color(0xFF6CACE4);
    if (n.contains('darb')) return const Color(0xFF007A87);
    if (n.contains('netflix')) return const Color(0xFFE50914);
    if (n.contains('spotify')) return const Color(0xFF1DB954);
    if (n.contains('rent')) return const Color(0xFF8E6B00);
    if (n.contains('school')) return const Color(0xFF5B4CAD);
    return const Color(0xFF0F766E);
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
