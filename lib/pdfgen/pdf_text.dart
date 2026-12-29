import 'dart:ui' as ui;

import 'package:flutter/painting.dart' as fp;
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Draws text for the PDFs.
///
/// Most text uses the bundled DejaVu font. The pdf package can't join up
/// letters in scripts such as Hindi, and has no emoji, so any text needing
/// those is drawn by Flutter with the phone's own fonts and placed as a
/// picture instead.
class PdfText {
  final pw.Font _regular;
  final pw.Font _bold;
  final Set<int> _regularRunes;
  final Set<int> _boldRunes;

  PdfText._(this._regular, this._bold, this._regularRunes, this._boldRunes);

  static Future<PdfText> load() async {
    final regular = await rootBundle.load('assets/fonts/DejaVuSansCondensed.ttf');
    final bold = await rootBundle.load('assets/fonts/DejaVuSansCondensed-Bold.ttf');
    return PdfText._(
      pw.Font.ttf(regular),
      pw.Font.ttf(bold),
      TtfParser(regular).charToGlyphIndexMap.keys.toSet(),
      TtfParser(bold).charToGlyphIndexMap.keys.toSet(),
    );
  }

  Future<pw.Widget> draw(
    String text, {
    required double size,
    required double maxWidth,
    bool bold = false,
    PdfColor color = PdfColors.black,
    int? maxLines,
  }) async {
    final known = bold ? _boldRunes : _regularRunes;
    if (text.runes.every((r) => r == 0x0A || (_isSimpleScript(r) && known.contains(r)))) {
      return pw.Text(
        text,
        maxLines: maxLines,
        overflow: pw.TextOverflow.clip,
        style: pw.TextStyle(font: bold ? _bold : _regular, fontSize: size, color: color),
      );
    }
    return _drawAsPicture(text, size, maxWidth, bold, color, maxLines);
  }

  /// Latin, Greek, Cyrillic, punctuation, currency signs, arrows and symbols
  /// — everything drawn one letter at a time, left to right.
  static bool _isSimpleScript(int rune) =>
      rune < 0x0590 || (rune >= 0x1E00 && rune < 0x2E80);

  Future<pw.Widget> _drawAsPicture(String text, double size, double maxWidth,
      bool bold, PdfColor color, int? maxLines) async {
    const pixelsPerPoint = 4.0;
    final painter = fp.TextPainter(
      text: fp.TextSpan(
        text: text,
        style: fp.TextStyle(
          fontSize: size,
          fontWeight: bold ? fp.FontWeight.bold : fp.FontWeight.normal,
          color: fp.Color(color.toInt()),
        ),
      ),
      textDirection: fp.TextDirection.ltr,
      maxLines: maxLines,
      ellipsis: maxLines == null ? null : '…',
    )..layout(maxWidth: maxWidth);

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..scale(pixelsPerPoint);
    painter.paint(canvas, ui.Offset.zero);
    final width = painter.width, height = painter.height;
    final image = await recorder.endRecording().toImage(
        (width * pixelsPerPoint).ceil(), (height * pixelsPerPoint).ceil());
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    painter.dispose();
    return pw.Image(pw.MemoryImage(png!.buffer.asUint8List()),
        width: width, height: height);
  }
}
