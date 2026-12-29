import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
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
  });

  tearDown(() => dir.deleteSync(recursive: true));

  Set<String> photosOnDisk() => Directory('${dir.path}/photos')
      .listSync()
      .map((f) => f.uri.pathSegments.last)
      .toSet();

  /// Adds a box with one photo and returns the photo's filename.
  Future<String> addBoxWithPhoto(String number) async {
    final name = await state.photoStore.saveRaw(Uint8List.fromList([1, 2, 3]));
    await state.saveBox(BoxItem(
        id: '', number: number, photos: [BoxPhoto(id: 'p$number', filename: name)]));
    return name;
  }

  String boxId(String number) =>
      state.activeMove.boxes.firstWhere((b) => b.number == number).id;

  test('a box in Trash keeps its photo until the trash is emptied', () async {
    final kept = await addBoxWithPhoto('1');
    final gone = await addBoxWithPhoto('2');
    await state.deleteBox(boxId('2'));
    expect(photosOnDisk(), {kept, gone});

    await state.emptyTrash();

    expect(photosOnDisk(), {kept});
  });

  test('deleting one box forever erases only its photo', () async {
    await addBoxWithPhoto('1');
    final two = await addBoxWithPhoto('2');
    await state.deleteBox(boxId('1'));
    await state.deleteBox(boxId('2'));

    await state.purgeTrashedBox(state.data.trash.boxes.first);

    expect(photosOnDisk(), {two});
  });

  test('a photo shared with a merged list survives the original going', () async {
    final photo = await addBoxWithPhoto('1');
    final original = state.activeMove.id;
    await state.mergeImportedMove(Move.fresh('Theirs').toJson());

    await state.deleteMove(original);
    await state.purgeTrashedMove(state.data.trash.moves.single);
    expect(photosOnDisk(), {photo});

    final combined = state.activeMove.id;
    await state.createMove(name: 'Other');
    await state.deleteMove(combined);
    await state.emptyTrash();
    expect(photosOnDisk(), isEmpty);
  });

  test('a safety copy protects its photos until it is deleted', () async {
    final photo = await addBoxWithPhoto('1');
    await state.deleteAllData();
    await state.emptyTrash();
    await AppState().init();
    expect(photosOnDisk(), {photo});

    final copy = (await state.listSafetyCopies()).single;
    await state.restoreBackup(copy.payload['db'] as Map<String, dynamic>);
    for (final c in await state.listSafetyCopies()) {
      await state.deleteSafetyCopy(c);
    }
    expect(photosOnDisk(), {photo}, reason: 'the restored box uses it');

    await state.deleteBox(boxId('1'));
    await state.emptyTrash();
    expect(photosOnDisk(), isEmpty);
  });

  test('photos from a cancelled form are erased at the next launch', () async {
    final used = await addBoxWithPhoto('1');
    await state.photoStore.saveRaw(Uint8List.fromList([9]));

    await AppState().init();

    expect(photosOnDisk(), {used});
  });

  test('nothing is erased when the data file was damaged', () async {
    await addBoxWithPhoto('1');
    await addBoxWithPhoto('2');
    final before = photosOnDisk();
    final file = File('${dir.path}/packing_manifest_data.json');
    file.writeAsStringSync(file.readAsStringSync().substring(0, 200));

    final recovered = AppState();
    await recovered.init();
    await recovered.emptyTrash();
    await AppState().init();

    expect(photosOnDisk(), before);
  });

  test('photos are still inside an export', () async {
    await addBoxWithPhoto('1');
    final json = jsonEncode(await state.exportBackupPayload());
    expect(json, contains(base64Encode([1, 2, 3])));
  });
}
