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

  testWidgets('theme toggle switches to dark', (tester) async {
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);
    expect(state.data.theme.name, 'light');

    await tapAndPersist(tester, find.byTooltip('Light or dark'));

    expect(state.data.theme.name, 'dark');
  });
}
