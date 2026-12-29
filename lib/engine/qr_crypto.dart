// Encrypts the text encoded into a box's QR code, so a generic QR scanner
// app sees unreadable gibberish instead of a box's contents — only this
// app's own scanner (lib/screens/scan_box_sheet.dart) can decrypt it back.
//
// This uses a single key built into the app itself, not a per-user
// passphrase: there's no account/server to hold a secret, and the goal is
// to stop casual snooping (a mover or bystander scanning a sticker with
// their own phone), not to withstand someone who deliberately decompiles
// the app to extract the key. See DECISIONS.md.
//
// Construction: AES-256-CTR for confidentiality, plus an HMAC-SHA256 (of
// the IV + ciphertext) for integrity — encrypt-then-MAC, checked before
// ever attempting to decrypt, so a torn/dirty/foreign QR code fails
// cleanly instead of "decrypting" to garbled text. The text is compressed
// first, which keeps the printed code coarser and easier to scan.

import 'dart:convert';
import 'dart:io' show ZLibCodec;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:encrypt/encrypt.dart' as enc;

/// Every Packing Manifest QR payload starts with this, so the scanner can
/// tell "this is one of ours, decrypt it" apart from "this is someone
/// else's QR code" before even trying.
const String qrPayloadPrefix = 'PM2:';

final _zlib = ZLibCodec(level: 9, raw: true);

const int _ivLength = 16; // AES block size, required for CTR mode.
const int _macLength = 16; // Truncated HMAC-SHA256 — still 128 bits.

// A fixed, app-embedded AES-256 key. Not a secret derived from anything
// the user enters — see the file comment above for why that's the
// intentional design here.
final Uint8List _encKeyBytes = Uint8List.fromList([
  0x8f, 0x2a, 0x61, 0xd4, 0x09, 0x3c, 0x77, 0xb1,
  0x5e, 0x14, 0xa8, 0x6d, 0x33, 0xf0, 0x92, 0xc6,
  0x1b, 0x4e, 0xd7, 0x8a, 0x05, 0x6f, 0x23, 0x9d,
  0xc4, 0x3b, 0x81, 0x56, 0xfa, 0x0e, 0x67, 0x29,
]);

// A separate MAC key, derived from the encryption key by hashing it with a
// distinct label — simple key separation so the same raw key material
// isn't reused for two different cryptographic purposes.
final Uint8List _macKeyBytes = Uint8List.fromList(
    crypto.sha256.convert([..._encKeyBytes, ..._utf8('mac')]).bytes);

List<int> _utf8(String s) => utf8.encode(s);

final _cipher = enc.Encrypter(enc.AES(enc.Key(_encKeyBytes), mode: enc.AESMode.ctr));

Uint8List _hmac(Uint8List iv, Uint8List cipherBytes) {
  final full = crypto.Hmac(crypto.sha256, _macKeyBytes).convert([...iv, ...cipherBytes]).bytes;
  return Uint8List.fromList(full.sublist(0, _macLength));
}

bool _constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

/// Encrypts [plainText] (normally qrTextForBox's output) for embedding in
/// a QR code image.
String encryptQrPayload(String plainText) {
  final iv = enc.IV.fromSecureRandom(_ivLength);
  final cipherBytes = _cipher.encryptBytes(_zlib.encode(utf8.encode(plainText)), iv: iv).bytes;
  final mac = _hmac(iv.bytes, cipherBytes);
  final combined = Uint8List.fromList([...iv.bytes, ...cipherBytes, ...mac]);
  return '$qrPayloadPrefix${base64Url.encode(combined)}';
}

/// Decrypts a scanned QR payload back to its original text, or returns
/// null if it isn't a (valid, undamaged) Packing Manifest code — e.g. it's
/// some other app's QR code, or the sticker is torn/misread.
String? decryptQrPayload(String scanned) {
  if (!scanned.startsWith(qrPayloadPrefix)) return null;
  try {
    final combined = base64Url.decode(scanned.substring(qrPayloadPrefix.length));
    if (combined.length <= _ivLength + _macLength) return null;
    final iv = Uint8List.fromList(combined.sublist(0, _ivLength));
    final cipherBytes =
        Uint8List.fromList(combined.sublist(_ivLength, combined.length - _macLength));
    final providedMac = combined.sublist(combined.length - _macLength);

    final expectedMac = _hmac(iv, cipherBytes);
    if (!_constantTimeEquals(expectedMac, providedMac)) return null;

    final plainBytes = _cipher.decryptBytes(enc.Encrypted(cipherBytes), iv: enc.IV(iv));
    return utf8.decode(_zlib.decode(plainBytes));
  } catch (_) {
    return null;
  }
}
