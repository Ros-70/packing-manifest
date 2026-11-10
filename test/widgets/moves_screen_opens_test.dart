import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/screens/moves_screen.dart';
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

  testWidgets('Moves screen opens and lists the active move', (tester) async {
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);

    await tester.tap(find.text('📦').first);
    await settle(tester);

    expect(find.byType(MovesScreen), findsOneWidget);
    expect(find.text('Packing List'), findsWidgets);
  });
}
