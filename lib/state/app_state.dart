import 'package:flutter/foundation.dart';

import '../engine/engine.dart';
import '../models/app_data.dart';
import '../models/box_item.dart';
import '../models/combined_from.dart';
import '../models/move.dart';
import '../models/task_category.dart';
import '../models/task_item.dart';
import '../models/trash_entry.dart';
import '../storage/app_store.dart';
import '../storage/export_import.dart';
import '../storage/photo_store.dart';
import '../util/uid.dart';

/// Central app state — owns the single AppData document, persists every
/// mutation, and exposes the same operations as the prototype's inline
/// event handlers (touchEdit/touchEntry, trash-not-delete, merge-on-import,
/// typed-word-gated destructive actions are enforced by the UI layer that
/// calls these).
class AppState extends ChangeNotifier {
  final AppStore store;
  final PhotoStore photoStore;

  AppState({AppStore? store, PhotoStore? photoStore})
      : store = store ?? AppStore(),
        photoStore = photoStore ?? PhotoStore();

  AppData _data = AppData.fresh();
  bool _loaded = false;

  AppData get data => _data;
  bool get loaded => _loaded;

  /// Set when the data file was damaged at launch; the shell tells the user
  /// once and resets it.
  LoadRecovery loadRecovery = LoadRecovery.none;

  // Transient (not persisted) Boxes-tab search/filter state.
  BoxFilter boxFilter = BoxFilter.all;
  String boxSearchText = '';

  void setBoxFilter(BoxFilter f) {
    boxFilter = f;
    notifyListeners();
  }

  void setBoxSearchText(String s) {
    boxSearchText = s;
    notifyListeners();
  }

  void resetBoxSearchAndFilter() {
    boxFilter = BoxFilter.all;
    boxSearchText = '';
    notifyListeners();
  }

  Move get activeMove => _data.activeMove();

  /// A move marked done is frozen: its boxes and tasks can no longer be
  /// added, edited or deleted until it's reopened. Checked both here (as
  /// a last line of defense) and in the UI, which should avoid even
  /// offering these actions while locked.
  bool get activeMoveLocked => activeMove.status == MoveStatus.completed;

  Future<void> init() async {
    _data = await store.load();
    loadRecovery = store.recovery;
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    await store.save(_data);
    notifyListeners();
  }

  void _touchEdit(Move mv) {
    final idx = _data.moves.indexWhere((m) => m.id == mv.id);
    if (idx == -1) return;
    _data.moves[idx] = mv.copyWith(
      lastEditAt: DateTime.now().millisecondsSinceEpoch,
    );
  }

  void _touchEntry(Move mv) {
    final idx = _data.moves.indexWhere((m) => m.id == mv.id);
    if (idx == -1) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    _data.moves[idx] = mv.copyWith(lastEntryAt: now, lastEditAt: now);
  }

  Move _findMove(String id) => _data.moves.firstWhere((m) => m.id == id);

  Future<void> markPhotoExplainerShown() async {
    if (_data.photoExplainerShown) return;
    _data.photoExplainerShown = true;
    await _persist();
  }

  bool get scanExplainerShown => _data.scanExplainerShown;

  Future<void> markScanExplainerShown() async {
    if (_data.scanExplainerShown) return;
    _data.scanExplainerShown = true;
    await _persist();
  }

  // ===================== Theme =====================
  Future<void> toggleTheme() async {
    _data.theme =
        _data.theme == AppTheme.dark ? AppTheme.light : AppTheme.dark;
    await _persist();
  }

  // ===================== Moves =====================
  Future<void> switchMove(String id) async {
    _data.activeMoveId = id;
    resetBoxSearchAndFilter();
    await _persist();
  }

  Future<void> createMove({
    required String name,
    String from = '',
    String to = '',
    String date = '',
    String halt = '',
    String ownerName = '',
  }) async {
    final m = Move.fresh(name,
        from: from, to: to, date: date, halt: halt, ownerName: ownerName);
    _data.moves.add(m);
    _data.activeMoveId = m.id;
    resetBoxSearchAndFilter();
    await _persist();
  }

  Future<void> renameMove(String moveId, String newName) async {
    final idx = _data.moves.indexWhere((m) => m.id == moveId);
    if (idx == -1) return;
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final mv = _data.moves[idx];
    _data.moves[idx] = mv.copyWith(name: trimmed);
    _touchEdit(_data.moves[idx]);
    await _persist();
  }

