import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/recurring_item.dart';
import '../services/local_db.dart';
import '../services/notification_service.dart';
import '../utils/formatters.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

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
  bool _isSubscription = false;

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
      _isSubscription =
          context.read<LocalDb>().isSubscription(item.id);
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
    db.setSubscription(newItem.id, _isSubscription && !_isIncome);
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
    final ar = context.watch<SettingsProvider>().isArabic;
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
            ? S.tr(ar, _isIncome ? 'addIncome' : 'addBill')
            : S.tr(ar, _isIncome ? 'editIncome' : 'editBill')),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              if (!_isIncome && widget.existingItem == null) ...[
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final p in const [
                    ('DEWA', Color(0xFF007A3D)), ('TAQA', Color(0xFF005EB8)),
                    ('SEWA', Color(0xFF009444)), ('EtihadWE', Color(0xFF00A651)),
                    ('e&', Color(0xFFE4002B)), ('du', Color(0xFF00B2A9)),
                    ('Empower', Color(0xFFED8B00)), ('Emicool', Color(0xFF00A9CE)),
                    ('Salik', Color(0xFF6CACE4)), ('Darb', Color(0xFF007A87)),
                    ('Netflix', Color(0xFFE50914)), ('Spotify', Color(0xFF1DB954)),
                    ('Rent', Color(0xFF8E6B00)), ('School fees', Color(0xFF5B4CAD)),
                  ])
                    InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => setState(() {
                        _descCtrl.text = p.$1;
                        if (p.$1 == 'Netflix' || p.$1 == 'Spotify') _isSubscription = true;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: p.$2.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: p.$2.withValues(alpha: 0.6)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          CircleAvatar(radius: 11, backgroundColor: p.$2,
                              child: Text(p.$1[0], style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
                          const SizedBox(width: 6),
                          Text(p.$1, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ]),
                      ),
                    ),
                ]),
                const SizedBox(height: 20),
              ],
              TextFormField(
                controller: _descCtrl,
                decoration: InputDecoration(
                    labelText: S.tr(ar, _isIncome ? 'sourceExample' : 'descriptionExample'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.description)),
                validator: (v) => v!.isEmpty ? S.tr(ar, 'required') : null,
              ),
              const SizedBox(height: 20),
              if (!_isIncome) ...[
                SwitchListTile(
                  title: Text(S.tr(ar, 'installmentQuestion'),
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle:
                      Text(S.tr(ar, 'installmentSub')),
                  value: _isInstallment,
                  onChanged: (val) => setState(() => _isInstallment = val),
                  contentPadding: EdgeInsets.zero,
                ),
                SwitchListTile(
                  title: Text(S.tr(ar, 'subscriptionQuestion'),
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: Text(S.tr(ar, 'subscriptionSub')),
                  value: _isSubscription,
                  onChanged: (val) =>
                      setState(() => _isSubscription = val),
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 8),
              ],
              if (!_isInstallment) ...[
                TextFormField(
                  controller: _principalCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
                  decoration: InputDecoration(
                      labelText: S.tr(ar, 'amount'),
                      prefixText: '\u20C3 ',
                      border: OutlineInputBorder()),
                  onChanged: (_) => setState(() {}),
                  validator: (v) => double.tryParse(v ?? '') == null
                      ? S.tr(ar, 'invalidAmount')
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
                    decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: S.tr(ar, 'dateStartDate'),
                        suffixIcon: const Icon(Icons.calendar_today)),
                    child: Text(DateFormat('MMM dd, yyyy', ar ? 'ar' : 'en').format(_startDate)),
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
                      labelText: S.tr(ar, 'endDateOptional'),
                      suffixIcon: _endDate != null
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(() => _endDate = null))
                          : const Icon(Icons.calendar_today),
                    ),
                    child: Text(_endDate == null
                        ? S.tr(ar, 'noEndDate')
                        : DateFormat('MMM dd, yyyy', ar ? 'ar' : 'en').format(_endDate!)),
                  ),
                ),
              ] else ...[
                TextFormField(
                  controller: _principalCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
                  decoration: InputDecoration(
                      labelText: S.tr(ar, 'baseAmount'),
                      prefixText: '\u20C3 ',
                      border: OutlineInputBorder()),
                  onChanged: (_) => setState(() {}),
                  validator: (v) => double.tryParse(v ?? '') == null
                      ? S.tr(ar, 'invalidAmount')
                      : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _interestCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true), inputFormatters: [AmountLimitFormatter()],
                        decoration: InputDecoration(
                            labelText: S.tr(ar, 'interest'),
                            suffixText: '%',
                            border: OutlineInputBorder()),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _countCtrl,
                        keyboardType: TextInputType.number, inputFormatters: [AmountLimitFormatter()],
                        decoration: InputDecoration(
                            labelText: S.tr(ar, 'payments'),
                            suffixText: 'mo',
                            border: OutlineInputBorder()),
                        onChanged: (_) => setState(() {}),
                        validator: (v) =>
                            int.tryParse(v ?? '') == null || int.parse(v!) < 1
                                ? S.tr(ar, 'invalid')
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
                    decoration: InputDecoration(
                        labelText: S.tr(ar, 'startDate'),
                        border: const OutlineInputBorder(),
                        suffixIcon: const Icon(Icons.calendar_today)),
                    child: Text(DateFormat('MMM dd, yyyy', ar ? 'ar' : 'en').format(_startDate)),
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
                      _row(context, S.tr(ar, 'totalToPay'),
                          '\u20C3 ${formatMoney(totalAmount)}'),
                      const SizedBox(height: 4),
                      _row(context, S.tr(ar, 'monthlyPayment'),
                          '\u20C3 ${formatMoney(monthlyAmount)}',
                          isBold: true),
                      const SizedBox(height: 4),
                      _row(context, S.tr(ar, 'endsOn'),
                          DateFormat('MMM yyyy', ar ? 'ar' : 'en').format(calculatedEndDate)),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _frequency,
                decoration: InputDecoration(
                    labelText: S.tr(ar, 'frequency'), border: const OutlineInputBorder()),
                items: ['Monthly', 'Weekly', 'Yearly']
                    .map((f) => DropdownMenuItem(value: f, child: Text(S.tr(ar, f.toLowerCase()))))
                    .toList(),
                onChanged: (val) => setState(() => _frequency = val!),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: Text(
                    S.tr(ar, _isIncome ? 'autoRecordReceived' : 'autoRecordPaid'),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text(
                    S.tr(ar, _isIncome ? 'autoRecordIncomeSub' : 'autoRecordBillSub'),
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
                  child: Text(S.tr(ar, _isIncome ? 'saveIncome' : 'saveBill'),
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
