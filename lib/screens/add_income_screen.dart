import 'package:flutter/material.dart';
import '../utils/formatters.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/local_db.dart';
import '../services/settings_provider.dart';
import '../models/income.dart';
import '../utils/strings.dart';

class AddIncomeScreen extends StatefulWidget {
  final Income? income;

  const AddIncomeScreen({super.key, this.income});

  @override
  State<AddIncomeScreen> createState() => _AddIncomeScreenState();
}

class _AddIncomeScreenState extends State<AddIncomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _sourceCtrl = TextEditingController();

  DateTime _date = DateTime.now();
  bool _isRecurring = false;
  bool _countNextCycle = false;
  String _frequency = 'Monthly';
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    if (widget.income != null) {
      _amountCtrl.text = widget.income!.amount.toStringAsFixed(2);
      _sourceCtrl.text = widget.income!.source;
      _date = widget.income!.date;
      _isRecurring = widget.income!.isRecurring;
      _countNextCycle = widget.income!.countNextCycle;
      _frequency = widget.income!.frequency;
      _endDate = widget.income!.endDate;
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    if (context.read<SettingsProvider>().isHapticsEnabled) {
      HapticFeedback.lightImpact();
    }

    final db = context.read<LocalDb>();
    final newIncome = Income(
      id: widget.income?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      amount: double.parse(_amountCtrl.text),
      source: _sourceCtrl.text.trim(),
      date: _date,
      isRecurring: _isRecurring,
      frequency: _frequency,
      endDate: _endDate,
      walletId: db.activeWalletId, // NEW: Saves to active wallet
      countNextCycle: _countNextCycle,
    );

    if (widget.income == null) {
      db.addIncome(newIncome);
    } else {
      db.updateIncome(newIncome);
    }

    Navigator.pop(context);
  }

  void _delete() {
    final db = context.read<LocalDb>();
    db.deleteIncome(widget.income!.id);
    Navigator.pop(context);
  }

  @override
  @override
  void dispose() {
    _amountCtrl.dispose();
    _sourceCtrl.dispose();
    super.dispose();
  }

  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.income == null
            ? S.of(context, 'addIncome')
            : S.of(context, 'editIncome')),
        actions: widget.income != null
            ? [
                IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: _delete)
              ]
            : null,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
                decoration: InputDecoration(
                    prefixText: '\u20C3 ',
                    border: const OutlineInputBorder(),
                    labelText: S.of(context, 'amount')),
                validator: (v) =>
                    double.tryParse(v ?? '') == null ? 'Invalid amount' : null,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _sourceCtrl,
                decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    labelText: S.of(context, 'sourceSalary')),
                validator: (v) => v!.isEmpty ? 'Enter source' : null,
              ),
              const SizedBox(height: 20),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030));
                  if (picked != null) setState(() => _date = picked);
                },
                child: InputDecorator(
                  decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      labelText: S.of(context, 'dateStartDate'),
                      suffixIcon: const Icon(Icons.calendar_today)),
                  child: Text(DateFormat('MMM dd, yyyy').format(_date)),
                ),
              ),
              const SizedBox(height: 20),
              SwitchListTile(
                title: Text(S.of(context, 'countNextCycle'),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text(S.of(context, 'salaryEarly')),
                value: _countNextCycle,
                onChanged: (val) => setState(() => _countNextCycle = val),
                contentPadding: EdgeInsets.zero,
              ),
              SwitchListTile(
                title: Text(S.of(context, 'recurringIncome'),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                value: _isRecurring,
                onChanged: (val) => setState(() => _isRecurring = val),
                contentPadding: EdgeInsets.zero,
              ),
              if (_isRecurring) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _frequency,
                  decoration: InputDecoration(
                      labelText: S.of(context, 'frequency'),
                      border: const OutlineInputBorder()),
                  items: ['Monthly', 'Weekly', 'Yearly']
                      .map((f) => DropdownMenuItem(
                          value: f,
                          child: Text(S.of(context, f.toLowerCase()))))
                      .toList(),
                  onChanged: (val) => setState(() => _frequency = val!),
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
                      labelText: S.of(context, 'endDateOptional'),
                      suffixIcon: _endDate != null
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(() => _endDate = null))
                          : const Icon(Icons.calendar_today),
                    ),
                    child: Text(_endDate == null
                        ? S.of(context, 'noEndDate')
                        : DateFormat('MMM dd, yyyy',
                                context.watch<SettingsProvider>().language)
                            .format(_endDate!)),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _save,
                  child: Text(S.of(context, 'saveIncome'),
                      style: const TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
