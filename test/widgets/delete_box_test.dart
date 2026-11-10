import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/models/box_item.dart';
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

  testWidgets('deleting a box asks for confirmation and sends it to Trash',
      (tester) async {
    useTallViewport(tester);
    await runAsyncPersist(tester, () => state.saveBox(BoxItem(id: '', number: '3')));
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);

    await tester.tap(find.textContaining('#3'));
    await settle(tester);
    await tester.tap(find.text('✏️ Edit'));
    await settle(tester);

    await tester.tap(find.text('Delete box'));
    await settle(tester);
    expect(find.text('Delete'), findsWidgets);
    await tapAndPersist(tester, find.byKey(const Key('confirmPrimaryButton')));

    expect(state.activeMove.boxes, isEmpty);
    expect(state.data.trash.boxes, hasLength(1));
  });
}
