import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/engine/box_items.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/screens/box_detail_sheet.dart';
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
    await state.saveBox(BoxItem(id: '', number: '1', contents: 'Plates, cups, pans'));
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  /// Waits for a form that closes once a real file write has finished.
  Future<void> waitUntilGone(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 20 && finder.evaluate().isNotEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settle(tester);
    }
    expect(finder, findsNothing);
  }

  testWidgets('take an item out, edit the box, find it in the list, put it back',
      (tester) async {
    useTallViewport(tester);
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);
    await tester.tap(find.text('Plates, cups, pans'));
    await settle(tester);
    await tapAndPersist(tester, find.text('Take out').at(1));
    expect(itemsTakenOut(state.activeMove.boxes.single), ['cups']);
    expect(find.text('Contents · 1 of 3 taken out'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'Plates, cups, pans'), 'Plates, cups, pans, lids');
    await tapAndPersist(tester, find.text('Save box'));
    await waitUntilGone(tester, find.byType(BoxSheet));
    expect(find.byType(BoxDetailSheet), findsOneWidget);
    expect(find.text('Contents · 1 of 4 taken out'), findsOneWidget);
    await tapAndPersist(tester, find.text('Packed'));
    expect(state.activeMove.boxes.single.packed, isTrue);

    await tester.tap(find.byType(BackButton).evaluate().isNotEmpty
        ? find.byType(BackButton)
        : find.byType(CloseButton));
    await settle(tester);
    expect(find.text('Taken out: cups'), findsOneWidget);
    await tester.drag(find.widgetWithText(ChoiceChip, 'Not arrived'), const Offset(-250, 0));
    await settle(tester);
    await tester.tap(find.text('Items taken out'));
    await settle(tester);
    await tester.tap(find.text('Taken out: cups'));
    await settle(tester);
    await tapAndPersist(tester, find.text('Put back'));
    expect(itemsTakenOut(state.activeMove.boxes.single), isEmpty);
  });

  testWidgets('a new move can start with the old boxes', (tester) async {
    useTallViewport(tester);
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);
    await tester.tap(find.text('Moves'));
    await settle(tester);
    await tester.tap(find.text('Start a new move'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).hitTestable().first, 'Next move');
    await tester.tap(find.text('None — start empty'));
    await settle(tester);
    await tester.tap(find.text('Packing List (1)').last);
    await settle(tester);
    await tapAndPersist(tester, find.text('Create move'));

    expect(state.activeMove.name, 'Next move');
    expect(state.activeMove.boxes.single.contents, 'Plates, cups, pans');
  });

  testWidgets('the header has the icon on the left and help in the right corner',
      (tester) async {
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);
    final icon = tester.getCenter(find.byType(Image).first).dx;
    final name = tester.getCenter(find.text('Packing Manifest')).dx;
    final theme = tester.getCenter(find.byTooltip('Light or dark')).dx;
    final help = tester.getCenter(find.byTooltip('User guide')).dx;
    expect([icon, name, theme, help], [icon, name, theme, help]..sort());
    await tester.tap(find.byTooltip('User guide'));
    await settle(tester);
    expect(find.text('A move from start to finish'), findsOneWidget);
  });
}
