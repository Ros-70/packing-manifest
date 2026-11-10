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

  testWidgets('empty trash permanently is gated by typing DELETE', (tester) async {
    await runAsyncPersist(tester, () async {
      await state.saveBox(BoxItem(id: '', number: '1'));
      await state.deleteBox(state.activeMove.boxes.first.id);
    });

    await tester.pumpWidget(wrapScreen(state, const TrashScreen()));
    await settle(tester);

    await tester.tap(find.text('Empty trash permanently'));
    await settle(tester);

    // Tapping confirm without typing the word does nothing; the sheet
    // stays open so the word can still be entered.
    await tester.tap(find.byKey(const Key('confirmPrimaryButton')));
    await settle(tester);
    expect(state.data.trash.boxes, hasLength(1));

    await tester.enterText(find.byKey(const Key('confirmTypeWordField')), 'DELETE');
    await settle(tester);
    await tapAndPersist(tester, find.byKey(const Key('confirmPrimaryButton')));

    expect(state.data.trash.boxes, isEmpty);
  });
}
