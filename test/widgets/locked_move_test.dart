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

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  testWidgets('marking the move done shows the locked banner and blocks the FAB',
      (tester) async {
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);

    expect(find.textContaining('marked done'), findsNothing);

    await runAsyncPersist(tester, () => state.toggleMoveDone(state.activeMove.id));
    await settle(tester);

    expect(find.textContaining('marked done'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await settle(tester);

    expect(find.byType(BoxSheet), findsNothing);
    expect(find.textContaining('reopen it'), findsOneWidget);
  });
}
