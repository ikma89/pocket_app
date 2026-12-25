import 'dart:io';
import '../utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/local_db.dart';
import '../services/settings_provider.dart';
import '../models/expense.dart';
import '../utils/strings.dart';
import '../widgets/calculator_sheet.dart';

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
  String? _receiptPath;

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
      _receiptPath = context.read<LocalDb>().receiptFor(widget.expense!.id);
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
      db.setReceipt(newExpense.id, _receiptPath);
    } else {
      db.updateExpense(newExpense);
      db.setLabels(
          newExpense.id,
          _labelsCtrl.text
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList());
      db.setReceipt(newExpense.id, _receiptPath);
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
  Future<void> _pickReceipt(ImageSource source) async {
    final picked = await ImagePicker().pickImage(source: source);
    if (picked == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final receiptsDir = Directory('${dir.path}/receipts');
    if (!await receiptsDir.exists()) {
      await receiptsDir.create(recursive: true);
    }
    final ext = picked.path.split('.').last;
    final dest =
        '${receiptsDir.path}/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await File(picked.path).copy(dest);
    setState(() => _receiptPath = dest);
    await _scanReceipt();
  }

  Future<void> _scanReceipt() async {
    if (_receiptPath == null) return;
    try {
      final recognizer =
          TextRecognizer(script: TextRecognitionScript.latin);
      final result = await recognizer
          .processImage(InputImage.fromFilePath(_receiptPath!));
      await recognizer.close();
      final lines = result.text.split('\n');
      double? total;
      final numRe = RegExp(r'(\d+[.,]\d{2})');
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i].toLowerCase();
        if (line.contains('total') || line.contains('المجموع')) {
          for (var j = i; j < lines.length && j <= i + 2; j++) {
            final m = numRe.firstMatch(lines[j]);
            if (m != null) {
              total = double.tryParse(m.group(1)!.replaceAll(',', '.'));
              break;
            }
          }
          if (total != null) break;
        }
      }
      if (total == null) {
        var best = 0.0;
        for (final line in lines) {
          final lower = line.toLowerCase();
          if (lower.contains('change') || lower.contains('cash')) continue;
          for (final m in numRe.allMatches(line)) {
            final v = double.tryParse(m.group(1)!.replaceAll(',', '.')) ?? 0;
            if (v > best && v < 100000) best = v;
          }
        }
        if (best > 0) total = best;
      }
      if (!mounted) return;
      if (total != null && total > 0) {
        setState(() => _amountCtrl.text = total!.toStringAsFixed(2));
      } else {
        ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(
            SnackBar(content: Text(S.of(context, 'scanFailed'))));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(
          SnackBar(content: Text(S.of(context, 'scanFailed'))));
    }
  }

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
                      const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
                  decoration: InputDecoration(
                      prefixText: '\u20C3 ',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.calculate_outlined),
                        tooltip: S.tr(
                            context.read<SettingsProvider>().isArabic,
                            'calculator'),
                        onPressed: () => showCalculatorSheet(context,
                            onResult: (v) => setState(() =>
                                _amountCtrl.text = v.toStringAsFixed(2))),
                      )),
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
                const SizedBox(height: 20),
                Text(S.of(context, 'receiptPhoto'),
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (_receiptPath != null &&
                    File(_receiptPath!).existsSync()) ...[
                  GestureDetector(
                    onTap: () => showDialog(
                      context: context,
                      builder: (ctx) => Dialog(
                        insetPadding: const EdgeInsets.all(12),
                        child: InteractiveViewer(
                          maxScale: 5,
                          child: Image.file(File(_receiptPath!),
                              width: double.infinity, fit: BoxFit.contain),
                        ),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(File(_receiptPath!),
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _scanReceipt,
                    icon: const Icon(Icons.document_scanner_outlined),
                    label: Text(S.of(context, 'scanReceipt')),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => _receiptPath = null),
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: Text(S.of(context, 'delete'),
                        style: const TextStyle(color: Colors.red)),
                  ),
                ] else
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickReceipt(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: Text(S.of(context, 'addPhoto')),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickReceipt(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(S.of(context, 'addPhoto')),
                      ),
                    ),
                  ]),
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
