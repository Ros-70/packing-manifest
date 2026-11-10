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

  testWidgets('adding a category from the manager sheet shows it in Tasks',
      (tester) async {
    useTallViewport(tester);
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);

    await tester.tap(find.text('Tasks'));
    await settle(tester);

    await tester.tap(find.text('⚙️ Manage categories'));
    await settle(tester);

    await tester.enterText(find.widgetWithText(TextField, 'New category name'), 'Pets');
    await tapAndPersist(tester, find.text('Add'));

    expect(state.activeMove.taskCategories.map((c) => c.name), contains('Pets'));
    expect(find.text('Pets'), findsWidgets);
  });

  testWidgets('deleting the only category is refused with a toast',
      (tester) async {
    useTallViewport(tester);
    // Collapse down to a single category first.
    await runAsyncPersist(tester, () async {
      final cats = [...state.activeMove.taskCategories];
      for (final cat in cats.skip(1)) {
        await state.deleteTaskCategory(cat.id);
      }
    });

    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);
    await tester.tap(find.text('Tasks'));
    await settle(tester);
    await tester.tap(find.text('⚙️ Manage categories'));
    await settle(tester);

    expect(state.activeMove.taskCategories, hasLength(1));
    await tester.tap(find.byIcon(Icons.delete_outline));
    await settle(tester);

    expect(state.activeMove.taskCategories, hasLength(1));
    expect(find.text("Can't delete your only category"), findsOneWidget);
  });
}
