import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/recurring_item.dart';
import '../services/local_db.dart';
import '../services/notification_service.dart';
import '../utils/formatters.dart';

class AddRecurringScreen extends StatefulWidget {
  final RecurringItem? existingItem;
  final bool initialIsIncome;

  const AddRecurringScreen(
      {super.key, this.existingItem, this.initialIsIncome = false});

  @override
  State<AddRecurringScreen> createState() => _AddRecurringScreenState();
}

class _AddRecurringScreenState extends State<AddRecurringScreen> {
  final _formKey = GlobalKey<FormState>();

  final _descCtrl = TextEditingController();
  final _principalCtrl = TextEditingController();
  final _interestCtrl = TextEditingController(text: '0');
  final _countCtrl = TextEditingController();

  late bool _isIncome;
  String _frequency = 'Monthly';
  bool _isInstallment = false;
  bool _autoRecord = false;

  DateTime _startDate = DateTime.now();
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _isIncome = widget.initialIsIncome;

    if (widget.existingItem != null) {
      final item = widget.existingItem!;
      _descCtrl.text = item.description;
      _principalCtrl.text =
          item.principal?.toStringAsFixed(2) ?? item.amount.toStringAsFixed(2);
      _interestCtrl.text = item.interestRate?.toStringAsFixed(2) ?? '0';
      _countCtrl.text = item.paymentCount?.toString() ?? '';

      _isIncome = item.isIncome;
      _frequency = item.frequency;
      _isInstallment = item.paymentCount != null;
      _autoRecord = item.autoRecord;
      _startDate = item.startDate ?? DateTime.now();
      _endDate = item.endDate;
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final desc = _descCtrl.text.trim();
    final principal = double.tryParse(_principalCtrl.text) ?? 0;
    final interest = double.tryParse(_interestCtrl.text) ?? 0;
    int count = int.tryParse(_countCtrl.text) ?? 1;
    if (count < 1) count = 1;

    final totalAmount = principal + (principal * (interest / 100));
    final monthlyAmount = _isInstallment ? (totalAmount / count) : principal;
    final calculatedEndDate =
        DateTime(_startDate.year, _startDate.month + count - 1, _startDate.day);

    final db = context.read<LocalDb>();
    final newItem = RecurringItem(
      id: widget.existingItem?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      description: desc,
      amount: _isInstallment ? monthlyAmount : principal,
      isIncome: _isIncome,
      frequency: _frequency,
      isPaid: widget.existingItem?.isPaid ?? false,
      triggerDay: _isInstallment ? _startDate.day : _startDate.day,
      startDate: _isInstallment ? _startDate : _startDate,
      principal: _isInstallment ? principal : null,
      interestRate: _isInstallment ? interest : null,
      paymentCount: _isInstallment ? count : null,
      totalAmount: _isInstallment ? totalAmount : null,
      endDate: _isInstallment ? calculatedEndDate : _endDate,
      paymentsMade: widget.existingItem?.paymentsMade ?? 0,
      autoRecord: _autoRecord,
      walletId: db.activeWalletId, // NEW: Saves to active wallet
    );

    if (widget.existingItem == null) {
      db.addRecurringItem(newItem);
    } else {
      db.updateRecurringItem(newItem);
    }
    NotificationService.scheduleRecurringItem(newItem);
    Navigator.pop(context);
  }

  @override
  @override
  void dispose() {
    _descCtrl.dispose();
    _principalCtrl.dispose();
    _interestCtrl.dispose();
    _countCtrl.dispose();
    super.dispose();
  }

