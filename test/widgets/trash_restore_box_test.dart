import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/screens/trash_screen.dart';
import 'package:packing_manifest/state/app_state.dart';

import '../test_helpers/fake_path_provider.dart';
import '../test_helpers/widget_test_helpers.dart';

void main() {
  EditableText.debugDeterministicCursor = true;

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

  testWidgets('restores a trashed box back onto its move', (tester) async {
    await runAsyncPersist(tester, () async {
      await state.saveBox(BoxItem(id: '', number: '1'));
      await state.deleteBox(state.activeMove.boxes.first.id);
    });

    await tester.pumpWidget(wrapScreen(state, const TrashScreen()));
    await settle(tester);

    expect(find.textContaining('#1'), findsOneWidget);
    await tapAndPersist(tester, find.text('Restore'));

    expect(state.activeMove.boxes, hasLength(1));
    expect(state.data.trash.boxes, isEmpty);
  });
}