  Future<void> toggleMoveDone(String moveId) async {
    final idx = _data.moves.indexWhere((m) => m.id == moveId);
    if (idx == -1) return;
    final mv = _data.moves[idx];
    _data.moves[idx] = mv.copyWith(
      status: mv.status == MoveStatus.completed
          ? MoveStatus.active
          : MoveStatus.completed,
    );
    await _persist();
  }

  /// Returns false if this was the user's only move (can't delete it).
  Future<bool> deleteMove(String moveId) async {
    if (_data.moves.length <= 1) return false;
    final mv = _findMove(moveId);
    _data.moves.removeWhere((m) => m.id == moveId);
    _data.trash.moves.add(TrashedMove(
      move: mv,
      deletedAt: DateTime.now().millisecondsSinceEpoch,
    ));
    if (_data.activeMoveId == moveId) {
      _data.activeMoveId = _data.moves.first.id;
    }
    await _persist();
    return true;
  }

  // ===================== Boxes =====================
  String suggestNextBoxNumber() => nextBoxNumber(activeMove);

  Future<void> saveBox(BoxItem box, {String? editingId}) async {
    if (activeMoveLocked) return;
    final mv = activeMove;
    if (editingId != null) {
      final idx = mv.boxes.indexWhere((b) => b.id == editingId);
      if (idx != -1) {
        mv.boxes[idx] = box.withId(editingId);
      }
      _touchEdit(mv);
    } else {
      mv.boxes.add(box.withId(uid()));
      _touchEntry(mv);
    }
    await _persist();
  }

  Future<void> deleteBox(String boxId) async {
    if (activeMoveLocked) return;
    final mv = activeMove;
    final box = mv.boxes.firstWhere((b) => b.id == boxId);
    mv.boxes.removeWhere((b) => b.id == boxId);
    _data.trash.boxes.add(TrashedBox(
      box: box,
      moveId: mv.id,
      moveName: mv.name,
      deletedAt: DateTime.now().millisecondsSinceEpoch,
    ));
    _touchEdit(mv);
    await _persist();
  }

  Future<void> toggleFragileSticker(String boxId) async {
    if (activeMoveLocked) return;
    final mv = activeMove;
    final idx = mv.boxes.indexWhere((b) => b.id == boxId);
    if (idx == -1) return;
    final b = mv.boxes[idx];
    mv.boxes[idx] = b.copyWith(fragileSticker: !b.fragileSticker);
    await _persist();
  }

  // ===================== Tasks =====================
  Future<void> toggleTaskDone(String taskId) async {
    if (activeMoveLocked) return;
    final mv = activeMove;
    final idx = mv.tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final t = mv.tasks[idx];
    mv.tasks[idx] = t.copyWith(done: !t.done);
    await _persist();
  }

  Future<void> deleteTask(String taskId) async {
    if (activeMoveLocked) return;
    final mv = activeMove;
    mv.tasks.removeWhere((t) => t.id == taskId);
    await _persist();
  }

  Future<void> addTask(String text, String catId) async {
    if (activeMoveLocked) return;
    final mv = activeMove;
    mv.tasks.add(TaskItem(id: uid(), cat: catId, text: text, custom: true));
    await _persist();
  }

  // ===================== Task categories =====================
  Future<void> addTaskCategory(String name) async {
    if (activeMoveLocked) return;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    activeMove.taskCategories.add(TaskCategory(id: uid(), name: trimmed));
    await _persist();
  }

  Future<void> renameTaskCategory(String catId, String newName) async {
    if (activeMoveLocked) return;
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final mv = activeMove;
    final idx = mv.taskCategories.indexWhere((c) => c.id == catId);
    if (idx == -1) return;
    mv.taskCategories[idx] = mv.taskCategories[idx].copyWith(name: trimmed);
    await _persist();
  }

  /// Returns false if this was the move's only category (can't delete it —
  /// tasks need somewhere to live). Otherwise deletes it and reassigns any
  /// of its tasks to the first remaining category.
  Future<bool> deleteTaskCategory(String catId) async {
    if (activeMoveLocked) return false;
    final mv = activeMove;
    if (mv.taskCategories.length <= 1) return false;
    final remaining = mv.taskCategories.where((c) => c.id != catId).toList();
    final fallbackId = remaining.first.id;
    for (var i = 0; i < mv.tasks.length; i++) {
      if (mv.tasks[i].cat == catId) {
        mv.tasks[i] = mv.tasks[i].copyWith(cat: fallbackId);
      }
    }
    mv.taskCategories.removeWhere((c) => c.id == catId);
    await _persist();
    return true;
  }