  Widget build(BuildContext context) {
    final principal = double.tryParse(_principalCtrl.text) ?? 0;
    final interest = double.tryParse(_interestCtrl.text) ?? 0;
    int count = int.tryParse(_countCtrl.text) ?? 1;
    if (count < 1) count = 1;
    final totalAmount = principal + (principal * (interest / 100));
    final monthlyAmount = _isInstallment ? (totalAmount / count) : principal;
    final calculatedEndDate =
        DateTime(_startDate.year, _startDate.month + count - 1, _startDate.day);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingItem == null
            ? 'Add ${_isIncome ? 'Income' : 'Bill'}'
            : 'Edit ${_isIncome ? 'Income' : 'Bill'}'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _descCtrl,
                decoration: InputDecoration(
                    labelText: _isIncome
                        ? 'Source (e.g. Salary)'
                        : 'Description (e.g. Rent)',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.description)),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 20),
              if (!_isIncome) ...[
                SwitchListTile(
                  title: const Text('Is this an installment or loan?',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle:
                      const Text('Calculate interest and monthly payments'),
                  value: _isInstallment,
                  onChanged: (val) => setState(() => _isInstallment = val),
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 8),
              ],
              if (!_isInstallment) ...[
                TextFormField(
                  controller: _principalCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Amount',
                      prefixText: 'AED ',
                      border: OutlineInputBorder()),
                  onChanged: (_) => setState(() {}),
                  validator: (v) => double.tryParse(v ?? '') == null
                      ? 'Invalid amount'
                      : null,
                ),
                const SizedBox(height: 20),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                        context: context,
                        initialDate: _startDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030));
                    if (picked != null) setState(() => _startDate = picked);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Date / Start Date',
                        suffixIcon: Icon(Icons.calendar_today)),
                    child: Text(DateFormat('MMM dd, yyyy').format(_startDate)),
                  ),
                ),
                const SizedBox(height: 20),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                        context: context,
                        initialDate: _endDate ??
                            DateTime.now().add(const Duration(days: 365)),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2040));
                    if (picked != null) setState(() => _endDate = picked);
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      labelText: 'End Date (Optional)',
                      suffixIcon: _endDate != null
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(() => _endDate = null))
                          : const Icon(Icons.calendar_today),
                    ),
                    child: Text(_endDate == null
                        ? 'No End Date'
                        : DateFormat('MMM dd, yyyy').format(_endDate!)),
                  ),
                ),
              ] else ...[
                TextFormField(
                  controller: _principalCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Base Amount (Principal)',
                      prefixText: 'AED ',
                      border: OutlineInputBorder()),
                  onChanged: (_) => setState(() {}),
                  validator: (v) => double.tryParse(v ?? '') == null
                      ? 'Invalid amount'
                      : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _interestCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Interest',
                            suffixText: '%',
                            border: OutlineInputBorder()),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _countCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Payments',
                            suffixText: 'mo',
                            border: OutlineInputBorder()),
                        onChanged: (_) => setState(() {}),
                        validator: (v) =>
                            int.tryParse(v ?? '') == null || int.parse(v!) < 1
                                ? 'Invalid'
                                : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                        context: context,
                        initialDate: _startDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030));
                    if (picked != null) setState(() => _startDate = picked);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                        labelText: 'Start Date',
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.calendar_today)),
                    child: Text(DateFormat('MMM dd, yyyy').format(_startDate)),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      _row(context, 'Total to Pay',
                          'AED ${formatMoney(totalAmount)}'),
                      const SizedBox(height: 4),
                      _row(context, 'Monthly Payment',
                          'AED ${formatMoney(monthlyAmount)}',
                          isBold: true),
                      const SizedBox(height: 4),
                      _row(context, 'Ends on',
                          DateFormat('MMM yyyy').format(calculatedEndDate)),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _frequency,
                decoration: const InputDecoration(
                    labelText: 'Frequency', border: OutlineInputBorder()),
                items: ['Monthly', 'Weekly', 'Yearly']
                    .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                    .toList(),
                onChanged: (val) => setState(() => _frequency = val!),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: Text(
                    _isIncome ? 'Auto-record received?' : 'Auto-record paid?',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text(
                    _isIncome
                        ? 'Automatically logs as income on the due date.'
                        : 'Automatically marks as paid on the due date.',
                    style: const TextStyle(fontSize: 12)),
                value: _autoRecord,
                onChanged: (val) => setState(() => _autoRecord = val),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _save,
                  child: Text('Save ${_isIncome ? 'Income' : 'Bill'}',
                      style: const TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value,
      {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        Text(value,
            style: TextStyle(
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
      ],
    );
  }
}
