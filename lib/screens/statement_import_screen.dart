import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:read_pdf_text/read_pdf_text.dart';
import '../services/local_db.dart';
import '../services/settings_provider.dart';
import '../models/expense.dart';
import '../models/income.dart';
import '../utils/strings.dart';
import '../utils/formatters.dart';
import '../utils/bank_alert_parser.dart';

class _Row {
  final DateTime date;
  final String note;
  final double amount; // negative = expense
  bool selected = true;
  _Row(this.date, this.note, this.amount);
}

class StatementImportScreen extends StatefulWidget {
  const StatementImportScreen({super.key});
  @override
  State<StatementImportScreen> createState() => _StatementImportScreenState();
}

class _StatementImportScreenState extends State<StatementImportScreen> {
  List<_Row> _rows = [];
  bool _picked = false;
  String _debug = '';

  List<String> _splitCsv(String line) {
    final out = <String>[];
    var cur = '';
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final c = line[i];
      if (c == '"') {
        inQuotes = !inQuotes;
      } else if (c == ',' && !inQuotes) {
        out.add(cur.trim());
        cur = '';
      } else {
        cur += c;
      }
    }
    out.add(cur.trim());
    return out;
  }

  double? _num(String s) {
    final cleaned = s.replaceAll(RegExp(r'[^0-9.\-]'), '');
    if (cleaned.isEmpty || cleaned == '-' || cleaned == '.') return null;
    return double.tryParse(cleaned);
  }

  DateTime? _date(String s) {
    s = s.trim();
    var d = DateTime.tryParse(s);
    if (d != null) return d;
    final parts = s.split(RegExp(r'[/\-]'));
    if (parts.length == 3) {
      final a = int.tryParse(parts[0]);
      final b = int.tryParse(parts[1]);
      var y = int.tryParse(parts[2]);
      if (a != null && b != null && y != null) {
        if (y < 100) y += 2000;
        // assume dd/mm/yyyy (UAE)
        try {
          return DateTime(y, b, a);
        } catch (_) {}
      }
    }
    return null;
  }

  Future<void> _pick() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result == null || result.files.single.path == null) return;
    final path = result.files.single.path!;
    if (path.toLowerCase().endsWith('.pdf')) {
      String text = '';
      try {
        text = await ReadPdfText.getPDFtext(path);
      } catch (_) {}
      final rows = <_Row>[];
      final dateRe = RegExp(r'(\d{1,2})[/\-](\d{1,2})[/\-](\d{2,4})');
      final moneyRe = RegExp(r'-?[\d,]+\.\d{2}');
      for (final line in text.split('\n')) {
        final dm = dateRe.firstMatch(line);
        if (dm == null) continue;
        final date = _date(dm.group(0)!);
        if (date == null) continue;
        final amounts = moneyRe
            .allMatches(line.substring(dm.end))
            .map((m) => _num(m.group(0)!))
            .whereType<double>()
            .where((v) => v != 0)
            .toList();
        if (amounts.isEmpty) continue;
        // last amount is often balance; take first as transaction
        var amount = amounts.first;
        final lower = line.toLowerCase();
        final isCredit = lower.contains('credit') ||
            lower.contains('salary') ||
            lower.contains('deposit');
        if (!isCredit && amount > 0) amount = -amount;
        var note = line
            .substring(dm.end)
            .replaceAll(moneyRe, '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (note.isEmpty) note = 'Bank';
        rows.add(_Row(date, note, amount));
      }
      if (rows.isEmpty) {
        // Columns may be split across lines: search whole text
        final flat = text.replaceAll('\n', ' ');
        for (final dm in dateRe.allMatches(flat)) {
          final date = _date(dm.group(0)!);
          if (date == null) continue;
          final end =
              (dm.end + 220) < flat.length ? dm.end + 220 : flat.length;
          final chunk = flat.substring(dm.end, end);
          final amounts = moneyRe
              .allMatches(chunk)
              .map((m) => _num(m.group(0)!))
              .whereType<double>()
              .where((v) => v != 0)
              .toList();
          if (amounts.isEmpty) continue;
          var note = chunk
              .substring(0, chunk.indexOf(moneyRe))
              .replaceAll(RegExp(r'[^A-Za-z ]'), ' ')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
          if (note.length < 3) continue;
          if (note.length > 40) note = note.substring(0, 40);
          rows.add(_Row(date, note, -amounts.last.abs()));
        }
      }
      setState(() {
        _rows = rows;
        _picked = true;
        _debug = rows.isEmpty
            ? (text.length > 500 ? text.substring(0, 500) : text)
            : '';
      });
      return;
    }
    final text = await File(path).readAsString();
    final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) return;
    final header = _splitCsv(lines.first).map((h) => h.toLowerCase()).toList();
    int find(List<String> names) {
      for (var i = 0; i < header.length; i++) {
        if (names.any((n) => header[i].contains(n))) return i;
      }
      return -1;
    }

    final dateI = find(['date']);
    final descI = find(['description', 'details', 'narration', 'merchant', 'particulars']);
    final debitI = find(['debit', 'withdrawal', 'paid out', 'money out']);
    final creditI = find(['credit', 'deposit', 'paid in', 'money in']);
    final amountI = find(['amount']);
    final rows = <_Row>[];
    for (var li = 1; li < lines.length; li++) {
      final cells = _splitCsv(lines[li]);
      String cell(int i) => (i >= 0 && i < cells.length) ? cells[i] : '';
      final date = _date(cell(dateI));
      if (date == null) continue;
      double? amount;
      final debit = _num(cell(debitI));
      final credit = _num(cell(creditI));
      if (debit != null && debit != 0) {
        amount = -debit.abs();
      } else if (credit != null && credit != 0) {
        amount = credit.abs();
      } else {
        amount = _num(cell(amountI));
      }
      if (amount == null || amount == 0) continue;
      final note = descI >= 0 ? cell(descI) : '';
      rows.add(_Row(date, note.isEmpty ? 'Bank' : note, amount));
    }
    setState(() {
      _rows = rows;
      _picked = true;
    });
  }

  Future<void> _import() async {
    final db = context.read<LocalDb>();
    var count = 0;
    for (final r in _rows.where((r) => r.selected)) {
      final dup = db.allExpenses().any((e) =>
          e.amount == r.amount.abs() &&
          e.note == r.note &&
          e.date.year == r.date.year &&
          e.date.month == r.date.month &&
          e.date.day == r.date.day);
      if (dup) continue;
      if (r.amount < 0) {
        await db.addExpense(Expense(
          id: '${DateTime.now().microsecondsSinceEpoch}_$count',
          amount: r.amount.abs(),
          category: guessCategory(r.note, db.categories),
          note: r.note,
          date: r.date,
          walletId: db.activeWalletId,
        ));
      } else {
        await db.addIncome(Income(
          id: '${DateTime.now().microsecondsSinceEpoch}_$count',
          amount: r.amount,
          source: r.note,
          date: r.date,
          walletId: db.activeWalletId,
        ));
      }
      count++;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(SnackBar(persist: false, duration: const Duration(milliseconds: 1500),
        content: Text('${S.tr(context.read<SettingsProvider>().isArabic, 'importDone')}: $count')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'importStatement'))),
      body: _rows.isEmpty
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (_picked) Text(S.of(context, 'importNone')),
                if (_debug.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(_debug,
                        style: const TextStyle(fontSize: 11),
                        maxLines: 12,
                        overflow: TextOverflow.ellipsis),
                  ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _pick,
                  icon: const Icon(Icons.upload_file),
                  label: Text(S.of(context, 'importStatement')),
                ),
              ]),
            )
          : Column(children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                    '${_rows.length} ${S.of(context, 'importFound')}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: _rows.length,
                  itemBuilder: (ctx, i) {
                    final r = _rows[i];
                    return CheckboxListTile(
                      controlAffinity: ListTileControlAffinity.leading,
                      value: r.selected,
                      onChanged: (v) =>
                          setState(() => r.selected = v ?? false),
                      title: Text(r.note, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                          '${r.date.day}/${r.date.month}/${r.date.year}'),
                      secondary: Text(
                        '${r.amount < 0 ? '-' : '+'}${formatMoney(r.amount.abs())}',
                        style: TextStyle(
                            color: r.amount < 0 ? Colors.red : Colors.green,
                            fontWeight: FontWeight.bold),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: _import,
                  child: Text(S.of(context, 'importSelected')),
                ),
              ),
            ]),
    );
  }
}
