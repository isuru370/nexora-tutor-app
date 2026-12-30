import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:nexora_tutor/features/reports/data/models/class_report.dart';

final _rs = NumberFormat('#,##0.00');

const _navy = PdfColor.fromInt(0xFF13334C);
const _green = PdfColor.fromInt(0xFF059669);
const _red = PdfColor.fromInt(0xFFDC2626);
const _muted = PdfColor.fromInt(0xFF5B7489);
const _light = PdfColor.fromInt(0xFFEEF3F7);

String statusText(ReportStatus s) => switch (s) {
      ReportStatus.paid => 'Paid',
      ReportStatus.part => 'Partly paid',
      ReportStatus.unpaid => 'Unpaid',
      ReportStatus.free => 'Free card',
      ReportStatus.noAttendance => 'No attendance',
      ReportStatus.noFee => 'No fee set',
    };

/// The built-in PDF font has only plain letters: '·' -> '-', others dropped
String _plain(String t) => t.replaceAll('·', '-').replaceAll('–', '-').replaceAll(RegExp(r'[^\x20-\x7E\n]'), '');

/// Which part of the class sheet: both, only attendance, only fees
enum ClassSheet { both, attendance, fees }

String classSheetTitle(ClassSheet p) => switch (p) {
      ClassSheet.both => 'Class attendance & fees',
      ClassSheet.attendance => 'Class attendance',
      ClassSheet.fees => 'Class fees',
    };

