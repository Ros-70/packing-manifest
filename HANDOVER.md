# Handover

## Status: feature-complete, local checks passing; CI not yet observed green

This was built in one continuous session. Everything in the spec
(`packing-manifest-flutter-prompt-v1_0.md`) has been implemented. What's
verified locally vs. what still needs a first real run is below.

## What's done

- Full Flutter project (`lib/`) porting every screen and the full data
  model from `packing-manifest-v2_0.html`:
  - Engine functions (`lib/engine/engine.dart`) ported verbatim, with
    golden tests matching the spec's table (`test/engine/engine_test.dart`).
  - Data model (`lib/models/`) matching the spec's field names.
  - On-device JSON + photo-file persistence (`lib/storage/`), including the
    base64 photo embedding needed for the two-device export/import
    workflow (see `DECISIONS.md`).
  - All four tabs, the Add/Edit Box sheet (with the box/item relabeling,
    photos, all toggles), Box Detail (QR via `qr_flutter`), Tasks, Labels
    (QR labels + PDF print via `pdf`/`printing`), Manifest (copy + PDF
    print), Moves screen, Trash (with the orphaned-move edge case
    handled), Backup & merge (export/import/merge, typed-word-gated
    destructive actions, automatic safety snapshots).
  - Android `ACTION_SEND`/`ACTION_VIEW` intent filters for `.json` /
    `application/json`, wired through `receive_sharing_intent` into the
    same import-confirmation flow as the manual file picker
    (`lib/services/share_import_listener.dart`).
  - Camera/photo permission flow with the one-sentence explainer, shown
    once (`lib/services/photo_picker_service.dart`).
  - Adaptive app icon generated from the provided `icon/` assets via
    `flutter_launcher_icons` — see the note in
    `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` about not
    double-insetting the already-margined foreground.
  - `version: 1.0.0+1` set in `pubspec.yaml`.
  - GitHub Actions workflow (`.github/workflows/ci.yml`): pinned Flutter
    3.27.1, `pub get` → `analyze --fatal-warnings` → `test` → `build apk
    --debug` → upload artifact.

## Verified in this session (locally, no Android SDK/emulator available here)

- `flutter analyze`: **no issues found**.
- `flutter test test/engine/engine_test.dart`: **16/16 passing** — every
  golden value in the spec's table checks out.
- `flutter test test/state/app_state_test.dart`: **11/11 passing** —
  covers box/move trash+restore, the orphaned-trashed-box edge case,
  merge-on-import (fresh ids, `sourceOwner` tags, originals byte-for-byte
  untouched), add-as-new-list, backup restore + delete-all-data (both
  produce a safety snapshot file on disk), and the photo pipeline
  (saved file exists on disk, caption round-trips through a reload).
- Widget tests (`test/widgets/`) covering tab navigation, add/edit/delete
  box (including the box/item relabeling), the Trash screen's
  restore/empty-trash flow, the Backup screen's delete-all-data flow, and
  the typed-word confirmation gate — were running in the background when
  this file was last updated; if a later session picks this up, re-run
  `flutter test` and check the result before assuming they pass.

## What the next session should check first

1. Re-run `flutter test` in full (not just the files listed above) and
   confirm everything is green, including the widget tests.
2. This container had no Android SDK, so `flutter build apk --debug` has
   never actually been run here — only CI (once pushed) will prove the
   Android build itself compiles and the Gradle/AGP/Java versions
   (AGP 8.1.0, Gradle 8.3, Kotlin 1.8.22, Java 17 in CI) are compatible.
   Check the first CI run on GitHub Actions and fix anything Gradle-side
   that only shows up there.
3. The acceptance checklist in the spec is almost entirely "does this
   actually work on a real phone" — camera permission flow, photo
   compression quality, QR codes scanning correctly, the PDF print sheet,
   tapping a shared `.json` file from WhatsApp. None of that can be
   exercised without a device/emulator. If you have one, install the CI
   artifact APK and go through the spec's acceptance checklist by hand.
4. No blockers were hit (`BLOCKERS.md` is empty) and the judgment calls
   made are in `DECISIONS.md`.
