import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/engine/box_qr.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/screens/backup_screen.dart';
import 'package:packing_manifest/screens/box_detail_sheet.dart';
import 'package:packing_manifest/screens/box_sheet.dart';
import 'package:packing_manifest/screens/help_screen.dart';
import 'package:packing_manifest/screens/scanned_box_view.dart';
import 'package:packing_manifest/state/app_state.dart';

import '../test_helpers/fake_path_provider.dart';
import '../test_helpers/widget_test_helpers.dart';

/// Any text or button that doesn't fit makes these fail by itself.
void main() {
  EditableText.debugDeterministicCursor = true;

  late Directory tempDir;
  late AppState state;

  setUpAll(() async {
    // The default test font is far wider than a real one.
    final font = FontLoader('Roboto')
      ..addFont(Future.value(
          File('assets/fonts/DejaVuSansCondensed.ttf').readAsBytesSync().buffer.asByteData()));
    await font.load();
  });

  setUp(() async {
    tempDir = installFakePathProvider();
    state = AppState();
    await state.init();
    await state.updateMoveDetails(state.activeMove.id,
        name: 'A rather long name for a move', from: 'New Delhi', to: 'Navi Mumbai');
    await state.saveBox(BoxItem(
      id: '',
      number: 'KITCHEN-12',
      from: 'Kitchen upstairs',
      to: 'Second store room',
      contents: 'Pressure cooker with two spare gaskets, plates, cups',
      fragile: true,
      essential: true,
      mothballs: true,
      haltStop: true,
      haltNotes: 'Cups',
    ));
    await state.toggleItemTakenOut(state.activeMove.boxes.first.id, 0);
    await state.toggleItemTakenOut(state.activeMove.boxes.first.id, 1);
    await state.createMove(name: 'Another', boxesFrom: state.activeMove);
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  void useSmallPhoneWithLargeText(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  testWidgets('every tab fits', (tester) async {
    useSmallPhoneWithLargeText(tester);
    await tester.pumpWidget(wrapAppShell(state));
    await settle(tester);
    for (final tab in ['Tasks', 'Labels', 'Manifest', 'Moves', 'Boxes']) {
      await tester.tap(
          find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)));
      await settle(tester);
      for (var i = 0; i < 3; i++) {
        await tester.drag(find.byType(ListView).hitTestable().first, const Offset(0, -400));
        await settle(tester);
      }
    }
  });

  testWidgets('every full screen fits', (tester) async {
    useSmallPhoneWithLargeText(tester);
    final box = state.activeMove.boxes.first;
    for (final screen in <Widget>[
      BoxDetailSheet(boxId: box.id),
      BoxSheet(boxId: box.id),
      const BackupScreen(),
      const HelpScreen(),
    ]) {
      await tester.pumpWidget(wrapScreen(state, screen));
      await settle(tester);
      for (var i = 0; i < 5; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -400));
        await settle(tester);
      }
    }
    await tester.pumpWidget(wrapScreen(
      state,
      Scaffold(
        body: ScannedBoxView(
            scanned: ScannedBox(qrId: box.qrId, text: ''), onScanAnother: () {}),
      ),
    ));
    await settle(tester);
  });
}
