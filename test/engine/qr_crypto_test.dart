import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/engine/qr_crypto.dart';

void main() {
  group('qr_crypto', () {
    test('round-trips plain text through encrypt/decrypt', () {
      const plain = 'PACKING MANIFEST\nBox #12\nKitchen -> Garage\n'
          'Move: Delhi → Mumbai\nContents: Plates · Cups\nFRAGILE (sticker on)';
      final encrypted = encryptQrPayload(plain);
      expect(encrypted, startsWith(qrPayloadPrefix));
      expect(decryptQrPayload(encrypted), plain);
    });

    test('a generic QR scanner would see unreadable text, not the contents', () {
      const plain = 'Contents: grandmother\'s jewellery box';
      final encrypted = encryptQrPayload(plain);
      expect(encrypted, isNot(contains('jewellery')));
      expect(encrypted, isNot(contains('Contents')));
    });

    test('two encryptions of the same text differ (random IV per call)', () {
      const plain = 'Box #1';
      expect(encryptQrPayload(plain), isNot(encryptQrPayload(plain)));
    });

    test('a foreign QR code (no prefix) is rejected, not garbage-decoded', () {
      expect(decryptQrPayload('https://example.com/not-ours'), isNull);
    });

    test('a corrupted payload is rejected rather than throwing', () {
      final encrypted = encryptQrPayload('Box #1');
      final corrupted = '${encrypted.substring(0, encrypted.length - 4)}abcd';
      expect(decryptQrPayload(corrupted), isNull);
    });

    test('an empty/short payload after the prefix is rejected', () {
      expect(decryptQrPayload('${qrPayloadPrefix}AA'), isNull);
    });
  });
}
