import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/engine/box_qr.dart';
import 'package:packing_manifest/engine/engine.dart';
import 'package:packing_manifest/models/app_data.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/models/move.dart';
import 'package:packing_manifest/models/task_category.dart';
import 'package:packing_manifest/models/task_item.dart';
import 'package:packing_manifest/state/app_state.dart';

import '../test_helpers/fake_path_provider.dart';

void main() {
  late Directory dir;
  late AppState state;

  setUp(() async {
    dir = installFakePathProvider();
    state = AppState();
    await state.init();
  });

  tearDown(() => dir.deleteSync(recursive: true));

  String scan(Move move, BoxItem box) => readBoxQr(boxQrPayload(move, box))!.qrId;

  test('merging keeps custom tasks, ticks and categories from both lists', () async {
    await state.addTask('Defrost fridge', 'before');
    await state.toggleTaskDone(state.activeMove.tasks.first.id);
    final sharedCount = state.activeMove.tasks.length - 1;

    final theirs = Move.fresh('Theirs');
    theirs.tasks[1] = theirs.tasks[1].copyWith(done: true);
    theirs.taskCategories[0] = theirs.taskCategories[0].copyWith(name: 'Prep');
    theirs.taskCategories.add(TaskCategory(id: 'pets', name: 'Pets'));
    theirs.tasks.add(TaskItem(id: 'x', cat: 'pets', text: 'Vet visit', custom: true));
    await state.mergeImportedMove(theirs.toJson());

    final merged = state.activeMove;
    expect(merged.tasks, hasLength(sharedCount + 2));
    expect(merged.tasks.take(3).map((t) => t.done), [true, true, false]);
    expect(merged.tasks.map((t) => t.text), containsAll(['Defrost fridge', 'Vet visit']));
    expect(merged.taskCategories.map((c) => c.name),
        ['Before moving day', 'Moving day', 'After moving in', 'Pets']);
    final ids = merged.taskCategories.map((c) => c.id).toSet();
    expect(merged.tasks.every((t) => ids.contains(t.cat)), isTrue);
  });

  test('a second merge keeps the owners from the first', () async {
    await state.saveBox(BoxItem(id: '', number: '1'));
    final priya = Move.fresh('P', ownerName: 'Priya')..boxes.add(BoxItem(id: 'p', number: '2'));
    final sam = Move.fresh('S', ownerName: 'Sam')..boxes.add(BoxItem(id: 's', number: '3'));
    await state.mergeImportedMove(priya.toJson());
    await state.mergeImportedMove(sam.toJson());
    expect({for (final b in state.activeMove.boxes) b.number: b.sourceOwner},
        {'1': 'List A', '2': 'Priya', '3': 'Sam'});
  });

  group('labels', () {
    test('printed before merging still find their box afterwards', () async {
      await state.saveBox(BoxItem(id: '', number: '1'));
      final mine = scan(state.activeMove, state.activeMove.boxes.single);
      final theirs = Move.fresh('T')..boxes.add(BoxItem(id: 'theirs', number: '2'));
      final their = scan(theirs, theirs.boxes.single);

      await state.mergeImportedMove(theirs.toJson());
      await state.mergeImportedMove(Move.fresh('Third').toJson());

      expect(state.boxesWithLabel(mine).single.number, '1');
      expect(state.boxesWithLabel(their).single.number, '2');
      expect(state.activeMove.boxes.map((b) => scan(state.activeMove, b)), [mine, their]);

      final reopened = AppData.fromJson(
          jsonDecode(jsonEncode(state.data.toJson())) as Map<String, dynamic>);
      expect(reopened.activeMove().boxes.map((b) => b.qrId), [mine, their]);
    });

    test('tick off the right box, and only that one', () async {
      await state.saveBox(BoxItem(id: '', number: '1', contents: 'Plates'));
      await state.saveBox(BoxItem(id: '', number: '2'));
      final id = state.activeMove.boxes.first.qrId;

      await state.markLabelledBox(id, arrived: true);

      final boxes = state.activeMove.boxes;
      expect(boxes.map((b) => b.arrived), [true, false]);
      expect(boxes.map((b) => b.packed), [false, false]);
      expect(boxes.first.contents, 'Plates');
      await state.markLabelledBox(id, arrived: false);
      expect(state.activeMove.boxes.first.arrived, isFalse);
    });

    test('a finished move is not changed by scanning', () async {
      await state.saveBox(BoxItem(id: '', number: '1'));
      await state.toggleMoveDone(state.activeMove.id);
      await state.markLabelledBox(state.activeMove.boxes.first.qrId, packed: true);
      expect(state.activeMove.boxes.first.packed, isFalse);
    });

    test('a box in another list is found there', () async {
      await state.saveBox(BoxItem(id: '', number: '1'));
      final id = state.activeMove.boxes.first.qrId;
      final first = state.activeMove.id;
      await state.createMove(name: 'Second');
      expect(state.boxesWithLabel(id), isEmpty);
      expect(state.otherMoveWithLabel(id)!.id, first);
    });
  });

  test('changing move details leaves the boxes and other details alone', () async {
    await state.saveBox(BoxItem(id: '', number: '1'));
    final id = state.activeMove.id;
    await state.updateMoveDetails(id, from: 'Delhi', to: 'Mumbai', date: '2027-01-05');
    await state.updateMoveDetails(id, name: '  ', date: '');
    final mv = state.activeMove;
    expect([mv.name, mv.from, mv.to, mv.date], ['Packing List', 'Delhi', 'Mumbai', '']);
    expect(mv.boxes, hasLength(1));
  });

  test('duplicate numbers and the Not arrived filter', () {
    final move = Move.fresh('m')
      ..boxes.addAll([
        for (final n in ['2', 'k-1', '1', '2', 'k-1 ', '2', '3']) BoxItem(id: n, number: n),
      ]);
    expect(duplicateBoxNumbers(move).map((n) => n.trim()), ['2', 'k-1']);
    expect(matchesFilter(BoxItem(id: 'a', number: '1'), BoxFilter.notArrived), isTrue);
    expect(matchesFilter(BoxItem(id: 'a', number: '1', arrived: true), BoxFilter.notArrived),
        isFalse);
  });
}
