import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/files/report_files.dart';
import 'package:printing/printing.dart';

void main() {
  test('a see-through PDF page becomes white, text stays as it is', () {
    // clear pixel, black text pixel, half see-through red
    final page = PdfRaster(3, 1, Uint8List.fromList([0, 0, 0, 0, 0, 0, 0, 255, 255, 0, 0, 128]));
    final out = onWhite(page).pixels;
    expect(out.sublist(0, 4), [255, 255, 255, 255]);
    expect(out.sublist(4, 8), [0, 0, 0, 255]);
    expect(out.sublist(8, 12), [255, 127, 127, 255]);
  });
}
