import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/app_data.dart';

/// Reads and writes the single nested JSON document (moves → boxes →
/// photos, trash, theme) that is this app's entire local database — the
/// on-device replacement for the prototype's single `localStorage` blob.
class AppStore {
  static const _fileName = 'packing_manifest_data.json';
  static const _safetyPrefix = 'packing_manifest_safety_';

  Future<File> _dbFile() async {
    final docs = await getApplicationDocumentsDirectory();
    return File(p.join(docs.path, _fileName));
  }

  Future<AppData> load() async {
    try {
      final file = await _dbFile();
      if (await file.exists()) {
        final raw = await file.readAsString();
        final json = jsonDecode(raw) as Map<String, dynamic>;
        return AppData.fromJson(json);
      }
    } catch (_) {
      // Corrupt or unreadable file — fall through to a fresh database
      // rather than crashing on launch.
    }
    return AppData.fresh();
  }

  Future<void> save(AppData data) async {
    final file = await _dbFile();
    await file.writeAsString(jsonEncode(data.toJson()), flush: true);
  }

  /// Saves a timestamped copy of the current data before a destructive
  /// restore/wipe, so a mistake can be manually recovered later.
  Future<String> saveSafetySnapshot(AppData data) async {
    final docs = await getApplicationDocumentsDirectory();
    final name = '$_safetyPrefix${DateTime.now().millisecondsSinceEpoch}.json';
    final file = File(p.join(docs.path, name));
    await file.writeAsString(jsonEncode(data.toJson()), flush: true);
    return file.path;
  }
}
