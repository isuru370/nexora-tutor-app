import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:nexora_tutor/features/reports/data/models/monthly_profit.dart';

final _rs = NumberFormat('#,##0.00');
const _navy = PdfColor.fromInt(0xFF13334C);
const _green = PdfColor.fromInt(0xFF059669);
const _red = PdfColor.fromInt(0xFFDC2626);
const _amber = PdfColor.fromInt(0xFFB45309);
const _muted = PdfColor.fromInt(0xFF5B7489);
const _light = PdfColor.fromInt(0xFFEEF3F7);

/// The built-in PDF font has only plain letters
String _plain(String t) => t.replaceAll('·', '-').replaceAll('–', '-').replaceAll(RegExp(r'[^\x20-\x7E\n]'), '');
String _r(double v) => 'Rs. ${_rs.format(v)}';
String _p(double? v) => v == null ? '-' : '${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1)}%';

/// Monthly profit as a PDF: fees per class (with institute share), money,
/// expenses and the profit.
Future<Uint8List> buildMonthlyProfitPdf(MonthlyProfit p, {String? tutor, DateTime? now}) async {
  final doc = pw.Document(title: _plain('Monthly profit ${p.monthLabel}'), author: _plain(tutor ?? 'Nexora Tutor'));
  final m = p.money;
  const cell = pw.TextStyle(fontSize: 9);
  const head = pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white);

  pw.Widget title(String t) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
        child: pw.Text(t, style: const pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _navy)),
      );
  pw.Widget line(String label, double v, {PdfColor color = _navy, bool bold = false, bool minus = false}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(children: [
          pw.Expanded(child: pw.Text(label, style: pw.TextStyle(fontSize: 10, fontWeight: bold ? pw.FontWeight.bold : null))),
          pw.Text('${minus ? '- ' : ''}${_r(v)}',
              style: pw.TextStyle(fontSize: bold ? 12 : 10, color: color, fontWeight: bold ? pw.FontWeight.bold : null)),
        ]),
      );

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(28),
    footer: (ctx) => pw.Row(children: [
      pw.Text('Made ${DateFormat('d MMM yyyy, h:mm a').format(now ?? DateTime.now())} - Nexora Tutor', style: const pw.TextStyle(fontSize: 8, color: _muted)),
      pw.Spacer(),
      pw.Text('Page ${ctx.pageNumber} of ${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: _muted)),
    ]),
    build: (_) => [
      pw.Text(_plain(tutor ?? ''), style: const pw.TextStyle(fontSize: 10, color: _muted)),
      pw.Text(_plain('Monthly profit - ${p.monthLabel}'), style: const pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: _navy)),
      pw.SizedBox(height: 10),
      pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(color: _light, borderRadius: pw.BorderRadius.circular(8)),
        child: pw.Row(children: [
          for (final (label, v, c) in [
            ('Your income', m.income, _green),
            ('Expenses', m.expenses, _red),
            if (m.institute > 0) ('Institute share', m.institute, _amber),
            ('Profit', m.profit, m.profit < 0 ? _red : _navy),
          ])
            pw.Expanded(
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: _muted)),
                pw.Text(_r(v), style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: c)),
              ]),
            ),
        ]),
      ),
      title('Class fees of ${p.monthLabel}'),
      pw.TableHelper.fromTextArray(
        headerDecoration: const pw.BoxDecoration(color: _navy),
        headerStyle: head,
        cellStyle: cell,
        cellAlignments: {0: pw.Alignment.centerLeft, for (var i = 1; i < 7; i++) i: pw.Alignment.centerRight},
        oddRowDecoration: const pw.BoxDecoration(color: _light),
        headers: ['Class', 'Students', 'To come', 'Collected', 'Paid %', 'Institute', 'Your share'],
        data: [
          for (final c in p.classes)
            [
              _plain(c.name),
              '${c.students}${c.free > 0 ? ' (${c.free} free)' : ''}',
              _rs.format(c.expected),
              _rs.format(c.collected),
              _p(c.percent),
              c.atInstitute ? '${_rs.format(c.institute)} (${_p(100 - c.tutorPercent)})' : '-',
              _rs.format(c.tutor),
            ],
          ['Total', '', _rs.format(p.feesExpected), _rs.format(p.feesCollected), _p(p.feesPercent), _rs.format(p.instituteOfFees),
            _rs.format(p.feesCollected - p.instituteOfFees)],
        ],
      ),
      title('Money taken in ${p.monthLabel}'),
      line('Class fees', m.classFees),
      line('Admissions', m.admissions),
      if (m.cards > 0) line('Card replace', m.cards),
      line('Total taken', m.total, bold: true),
      if (m.institute > 0) line('Institute share', m.institute, color: _amber, minus: true),
      line('Your income', m.income, color: _green, bold: true),
      line('Expenses', m.expenses, color: _red, minus: true),
      pw.Divider(color: _muted),
      line('Profit', m.profit, color: m.profit < 0 ? _red : _navy, bold: true),
      title('Expenses'),
      if (p.expenses.isEmpty)
        pw.Text('No expenses this month.', style: const pw.TextStyle(fontSize: 10, color: _muted))
      else
        pw.TableHelper.fromTextArray(
          headerDecoration: const pw.BoxDecoration(color: _navy),
          headerStyle: head,
          cellStyle: cell,
          cellAlignments: {3: pw.Alignment.centerRight},
          headers: ['Date', 'For', 'Note', 'Amount'],
          data: [
            for (final e in p.expenses)
              [DateFormat('d MMM').format(e.date), _plain(e.category), _plain(e.description ?? ''), _rs.format(e.amount)],
          ],
        ),
    ],
  ));
  return doc.save();
}
