# Decisions

One-line entries for judgment calls made autonomously while building this app.
R can review and override any of these later.

- **Persistence approach**: used the spec's recommended approach as-is — single nested JSON document (`packing_manifest_data.json` in the app documents directory) plus a `photos/` subfolder of individually compressed `.jpg` files, filenames only in the JSON.
- **Export/import photo format**: export payloads (single-move and full-backup) embed each photo's bytes as base64 (`dataBase64`) alongside its filename, since the receiving phone has no local file for a bare filename reference; import decodes `dataBase64` back out to a fresh local file and discards the embedded bytes. This isn't explicitly in the prototype's port table but is required for the two-device photo workflow to actually work, and requirement 3 anticipates it ("the imported JSON's embedded base64 photos...must be decoded back out to files on restore").
- **uid() generation**: ported the prototype's `Date.now().toString(36) + Math.random().toString(36).slice(2,7)` shape using Dart's `DateTime` + `Random`, not a UUID package, to keep ids short and sortable-by-creation like the original.
- **State management**: used `provider` (ChangeNotifier) rather than a heavier state-management package — the app's state shape (one `AppData` object, read/written as a whole) doesn't need anything more.
- **Android file-sharing / "Open with" intent**: used `receive_sharing_intent` package to receive `.json` files shared from other apps, routed into the same import-confirmation flow as the manual file picker.
- **Widget test concurrency**: the widget tests mock `path_provider` via a process-global `PathProviderPlatform.instance` swapped in per test. `flutter test`'s default concurrent-file execution races that global between files and causes spurious failures; CI runs `flutter test --concurrency=1` to avoid this. All 37 tests (engine + state + widgets) pass reliably with it.
