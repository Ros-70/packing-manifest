import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/engine/engine.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/models/move.dart';
import 'package:packing_manifest/pdfgen/pdf_builder.dart';
import 'package:packing_manifest/pdfgen/pdf_text.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Move sampleMove() {
    final move = Move.fresh('Delhi → Mumbai', from: 'Delhi', to: 'Mumbai');
    for (var i = 1; i <= 40; i++) {
      move.boxes.add(BoxItem(
        id: '$i',
        number: '$i',
        from: 'Kitchen',
        to: i == 2 ? 'रसोई' : 'Garage',
        contents: switch (i) {
          2 => 'रसोई के बर्तन, ₹500',
          3 => 'x' * 5000,
          _ => 'Plates — “good” cups',
        },
        fragile: true,
        essential: true,
        mothballs: true,
        haltStop: true,
      ));
    }
    return move;
  }

  // Set PDF_OUT to a folder to keep the PDFs for a look by eye.
  Future<void> keep(String name, List<int> bytes) async {
    final out = Platform.environment['PDF_OUT'];
    if (out != null) await File('$out/$name').writeAsBytes(bytes);
  }

  test('labels print, including a box with a very long list', () async {
    final bytes = await (await buildLabelsPdf(sampleMove())).save();
    expect(bytes, isNotEmpty);
    await keep('new_labels.pdf', bytes);
  });

  test('the manifest prints', () async {
    final bytes = await (await buildManifestPdf(sampleMove())).save();
    expect(bytes, isNotEmpty);
    await keep('new_manifest.pdf', bytes);
  });

  test('arrows and ₹ use the font; Hindi and emoji become pictures', () async {
    final text = await PdfText.load();
    Future<pw.Widget> draw(String s) => text.draw(s, size: 9, maxWidth: 100);
    expect(await draw('Delhi → Mumbai — “₹500”'), isA<pw.Text>());
    expect(await draw('रसोई'), isA<pw.Image>());
    expect(await draw('🍽️'), isA<pw.Image>());
  });

  test('mothballs are among the flags on labels and in the manifest', () {
    final box = BoxItem(id: '1', number: '1', mothballs: true);
    expect(labelFlags(box), ['MOTHBALLS']);
    expect(statusFlags(box), ['MOTHBALLS']);
  });
}
