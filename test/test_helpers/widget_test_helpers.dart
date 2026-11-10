import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/screens/app_shell.dart';
import 'package:packing_manifest/state/app_state.dart';
import 'package:packing_manifest/theme/app_theme.dart';
import 'package:provider/provider.dart';

Widget wrapAppShell(AppState state) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(theme: PMTheme.light(), home: const AppShell()),
  );
}

Widget wrapScreen(AppState state, Widget child) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(theme: PMTheme.light(), home: child),
  );
}

/// A bounded replacement for `pumpAndSettle()`. Some combination of this
/// environment's software renderer and this app's widgets occasionally
/// makes `pumpAndSettle()` hang forever instead of returning once
/// animations finish; pumping a fixed, generous duration covers route
/// transitions and implicit animations without that risk.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// A tall viewport so a long scrollable form (e.g. the Add/Edit Box sheet)
/// fits on "screen" without needing to actually scroll — avoids having to
/// disambiguate an outer ListView's Scrollable from the ones multi-line
/// TextFields create internally.
void useTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Tapping Save/Delete/etc. triggers AppState's real dart:io file writes.
/// Those never resolve on the fake clock a plain testWidgets body runs on
/// (see [WidgetTester.runAsync]) — route interactions that persist data
/// through this so the underlying Future genuinely completes before the
/// next frame is pumped.
Future<void> tapAndPersist(WidgetTester tester, Finder finder) async {
  await tester.runAsync(() async {
    await tester.tap(finder);
    // Some taps (e.g. a dialog's own "Save" button) pop a route first —
    // that pop's transition needs simulated time pumped before its Future
    // resolves and the code after it (the actual save) ever runs.
    await tester.pump(const Duration(milliseconds: 300));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await tester.pump();
  });
  await settle(tester);
}

/// Same as [tapAndPersist], but for a real dart:io write triggered directly
/// (not via a tap), e.g. seeding data with `state.saveBox(...)` before
/// pumping the widget tree.
Future<void> runAsyncPersist(WidgetTester tester, Future<void> Function() action) {
  return tester.runAsync(action);
}
