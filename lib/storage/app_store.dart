import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/app_data.dart';
import 'export_import.dart';

/// How the last [AppStore.load] went, so the UI can tell the user.
enum LoadRecovery { none, fromPreviousSave, lost }

/// A snapshot taken automatically before a restore or a full wipe.
class SafetyCopy {
  final String path;
  final DateTime savedAt;
  final int moveCount;
  final int boxCount;

  /// In the same shape as an exported full backup, ready to import.
  final Map<String, dynamic> payload;

  SafetyCopy({
    required this.path,
    required this.savedAt,
    required this.moveCount,
    required this.boxCount,
    required this.payload,
  });
}

/// Reads and writes the single nested JSON document (moves → boxes →
/// photos, trash, theme) that is this app's entire local database — the
/// on-device replacement for the prototype's single `localStorage` blob.
class AppStore {
  static const _fileName = 'packing_manifest_data.json';
  static const _previousFileName = 'packing_manifest_data.previous.json';
  static const _tempFileName = 'packing_manifest_data.tmp';
  static const _damagedPrefix = 'packing_manifest_damaged_';
  static const _safetyPrefix = 'packing_manifest_safety_';

  LoadRecovery recovery = LoadRecovery.none;

  Future<void> _lastWrite = Future.value();

  Future<File> _file(String name) async {
    final docs = await getApplicationDocumentsDirectory();
    return File(p.join(docs.path, name));
  }

  Future<AppData> load() async {
    recovery = LoadRecovery.none;
    final main = await _file(_fileName);
    final previous = await _file(_previousFileName);

    final mainExisted = await main.exists();
    if (mainExisted) {
      final data = await _readOrSetAside(main);
      if (data != null) return data;
    }
    if (await previous.exists()) {
      final data = await _readOrSetAside(previous);
      if (data != null) {
        recovery = LoadRecovery.fromPreviousSave;
        return data;
      }
      recovery = LoadRecovery.lost;
    } else if (mainExisted) {
      recovery = LoadRecovery.lost;
    }
    return AppData.fresh();
  }

  /// Returns null if [file] can't be read, after renaming it so that later
  /// saves can never overwrite what might still be salvageable.
  Future<AppData?> _readOrSetAside(File file) async {
    try {
      final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      return AppData.fromJson(json);
    } catch (_) {
      final aside = await _file(
          '$_damagedPrefix${DateTime.now().microsecondsSinceEpoch}.json');
      await file.rename(aside.path);
      return null;
    }
  }

  /// Saves run strictly one after another, in the order they were requested.
  Future<void> save(AppData data) {
    final json = jsonEncode(data.toJson());
    final write = _lastWrite.then((_) => _replaceDataFile(json));
    _lastWrite = write.catchError((_) {});
    return write;
  }

  /// Never writes into the live file: a crash at any point leaves either the
  /// new version, or the previous one, complete on disk.
  Future<void> _replaceDataFile(String json) async {
    final main = await _file(_fileName);
    final temp = await _file(_tempFileName);
    await temp.writeAsString(json, flush: true);
    if (await main.exists()) {
      await main.rename((await _file(_previousFileName)).path);
    }
    await temp.rename(main.path);
  }

  /// Saves a timestamped copy of the current data before a destructive
  /// restore/wipe, so a mistake can be undone from the Backup screen.
  Future<String> saveSafetySnapshot(AppData data) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final file = await _file('$_safetyPrefix$now.json');
    await file.writeAsString(jsonEncode(wrapBackupPayload(data.toJson())),
        flush: true);
    return file.path;
  }

  Future<void> deleteSafetyCopy(SafetyCopy copy) => File(copy.path).delete();

  /// Which of [photoFilenames] can be erased without harming a safety copy.
  /// None of them while a damaged data file is being kept, because there is
  /// no telling which photos it needs.
  Future<List<String>> photosNotInSafetyCopies(
      Iterable<String> photoFilenames) async {
    var erasable = photoFilenames.toList();
    final docs = await getApplicationDocumentsDirectory();
    await for (final entry in docs.list()) {
      final name = p.basename(entry.path);
      if (entry is! File) continue;
      if (name.startsWith(_damagedPrefix)) return [];
      if (name.startsWith(_safetyPrefix)) {
        // Searched as plain text, so that an unreadable copy counts too.
        final text = latin1.decode(await entry.readAsBytes());
        erasable = erasable.where((f) => !text.contains(f)).toList();
      }
    }
    return erasable;
  }

  /// Every readable safety copy on this phone, newest first.
  Future<List<SafetyCopy>> listSafetyCopies() async {
    final docs = await getApplicationDocumentsDirectory();
    final copies = <SafetyCopy>[];
    await for (final entry in docs.list()) {
      final name = p.basename(entry.path);
      if (entry is! File || !name.startsWith(_safetyPrefix)) continue;
      final savedAt = int.tryParse(
          p.basenameWithoutExtension(name).substring(_safetyPrefix.length));
      if (savedAt == null) continue;
      try {
        final json = jsonDecode(await entry.readAsString()) as Map<String, dynamic>;
        // Copies made before version 1.1 hold the bare data, unwrapped.
        final payload = json.containsKey('db') ? json : wrapBackupPayload(json);
        final data = AppData.fromJson(payload['db'] as Map<String, dynamic>);
        copies.add(SafetyCopy(
          path: entry.path,
          savedAt: DateTime.fromMillisecondsSinceEpoch(savedAt),
          moveCount: data.moves.length,
          boxCount: data.moves.fold(0, (n, m) => n + m.boxes.length),
          payload: payload,
        ));
      } catch (_) {
        // An unreadable copy can't be restored, so it isn't offered.
      }
    }
    copies.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return copies;
  }
}