/// The class attendance & fees sheet as a PDF (to share on WhatsApp ...).
/// P = came, A = absent, - = not in the class yet. [part] keeps only the
/// attendance or only the fees columns.
Future<Uint8List> buildClassReportPdf(ClassReport r, {String? tutor, DateTime? now, ClassSheet part = ClassSheet.both}) async {
  final att = part != ClassSheet.fees;
  final fee = part != ClassSheet.attendance;
  final doc = pw.Document(title: _plain('${r.title} ${r.monthLabel}'), author: _plain(tutor ?? 'Nexora Tutor'));
  final wide = att && r.days.length > 5;
  final made = DateFormat('d MMM yyyy, h:mm a').format(now ?? DateTime.now());

  pw.Widget cell(String text, {bool bold = false, PdfColor? color, pw.Alignment align = pw.Alignment.centerLeft, PdfColor? bg}) => pw.Container(
        alignment: align,
        color: bg,
        padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 3),
        child: pw.Text(_plain(text), style: pw.TextStyle(fontSize: 8, fontWeight: bold ? pw.FontWeight.bold : null, color: color)),
      );
  pw.Widget head(String t, [pw.Alignment a = pw.Alignment.centerLeft]) => cell(t, bold: true, color: PdfColors.white, align: a);
  const c = pw.Alignment.center;
  const right = pw.Alignment.centerRight;

  // One column: its width, its header, each student's cell and the total cell
  final cols = <(pw.TableColumnWidth, pw.Widget, pw.Widget Function(int i), pw.Widget)>[
    (const pw.FixedColumnWidth(16), head('#'), (i) => cell('${i + 1}', color: _muted), cell('')),
    (const pw.FixedColumnWidth(40), head('Card'), (i) => cell(r.rows[i].card), cell('')),
    (
      const pw.FlexColumnWidth(),
      head('Student'),
      (i) => cell(r.rows[i].isNew ? '${r.rows[i].name} (new)' : r.rows[i].name, bold: fee && r.rows[i].alert),
      cell(att ? 'Present each day' : 'Total', bold: true),
    ),
    if (att) ...[
      for (var k = 0; k < r.days.length; k++)
        (
          const pw.FixedColumnWidth(22),
          head(r.days[k].label, c),
          (i) {
            final m = k < r.rows[i].marks.length ? r.rows[i].marks[k] : null;
            return cell(m == null ? '-' : (m ? 'P' : 'A'), bold: true, align: c, color: m == null ? _muted : (m ? _green : _red));
          },
          cell('${r.rows.where((x) => k < x.marks.length && x.marks[k] == true).length}', bold: true, align: c),
        ),
      (const pw.FixedColumnWidth(36), head('Present', c), (i) => cell('${r.rows[i].came}', align: c), cell('${r.came}', bold: true, align: c)),
      (const pw.FixedColumnWidth(36), head('Absent', c), (i) => cell('${r.rows[i].absent}', align: c), cell('${r.absent}', bold: true, align: c)),
      (
        const pw.FixedColumnWidth(22),
        head('%', c),
        (i) => cell(r.rows[i].percent.toStringAsFixed(0), align: c),
        cell(r.percent.toStringAsFixed(0), bold: true, align: c),
      ),
    ],
    if (fee) ...[
      (
        const pw.FixedColumnWidth(52),
        head('Fee'),
        (i) => cell(statusText(r.rows[i].status),
            bold: true,
            color: switch (r.rows[i].status) {
              ReportStatus.paid => _green,
              ReportStatus.unpaid || ReportStatus.part => _red,
              _ => _muted,
            }),
        cell(''),
      ),
      if (!att) (const pw.FixedColumnWidth(40), head('Paid on'), (i) => cell(r.rows[i].paidOn ?? '-'), cell('')),
      (
        const pw.FixedColumnWidth(56),
        head('Paid (Rs.)', right),
        (i) => cell(r.rows[i].paid > 0 ? '${_rs.format(r.rows[i].paid)}${att && r.rows[i].paidOn != null ? ' (${r.rows[i].paidOn})' : ''}' : '-',
            align: right),
        cell(_rs.format(r.collected), bold: true, align: right),
      ),
    ],
  ];
  final widths = {for (var k = 0; k < cols.length; k++) k: cols[k].$1};

  pw.Widget stat(String value, String label, {PdfColor color = _navy}) => pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(6),
          margin: const pw.EdgeInsets.only(right: 4),
          decoration: pw.BoxDecoration(color: _light, borderRadius: pw.BorderRadius.circular(4)),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: color)),
            pw.Text(label, style: const pw.TextStyle(fontSize: 7, color: _muted)),
          ]),
        ),
      );

  doc.addPage(pw.MultiPage(
    pageFormat: wide ? PdfPageFormat.a4.landscape : PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(24),
    header: (ctx) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Expanded(
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            if ((tutor ?? '').isNotEmpty)
              pw.Text(_plain(tutor!), style: const pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: _navy)),
            pw.Text('${classSheetTitle(part)} - ${r.monthLabel}', style: const pw.TextStyle(fontSize: 10, color: _muted)),
            pw.Text(_plain(r.title), style: const pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          ]),
        ),
        pw.Text('Page ${ctx.pageNumber} of ${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: _muted)),
      ]),
      pw.SizedBox(height: 8),
    ]),
    footer: (ctx) => pw.Text('${att ? 'P = present, A = absent, - = not in the class yet. ' : ''}Made $made. Nexora Tutor',
        style: const pw.TextStyle(fontSize: 7, color: _muted)),
    build: (ctx) => [
      pw.Row(children: [
        if (att) ...[
          stat('${r.percent.toStringAsFixed(1)}%', 'Attendance (${r.days.length} class days)'),
          if (!fee) ...[
            stat('${r.came}', 'Present', color: _green),
            stat('${r.absent}', 'Absent', color: _red),
            stat('${r.rows.length}', 'Students'),
          ],
        ],
        if (fee) ...[
          stat('${r.counts[ReportStatus.paid] ?? 0}', 'Paid', color: _green),
          stat('${(r.counts[ReportStatus.unpaid] ?? 0) + (r.counts[ReportStatus.part] ?? 0)}', 'Unpaid', color: _red),
          stat('${r.counts[ReportStatus.free] ?? 0}', 'Free card'),
          if (att) stat('${r.alerts}', 'Present, not paid', color: _red),
          stat('Rs. ${_rs.format(r.collected)}', 'Collected', color: _green),
        ],
        if (fee && r.institute > 0) stat('Rs. ${_rs.format(r.yourShare)}', 'Your share (institute Rs. ${_rs.format(r.institute)})', color: _green),
      ]),
      pw.SizedBox(height: 10),
      if (r.rows.isEmpty)
        pw.Text('No students in this class.', style: const pw.TextStyle(color: _muted))
      else
        pw.Table(
          columnWidths: widths,
          border: const pw.TableBorder(
            horizontalInside: pw.BorderSide(color: _light, width: 0.6),
            bottom: pw.BorderSide(color: _light, width: 0.6),
          ),
          children: [
            pw.TableRow(decoration: const pw.BoxDecoration(color: _navy), repeat: true, children: [for (final c in cols) c.$2]),
            for (var i = 0; i < r.rows.length; i++)
              pw.TableRow(
                decoration: fee && r.rows[i].alert ? const pw.BoxDecoration(color: PdfColor.fromInt(0xFFFEF2F2)) : null,
                children: [for (final c in cols) c.$3(i)],
              ),
            pw.TableRow(decoration: const pw.BoxDecoration(color: _light), children: [for (final c in cols) c.$4]),
          ],
        ),
    ],
  ));

  return doc.save();
}
