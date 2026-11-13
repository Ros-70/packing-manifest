import 'package:barcode/barcode.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../engine/engine.dart';
import '../engine/qr_crypto.dart';
import '../models/box_item.dart';
import '../models/move.dart';

List<String> _labelFlags(BoxItem b) {
  final flags = <String>[];
  if (b.kind == BoxKind.item) flags.add('ITEM');
  if (b.fragile) flags.add(b.fragileSticker ? 'FRAGILE' : 'FRAGILE - NO STICKER YET');
  if (b.essential) flags.add('ESSENTIALS');
  if (b.haltStop) flags.add('OPEN AT HALT');
  return flags;
}

// A4 usable width (595.28pt page, 20pt margin each side) split into 3
// columns with a little spacing between them — this packs noticeably more
// labels per sheet than the old fixed-10-per-page layout, so printing a
// long box list doesn't burn extra paper on half-empty pages.
const double _labelCellWidth = 178;
const double _labelSpacing = 6;

/// One label per box — QR code + box number + destination route + flags.
/// Uses a Wrap inside MultiPage so labels flow and pack as many as
/// actually fit per A4 sheet, instead of a fixed count per page.
pw.Document buildLabelsPdf(Move move) {
  final doc = pw.Document();
  final boxes = sortedBoxes(move);
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(20),
      build: (context) => [
        pw.Wrap(
          spacing: _labelSpacing,
          runSpacing: _labelSpacing,
          children: [for (final b in boxes) _labelCell(move, b)],
        ),
      ],
    ),
  );
  return doc;
}

pw.Widget _labelCell(Move move, BoxItem b) {
  final rt = routeText(b.from, b.to);
  final flags = _labelFlags(b);
  return pw.Container(
    width: _labelCellWidth,
    padding: const pw.EdgeInsets.all(8),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey600),
      borderRadius: pw.BorderRadius.circular(6),
    ),
    child: pw.Row(
      children: [
        pw.BarcodeWidget(
          barcode: Barcode.qrCode(),
          data: encryptQrPayload(qrTextForBox(move, b)),
          width: 56,
          height: 56,
        ),
        pw.SizedBox(width: 6),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Text('#${b.number}',
                  style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
              if (rt.isNotEmpty)
                pw.Text(rt,
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                    maxLines: 1,
                    overflow: pw.TextOverflow.clip),
              if (flags.isNotEmpty)
                pw.Text(flags.join(' · '),
                    style: pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.red800,
                        fontWeight: pw.FontWeight.bold),
                    maxLines: 2,
                    overflow: pw.TextOverflow.clip),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Full manifest table — matching the prototype's print layout.
pw.Document buildManifestPdf(Move move) {
  final doc = pw.Document();
  final headRoute = routeText(move.from, move.to);
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(24),
      build: (context) => [
        pw.Text(move.name, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(
          headRoute + (move.halt.isNotEmpty ? ' (halt: ${move.halt})' : ''),
          style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 10),
        pw.TableHelper.fromTextArray(
          headers: ['Box', 'Route', 'Contents', 'Flags'],
          cellStyle: const pw.TextStyle(fontSize: 9),
          headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          cellAlignment: pw.Alignment.topLeft,
          border: pw.TableBorder.all(color: PdfColors.grey400),
          data: [
            for (final b in sortedBoxes(move))
              [
                '#${b.number}',
                routeText(b.from, b.to),
                b.contents.replaceAll(RegExp(r'\n+'), ', '),
                [
                  if (b.fragile) (b.fragileSticker ? 'FRAGILE' : 'FRAGILE - NO STICKER YET'),
                  if (b.essential) 'ESSENTIALS',
                  if (b.haltStop) (b.haltDone ? 'REPACKED AT HALT' : 'OPEN AT HALT'),
                ].join(', '),
              ],
          ],
        ),
      ],
    ),
  );
  return doc;
}