  // ===================== Trash =====================
  Future<void> restoreTrashedMove(TrashedMove t) async {
    _data.moves.add(t.move);
    _data.trash.moves.remove(t);
    await _persist();
  }

  Future<void> purgeTrashedMove(TrashedMove t) async {
    _data.trash.moves.remove(t);
    await _persist();
  }

  bool trashedBoxCanRestore(TrashedBox t) =>
      _data.moves.any((m) => m.id == t.moveId);

  Future<void> restoreTrashedBox(TrashedBox t) async {
    if (!trashedBoxCanRestore(t)) return;
    final mv = _data.moves.firstWhere((m) => m.id == t.moveId);
    mv.boxes.add(t.box);
    _data.trash.boxes.remove(t);
    await _persist();
  }

  Future<void> purgeTrashedBox(TrashedBox t) async {
    _data.trash.boxes.remove(t);
    await _persist();
  }

  Future<void> emptyTrash() async {
    _data.trash = Trash.empty();
    await _persist();
  }

  // ===================== Backup / export / import / merge =====================
  Future<Map<String, dynamic>> exportMovePayload() =>
      buildMoveExportPayload(activeMove, photoStore);

  Future<Map<String, dynamic>> exportBackupPayload() =>
      buildBackupExportPayload(_data, photoStore);

  Future<void> addImportedMoveAsNew(Map<String, dynamic> moveJson) async {
    final incoming = await decodeImportedMove(moveJson, photoStore);
    final copy = incoming.cloneWithFreshIds().copyWith(
          name: '${incoming.name} (imported)',
          importedAt: DateTime.now().millisecondsSinceEpoch,
        );
    _data.moves.add(copy);
    _data.activeMoveId = copy.id;
    resetBoxSearchAndFilter();
    await _persist();
  }

  Future<void> mergeImportedMove(Map<String, dynamic> moveJson) async {
    final incoming = await decodeImportedMove(moveJson, photoStore);
    final mine = activeMove;
    final mineCopy = mine.cloneWithFreshIds();
    final theirsCopy = incoming.cloneWithFreshIds();
    final mineOwner = mine.ownerName.isNotEmpty ? mine.ownerName : 'List A';
    final theirsOwner =
        incoming.ownerName.isNotEmpty ? incoming.ownerName : 'List B';
    mineCopy.boxes
        .setAll(0, mineCopy.boxes.map((b) => b.copyWith(sourceOwner: mineOwner)));
    theirsCopy.boxes.setAll(
        0, theirsCopy.boxes.map((b) => b.copyWith(sourceOwner: theirsOwner)));
    final now = DateTime.now().millisecondsSinceEpoch;
    final combined = Move.fresh(
      'Combined: ${mine.name} + ${incoming.name}',
      from: mine.from.isNotEmpty ? mine.from : incoming.from,
      to: mine.to.isNotEmpty ? mine.to : incoming.to,
      date: mine.date.isNotEmpty ? mine.date : incoming.date,
      halt: mine.halt.isNotEmpty ? mine.halt : incoming.halt,
    ).copyWith(
      boxes: [...mineCopy.boxes, ...theirsCopy.boxes],
      combinedFrom:
          CombinedFrom(a: mine.name, b: incoming.name, importedAt: now),
      importedAt: now,
    );
    _data.moves.add(combined);
    _data.activeMoveId = combined.id;
    resetBoxSearchAndFilter();
    await _persist();
  }

  Future<List<SafetyCopy>> listSafetyCopies() => store.listSafetyCopies();

  /// Returns the path of the safety snapshot saved just before the restore.
  Future<String> restoreBackup(Map<String, dynamic> dbJson) async {
    final snapshotPath = await store.saveSafetySnapshot(_data);
    final restored = await decodeImportedBackup(dbJson, photoStore);
    _data = restored;
    resetBoxSearchAndFilter();
    await _persist();
    return snapshotPath;
  }

  /// Returns the path of the safety snapshot saved just before the wipe.
  Future<String> deleteAllData() async {
    final snapshotPath = await store.saveSafetySnapshot(_data);
    final theme = _data.theme;
    final m = Move.fresh('Packing List');
    _data = AppData(theme: theme, activeMoveId: m.id, moves: [m]);
    resetBoxSearchAndFilter();
    await _persist();
    return snapshotPath;
  }
}
