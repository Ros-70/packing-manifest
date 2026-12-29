import '../models/box_item.dart';
import '../models/move.dart';
import 'engine.dart';
import 'qr_crypto.dart';

/// The longest payload a label's QR code may carry. At medium error
/// correction this is QR version 18 (89 x 89 squares), which still prints at
/// about 0.36 mm per square on a label — coarse enough for a phone camera.
const int maxQrPayloadLength = 560;

const String _cutShortNote = '… (cut short — full list is in the app)';

/// What a scanned label says: the box's [BoxItem.qrId], and readable text.
class ScannedBox {
  final String qrId;
  final String text;
  ScannedBox({required this.qrId, required this.text});
}

/// The encrypted text for [box]'s QR code. A list too long to fit is cut
/// short; contents come last in the text, so everything else survives.
///
/// The box id is included so a printed label can be matched to its box even
/// after the box has been renumbered.
String boxQrPayload(Move move, BoxItem box) {
  final runes = qrTextForBox(move, box).runes.toList();
  var payload = encryptQrPayload('${box.qrId}\n${String.fromCharCodes(runes)}');
  var keep = runes.length;
  while (payload.length > maxQrPayloadLength && keep > 0) {
    keep = (keep * 0.95).floor();
    final cut = String.fromCharCodes(runes.take(keep));
    payload = encryptQrPayload('${box.qrId}\n$cut$_cutShortNote');
  }
  return payload;
}

/// Returns null if [scanned] isn't an intact Packing Manifest label.
ScannedBox? readBoxQr(String scanned) {
  final plain = decryptQrPayload(scanned);
  if (plain == null) return null;
  final split = plain.indexOf('\n');
  if (split == -1) return null;
  return ScannedBox(
      qrId: plain.substring(0, split), text: plain.substring(split + 1));
}
