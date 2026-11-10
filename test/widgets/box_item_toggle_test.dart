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

  testWidgets('box/item segmented toggle relabels number and contents fields',
      (tester) async {
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);

    await tester.tap(find.byIcon(Icons.add));
    await settle(tester);

    // _FieldLabel renders its text upper-cased.
    expect(find.text('BOX NUMBER / LABEL'), findsOneWidget);
    expect(find.text('CONTENTS'), findsOneWidget);

    await tester.tap(find.text('🚲 Standalone item'));
    await settle(tester);

    expect(find.text('ITEM NUMBER / TAG'), findsOneWidget);
    expect(find.text('DESCRIPTION'), findsOneWidget);
  });
}
