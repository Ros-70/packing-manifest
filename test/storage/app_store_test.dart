import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/models/app_data.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/models/move.dart';
import 'package:packing_manifest/state/app_state.dart';
import 'package:packing_manifest/storage/app_store.dart';
import 'package:packing_manifest/util/uid.dart';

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

  File dataFile() => File('${dir.path}/packing_manifest_data.json');
  File previousFile() => File('${dir.path}/packing_manifest_data.previous.json');
  List<File> filesStartingWith(String prefix) => dir
      .listSync()
      .whereType<File>()
      .where((f) => f.uri.pathSegments.last.startsWith(prefix))
      .toList();
  void truncate(File f) {
    final raw = f.readAsStringSync();
    f.writeAsStringSync(raw.substring(0, raw.length ~/ 2));
  }

  Future<AppState> relaunch() async {
    final s = AppState();
    await s.init();
    return s;
  }

  Future<void> addBox(String number) =>
      state.saveBox(BoxItem(id: '', number: number));

  group('damaged data file', () {
    test('first launch is not reported as a problem', () {
      expect(state.loadRecovery, LoadRecovery.none);
    });

    test('falls back to the previous save and keeps the damaged file', () async {
      await addBox('1');
      await addBox('2');
      truncate(dataFile());

      final again = await relaunch();

      expect(again.activeMove.boxes.map((b) => b.number), ['1']);
      expect(again.loadRecovery, LoadRecovery.fromPreviousSave);
      expect(filesStartingWith('packing_manifest_damaged_'), hasLength(1));

      await again.toggleTheme();
      final third = await relaunch();
      expect(third.activeMove.boxes, hasLength(1));
      expect(third.loadRecovery, LoadRecovery.none);
    });

    test('a crash between the two renames still opens the previous save', () async {
      await addBox('1');
      await addBox('2');
      dataFile().deleteSync();

      final again = await relaunch();

      expect(again.activeMove.boxes, hasLength(1));
      expect(again.loadRecovery, LoadRecovery.fromPreviousSave);
    });

    test('with both files damaged, neither is overwritten by later saves', () async {
      await addBox('1');
      await addBox('2');
      truncate(dataFile());
      truncate(previousFile());

      final again = await relaunch();
      expect(again.loadRecovery, LoadRecovery.lost);
      await again.toggleTheme();
      await again.toggleTheme();

      expect(filesStartingWith('packing_manifest_damaged_'), hasLength(2));
    });
  });

  test('overlapping saves all land, in order', () async {
    final saves = [
      for (var i = 0; i < 50; i++) state.updateMoveDetails(state.activeMove.id, name: 'n$i'),
    ];
    await Future.wait(saves);
    expect((await relaunch()).activeMove.name, 'n49');
  });

  group('safety copies', () {
    test('delete ALL data can be undone from the copy', () async {
      await addBox('7');
      await state.deleteAllData();
      expect(state.activeMove.boxes, isEmpty);

      final copy = (await state.listSafetyCopies()).single;
      expect(copy.boxCount, 1);
      expect(copy.payload['type'], 'packing-manifest-backup');
      await state.restoreBackup(copy.payload['db'] as Map<String, dynamic>);

      expect(state.activeMove.boxes.single.number, '7');
    });

    test('copies made by older versions are listed too', () async {
      await addBox('7');
      File('${dir.path}/packing_manifest_safety_1700000000000.json')
          .writeAsStringSync(jsonEncode(state.data.toJson()));

      final copy = (await state.listSafetyCopies()).single;

      expect(copy.boxCount, 1);
      expect(copy.payload['type'], 'packing-manifest-backup');
    });
  });

  group('ids', () {
    test('are distinct when many are made at once', () {
      expect(List.generate(20000, (_) => uid()).toSet(), hasLength(20000));
    });

    test('duplicates in existing data are repaired on load', () {
      final move = Move.fresh('m')
        ..boxes.addAll([
          BoxItem(id: 'same', number: '1'),
          BoxItem(id: 'same', number: '2'),
        ]);
      final json = jsonDecode(jsonEncode(AppData(moves: [move]).toJson()));

      final boxes = AppData.fromJson(json as Map<String, dynamic>).moves.single.boxes;

      expect(boxes.map((b) => b.number), ['1', '2']);
      expect(boxes.first.id, 'same');
      expect(boxes.last.id, isNot('same'));
    });
  });
}
