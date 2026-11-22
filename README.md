# Packing Manifest

A fully offline Android app for home relocation: box-wise packing lists,
a moving-day task checklist, scannable QR labels per box, and a full
printable manifest. Two people packing on separate phones can export their
list, send the file to each other (WhatsApp, email, Drive — whatever's
easiest), and merge the two lists into one combined list without touching
either person's original list.

Five tabs — **Boxes**, **Tasks**, **Labels**, **Manifest**, and **Moves**
(which lists every relocation project you're tracking and is also where
**Trash** and **Backup & merge** live). Tap the ❓ icon, top-left, for an
in-app guide in plain language.

Every box's QR code is **encrypted** — a generic QR scanner app just sees
unreadable text, not the contents. Only this app's own scanner (Labels
tab → "📷 Scan a box's QR code") can read one back, so a mover or anyone
else who finds a box can't snoop on what's inside it.

## What it needs permission for

The app only ever asks for one thing: **camera access**, the first time
you add a photo to a box or use the QR scanner. You'll see a one-sentence
explanation the first time each comes up. Nothing else — no account, no
sign-in, no internet connection, no analytics or crash reporting.
Everything you enter stays on your phone, in your phone's own storage.

## Building it yourself

You'll need the [Flutter SDK](https://flutter.dev) installed (this project
is pinned to Flutter 3.27.1 — see `.github/workflows/ci.yml`).

```
flutter pub get
flutter build apk --release --split-per-abi
```

`--split-per-abi` produces one smaller APK per CPU architecture instead
of a single "universal" one 3-4x the size with every architecture
bundled in. The one that lands at
`build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` is the one to
use — virtually every Android phone from the last several years is
arm64. Copy it to your phone and tap it to install (you'll need to
allow "install from unknown sources" for whichever app you used to copy
the file over, since this isn't published on the Play Store).

## Getting the latest build without installing anything

Every push to this repository runs automatically in GitHub Actions
(the **CI** workflow). Once it finishes:

1. Open the **Actions** tab on this repository on GitHub.
2. Click the latest green **CI** run.
3. Scroll down to **Artifacts** and download **packing-manifest-release-apk**
   (that's the arm64 build — use this one unless your phone is an old
   32-bit device, in which case use
   **packing-manifest-release-apk-armv7-older-devices** instead).
4. Unzip it, copy the `.apk` file to your phone, and tap it to install.

## Project layout

- `lib/engine/engine.dart` — pure business logic (route text, QR text,
  sorting, filtering, manifest text) ported from the original HTML/JS
  prototype (`packing-manifest-v2_0.html`), with golden tests in
  `test/engine/`.
- `lib/models/` — the data shapes (Move, Box, Task, AppData, Trash).
- `lib/storage/` — on-device JSON + photo file persistence, and the
  export/import payload format used for two-device exchange and backups.
- `lib/state/app_state.dart` — the app's single source of truth; every
  screen reads and mutates data through this.
- `lib/screens/` — the four tabs plus Moves/Trash/Backup/Box sheets.
- `DECISIONS.md` — judgment calls made while building this, for you to
  review or override.
- `BLOCKERS.md` — anything that needed your input before it could be
  finished (empty if nothing came up).
- `HANDOVER.md` — current status: what's done, what's left.
