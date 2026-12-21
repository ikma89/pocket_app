import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/local_db.dart';
import '../services/settings_provider.dart';
import '../models/expense.dart';
import '../widgets/expense_tile.dart';
import '../utils/formatters.dart';
import '../utils/strings.dart';
import 'add_expense_screen.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'All';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();

    List<Expense> expenses = db.allExpenses();
    if (_searchQuery.isNotEmpty) {
      expenses = expenses
          .where((e) =>
              e.note.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              e.category.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }
    if (_selectedCategory != 'All') {
      expenses =
          expenses.where((e) => e.category == _selectedCategory).toList();
    }

    final total = expenses.fold(0.0, (s, e) => s + e.amount);

    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'allExpenses'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: S.of(context, 'searchExpenses'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        })
                    : null,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildFilterChip(context, 'All'),
                ...db.categories.map((cat) => _buildFilterChip(context, cat)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            color: Theme.of(context).colorScheme.primaryContainer.withAlpha(40),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${expenses.length} ${S.of(context, 'transactions')}'),
                Text('AED ${formatMoney(total)}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
          ),
          Expanded(
            child: expenses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long,
                            size: 80,
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withAlpha(100)),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isEmpty && _selectedCategory == 'All'
                              ? S.of(context, 'noExpensesYet')
                              : S.of(context, 'noMatchingExpenses'),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _searchQuery.isEmpty && _selectedCategory == 'All'
                              ? S.of(context, 'tapPlusFirst')
                              : S.of(context, 'tryAdjustSearch'),
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    itemCount: expenses.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final e = expenses[i];
                      return Dismissible(
                        key: Key(e.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: Colors.red,
                          child: const Icon(Icons.delete,
                              color: Colors.white, size: 30),
                        ),
                        confirmDismiss: (direction) async {
                          return await showDialog(
                            context: context,
                            builder: (BuildContext context) {
                              return AlertDialog(
                                title: Text(S.of(context, 'deleteExpense')),
                                content: Text(
                                    'Are you sure you want to delete this ${e.note.isEmpty ? e.category : e.note} expense?'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(false),
                                    child: Text(S.of(context, 'cancel')),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                        backgroundColor: Colors.red),
                                    onPressed: () {
                                      if (context
                                          .read<SettingsProvider>()
                                          .isHapticsEnabled) {
                                        HapticFeedback.mediumImpact();
                                      }
                                      Navigator.of(context).pop(true);
                                    },
                                    child: Text(S.of(context, 'delete')),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                        onDismissed: (direction) {
                          db.deleteExpense(e.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(S.of(context, 'expenseDeleted'))),
                          );
                        },
                        child: ExpenseTile(
                          expense: e,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => AddExpenseScreen(expense: e)),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      // UPDATED: Only the manual "Add" button remains
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AddExpenseScreen())),
        icon: const Icon(Icons.add),
        label: Text(S.of(context, 'addExpense')),
      ),
    );
  }

  Widget _buildFilterChip(BuildContext context, String label) {
    final isSelected = _selectedCategory == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label == 'All'
            ? S.of(context, 'all')
            : S.category(context.watch<SettingsProvider>().isArabic, label)),
        selected: isSelected,
        onSelected: (val) {
          if (context.read<SettingsProvider>().isHapticsEnabled) {
            HapticFeedback.selectionClick();
          }
          setState(() => _selectedCategory = label);
        },
      ),
    );
  }
}
