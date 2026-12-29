import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/engine/box_items.dart';
import 'package:packing_manifest/engine/engine.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/models/move.dart';
import 'package:packing_manifest/models/photo.dart';
import 'package:packing_manifest/state/app_state.dart';

import '../test_helpers/fake_path_provider.dart';

void main() {
  late Directory dir;
  late AppState state;

  setUp(() async {
    dir = installFakePathProvider();
    state = AppState();
    await state.init();
    await state.saveBox(BoxItem(
      id: '',
      number: '1',
      from: 'Kitchen',
      to: 'Store room',
      contents: 'Plates, cups, pans',
      packed: true,
      arrived: true,
      mothballs: true,
      haltStop: true,
      haltNotes: 'cups',
    ));
  });

  tearDown(() => dir.deleteSync(recursive: true));

  BoxItem box() => state.activeMove.boxes.single;

  test('is remembered after a restart, a merge and an export', () async {
    await state.toggleItemTakenOut(box().id, 1);
    expect(matchesFilter(box(), BoxFilter.itemsOut), isTrue);

    final again = AppState();
    await again.init();
    expect(itemsTakenOut(again.activeMove.boxes.single), ['cups']);

    final exported = await state.exportMovePayload();
    await state.addImportedMoveAsNew(exported['move'] as Map<String, dynamic>);
    expect(itemsTakenOut(box()), ['cups']);
    await state.mergeImportedMove(Move.fresh('T').toJson());
    expect(itemsTakenOut(box()), ['cups']);

    await state.putAllItemsBack(box().id);
    expect(itemsTakenOut(box()), isEmpty);
    expect(matchesFilter(box(), BoxFilter.itemsOut), isFalse);
  });

  test('can be marked on a finished move, which otherwise stays locked', () async {
    await state.toggleMoveDone(state.activeMove.id);
    await state.toggleItemTakenOut(box().id, 0);
    expect(itemsTakenOut(box()), ['Plates']);
    await state.deleteBox(box().id);
    expect(state.activeMove.boxes, hasLength(1));
  });

  test('the next move starts with the same boxes and what to put back', () async {
    final photo = await state.photoStore.saveRaw(Uint8List.fromList([1]));
    await state.saveBox(
        box().copyWith(photos: [BoxPhoto(id: 'p', filename: photo)]), editingId: box().id);
    await state.toggleItemTakenOut(box().id, 1);
    final old = state.activeMove;
    final before = box();

    await state.createMove(name: 'Next', boxesFrom: old);

    final b = box();
    expect(b.id, isNot(before.id));
    expect(b.qrId, before.qrId);
    expect(itemsTakenOut(b), ['cups']);
    expect([b.from, b.to], ['Store room', '']);
    expect([b.packed, b.arrived, b.haltStop, b.haltNotes], [false, false, false, '']);
    expect(b.mothballs, isTrue);
    expect(b.photos.single.filename, photo);

    await state.putAllItemsBack(b.id);
    final oldBox = state.data.moves.firstWhere((m) => m.id == old.id).boxes.single;
    expect(itemsTakenOut(oldBox), ['cups'], reason: 'the old move is not changed');
    expect(oldBox.arrived, isTrue);

    await state.deleteMove(old.id);
    await state.emptyTrash();
    expect(await state.photoStore.readBytes(photo), isNotNull);
  });

  test('a deleted task can be brought back in place', () async {
    final texts = state.activeMove.tasks.map((t) => t.text).toList();
    final task = state.activeMove.tasks[2];
    await state.deleteTask(task.id);
    await state.restoreTask(task, 2);
    expect(state.activeMove.tasks.map((t) => t.text), texts);
  });
}
