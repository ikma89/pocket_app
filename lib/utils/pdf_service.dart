import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../services/local_db.dart';
import 'formatters.dart';

class PdfService {
  static Future<void> generateMonthlyReport(LocalDb db, DateTime month) =>
      generateRangeReport(db, db.cycleStart(month), db.cycleEnd(month),
          DateFormat('MMMM yyyy').format(month));

  static Future<void> generateRangeReport(
      LocalDb db, DateTime start, DateTime end, String label) async {
    final pdf = pw.Document();

    bool inRange(DateTime d) => !d.isBefore(start) && d.isBefore(end);
    final expenses =
        db.allExpenses().where((e) => inRange(e.date)).toList();
    final incomes = db.allIncomes().where((i) => inRange(i.date)).toList();
    final totalSpent = expenses.fold(0.0, (sum, e) => sum + e.amount);
    final totalIncome = incomes.fold(0.0, (sum, i) => sum + i.amount);
    final monthName = label;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Dirhami Finance Report',
                      style: pw.TextStyle(
                          fontSize: 24, fontWeight: pw.FontWeight.bold)),
                  pw.Text(monthName,
                      style: const pw.TextStyle(
                          fontSize: 18, color: PdfColors.grey700)),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Summary Box
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Summary',
                      style: pw.TextStyle(
                          fontSize: 16, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 8),
                  _summaryRow('Total Income', 'AED ${formatMoney(totalIncome)}',
                      PdfColors.green700),
                  _summaryRow('Total Expenses',
                      'AED ${formatMoney(totalSpent)}', PdfColors.red700),
                  pw.Divider(),
                  _summaryRow(
                      'Net Cash',
                      'AED ${formatMoney(totalIncome - totalSpent)}',
                      PdfColors.blue900,
                      isBold: true),
                ],
              ),
            ),
            pw.SizedBox(height: 30),

            // Expenses List
            pw.Text('Expenses',
                style:
                    pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            if (expenses.isEmpty)
              pw.Text('No expenses recorded.',
                  style: const pw.TextStyle(color: PdfColors.grey))
            else
              pw.TableHelper.fromTextArray(
                headers: ['Date', 'Category', 'Note', 'Amount (AED)'],
                data: expenses
                    .map((e) => [
                          DateFormat('MMM dd').format(e.date),
                          e.category,
                          e.note,
                          e.amount.toStringAsFixed(2),
                        ])
                    .toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                cellAlignment: pw.Alignment.centerLeft,
                cellAlignments: {
                  3: pw.Alignment.centerRight
                }, // Right align amount
              ),

            pw.SizedBox(height: 30),

            // Incomes List
            pw.Text('Incomes',
                style:
                    pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            if (incomes.isEmpty)
              pw.Text('No manual incomes recorded.',
                  style: const pw.TextStyle(color: PdfColors.grey))
            else
              pw.TableHelper.fromTextArray(
                headers: ['Date', 'Source', 'Amount (AED)'],
                data: incomes
                    .map((i) => [
                          DateFormat('MMM dd').format(i.date),
                          i.source,
                          i.amount.toStringAsFixed(2),
                        ])
                    .toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                cellAlignment: pw.Alignment.centerLeft,
                cellAlignments: {2: pw.Alignment.centerRight},
              ),
          ];
        },
      ),
    );

    // Open the native share/print dialog
    await Printing.sharePdf(
        bytes: await pdf.save(), filename: 'Dirhami_Report_$monthName.pdf');
  }

  static pw.Widget _summaryRow(String label, String value, PdfColor color,
      {bool isBold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label,
              style: pw.TextStyle(
                  fontWeight:
                      isBold ? pw.FontWeight.bold : pw.FontWeight.normal)),
          pw.Text(value,
              style: pw.TextStyle(
                  color: color,
                  fontWeight:
                      isBold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        ],
      ),
    );
  }
}
