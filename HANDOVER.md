# Handover

## Status: feature-complete, CI green (analyze + 125 tests + release APK build)

Built across one continuous session plus a round of usability feedback
from R. Everything in the original spec
(`packing-manifest-flutter-prompt-v1_0.md`) is implemented, plus the
follow-up requests below. CI is green end-to-end: `flutter analyze
--fatal-warnings`, the full test suite, and `flutter build apk --release`
pass, with the release APK up as a build artifact (see the latest
successful run on the `ccr-56426835-u6z7o1` branch —
**packing-manifest-release-apk** is the one to install; a separate debug
build was dropped from CI since it was never the one anyone installed and
only cost build time/artifact storage for a redundant signal). This
container itself had no Android SDK, so the APK build was only ever
exercised through CI, not locally — see "What the next session should
check first" below for what that still doesn't cover.

## Follow-up requests addressed after the initial build

- Manifest "Copy as text" now omits status flags (numbers + contents
  only); "Print" is unchanged.
- Label-printing PDF repacked to flow compactly and fill an A4 sheet
  instead of a fixed 10-per-page layout.
- Trash / Backup & merge / the moves list moved from a hidden top-bar
  icon onto their own "Moves" bottom-nav tab.
- Any move (including the default "Packing List") can be renamed.
- Added an in-app plain-language user guide (Help screen).
- Task categories (before/day/after) are now editable — add, rename,
  delete (with task reassignment) — instead of a fixed enum.
- "Mark done" now actually freezes a move (no more box/task
  add/edit/delete until "Reopen") instead of only changing a cosmetic
  badge.
- Fixed the Android app label, which was showing the raw project id
  ("packing_manifest") instead of "Packing Manifest".
- CI now also builds and uploads a release APK alongside the debug one.
- Box QR codes are now encrypted (AES-256-CTR + HMAC-SHA256, fixed
  app-embedded key — see DECISIONS.md for why a fixed key rather than a
  user passphrase, discussed with R first) so a generic QR scanner app
  can no longer read a box's contents off its sticker — only this app's
  own new in-app scanner (Labels tab → "📷 Scan a box's QR code") can.
  No labels had been printed yet, so there's no legacy-format fallback:
  every QR this app generates is encrypted, unconditionally.

- 1.1.0: crash-safe saving, restorable safety copies, a warning before
  unsaved box edits are lost, unique ids on import, readable and scannable
  labels in any language, and mothballs on printouts (see DECISIONS.md).

- 1.2.0: no internet access or Google backup, deleted photos really erased,
  scan a label to tick a box Packed or Arrived, "Not arrived" filter,
  duplicate-number warnings, editable move details, merging keeps tasks and
  shows who packed each box.
- 1.3.0: mark items as taken out of a stored box and put back later, start a
  move with an old move's boxes, a cleaner look, and a rewritten user guide.

## Not yet tried on a real phone

- Printing labels and scanning them (checked only by decoding rendered pages).

## What's done

- Full Flutter project (`lib/`) porting every screen and the full data
  model from `packing-manifest-v2_0.html`:
  - Engine functions (`lib/engine/engine.dart`) ported verbatim, with
    golden tests matching the spec's table.
  - Data model (`lib/models/`) matching the spec's field names.
  - On-device JSON + compressed-photo-file persistence (`lib/storage/`),
    including the base64 photo embedding needed for the two-device
    export/import/merge workflow (see `DECISIONS.md`).
  - All four tabs, the Add/Edit Box sheet (box/item relabeling, photos,
    all toggles), Box Detail (QR via `qr_flutter`), Tasks, Labels (QR
    labels + PDF print via `pdf`/`printing`), Manifest (copy + PDF print),
    Moves screen, Trash (orphaned-move edge case handled), Backup & merge
    (export/import/merge, typed-word-gated destructive actions, automatic
    safety snapshots).
  - Android `ACTION_SEND`/`ACTION_VIEW` intent filters for `.json` /
    `application/json`, wired through `receive_sharing_intent` into the
    same import-confirmation flow as the manual file picker.
  - Camera/photo permission flow with the one-sentence explainer, shown
    once.
  - Adaptive app icon generated from the provided `icon/` assets via
    `flutter_launcher_icons` (note in `ic_launcher.xml` about not
    double-insetting the already-margined foreground).
  - `version: 1.0.0+1` in `pubspec.yaml`.
  - GitHub Actions CI (`.github/workflows/ci.yml`): pinned Flutter
    3.27.1, `pub get` → `analyze --fatal-warnings` → `test
    --concurrency=1` → `build apk --release` → upload as an artifact.

