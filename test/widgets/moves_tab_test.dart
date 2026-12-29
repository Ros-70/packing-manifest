import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/screens/moves_tab.dart';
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

  testWidgets('Moves tab is reachable from the bottom nav and lists the active move',
      (tester) async {
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);

    await tester.tap(find.text('Moves'));
    await settle(tester);

    expect(find.byType(MovesTab), findsOneWidget);
    expect(find.text('Packing List'), findsWidgets);
  });

  testWidgets('a direct rename is reflected on the Moves tab', (tester) async {
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);
    await tester.tap(find.text('Moves'));
    await settle(tester);
    expect(find.text('Packing List'), findsWidgets);

    await runAsyncPersist(tester, () => state.updateMoveDetails(state.activeMove.id, name: 'Direct rename'));
    await settle(tester);
    await settle(tester);

    expect(find.text('Direct rename'), findsWidgets);
  });

  testWidgets('renaming the default move updates its name', (tester) async {
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);

    await tester.tap(find.text('Moves'));
    await settle(tester);

    expect(find.text('Packing List'), findsWidgets);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await settle(tester);

    await tester.enterText(find.widgetWithText(TextField, 'Packing List'), 'Our Delhi move');
    await tapAndPersist(tester, find.text('Save'));

    expect(state.activeMove.name, 'Our Delhi move');
    expect(find.text('Our Delhi move'), findsWidgets);
  });
}
