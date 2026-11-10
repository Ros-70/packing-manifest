import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/screens/backup_screen.dart';
import 'package:packing_manifest/screens/trash_screen.dart';
import 'package:packing_manifest/state/app_state.dart';
import 'package:packing_manifest/theme/app_theme.dart';
import 'package:provider/provider.dart';

import '../test_helpers/fake_path_provider.dart';

Widget _wrap(AppState state, Widget child) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(theme: PMTheme.light(), home: child),
  );
}

void main() {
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

  group('Trash screen', () {
    testWidgets('shows empty state with nothing trashed', (tester) async {
      await tester.pumpWidget(_wrap(state, const TrashScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Trash is empty.'), findsOneWidget);
    });

    testWidgets('restores a trashed box back onto its move', (tester) async {
      await state.saveBox(BoxItem(id: '', number: '1'));
      await state.deleteBox(state.activeMove.boxes.first.id);

      await tester.pumpWidget(_wrap(state, const TrashScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('#1'), findsOneWidget);
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();

      expect(state.activeMove.boxes, hasLength(1));
      expect(state.data.trash.boxes, isEmpty);
    });

    testWidgets('empty trash permanently is gated by typing DELETE', (tester) async {
      await state.saveBox(BoxItem(id: '', number: '1'));
      await state.deleteBox(state.activeMove.boxes.first.id);

      await tester.pumpWidget(_wrap(state, const TrashScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Empty trash permanently'));
      await tester.pumpAndSettle();

      // Tapping confirm without typing the word does nothing.
      await tester.tap(find.byKey(const Key('confirmPrimaryButton')));
      await tester.pumpAndSettle();
      expect(state.data.trash.boxes, hasLength(1));

      await tester.enterText(find.byKey(const Key('confirmTypeWordField')), 'DELETE');
      await tester.tap(find.byKey(const Key('confirmPrimaryButton')));
      await tester.pumpAndSettle();

      expect(state.data.trash.boxes, isEmpty);
    });
  });

  group('Backup & merge screen', () {
    testWidgets('Delete ALL data is gated by typing DELETE', (tester) async {
      await state.saveBox(BoxItem(id: '', number: '1'));

      await tester.pumpWidget(_wrap(state, const BackupScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete ALL data'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('confirmPrimaryButton')));
      await tester.pumpAndSettle();
      // Wrong/empty word: data survives.
      expect(state.activeMove.boxes, hasLength(1));

      await tester.enterText(find.byKey(const Key('confirmTypeWordField')), 'DELETE');
      await tester.tap(find.byKey(const Key('confirmPrimaryButton')));
      await tester.pumpAndSettle();

      expect(state.activeMove.boxes, isEmpty);
    });
  });
}
