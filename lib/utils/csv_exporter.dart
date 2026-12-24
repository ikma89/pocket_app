import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../services/local_db.dart';

class CsvExporter {
  static Future<void> exportData(LocalDb db,
      {DateTime? start, DateTime? end}) async {
    bool inRange(DateTime d) =>
        (start == null || !d.isBefore(start)) &&
        (end == null || d.isBefore(end));
    // 1. Prepare the rows
    List<List<dynamic>> rows = [];

    // Header
    rows.add(
        ['Type', 'Date', 'Category/Source', 'Note/Details', 'Amount (AED)']);

    // Expenses
    for (var e in db.allExpenses().where((e) => inRange(e.date))) {
      rows.add([
        'Expense',
        DateFormat('yyyy-MM-dd').format(e.date),
        e.category,
        e.note,
        e.amount,
      ]);
    }

    // Manual Incomes
    for (var i in db.allIncomes().where((i) => inRange(i.date))) {
      rows.add([
        'Income',
        DateFormat('yyyy-MM-dd').format(i.date),
        i.source,
        'Manual Income',
        i.amount,
      ]);
    }

    // Recurring Bills & Incomes
    for (var r in db.allRecurringItems()) {
      rows.add([
        r.isIncome ? 'Recurring Income' : 'Recurring Bill',
        DateFormat('yyyy-MM-dd').format(r.startDate ?? DateTime.now()),
        r.isIncome ? 'Income' : 'Bill',
        r.description,
        r.amount,
      ]);
    }

    // 2. Convert to CSV format
    String csvData = const ListToCsvConverter().convert(rows);

    // 3. Save to a temporary file
    final directory = await getTemporaryDirectory();
    final path =
        '${directory.path}/Dirhami_Backup_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv';
    final file = File(path);
    await file.writeAsString(csvData);

    // 4. Share the file
    await Share.shareXFiles(
      [XFile(path)],
      subject: 'Dirhami App Data Backup',
      text: 'Here is your exported financial data.',
    );
  }
}
