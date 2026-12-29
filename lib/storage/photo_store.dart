import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../util/uid.dart';

/// Manages the on-device `photos/` subfolder: compressing incoming images,
/// writing them as standalone .jpg files, and reading them back for display.
/// Only the relative filename is ever kept in the app's JSON document.
class PhotoStore {
  Directory? _photosDir;

  Future<Directory> _dir() async {
    if (_photosDir != null) return _photosDir!;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'photos'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _photosDir = dir;
    return dir;
  }

  /// Compresses [bytes] (resize so the longer side is <=1280px, JPEG ~72%
  /// quality — matching the prototype's canvas-based compression) and saves
  /// it under a fresh filename. Returns that relative filename.
  Future<String> saveCompressed(Uint8List bytes) async {
    final compressed = await FlutterImageCompress.compressWithList(
      bytes,
      minWidth: 1280,
      minHeight: 1280,
      quality: 72,
      format: CompressFormat.jpeg,
    );
    final dir = await _dir();
    final filename = '${uid()}.jpg';
    final file = File(p.join(dir.path, filename));
    await file.writeAsBytes(compressed, flush: true);
    return filename;
  }

  /// Writes already-decoded bytes (e.g. from a base64 import) verbatim,
  /// under a fresh filename, without re-compressing.
  Future<String> saveRaw(Uint8List bytes, {String ext = 'jpg'}) async {
    final dir = await _dir();
    final filename = '${uid()}.$ext';
    final file = File(p.join(dir.path, filename));
    await file.writeAsBytes(bytes, flush: true);
    return filename;
  }

  Future<File> fileFor(String filename) async {
    final dir = await _dir();
    return File(p.join(dir.path, filename));
  }

  Future<Uint8List?> readBytes(String filename) async {
    final file = await fileFor(filename);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  Future<List<String>> listFilenames() async {
    final dir = await _dir();
    return [
      await for (final entry in dir.list())
        if (entry is File) p.basename(entry.path),
    ];
  }

  Future<void> delete(String filename) async {
    final file = await fileFor(filename);
    if (await file.exists()) {
      await file.delete();
    }
  }
}
