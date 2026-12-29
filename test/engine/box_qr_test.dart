import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/engine/box_qr.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/models/move.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  final move = Move.fresh('Delhi → Mumbai');

  test('Hindi, the rupee sign and curly quotes survive a scan', () {
    final box = BoxItem(id: 'abc', number: '1', contents: 'रसोई के बर्तन, ₹500, “china” cups 🍽️');
    final scanned = readBoxQr(boxQrPayload(move, box))!;
    expect(scanned.boxId, 'abc');
    expect(scanned.text, contains('रसोई के बर्तन, ₹500, “china” cups 🍽️'));
    expect(scanned.text, contains('Delhi → Mumbai'));
  });

  test('an ordinary list is not cut short', () {
    final box = BoxItem(id: 'a', number: '1', contents: 'Plates, cups, pressure cooker, ' * 8);
    expect(readBoxQr(boxQrPayload(move, box))!.text, isNot(contains('cut short')));
  });

  test('a huge list is cut short, keeping the flags, and stays scannable', () {
    final box = BoxItem(
      id: 'a',
      number: '1',
      fragile: true,
      mothballs: true,
      contents: [for (var i = 0; i < 2000; i++) 'item${i * 7919 % 10007}'].join(', '),
    );
    final payload = boxQrPayload(move, box);
    final text = readBoxQr(payload)!.text;

    expect(payload.length, lessThanOrEqualTo(maxQrPayloadLength));
    expect(text, contains('FRAGILE'));
    expect(text, contains('MOTHBALLS ADDED'));
    expect(text, contains('cut short'));
    final code = QrCode.fromData(
        data: 'x' * maxQrPayloadLength, errorCorrectLevel: QrErrorCorrectLevel.M);
    expect(code.moduleCount, 89);
  });

  test("someone else's QR code is rejected", () {
    expect(readBoxQr('https://example.com'), isNull);
  });
}
