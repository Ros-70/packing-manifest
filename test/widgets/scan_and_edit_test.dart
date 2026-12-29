import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/engine/box_qr.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/models/photo.dart';
import 'package:packing_manifest/screens/box_sheet.dart';
import 'package:packing_manifest/screens/scanned_box_view.dart';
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
    await state.saveBox(BoxItem(
      id: '',
      number: '5',
      from: 'Kitchen',
      to: 'Garage',
      contents: 'Plates',
      photos: [BoxPhoto(id: 'p', filename: 'none.jpg', caption: 'Blue plates')],
      sourceOwner: 'Priya',
    ));
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  group('scanned label', () {
    Future<void> showScan(WidgetTester tester, String qrId) async {
      await tester.pumpWidget(wrapScreen(
        state,
        Scaffold(
          body: ScannedBoxView(
            scanned: ScannedBox(qrId: qrId, text: 'What the label says'),
            onScanAnother: () {},
          ),
        ),
      ));
      await settle(tester);
    }

    testWidgets('shows the box and ticks it off', (tester) async {
      await showScan(tester, state.activeMove.boxes.single.qrId);
      expect(find.text('Box #5'), findsOneWidget);
      expect(find.text('Plates'), findsOneWidget);

      await tapAndPersist(tester, find.text('Arrived'));
      expect(state.activeMove.boxes.single.arrived, isTrue);
      expect(state.activeMove.boxes.single.packed, isFalse);
      await tapAndPersist(tester, find.text('Packed'));
      expect(state.activeMove.boxes.single.packed, isTrue);
    });

    testWidgets('offers to switch when the box is in another list', (tester) async {
      final id = state.activeMove.boxes.single.qrId;
      await runAsyncPersist(tester, () => state.createMove(name: 'Second'));
      await showScan(tester, id);
      expect(find.text('Arrived'), findsNothing);
      await tapAndPersist(tester, find.text('Switch to that list'));
      expect(find.text('Arrived'), findsOneWidget);
    });

    testWidgets('falls back to the label for an unknown box', (tester) async {
      await showScan(tester, 'unknown');
      expect(find.text('What the label says'), findsOneWidget);
      expect(find.textContaining("isn't in your lists"), findsOneWidget);
      expect(find.text('Arrived'), findsNothing);
    });
  });

  testWidgets('warns before a second box takes the same number', (tester) async {
    useTallViewport(tester);
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);
    expect(find.text('👤 Priya'), findsWidgets);
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);

    await tester.enterText(find.byType(TextField).first, '5');
    await tester.tap(find.text('Save box'));
    await settle(tester);
    expect(find.text('#5 is already used'), findsOneWidget);
    await tester.tap(find.text('Change number'));
    await settle(tester);
    expect(state.activeMove.boxes, hasLength(1));

    await tester.tap(find.text('Save box'));
    await settle(tester);
    await tapAndPersist(tester, find.text('Use it anyway'));
    expect(state.activeMove.boxes, hasLength(2));
    // The form closes only once the real file write has finished.
    for (var i = 0; i < 20 && find.byType(BoxSheet).evaluate().isNotEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settle(tester);
    }
    expect(find.byType(BoxSheet), findsNothing);
    expect(find.textContaining('Used on more than one box: #5'), findsOneWidget);
  });

  testWidgets('a caption can be corrected in the middle', (tester) async {
    useTallViewport(tester);
    final before = state.activeMove.boxes.single;
    await tester.pumpWidget(wrapScreen(state, BoxSheet(boxId: before.id)));
    await settle(tester);
    await tester.showKeyboard(find.widgetWithText(TextField, 'Blue plates'));
    tester.testTextInput.updateEditingValue(const TextEditingValue(
        text: 'Blue 6 plates', selection: TextSelection.collapsed(offset: 6)));
    await settle(tester);

    final field = tester.widget<TextField>(find.widgetWithText(TextField, 'Blue 6 plates'));
    expect(field.controller!.selection.baseOffset, 6);

    await tapAndPersist(tester, find.text('Save box'));
    final after = state.activeMove.boxes.single;
    expect(after.photos.single.caption, 'Blue 6 plates');
    expect(after.qrId, before.qrId);
  });

  testWidgets('the pencil on a move edits all its details', (tester) async {
    useTallViewport(tester);
    await runAsyncPersist(tester,
        () => state.updateMoveDetails(state.activeMove.id, from: 'Delhi', date: '2027-01-05'));
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);
    await tester.tap(find.text('Moves'));
    await settle(tester);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await settle(tester);

    await tester.enterText(find.widgetWithText(TextField, 'New address / area'), 'Mumbai');
    await tester.tap(find.text('Clear date'));
    await settle(tester);
    await tapAndPersist(tester, find.text('Save'));

    final mv = state.activeMove;
    expect([mv.name, mv.from, mv.to, mv.date], ['Packing List', 'Delhi', 'Mumbai', '']);
    expect(find.text('Delhi → Mumbai'), findsWidgets);
  });
}
