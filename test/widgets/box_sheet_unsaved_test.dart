import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/screens/box_sheet.dart';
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

  tearDown(() => tempDir.deleteSync(recursive: true));

  Future<void> openNewBox(WidgetTester tester) async {
    useTallViewport(tester);
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    expect(find.byType(BoxSheet), findsOneWidget);
  }

  Future<void> pressBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settle(tester);
  }

  testWidgets('back closes an untouched form without asking', (tester) async {
    await openNewBox(tester);
    await pressBack(tester);
    expect(find.byType(BoxSheet), findsNothing);
  });

  testWidgets('back asks before throwing away edits', (tester) async {
    await openNewBox(tester);
    await tester.enterText(find.byType(TextField).at(3), 'Plates');
    await pressBack(tester);
    expect(find.text('Leave without saving?'), findsOneWidget);

    await tester.tap(find.text('Keep editing'));
    await settle(tester);
    expect(find.text('Plates'), findsOneWidget);

    await pressBack(tester);
    await tester.tap(find.text('Discard changes'));
    await settle(tester);
    expect(find.byType(BoxSheet), findsNothing);
  });

  testWidgets('Cancel asks too, and Save does not', (tester) async {
    await openNewBox(tester);
    await tester.enterText(find.byType(TextField).at(3), 'Plates');
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await settle(tester);

    await tapAndPersist(tester, find.text('Save box'));
    expect(find.text('Leave without saving?'), findsNothing);
    expect(find.byType(BoxSheet), findsNothing);
    expect(state.activeMove.boxes.single.contents, 'Plates');
  });
}
