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

  // Deliberately stops short of actually opening the camera-preview
  // screen (MobileScanner) — there's no camera in a headless test
  // environment. This only exercises the one-sentence explainer that
  // gates it, which is the part worth covering without a device.
  testWidgets('scan button shows the camera explainer on first use',
      (tester) async {
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);

    await tester.tap(find.text('Labels'));
    await settle(tester);

    expect(find.text("📷 Scan a box's QR code"), findsOneWidget);
    expect(state.scanExplainerShown, false);

    await tester.tap(find.text("📷 Scan a box's QR code"));
    await settle(tester);

    expect(find.text('Camera access'), findsOneWidget);
    expect(
      find.textContaining("scan a box's QR code"),
      findsOneWidget,
    );

    // Cancel rather than Continue, so the camera screen never mounts.
    await tester.tap(find.text('Cancel'));
    await settle(tester);

    expect(state.scanExplainerShown, false);
    expect(find.text('Camera access'), findsNothing);
  });
}
