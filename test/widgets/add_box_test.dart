import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

  testWidgets('adding a box via the FAB shows it in the Boxes tab', (tester) async {
    useTallViewport(tester);
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);

    await tester.tap(find.byIcon(Icons.add));
    await settle(tester);

    expect(find.text('Add box'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'e.g. 12 or K-3'), '7');
    await settle(tester);
    await tapAndPersist(tester, find.text('Save box'));

    expect(find.textContaining('#7'), findsWidgets);
  });
}
