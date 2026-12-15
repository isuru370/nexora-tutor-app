import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

/// Share a made file (WhatsApp, email, Drive, Files ...)
Future<void> shareFile(List<int> bytes, String fileName, String mime, {String? text}) async {
  final file = File('${(await getTemporaryDirectory()).path}/$fileName');
  await file.writeAsBytes(bytes, flush: true);
  await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: mime)], text: text));
}

/// The phone's print screen: print, or "Save as PDF" to the phone
Future<void> printOrSavePdf(Uint8List pdf, String name) =>
    Printing.layoutPdf(onLayout: (_) async => pdf, name: name);

/// "Grade 6 Maths · Theory December 2026" -> "Grade_6_Maths_Theory_December_2026"
String safeFileName(String text) {
  final s = text.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
  return s.isEmpty ? 'report' : s;
}
