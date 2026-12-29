// Export/import payload helpers.
//
// Locally, a box photo is stored as its own compressed .jpg file with only
// the relative filename kept in the JSON document (see PhotoStore). That is
// no good for the two-device exchange workflow: the receiving phone has no
// such file on disk. So export payloads additionally embed each photo's
// bytes as base64 (`dataBase64`), exactly as the prototype's browser-only
// localStorage blob always did; import decodes that base64 back out to a
// fresh local file and discards the embedded bytes.

import 'dart:convert';

import '../models/app_data.dart';
import '../models/move.dart';
import 'photo_store.dart';

Map<String, dynamic> _deepCopyJson(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

Future<void> _embedPhotosInBoxJson(
    Map<String, dynamic> boxJson, PhotoStore photoStore) async {
  final photos = (boxJson['photos'] as List?)?.cast<Map<String, dynamic>>();
  if (photos == null) return;
  for (final photoJson in photos) {
    final filename = photoJson['filename'] as String?;
    if (filename == null || filename.isEmpty) continue;
    final bytes = await photoStore.readBytes(filename);
    if (bytes != null) {
      photoJson['dataBase64'] = base64Encode(bytes);
    }
  }
}

Future<void> _embedPhotosInMoveJson(
    Map<String, dynamic> moveJson, PhotoStore photoStore) async {
  final boxes = (moveJson['boxes'] as List?)?.cast<Map<String, dynamic>>();
  if (boxes == null) return;
  for (final boxJson in boxes) {
    await _embedPhotosInBoxJson(boxJson, photoStore);
  }
}

Future<void> _decodePhotosInBoxJson(
    Map<String, dynamic> boxJson, PhotoStore photoStore) async {
  final photos = (boxJson['photos'] as List?)?.cast<Map<String, dynamic>>();
  if (photos == null) return;
  for (final photoJson in photos) {
    final b64 = photoJson['dataBase64'] as String?;
    if (b64 == null) continue;
    try {
      final bytes = base64Decode(b64);
      photoJson['filename'] = await photoStore.saveRaw(bytes);
    } catch (_) {
      // Corrupt embedded photo data — skip it rather than fail the import.
    }
    photoJson.remove('dataBase64');
  }
}

Future<void> _decodePhotosInMoveJson(
    Map<String, dynamic> moveJson, PhotoStore photoStore) async {
  final boxes = (moveJson['boxes'] as List?)?.cast<Map<String, dynamic>>();
  if (boxes == null) return;
  for (final boxJson in boxes) {
    await _decodePhotosInBoxJson(boxJson, photoStore);
  }
}

/// Builds the `{"type":"packing-manifest-move", ...}` export payload for a
/// single move, with every photo's bytes embedded as base64.
Future<Map<String, dynamic>> buildMoveExportPayload(
    Move move, PhotoStore photoStore) async {
  final moveJson = move.toJson();
  await _embedPhotosInMoveJson(moveJson, photoStore);
  return {
    'type': 'packing-manifest-move',
    'exportedAt': DateTime.now().millisecondsSinceEpoch,
    'move': moveJson,
  };
}

/// Builds the `{"type":"packing-manifest-backup", ...}` export payload for
/// the full local database, with every photo (including ones in Trash)
/// embedded as base64.
Future<Map<String, dynamic>> buildBackupExportPayload(
    AppData data, PhotoStore photoStore) async {
  final dbJson = data.toJson();
  for (final moveJson
      in (dbJson['moves'] as List).cast<Map<String, dynamic>>()) {
    await _embedPhotosInMoveJson(moveJson, photoStore);
  }
  final trashJson = dbJson['trash'] as Map<String, dynamic>;
  for (final tb
      in (trashJson['boxes'] as List).cast<Map<String, dynamic>>()) {
    await _embedPhotosInBoxJson(tb['box'] as Map<String, dynamic>, photoStore);
  }
  for (final tm
      in (trashJson['moves'] as List).cast<Map<String, dynamic>>()) {
    await _embedPhotosInMoveJson(tm['move'] as Map<String, dynamic>, photoStore);
  }
  return wrapBackupPayload(dbJson);
}

Map<String, dynamic> wrapBackupPayload(Map<String, dynamic> dbJson) => {
      'type': 'packing-manifest-backup',
      'exportedAt': DateTime.now().millisecondsSinceEpoch,
      'db': dbJson,
    };

/// Parses a single-move import payload's `move` object, decoding any
/// embedded base64 photos back out to fresh local files.
Future<Move> decodeImportedMove(
    Map<String, dynamic> moveJson, PhotoStore photoStore) async {
  final copy = _deepCopyJson(moveJson);
  await _decodePhotosInMoveJson(copy, photoStore);
  return Move.fromJson(copy);
}

/// Parses a full-backup import payload's `db` object, decoding any embedded
/// base64 photos (including ones in Trash) back out to fresh local files.
Future<AppData> decodeImportedBackup(
    Map<String, dynamic> dbJson, PhotoStore photoStore) async {
  final copy = _deepCopyJson(dbJson);
  for (final moveJson
      in (copy['moves'] as List? ?? []).cast<Map<String, dynamic>>()) {
    await _decodePhotosInMoveJson(moveJson, photoStore);
  }
  final trashJson = copy['trash'] as Map<String, dynamic>?;
  if (trashJson != null) {
    for (final tb
        in (trashJson['boxes'] as List? ?? []).cast<Map<String, dynamic>>()) {
      await _decodePhotosInBoxJson(tb['box'] as Map<String, dynamic>, photoStore);
    }
    for (final tm
        in (trashJson['moves'] as List? ?? []).cast<Map<String, dynamic>>()) {
      await _decodePhotosInMoveJson(tm['move'] as Map<String, dynamic>, photoStore);
    }
  }
  return AppData.fromJson(copy);
}
