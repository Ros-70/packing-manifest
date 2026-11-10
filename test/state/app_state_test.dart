import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/models/move.dart';
import 'package:packing_manifest/models/photo.dart';
import 'package:packing_manifest/state/app_state.dart';

import '../test_helpers/fake_path_provider.dart';

void main() {
  late Directory tempDir;
  late AppState state;

  setUp(() async {
    tempDir = installFakePathProvider();
    state = AppState();
    await state.init();
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  group('box trash / restore', () {
    test('deleting a box moves it to trash and removes it from the move', () async {
      await state.saveBox(BoxItem(id: '', number: '1', contents: 'Plates'));
      final boxId = state.activeMove.boxes.first.id;

      await state.deleteBox(boxId);

      expect(state.activeMove.boxes, isEmpty);
      expect(state.data.trash.boxes, hasLength(1));
      expect(state.data.trash.boxes.first.box.number, '1');
    });

    test('restoring a trashed box puts it back on its move', () async {
      await state.saveBox(BoxItem(id: '', number: '1'));
      final boxId = state.activeMove.boxes.first.id;
      await state.deleteBox(boxId);
      final trashed = state.data.trash.boxes.first;

      await state.restoreTrashedBox(trashed);

      expect(state.activeMove.boxes, hasLength(1));
      expect(state.data.trash.boxes, isEmpty);
    });

    test(
        'deleting the parent move, then purging it, flags the orphaned trashed box',
        () async {
      await state.saveBox(BoxItem(id: '', number: '1'));
      final boxId = state.activeMove.boxes.first.id;
      await state.deleteBox(boxId);
      final trashedBox = state.data.trash.boxes.first;

      // Create a second move so the first can be deleted (can't delete the
      // only move), then delete + purge the original move.
      await state.createMove(name: 'Other move');
      final originalMoveId = trashedBox.moveId;
      await state.switchMove(originalMoveId);
      await state.deleteMove(originalMoveId);
      final trashedMove =
          state.data.trash.moves.firstWhere((m) => m.move.id == originalMoveId);
      await state.purgeTrashedMove(trashedMove);

      expect(state.trashedBoxCanRestore(trashedBox), false);
    });
  });

  group('move trash / restore', () {
    test("can't delete the only move", () async {
      final ok = await state.deleteMove(state.activeMove.id);
      expect(ok, false);
      expect(state.data.moves, hasLength(1));
    });

    test('deleting a move (with another present) moves it to trash', () async {
      await state.createMove(name: 'Second move');
      final firstMoveId = state.data.moves.first.id;

      final ok = await state.deleteMove(firstMoveId);

      expect(ok, true);
      expect(state.data.moves.any((m) => m.id == firstMoveId), false);
      expect(state.data.trash.moves, hasLength(1));
    });

    test('restoring a trashed move adds it back', () async {
      await state.createMove(name: 'Second move');
      final firstMoveId = state.data.moves.first.id;
      await state.deleteMove(firstMoveId);
      final trashed = state.data.trash.moves.first;

      await state.restoreTrashedMove(trashed);

      expect(state.data.moves.any((m) => m.id == firstMoveId), true);
      expect(state.data.trash.moves, isEmpty);
    });
  });

  group('merge-on-import', () {
    test(
        'merging combines both lists with sourceOwner tags and leaves originals untouched',
        () async {
      await state.saveBox(BoxItem(id: '', number: '1', contents: 'Mine'));
      final mineId = state.activeMove.id;
      final mineBoxIdBefore = state.activeMove.boxes.first.id;

      final incoming = Move.fresh('Their list', ownerName: 'Priya')
        ..boxes.add(BoxItem(id: 'their-box-1', number: '5', contents: 'Theirs'));

      await state.mergeImportedMove(incoming.toJson());

      final combined = state.activeMove;
      expect(combined.name, contains('Combined:'));
      expect(combined.boxes, hasLength(2));
      expect(combined.boxes.map((b) => b.sourceOwner).toSet(),
          {'List A', 'Priya'});
      expect(combined.combinedFrom, isNotNull);

      // Every copied box/move has a fresh id, distinct from the source.
      for (final b in combined.boxes) {
        expect(b.id, isNot('their-box-1'));
        expect(b.id, isNot(mineBoxIdBefore));
      }
      expect(combined.id, isNot(mineId));
      expect(combined.id, isNot(incoming.id));

      // Both originals are untouched: the source move still has its one
      // box, and the just-imported move is not itself in db.moves (only a
      // JSON payload was passed in — nothing from it was mutated).
      final original = state.data.moves.firstWhere((m) => m.id == mineId);
      expect(original.boxes, hasLength(1));
      expect(original.boxes.first.id, mineBoxIdBefore);
    });

    test('add-as-new-list keeps the imported move fully separate', () async {
      final incoming = Move.fresh('Their list')
        ..boxes.add(BoxItem(id: 'x', number: '9'));
      final originalMoveCount = state.data.moves.length;

      await state.addImportedMoveAsNew(incoming.toJson());

      expect(state.data.moves, hasLength(originalMoveCount + 1));
      final added = state.activeMove;
      expect(added.name, '${incoming.name} (imported)');
      expect(added.boxes.first.id, isNot('x'));
    });
  });

  group('backup restore / delete all data', () {
    test('restoreBackup saves a safety snapshot and swaps in the new data',
        () async {
      await state.saveBox(BoxItem(id: '', number: '1'));
      final before = await state.store.load();
      expect(before.moves.first.boxes, hasLength(1));

      final freshBackup = Move.fresh('Restored move');
      final backupDb = {
        'theme': 'light',
        'activeMoveId': freshBackup.id,
        'moves': [freshBackup.toJson()],
        'trash': {'boxes': [], 'moves': []},
      };

      final snapshotPath = await state.restoreBackup(backupDb);

      expect(File(snapshotPath).existsSync(), true);
      expect(state.data.moves, hasLength(1));
      expect(state.activeMove.name, 'Restored move');
    });

    test('deleteAllData saves a safety snapshot and resets to one fresh move',
        () async {
      await state.saveBox(BoxItem(id: '', number: '1'));
      await state.createMove(name: 'Second');

      final snapshotPath = await state.deleteAllData();

      expect(File(snapshotPath).existsSync(), true);
      expect(state.data.moves, hasLength(1));
      expect(state.activeMove.boxes, isEmpty);
    });
  });

  group('photo pipeline', () {
    test('a saved photo file exists on disk and its caption round-trips',
        () async {
      // A fake/injected image source — saveRaw skips native compression
      // (which needs a real platform plugin) but exercises the same
      // file-write + filename-in-JSON path saveCompressed uses.
      final bytes = Uint8List.fromList(List<int>.generate(32, (i) => i));
      final filename = await state.photoStore.saveRaw(bytes);

      final file = await state.photoStore.fileFor(filename);
      expect(await file.exists(), true);

      await state.saveBox(BoxItem(
        id: '',
        number: '1',
        photos: [BoxPhoto(id: 'p1', filename: filename, caption: 'Kitchen shelf')],
      ));

      await state.init(); // reload from disk to prove persistence round-trips
      final reloadedPhoto = state.activeMove.boxes.first.photos.first;
      expect(reloadedPhoto.filename, filename);
      expect(reloadedPhoto.caption, 'Kitchen shelf');
      final reloadedFile = await state.photoStore.fileFor(reloadedPhoto.filename);
      expect(await reloadedFile.exists(), true);
    });
  });

  group('task categories', () {
    test('a new move starts with the three default categories', () {
      final names = state.activeMove.taskCategories.map((c) => c.name).toList();
      expect(names, ['Before moving day', 'Moving day', 'After moving in']);
    });

    test('addTaskCategory appends a new category', () async {
      await state.addTaskCategory('Pets');
      expect(state.activeMove.taskCategories.map((c) => c.name), contains('Pets'));
    });

    test('renameTaskCategory updates its name without changing its id', () async {
      final cat = state.activeMove.taskCategories.first;
      await state.renameTaskCategory(cat.id, 'Before the big day');
      expect(state.activeMove.taskCategories.first.id, cat.id);
      expect(state.activeMove.taskCategories.first.name, 'Before the big day');
    });

    test('deleteTaskCategory reassigns its tasks to the first remaining category',
        () async {
      final before = state.activeMove.taskCategories[0];
      final day = state.activeMove.taskCategories[1];
      await state.addTask('Feed the cat', before.id);
      final ok = await state.deleteTaskCategory(before.id);

      expect(ok, true);
      expect(state.activeMove.taskCategories.any((c) => c.id == before.id), false);
      final movedTask =
          state.activeMove.tasks.firstWhere((t) => t.text == 'Feed the cat');
      expect(movedTask.cat, day.id);
    });

    test("can't delete the only remaining category", () async {
      final cats = [...state.activeMove.taskCategories];
      for (final cat in cats.skip(1)) {
        await state.deleteTaskCategory(cat.id);
      }
      expect(state.activeMove.taskCategories, hasLength(1));

      final ok = await state.deleteTaskCategory(state.activeMove.taskCategories.first.id);

      expect(ok, false);
      expect(state.activeMove.taskCategories, hasLength(1));
    });
  });

  group('a move marked done is locked', () {
    test('activeMoveLocked reflects the move\'s status', () async {
      expect(state.activeMoveLocked, false);
      await state.toggleMoveDone(state.activeMove.id);
      expect(state.activeMoveLocked, true);
      await state.toggleMoveDone(state.activeMove.id);
      expect(state.activeMoveLocked, false);
    });

    test('blocks box add/edit/delete and the fragile-sticker toggle', () async {
      await state.saveBox(BoxItem(id: '', number: '1', fragile: true));
      final boxId = state.activeMove.boxes.first.id;
      await state.toggleMoveDone(state.activeMove.id);

      await state.saveBox(BoxItem(id: '', number: '2'));
      expect(state.activeMove.boxes, hasLength(1), reason: 'add should be blocked');

      await state.saveBox(
        state.activeMove.boxes.first.copyWith(contents: 'changed'),
        editingId: boxId,
      );
      expect(state.activeMove.boxes.first.contents, '', reason: 'edit should be blocked');

      await state.toggleFragileSticker(boxId);
      expect(state.activeMove.boxes.first.fragileSticker, false,
          reason: 'sticker toggle should be blocked');

      await state.deleteBox(boxId);
      expect(state.activeMove.boxes, hasLength(1), reason: 'delete should be blocked');
    });

    test('blocks task add/toggle/delete and category add/rename/delete', () async {
      final cat = state.activeMove.taskCategories.first;
      await state.toggleMoveDone(state.activeMove.id);

      final tasksBefore = state.activeMove.tasks.length;
      await state.addTask('New task', cat.id);
      expect(state.activeMove.tasks.length, tasksBefore, reason: 'add task should be blocked');

      final task = state.activeMove.tasks.first;
      await state.toggleTaskDone(task.id);
      expect(state.activeMove.tasks.first.done, task.done,
          reason: 'toggling a task should be blocked');

      await state.deleteTask(task.id);
      expect(state.activeMove.tasks.length, tasksBefore, reason: 'delete task should be blocked');

      final catsBefore = state.activeMove.taskCategories.length;
      await state.addTaskCategory('Pets');
      expect(state.activeMove.taskCategories.length, catsBefore,
          reason: 'add category should be blocked');

      await state.renameTaskCategory(cat.id, 'Renamed');
      expect(state.activeMove.taskCategories.first.name, cat.name,
          reason: 'rename category should be blocked');

      final deleted = await state.deleteTaskCategory(cat.id);
      expect(deleted, false, reason: 'delete category should be blocked');
      expect(state.activeMove.taskCategories.length, catsBefore);
    });

    test('reopening unlocks it again', () async {
      await state.saveBox(BoxItem(id: '', number: '1'));
      await state.toggleMoveDone(state.activeMove.id);
      await state.saveBox(BoxItem(id: '', number: '2'));
      expect(state.activeMove.boxes, hasLength(1));

      await state.toggleMoveDone(state.activeMove.id);
      await state.saveBox(BoxItem(id: '', number: '2'));
      expect(state.activeMove.boxes, hasLength(2));
    });
  });
}
