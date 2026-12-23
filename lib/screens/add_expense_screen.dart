import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/local_db.dart';
import '../services/settings_provider.dart';
import '../models/expense.dart';
import '../utils/strings.dart';

class AddExpenseScreen extends StatefulWidget {
  final Expense? expense;
  final double? initialAmount;
  final String? initialNote;
  final String? initialCategory;

  const AddExpenseScreen({
    super.key,
    this.expense,
    this.initialAmount,
    this.initialNote,
    this.initialCategory,
  });

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _labelsCtrl = TextEditingController();

  String _category = 'Food';
  DateTime _date = DateTime.now();
  bool _countNextCycle = false;

  @override
  void initState() {
    super.initState();
    if (widget.expense != null) {
      _amountCtrl.text = widget.expense!.amount.toStringAsFixed(2);
      _noteCtrl.text = widget.expense!.note;
      _labelsCtrl.text =
          context.read<LocalDb>().labelsFor(widget.expense!.id).join(', ');
      _category = widget.expense!.category;
      _date = widget.expense!.date;
      _countNextCycle = widget.expense!.countNextCycle;
    } else {
      if (widget.initialAmount != null && widget.initialAmount! > 0) {
        _amountCtrl.text = widget.initialAmount!.toStringAsFixed(2);
      }
      if (widget.initialNote != null && widget.initialNote!.isNotEmpty) {
        _noteCtrl.text = widget.initialNote!;
      }
      if (widget.initialCategory != null) {
        _category = widget.initialCategory!;
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save() {
    if (!(_formKey.currentState!.validate())) return;

    if (context.read<SettingsProvider>().isHapticsEnabled) {
      HapticFeedback.lightImpact();
    }

    final db = context.read<LocalDb>();
    final id =
        widget.expense?.id ?? DateTime.now().millisecondsSinceEpoch.toString();

    final newExpense = Expense(
      id: id,
      amount: double.parse(_amountCtrl.text),
      category: _category,
      note: _noteCtrl.text.trim(),
      date: _date,
      walletId: db.activeWalletId, // NEW: Saves to active wallet
      countNextCycle: _countNextCycle,
    );

    if (widget.expense == null) {
      db.addExpense(newExpense);
      db.setLabels(
          newExpense.id,
          _labelsCtrl.text
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList());
    } else {
      db.updateExpense(newExpense);
      db.setLabels(
          newExpense.id,
          _labelsCtrl.text
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList());
    }

    Navigator.pop(context);
  }

  void _delete() {
    if (context.read<SettingsProvider>().isHapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    final db = context.read<LocalDb>();
    db.deleteExpense(widget.expense!.id);
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _labelsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.expense == null
            ? S.of(context, 'addExpense')
            : S.of(context, 'editExpense')),
        actions: widget.expense != null
            ? [
                IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: _delete)
              ]
            : const [],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.of(context, 'amount'),
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      prefixText: 'AED ', border: OutlineInputBorder()),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    if (n == null || n <= 0) return 'Enter a valid amount';
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                Text(S.of(context, 'category'),
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration:
                      const InputDecoration(border: OutlineInputBorder()),
                  items: context
                      .read<LocalDb>()
                      .categories
                      .map((c) => DropdownMenuItem(
                          value: c,
                          child: Text(S.category(
                              context.watch<SettingsProvider>().isArabic, c))))
                      .toList(),
                  onChanged: (v) => setState(() => _category = v!),
                ),
                const SizedBox(height: 20),
                Text(S.of(context, 'date'),
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.calendar_today)),
                    child: Text(DateFormat('MMM dd, yyyy').format(_date)),
                  ),
                ),
                const SizedBox(height: 20),
                Text(S.of(context, 'noteOptional'),
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _noteCtrl,
                  decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      hintText: S.of(context, 'noteExample')),
                  maxLines: 2,
                ),
                const SizedBox(height: 20),
                Text(S.of(context, 'labels'),
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _labelsCtrl,
                  decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      hintText: S.of(context, 'labelsHint'),
                      prefixIcon: const Icon(Icons.label_outline)),
                ),
                SwitchListTile(
                  title: Text(S.of(context, 'countNextCycle'),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: Text(S.of(context, 'billsPaidEarly')),
                  value: _countNextCycle,
                  onChanged: (val) => setState(() => _countNextCycle = val),
                  contentPadding: EdgeInsets.zero,
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _save,
                    child: Text(S.of(context, 'saveExpense'),
                        style: const TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
