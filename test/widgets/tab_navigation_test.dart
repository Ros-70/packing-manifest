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

  testWidgets('navigates across all four tabs', (tester) async {
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);

    expect(find.text('Boxes'), findsOneWidget);
    expect(find.text('No boxes yet. Tap "Add box" to start your list.'), findsOneWidget);

    await tester.tap(find.text('Tasks'));
    await settle(tester);
    expect(find.text('tasks done'), findsOneWidget);

    await tester.tap(find.text('Labels'));
    await settle(tester);
    expect(find.text('Printable box labels'), findsOneWidget);

    await tester.tap(find.text('Manifest'));
    await settle(tester);
    expect(find.text('Full manifest'), findsOneWidget);
  });
}
