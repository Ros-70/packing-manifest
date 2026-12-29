import 'package:flutter/foundation.dart';

import '../engine/box_items.dart';
import '../engine/engine.dart';
import '../engine/merge_tasks.dart';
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
    // Photos taken out of a box, or added to a form that was then cancelled.
    if (loadRecovery == LoadRecovery.none) await _eraseUnusedPhotos();
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    await store.save(_data);
    notifyListeners();
  }

  /// Erases photo files that no box (including ones in Trash) and no safety
  /// copy uses. Copied and merged lists share files, so usage is always
  /// worked out from all the data. Never call this while a box form could be
  /// open: its new photos aren't in the data until it is saved.
  Future<void> _eraseUnusedPhotos() async {
    try {
      final boxes = [
        for (final m in _data.moves) ...m.boxes,
        for (final t in _data.trash.moves) ...t.move.boxes,
        for (final t in _data.trash.boxes) t.box,
      ];
      final used = {
        for (final b in boxes)
          for (final photo in b.photos) photo.filename,
      };
      final unused =
          (await photoStore.listFilenames()).where((f) => !used.contains(f));
      if (unused.isEmpty) return;
      for (final f in await store.photosNotInSafetyCopies(unused)) {
        await photoStore.delete(f);
      }
    } catch (_) {
      // Only tidying up: it is tried again at the next launch.
    }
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
    Move? boxesFrom,
  }) async {
    final m = Move.fresh(name,
        from: from, to: to, date: date, halt: halt, ownerName: ownerName);
    if (boxesFrom != null) {
      m.boxes.addAll(boxesFrom.boxes.map((b) => b.readyForNextMove()));
    }
    _data.moves.add(m);
    _data.activeMoveId = m.id;
    resetBoxSearchAndFilter();
    await _persist();
  }

  /// Changes only the details given. A blank name keeps the old one.
  Future<void> updateMoveDetails(
    String moveId, {
    String? name,
    String? from,
    String? to,
    String? date,
    String? halt,
    String? ownerName,
  }) async {
    final idx = _data.moves.indexWhere((m) => m.id == moveId);
    if (idx == -1) return;
    final newName = name?.trim() ?? '';
    _touchEdit(_data.moves[idx].copyWith(
      name: newName.isEmpty ? null : newName,
      from: from,
      to: to,
      date: date,
      halt: halt,
      ownerName: ownerName,
    ));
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

  /// Deliberately allowed when the move is marked done: a box is often opened
  /// long after moving in, and this doesn't change the list itself.
  Future<void> toggleItemTakenOut(String boxId, int itemIndex) =>
      _setTakenOut(boxId, (b) => withItemToggled(b, itemIndex));

  Future<void> putAllItemsBack(String boxId) => _setTakenOut(boxId, (_) => []);

  Future<void> _setTakenOut(
      String boxId, List<String> Function(BoxItem) change) async {
    final mv = activeMove;
    final idx = mv.boxes.indexWhere((b) => b.id == boxId);
    if (idx == -1) return;
    mv.boxes[idx] = mv.boxes[idx].copyWith(takenOut: change(mv.boxes[idx]));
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

  // ===================== Scanned labels =====================
  /// The active list's boxes that a label belongs to. Usually one; two if
  /// both halves of a merged list already contained the same box.
  List<BoxItem> boxesWithLabel(String qrId) =>
      activeMove.boxes.where((b) => b.qrId == qrId).toList();

  /// Another list that has the box, for when the active one doesn't.
  Move? otherMoveWithLabel(String qrId) => _data.moves
      .where((m) => m.id != activeMove.id && m.boxes.any((b) => b.qrId == qrId))
      .firstOrNull;

  Future<void> markLabelledBox(String qrId, {bool? packed, bool? arrived}) async {
    if (activeMoveLocked) return;
    final mv = activeMove;
    for (var i = 0; i < mv.boxes.length; i++) {
      if (mv.boxes[i].qrId == qrId) {
        mv.boxes[i] = mv.boxes[i].copyWith(packed: packed, arrived: arrived);
      }
    }
    _touchEdit(mv);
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

  /// Undoes [deleteTask].
  Future<void> restoreTask(TaskItem task, int index) async {
    if (activeMoveLocked) return;
    final tasks = activeMove.tasks;
    tasks.insert(index.clamp(0, tasks.length), task);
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
    await _eraseUnusedPhotos();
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
    await _eraseUnusedPhotos();
  }

  Future<void> emptyTrash() async {
    _data.trash = Trash.empty();
    await _persist();
    await _eraseUnusedPhotos();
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
    // A box from an earlier merge keeps the owner it was given then.
    BoxItem owned(BoxItem b, String owner) =>
        b.copyWith(sourceOwner: b.sourceOwner ?? owner);
    final now = DateTime.now().millisecondsSinceEpoch;
    final combined = withMergedTasks(Move.fresh(
      'Combined: ${mine.name} + ${incoming.name}',
      from: mine.from.isNotEmpty ? mine.from : incoming.from,
      to: mine.to.isNotEmpty ? mine.to : incoming.to,
      date: mine.date.isNotEmpty ? mine.date : incoming.date,
      halt: mine.halt.isNotEmpty ? mine.halt : incoming.halt,
    ).copyWith(
      boxes: [
        for (final b in mineCopy.boxes) owned(b, mineOwner),
        for (final b in theirsCopy.boxes) owned(b, theirsOwner),
      ],
      combinedFrom:
          CombinedFrom(a: mine.name, b: incoming.name, importedAt: now),
      importedAt: now,
    ), mine: mine, theirs: incoming);
    _data.moves.add(combined);
    _data.activeMoveId = combined.id;
    resetBoxSearchAndFilter();
    await _persist();
  }

  Future<List<SafetyCopy>> listSafetyCopies() => store.listSafetyCopies();

  Future<void> deleteSafetyCopy(SafetyCopy copy) async {
    await store.deleteSafetyCopy(copy);
    await _eraseUnusedPhotos();
    notifyListeners();
  }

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
