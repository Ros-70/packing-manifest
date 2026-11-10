import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/screens/app_shell.dart';
import 'package:packing_manifest/screens/moves_screen.dart';
import 'package:packing_manifest/state/app_state.dart';
import 'package:packing_manifest/theme/app_theme.dart';
import 'package:provider/provider.dart';

import '../test_helpers/fake_path_provider.dart';

Widget _wrap(AppState state) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(theme: PMTheme.light(), home: const AppShell()),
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

  testWidgets('navigates across all four tabs', (tester) async {
    await tester.pumpWidget(_wrap(state));
    await tester.pumpAndSettle();

    expect(find.text('Boxes'), findsOneWidget);
    expect(find.text('No boxes yet. Tap + to add your first box.'), findsOneWidget);

    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
    expect(find.text('tasks done'), findsOneWidget);

    await tester.tap(find.text('Labels'));
    await tester.pumpAndSettle();
    expect(find.text('Printable box labels'), findsOneWidget);

    await tester.tap(find.text('Manifest'));
    await tester.pumpAndSettle();
    expect(find.text('Full manifest'), findsOneWidget);
  });

  testWidgets('adding a box via the FAB shows it in the Boxes tab', (tester) async {
    await tester.pumpWidget(_wrap(state));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text('Add box'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'e.g. 12 or K-3'), '7');
    await tester.tap(find.text('Save box'));
    await tester.pumpAndSettle();

    expect(find.textContaining('#7'), findsWidgets);
  });

  testWidgets('box/item segmented toggle relabels number and contents fields',
      (tester) async {
    await tester.pumpWidget(_wrap(state));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text('Box number / label'), findsOneWidget);
    expect(find.text('Contents'), findsOneWidget);

    await tester.tap(find.text('🚲 Standalone item'));
    await tester.pumpAndSettle();

    expect(find.text('Item number / tag'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
  });

  testWidgets('deleting a box asks for confirmation and sends it to Trash',
      (tester) async {
    await state.saveBox(BoxItem(id: '', number: '3'));
    await tester.pumpWidget(_wrap(state));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('#3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('✏️ Edit'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete box'));
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsWidgets);
    await tester.tap(find.byKey(const Key('confirmPrimaryButton')));
    await tester.pumpAndSettle();

    expect(state.activeMove.boxes, isEmpty);
    expect(state.data.trash.boxes, hasLength(1));
  });

  testWidgets('theme toggle switches to dark', (tester) async {
    await tester.pumpWidget(_wrap(state));
    await tester.pumpAndSettle();
    expect(state.data.theme.name, 'light');

    await tester.tap(find.text('◐'));
    await tester.pumpAndSettle();

    expect(state.data.theme.name, 'dark');
  });

  testWidgets('Moves screen opens and lists the active move', (tester) async {
    await tester.pumpWidget(_wrap(state));
    await tester.pumpAndSettle();

    await tester.tap(find.text('📦').first);
    await tester.pumpAndSettle();

    expect(find.byType(MovesScreen), findsOneWidget);
    expect(find.text('Packing List'), findsWidgets);
  });
}
