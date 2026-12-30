import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

/// Save a made file in the app's folder (for sharing)
Future<String> saveTemp(List<int> bytes, String fileName) async {
  final file = File('${(await getTemporaryDirectory()).path}/$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

/// Share a made file (WhatsApp, email, Drive, Files ...). Returns when the
/// share screen closes.
Future<void> shareFile(List<int> bytes, String fileName, String mime, {String? text}) async {
  final path = await saveTemp(bytes, fileName);
  await SharePlus.instance.share(ShareParams(files: [XFile(path, mimeType: mime)], text: text));
}

/// The same PDF as pictures (one PNG a page) to share on WhatsApp: the
/// report does not change, each page is drawn as it is in the PDF.
Future<void> sharePdfAsImages(Uint8List pdf, String name, {String? text, double dpi = 160}) async {
  final files = <XFile>[];
  var page = 0;
  await for (final raster in Printing.raster(pdf, dpi: dpi)) {
    page++;
    final png = await raster.toPng();
    final path = await saveTemp(png, '${name}_page$page.png');
    files.add(XFile(path, mimeType: 'image/png'));
  }
  if (files.isEmpty) throw StateError('The PDF has no pages');
  await SharePlus.instance.share(ShareParams(files: files, text: text));
}

/// The phone's print screen: print, or "Save as PDF" to the phone
Future<void> printOrSavePdf(Uint8List pdf, String name) =>
    Printing.layoutPdf(onLayout: (_) async => pdf, name: name);

/// "Grade 6 Maths · Theory December 2026" -> "Grade_6_Maths_Theory_December_2026"
String safeFileName(String text) {
  final s = text.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
  return s.isEmpty ? 'report' : s;
}
