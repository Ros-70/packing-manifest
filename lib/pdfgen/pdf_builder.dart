import 'package:barcode/barcode.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../engine/box_items.dart';
import '../engine/box_qr.dart';
import '../engine/engine.dart';
import '../models/box_item.dart';
import '../models/move.dart';
import 'pdf_text.dart';

// A4 is 595 x 842pt: with 20pt margins, two columns of seven labels fit.
const double _labelWidth = 273;
const double _labelHeight = 108;
const double _labelSpacing = 6;
const double _labelPadding = 8;
const double _labelQrSize = 92;
const double _labelGap = 10;
const double _labelTextWidth =
    _labelWidth - 2 * _labelPadding - _labelQrSize - _labelGap;

/// One label per box — QR code + box number + destination route + flags.
/// Uses a Wrap inside MultiPage so labels flow and fill each A4 sheet.
Future<pw.Document> buildLabelsPdf(Move move) async {
  final text = await PdfText.load();
  final cells = [
    for (final b in sortedBoxes(move)) await _labelCell(text, move, b),
  ];
  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(20),
      build: (context) => [
        pw.Wrap(
          spacing: _labelSpacing,
          runSpacing: _labelSpacing,
          children: cells,
        ),
      ],
    ),
  );
  return doc;
}

Future<pw.Widget> _labelCell(PdfText text, Move move, BoxItem b) async {
  final rt = routeText(b.from, b.to);
  final flags = labelFlags(b);
  final number = await text.draw('#${b.number}',
      size: 24, bold: true, maxWidth: double.infinity, maxLines: 1);
  return pw.Container(
    width: _labelWidth,
    height: _labelHeight,
    padding: const pw.EdgeInsets.all(_labelPadding),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey600),
      borderRadius: pw.BorderRadius.circular(6),
    ),
    child: pw.Row(
      children: [
        pw.BarcodeWidget(
          barcode: Barcode.qrCode(
              errorCorrectLevel: BarcodeQRCorrectionLevel.medium),
          data: boxQrPayload(move, b),
          width: _labelQrSize,
          height: _labelQrSize,
        ),
        pw.SizedBox(width: _labelGap),
        pw.SizedBox(
          width: _labelTextWidth,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.FittedBox(fit: pw.BoxFit.scaleDown, child: number),
              if (rt.isNotEmpty)
                await text.draw(rt,
                    size: 10,
                    color: PdfColors.grey700,
                    maxWidth: _labelTextWidth,
                    maxLines: 2),
              if (flags.isNotEmpty)
                await text.draw(flags.join(' · '),
                    size: 8,
                    bold: true,
                    color: PdfColors.red800,
                    maxWidth: _labelTextWidth,
                    maxLines: 3),
            ],
          ),
        ),
      ],
    ),
  );
}

const double _cellPadding = 5;
const List<double> _manifestColumns = [55, 125, 257, 110];

// A table row can't continue onto the next page, and one taller than a page
// stops the whole manifest from printing — so long contents get several rows.
const int _maxContentsPerRow = 1000;

List<String> _splitForRows(String contents) {
  final parts = <String>[];
  var rest = contents;
  while (rest.length > _maxContentsPerRow) {
    final space = rest.lastIndexOf(' ', _maxContentsPerRow);
    final cut = space > 0 ? space + 1 : _maxContentsPerRow;
    parts.add(rest.substring(0, cut).trimRight());
    rest = rest.substring(cut);
  }
  return parts..add(rest);
}

String _contentsWithTakenOut(BoxItem b) {
  final out = itemsTakenOut(b);
  return b.contents.replaceAll(RegExp(r'\n+'), ', ') +
      (out.isEmpty ? '' : '  [Taken out: ${out.join(', ')}]');
}

/// Full manifest table — matching the prototype's print layout.
Future<pw.Document> buildManifestPdf(Move move) async {
  final text = await PdfText.load();
  final headRoute = routeText(move.from, move.to);
  final subtitle =
      headRoute + (move.halt.isNotEmpty ? ' (halt: ${move.halt})' : '');
  const pageWidth = 547.0;

  Future<pw.Widget> cell(int column, String value,
          {bool bold = false, int? maxLines}) =>
      text.draw(value,
          size: 9,
          bold: bold,
          maxLines: maxLines,
          maxWidth: _manifestColumns[column] - 2 * _cellPadding);

  final title =
      await text.draw(move.name, size: 18, bold: true, maxWidth: pageWidth, maxLines: 3);
  final route = await text.draw(subtitle,
      size: 11, color: PdfColors.grey700, maxWidth: pageWidth, maxLines: 3);
  final headers = [
    for (final (i, h) in ['Box', 'Route', 'Contents', 'Flags'].indexed)
      await cell(i, h, bold: true),
  ];
  final rows = [
    for (final b in sortedBoxes(move))
      for (final (i, part)
          in _splitForRows(_contentsWithTakenOut(b)).indexed)
        [
          await cell(0, i == 0 ? '#${b.number}' : '#${b.number} (cont.)',
              maxLines: 4),
          await cell(1, i == 0 ? routeText(b.from, b.to) : '', maxLines: 6),
          await cell(2, part),
          await cell(3, i == 0 ? statusFlags(b).join(', ') : ''),
        ],
  ];

  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(24),
      build: (context) => [
        title,
        pw.SizedBox(height: 4),
        route,
        pw.SizedBox(height: 10),
        pw.TableHelper.fromTextArray(
          headers: headers,
          cellPadding: const pw.EdgeInsets.all(_cellPadding),
          cellAlignment: pw.Alignment.topLeft,
          headerAlignment: pw.Alignment.centerLeft,
          border: pw.TableBorder.all(color: PdfColors.grey400),
          columnWidths: {
            for (final (i, w) in _manifestColumns.indexed)
              i: pw.FixedColumnWidth(w),
          },
          data: rows,
        ),
      ],
    ),
  );
  return doc;
}