## Verified in this session

- `flutter analyze`: **no issues found**.
- `flutter test` (full suite, 52 tests, both default and
  `--concurrency=1`): **all passing**, consistently, across repeated runs.
  - `test/engine/engine_test.dart`: every golden value in the spec's
    table, plus `manifestCopyText`.
  - `test/state/app_state_test.dart`: box/move trash+restore, the
    orphaned-trashed-box edge case, merge-on-import (fresh ids,
    `sourceOwner` tags, originals byte-for-byte untouched),
    add-as-new-list, backup restore + delete-all-data (both produce a
    safety snapshot file on disk), the photo pipeline, task-category
    CRUD (add/rename/delete-with-reassignment/can't-delete-the-last-one),
    and the "Mark done" lock (every blocked action, plus reopen).
  - `test/widgets/*.dart` (one test file per test, by design — see note
    below): tab navigation, adding a box via the FAB, the box/item
    segmented-toggle relabeling, deleting a box, the theme toggle, the
    Moves tab (reachable from the bottom nav, rename reflected in the
    UI), Trash's empty state / restore / typed-DELETE-gated
    empty-permanently flow, the Backup screen's typed-DELETE-gated
    delete-all-data flow, the task-category manager sheet, and the
    locked-move banner/FAB-blocked flow.

### A note on the widget tests, for whoever picks this up next

Three real environment gotchas showed up while getting the widget tests
green, in case they resurface:

1. A focused `TextField`'s blinking cursor can make `pumpAndSettle()`
   hang forever (it keeps scheduling frames). Fixed with
   `EditableText.debugDeterministicCursor = true;` at the top of each
   test file, and by using a bounded `settle()` helper
   (`test/test_helpers/widget_test_helpers.dart`) instead of
   `pumpAndSettle()` everywhere.
2. Tapping a button that triggers `AppState`'s real `dart:io` file writes
   (Save, Delete, Restore, Delete ALL data, ...) doesn't resolve on the
   fake clock a plain `testWidgets` body runs on — the save silently never
   completes and the route never pops. Fixed with `tester.runAsync(...)`
   plus a short real delay before the next pump (see `tapAndPersist` /
   `runAsyncPersist` in the same helpers file).
3. The widget tests swap in a fake `path_provider` via the process-global
   `PathProviderPlatform.instance`. Running test *files* concurrently (the
   `flutter test` default) races that global and causes spurious,
   nondeterministic failures in otherwise-correct tests. Fixed by running
   `flutter test --concurrency=1` (now also the case in CI).

Each widget test lives in its own file for exactly this reason — it keeps
intra-process state bleed between tests out of the picture entirely, on
top of the concurrency fix above.

## What the next session should check first

1. **Install the APK and go through the spec's acceptance checklist by
   hand.** CI proves the app builds and the unit/widget-test-level logic
   is correct; it proves nothing about the parts of the spec that are
   "does this actually work on a real phone" — the camera/photo
   permission flow and explainer wording, photo compression quality,
   whether QR codes actually scan correctly from the printed/on-screen
   labels, whether the PDF print sheet renders and prints sensibly, and
   above all whether tapping a `.json` file shared from WhatsApp/email
   actually opens Packing Manifest into the import flow (the
   `AndroidManifest.xml` intent filters are untested on a real OS). None
   of that can be exercised without a device or emulator.
2. Getting CI green on the Android build took four follow-up fixes to
   `android/build.gradle` / `android/app/build.gradle`, all for the same
   root cause: the `receive_sharing_intent` plugin declares no explicit
   Java/Kotlin JVM target, so Gradle's javac (1.8 default) and kotlinc
   (inferred 17, from the JDK running Gradle in CI) disagreed. The fix
   that stuck: force every subproject onto Java 17 from the root
   `build.gradle` using `plugins.withId("com.android.library") { ... }`
   (not `afterEvaluate`, which throws once Flutter's plugin loader has
   already evaluated a project — `:app` in particular), and explicitly
   skip `:app` in that root-level override since it already sets its own
   `compileOptions` (re-setting it there throws "has been finalized").
   If a future plugin addition reintroduces a similar mismatch, this is
   the pattern to reach for again.
3. No blockers were hit (`BLOCKERS.md` is empty) and the judgment calls
   made are in `DECISIONS.md`.
