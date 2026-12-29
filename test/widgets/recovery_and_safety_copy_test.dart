import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/screens/backup_screen.dart';
import 'package:packing_manifest/state/app_state.dart';
import 'package:packing_manifest/storage/app_store.dart';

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

  tearDown(() => tempDir.deleteSync(recursive: true));

  testWidgets('tells the user once when a damaged file was recovered', (tester) async {
    state.loadRecovery = LoadRecovery.fromPreviousSave;
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);
    expect(find.text('Your list was recovered'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(find.text('Your list was recovered'), findsNothing);
    expect(state.loadRecovery, LoadRecovery.none);
  });

  testWidgets('a safety copy can be restored with the keyboard open', (tester) async {
    tester.view.physicalSize = const Size(393, 851);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await runAsyncPersist(tester, () async {
      await state.saveBox(BoxItem(id: '', number: '7'));
      await state.deleteAllData();
    });

    await tester.runAsync(() async {
      await tester.pumpWidget(wrapScreen(state, const BackupScreen()));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await settle(tester);
    await tester.tap(find.text('Restore'));
    await settle(tester);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await settle(tester);
    final field = find.byKey(const Key('confirmTypeWordField'));
    final button = find.byKey(const Key('confirmPrimaryButton'));
    expect(tester.getRect(field).bottom, lessThan(551));
    expect(tester.getRect(button).bottom, lessThan(551));

    await tester.enterText(field, 'REPLACE');
    await tapAndPersist(tester, button);
    expect(state.activeMove.boxes.single.number, '7');
  });
}
