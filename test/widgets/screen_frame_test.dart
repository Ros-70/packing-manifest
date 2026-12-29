import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/screens/backup_screen.dart';
import 'package:packing_manifest/screens/box_detail_sheet.dart';
import 'package:packing_manifest/screens/box_sheet.dart';
import 'package:packing_manifest/screens/help_screen.dart';
import 'package:packing_manifest/screens/trash_screen.dart';
import 'package:packing_manifest/state/app_state.dart';

import '../test_helpers/fake_path_provider.dart';
import '../test_helpers/widget_test_helpers.dart';

void main() {
  EditableText.debugDeterministicCursor = true;

  const screenHeight = 851.0;
  const navigationButtons = 48.0;

  late Directory tempDir;
  late AppState state;

  setUp(() async {
    tempDir = installFakePathProvider();
    state = AppState();
    await state.init();
    await state.saveBox(BoxItem(id: '', number: '1', contents: 'Plates'));
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  void usePhoneWithNavigationButtons(WidgetTester tester) {
    tester.view.physicalSize = const Size(393, screenHeight);
    tester.view.devicePixelRatio = 1;
    tester.view.padding =
        const FakeViewPadding(top: 36, bottom: navigationButtons);
    tester.view.viewPadding =
        const FakeViewPadding(top: 36, bottom: navigationButtons);
    addTearDown(tester.view.reset);
  }

  final screens = <String, (Widget Function(), Finder)>{
    'box form': (
      () => BoxSheet(boxId: state.activeMove.boxes.first.id),
      find.text('Cancel'),
    ),
    'box details': (
      () => BoxDetailSheet(boxId: state.activeMove.boxes.first.id),
      find.textContaining('Only Packing Manifest can read it'),
    ),
    'backup': (() => const BackupScreen(), find.text('Delete ALL data')),
    'trash': (() => const TrashScreen(), find.text('Empty trash permanently')),
    'help': (() => const HelpScreen(), find.text('Light and dark')),
  };

  for (final MapEntry(key: name, value: (build, last)) in screens.entries) {
    testWidgets('$name shows the app name and clears the navigation buttons',
        (tester) async {
      usePhoneWithNavigationButtons(tester);
      await tester.pumpWidget(wrapScreen(state, build()));
      await settle(tester);

      expect(find.text('Packing Manifest'), findsOneWidget);
      for (var i = 0; i < 6; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -600));
        await settle(tester);
      }
      expect(tester.getRect(last).bottom,
          lessThan(screenHeight - navigationButtons));
      expect(tester.getRect(find.byType(ListView).first).bottom,
          lessThanOrEqualTo(screenHeight - navigationButtons));
    });
  }

  testWidgets('every tab shows the app name', (tester) async {
    usePhoneWithNavigationButtons(tester);
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);
    for (final tab in ['Tasks', 'Labels', 'Manifest', 'Moves', 'Boxes']) {
      await tester.tap(find.descendant(
          of: find.byType(NavigationBar), matching: find.text(tab)));
      await settle(tester);
      expect(find.text('Packing Manifest'), findsOneWidget, reason: tab);
    }
  });
}
