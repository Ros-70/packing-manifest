# Packing Manifest — autonomous Flutter/Android build

## ROLE

You are building a native Android app, **Packing Manifest**, from scratch using Flutter. You are working autonomously, without a human watching in real time. The person this is for ("R") is a hospital administrator in Delhi with near-zero coding experience — they cannot debug Dart, read a stack trace, resolve a merge conflict, or manually grant an obscure Android permission without being walked through exactly which screen to tap on. Everything you do must work correctly on the first install, and every manual step R has to take (granting a permission, picking a file to import, sharing an exported file) must be something the app itself prompts and guides them through on-screen — never something only explained in a README. Treat correctness and robustness as far more important than speed.

This repository also contains `packing-manifest-v2_0.html` (an HTML/JS prototype, already frozen — the final approved design) and an `icon/` folder (the app icon, already finalized). Read both before writing any code.

## AUTONOMY RULES

You will encounter three kinds of situations. Handle each differently:

1. **Something that would need a paid service, a secret/API key, a destructive git operation (force-push, history rewrite), or publishing anywhere public.** Stop. Do not do it. Append a short entry to `BLOCKERS.md` (create it if it doesn't exist) explaining what's blocked and what you need from R. This app needs none of these — if you think you've hit one, you've probably misunderstood the requirement, so re-read this document first.
2. **A genuine judgment call where reasonable developers could disagree, and the choice is cheap to reverse** (e.g. exact spacing, a color shade, which Flutter package to use for a widget, the exact image-compression quality). Make the call yourself, using your best judgment and matching the HTML prototype's intent. Append a one-line entry to `DECISIONS.md` (create it if it doesn't exist) stating what you decided and why, so R can review and override later if they want.
3. **Routine implementation work.** Just do it. Commit as you go with clear messages.

At the end of every work session (whether you're stopping because you're done, blocked, or running low on context), update `HANDOVER.md` with: what's done, what's in progress, what's left, and anything the next session needs to know to pick up cleanly. Assume the next session has no memory of this one beyond the repo contents and this file.

## WHAT THIS APP IS

An offline home-relocation packing tracker. One or more **moves** (relocation projects), each containing **boxes/items** (contents, from/to room, fragile/essentials/halt-stop/arrived flags, optional photos), a moving **task checklist**, printable **QR labels** per box, and a full **manifest** (text list of everything). Two people packing on separate phones can **export** their list, send the file to each other, and **merge** them into one combined list without disturbing either person's original list. There's a **Trash** (soft-delete safety net) and a **Backup & merge** screen for exporting/importing full backups.

Four tabs: **Boxes**, **Tasks**, **Labels**, **Manifest**. A Moves screen (reached via the top-left icon) lists all moves and is also where Trash and Backup & merge live.

**Unlike a typical "prototype with fake demo data," almost everything in this prototype is already real, working application logic** — it reads/writes real local state (via `localStorage`), generates real scannable QR codes, computes real derived values (filters, sort order, manifest text). Your job is mostly a faithful **port**, not a replacement of simulated data. The things that genuinely need a real Android API in place of a browser API are called out explicitly below (camera/photo picker, file share/open for export-import, PDF printing, local file-backed storage instead of `localStorage`). Everything else — the data model, the screens, the business logic, the exact wording and flows — should carry over faithfully.

## HARD REQUIREMENTS

1. **Fully offline. No account, no sign-in, no telemetry, no analytics, no crash reporting that phones home, no `INTERNET` permission needed for the app's own function.** All data lives on the device.
2. **Camera / photo library permission**, requested the normal way (via `image_picker`, which handles the runtime dialog itself) the first time R adds a photo to a box. No special deep-link flow is needed for this one (unlike `PACKAGE_USAGE_STATS`-style permissions in other apps) — `image_picker` + `permission_handler` is sufficient. Explain in one plain sentence on first use why the app wants it ("To attach photos to a box, Packing Manifest needs permission to use your camera and photos").
3. **Data persistence**: replace the prototype's single `localStorage` JSON blob with a local on-device store. Recommended approach (make the call yourself and record it in `DECISIONS.md` if you deviate): keep the same single nested JSON document (moves → boxes → photos, trash, theme) serialized to a file in the app's documents directory via `path_provider`, BUT store each photo as its own compressed `.jpg` file in a `photos/` subfolder, with only the **relative filename** kept inside the JSON (not a base64 blob). This avoids bloating the JSON file and matches how mobile apps normally handle images — the prototype only inlined photos as base64 because a browser has no other local file access. When restoring a full backup (see below), the imported JSON's embedded base64 photos (if any — see export/import format note) must be decoded back out to files on restore.
4. **Versioned internally**: set `version: 1.0.0+1` in `pubspec.yaml` and bump the build number on every release build.
5. **Theme choice (Light/Dark) persists** across app restarts.
6. **Two-device exchange is the core real-world workflow — make it actually convenient, not just technically possible.** The prototype's export produces a downloadable `.json` file and import reads a picked file; that is the minimum bar. Go further: register an Android intent filter (`ACTION_SEND` / `ACTION_VIEW` for MIME type `application/json` and the `.json` file extension) so that when R receives the exported file via WhatsApp, email, or any other app and taps it (or uses "Share to…"), **"Packing Manifest" appears as an option and opens directly into the same import-confirmation flow** the prototype already has (merge / add as new list / restore backup). This is what actually makes the two-phone workflow painless — don't make R manually navigate to a Downloads folder and use a file picker if you can avoid it; support the file-picker path too, as a fallback.
7. **Printing** (box labels, full manifest): use the `printing` Flutter package to render a PDF matching the prototype's print layout (QR code + box number + route + flags per label; a table for the manifest) and hand it to Android's native print/share sheet — this also lets R "print to PDF" and share it, or print to a real printer if one is set up.

## REAL ANDROID/FLUTTER EQUIVALENTS — what replaces each browser-only piece

| Prototype piece (HTML/JS) | Real Flutter/Android equivalent |
|---|---|
| `localStorage.getItem/setItem` | A JSON file in app documents dir (`path_provider`), read on launch, written on every change — same shape as the prototype's `db` object, with the photo-storage change in requirement 3 above. |
| Inlined `QRCodeLib` (hand-rolled JS QR encoder) | `qr_flutter` package. Port the `qrTextForBox()` **text composition logic verbatim** (see Engine Functions below) — only the encoder itself is being swapped, not the text it encodes. |
| `window.print()` for labels/manifest | `printing` package rendering a `pw.Document` (from the `pdf` package) with the same content, shown via `Printing.layoutPdf()`. |
| `<input type=file accept="image/*" multiple>` for photos | `image_picker` (`pickMultiImage()` for gallery, plus a camera option) → compress each (see below) → save to `photos/` dir → store filename + caption in the box's `photos` list. |
| Client-side `<canvas>` image compression (resize to ~1280px max dimension, JPEG quality 0.72) | Port the same target numbers using the `image` package (or `flutter_image_compress`): resize so the longer side is ≤1280px, encode JPEG at ~72% quality. |
| `Blob` + `<a download>` for export | Write the export JSON to a temp file, then use `share_plus` to open the native Android share sheet (so R can send it via WhatsApp/email/Drive directly — this is strictly better than the browser's "downloads to a folder" behavior). |
| `<input type=file>` for import | `file_picker` for the manual path, **plus** the intent-filter-based "Open with Packing Manifest" path described in Hard Requirement 6 — both should land on the same import-handling code, not two separate implementations. |
| `navigator.clipboard.writeText()` (copy manifest as text) | `Clipboard.setData(ClipboardData(text: ...))` from `flutter/services.dart`. |

## ENGINE FUNCTIONS — port these verbatim

Pure functions, no UI dependency, in their own file (e.g. `lib/engine.dart`), unit-testable in isolation. These are ported logic, not reimplementations — keep the exact behavior from the HTML prototype's `<script>` block (search `packing-manifest-v2_0.html` for the function names below).

```
routeText(from, to):
    both non-empty → "{from} → {to}"
    only one non-empty → that one
    neither → ""

qrTextForBox(move, box):
    lines = ["PACKING MANIFEST", ("Item #" if box.kind=="item" else "Box #") + box.number]
    if routeText(box.from, box.to) is non-empty: add it (with "->" not "→", for safe QR encoding)
    add "Move: " + move.name
    if box.contents: add "Contents: " + box.contents (newlines collapsed to " · ")
    if box.fragile: add "FRAGILE (sticker on)" or "FRAGILE - NO STICKER YET" depending on box.fragileSticker
    if box.essential: add "ESSENTIALS BOX"
    if box.haltStop: add "Repacked at halt" or "OPEN AT HALT: " + box.haltNotes, depending on box.haltDone
    join with newlines

boxSortKey(box):
    leading digits of box.number, parsed as int; boxes with no leading digits sort last (999999)

sortedBoxes(move):
    move.boxes sorted by boxSortKey ascending, ties broken by string comparison of box.number

matchesFilter(box, filter):            // filter ∈ {all, essential, unpacked, halt, nosticker}
    essential  → box.essential must be true
    unpacked   → box.packed must be false
    halt       → box.haltStop must be true
    nosticker  → box.fragile must be true AND box.fragileSticker must be false
    all        → always true

matchesSearch(box, searchText):
    case-insensitive substring match against box.number + box.from + box.to + box.contents + box.haltNotes joined with spaces;
    empty searchText always matches

manifestAsText(move):
    "PACKING MANIFEST — {move.name}", then the route line (with halt inserted if present), blank line,
    then one block per sorted box: "Box #{number}{: route}{  [FLAGS]}" followed by an indented contents line
    and, if applicable, an indented "At halt, take out: {haltNotes}" line.
    (See the prototype's manifestAsText() for exact flag wording — FRAGILE / FRAGILE - NO STICKER YET /
    ESSENTIALS / REPACKED AT HALT / OPEN AT HALT.)

fmtWhen(timestampMillis):
    null/0 → "—"
    else   → localized date + localized short time, e.g. "9 Nov 2026, 5:08 pm"
```

### Golden test values

| Function | Input | Expected output |
|---|---|---|
| routeText | ("Kitchen", "Garage") | "Kitchen → Garage" |
| routeText | ("Kitchen", "") | "Kitchen" |
| routeText | ("", "") | "" |
| boxSortKey | "12" | 12 |
| boxSortKey | "K-3" | 999999 (no leading digits) |
| matchesFilter | box{fragile:true, fragileSticker:false}, "nosticker" | true |
| matchesFilter | box{fragile:true, fragileSticker:true}, "nosticker" | false |
| matchesSearch | box{contents:"Spice jars"}, "spice" | true (case-insensitive) |

## DATA MODEL

Port this shape directly (field names should match, so a R-readable exported JSON stays recognizable):

```
Move {
  id, name, from, to, date, halt, status ("active"|"completed"), createdAt (ms),
  ownerName, lastEntryAt (ms|null), lastEditAt (ms|null), importedAt (ms|null),
  combinedFrom ({a, b, importedAt} | null),
  boxes: [Box], tasks: [Task]
}
Box {
  id, number, kind ("box"|"item"), from, to, contents,
  fragile, fragileSticker, essential, packed,
  haltStop, haltNotes, haltDone, arrived,
  photos: [{id, filename, caption}],     // filename, NOT base64 — see persistence note above
  sourceOwner (string, only present on boxes that came from a merge)
}
Task { id, cat ("before"|"day"|"after"), text, done, custom }
AppData {
  theme ("light"|"dark"), activeMoveId, moves: [Move],
  trash: { boxes: [{box, moveId, moveName, deletedAt}], moves: [{move, deletedAt}] }
}
```

`lastEntryAt` updates whenever a new box/item is added to that move. `lastEditAt` updates on every add, edit, or delete within that move. Both are shown on the Moves screen per move, formatted with `fmtWhen`.

## SCREENS — behavior spec

### Boxes tab
Search bar (matches `matchesSearch`), horizontally-scrolling filter chips (All / Essentials / Unpacked / Halt stop / No sticker, per `matchesFilter`), an alert banner when any fragile box lacks a sticker, a packed/arrived progress bar, and the box list (sorted via `sortedBoxes`). Each row shows: number, route, contents preview, and chips for kind (item), photo count, fragile, no-sticker, essentials, halt-stop state, packed, arrived. Tapping a row opens Box Detail.

### Tasks tab
Three categories (Before moving day / Moving day / After moving in), checkable rows, an "add custom task" button. A fixed starter set of 13 tasks is seeded into every new move (port the exact list from the prototype's `DEFAULT_TASKS`).

### Labels tab
One label per box: QR code + number + route + flags (FRAGILE/ESSENTIALS/OPEN AT HALT), plus a "mark sticker applied" button for fragile boxes. "Print all labels" renders every label to a PDF grid and opens the native print/share sheet (see Hard Requirement 7).

### Manifest tab
Full text listing of every box in the active move, stat summary (box count, room count), "copy as text" (via `Clipboard`) and "print" (PDF, per box Hard Requirement 7) using `manifestAsText()`.

### Add/Edit Box sheet
A "Box" / "Standalone item" segmented toggle at the top that relabels the number and contents fields contextually ("Box number / label" ↔ "Item number / tag", "Contents" ↔ "Description") — port this exact relabeling behavior. From/To room fields with autocomplete suggestions drawn from rooms already used in this move. A photos section: add one or more photos (camera or gallery via `image_picker`), each shown as a thumbnail with an editable caption text field, removable individually. Toggle switches: Fragile (reveals a "sticker attached" sub-toggle when on), Essentials, Packed, "Stops at interim halt" (reveals notes + "reopened & repacked" sub-fields when on), Arrived. Save and Delete (delete asks for confirmation and moves the box to Trash, per the Trash section below — it must never be a direct permanent delete).

### Box Detail sheet
Read-only view: QR code (generated from `qrTextForBox`), route, contents, all status chips, and a photo gallery (thumbnail + caption per photo). Edit button opens the Add/Edit sheet pre-filled.

### Moves screen
Lists every move (not just the active one), each card showing: name, route (with halt inserted if present), box count, date, owner name (if set), "imported" badge with timestamp and source-move names if this move came from a merge, and the last-entry/last-edit timestamps. Actions per card: switch to this move, mark done/reopen, delete (→ Trash, with confirmation). A "+ Start a new move" button (collects name, owner name, from/to/halt/date). "🗑 Trash" and "💾 Backup & merge" buttons open their respective screens.

### Trash screen
Two sections — trashed moves and trashed boxes. Each entry shows what it was, when it was deleted, and Restore / Delete-forever actions. A trashed box whose parent move no longer exists (because that move was also deleted, or its trash entry already purged) shows "original move no longer exists" and disables Restore for that box specifically — don't crash, just gray out that one action. "Empty trash permanently" requires typing a confirmation word (see Confirm dialog below) before it purges everything in trash irreversibly.

### Backup & merge screen
- **Export this list**: shares (via the native share sheet, per Hard Requirement 6) a JSON file tagged `{"type":"packing-manifest-move","exportedAt":...,"move":{...}}`.
- **Export everything**: shares a JSON file tagged `{"type":"packing-manifest-backup","exportedAt":...,"db":{...}}` containing the full app data.
- **Import** (manual file picker, and/or receiving a shared file per Hard Requirement 6): detect which of the two `type` values the file has.
  - For a single-move export: show a confirm dialog offering **"Merge with current list"** (creates a brand-new move combining the active move's boxes and the imported move's boxes, each tagged with `sourceOwner`, named "Combined: {A} + {B}", with `combinedFrom` and `importedAt` set — crucially, **both original moves are left completely untouched**) or **"Add as new list"** (imports the move entirely separately, appending " (imported)" to its name, nothing merged). Both options must give fresh IDs to every copied box/task/move so they don't collide with existing local IDs.
  - For a full-backup file: confirm (typed-word confirmation, see below) before replacing all local data — and **save an automatic safety copy of the current local data to a separate local file first**, so a mistaken restore can be manually recovered by R asking for help, even though there's no in-app undo for this specific action.
- **Delete ALL data** (danger zone, typed-word confirmation): wipes every move/box/task back to a single fresh default move, after saving the same kind of automatic safety copy first.

### Confirm dialog (generic, reusable)
A bottom-sheet/dialog with a title, message, a primary action button (styled as destructive red for delete-type actions, accent-colored otherwise), a Cancel button, and — for the two most dangerous actions ("Empty trash permanently", "Delete ALL data", "Replace everything" on a full-backup restore) — a text field requiring the user to type an exact confirmation word (e.g. "DELETE") before the primary button will proceed. Also supports an optional second action button (used for the import screen's "Merge with current list" vs. "Add as new list" choice). Build this once as a reusable widget/dialog function — it's used throughout the app (box delete, move delete, empty trash, delete-all-data, backup restore, import).

## THEME COLORS

Centralize as proper Flutter `ThemeData` (light + dark) — do not scatter raw `Color()` calls through widgets. Port the prototype's CSS custom properties directly (search `:root` and `[data-theme="dark"]` in `packing-manifest-v2_0.html` for the exact hex values of `--bg`, `--card`, `--ink`, `--sub`, `--line`, `--accent`, `--accent-ink`, `--accent-soft`, `--star` (essentials), `--danger` (fragile/no-sticker/delete), `--good` (arrived/packed/repacked), `--chip`). Use the danger color consistently for every delete-type action and the no-sticker alert; the star/amber color for essentials; the accent color for primary actions, active filter chips, and the FAB.

## APP ICON

Already finalized — use the files in the `icon/` folder as-is, do not regenerate or redesign:
- `app_icon_1024.png`, `app_icon_512.png`, `app_icon_192.png` — full combined icon (rounded corners baked in, transparent outside), for legacy/fallback launcher icons.
- `app_icon_square_1024_playstore.png` — the Play Store listing icon (no rounded corners, cardboard-brown background fills the full 1024×1024 square; Play Store applies its own masking).
- `adaptive_foreground_1024.png` — the packer glyph (person placing folded items into an open box) only, transparent background, already inset to fit Android's adaptive-icon safe zone (the content is deliberately smaller than the full canvas and centered — do not stretch it to fill the canvas, and do not re-crop it).
- `adaptive_background_1024.png` — the plain cardboard-brown (`#b4874a`) background layer only.

Use `flutter_launcher_icons` (or equivalent) configured for **adaptive icons** using the foreground/background pair above, plus the combined 1024 icon as the fallback/legacy icon. Verify after generation that the launcher icon isn't clipped on a circular mask — the foreground was built with margin for exactly this reason.

## TESTS (required, not optional)

1. **Unit tests** for every function in `engine.dart` against the golden values table above.
2. **Unit tests** for the merge-on-import logic: construct two fake moves, run the merge function, and assert (a) the combined move contains all boxes from both with correct `sourceOwner` tags, (b) both original moves are byte-for-byte unchanged in the data store afterward, (c) every box/task/move in the result has a freshly generated ID distinct from the source IDs.
3. **Unit tests** for trash/restore: deleting a box moves it to trash and removes it from the move; restoring puts it back; deleting a move whose boxes are in a still-existing trash entry correctly flags "original move no longer exists" once that move itself is purged.
4. **Widget tests** covering: navigating all four tabs, opening/saving/deleting a box (including the box-vs-item toggle relabeling fields correctly), the Trash screen's restore/purge actions, the Backup & merge screen's confirm-dialog flows (including that the typed-word confirmation actually blocks the action until the correct word is entered), switching themes.
5. **A test for the photo pipeline**: given a fake/injected image source, confirm a saved box ends up with a `photos` entry whose file exists on disk and whose caption round-trips correctly through save/reload.

Tests must be real and must fail if the behavior regresses — do not write tests that can't fail.

## CI

GitHub Actions workflow, triggered on every push and PR:
1. Pin an exact Flutter version (use the latest stable at the time you set this up; record the exact version string in the workflow file as a comment).
2. `flutter pub get`
3. `flutter analyze` — must fail the build on any error or warning.
4. `flutter test` — must fail the build on any failing test.
5. `flutter build apk --debug` — upload the resulting APK as a build artifact, so R can download and sideload it without needing a dev environment.

## ACCEPTANCE CHECKLIST

Before marking this done in `HANDOVER.md`, confirm all of the following yourself:

- [ ] App installs and opens with no crash; no unnecessary permissions in the manifest.
- [ ] All four tabs (Boxes, Tasks, Labels, Manifest) work and match the prototype's behavior, including search/filter/sort on Boxes.
- [ ] Adding a box vs. a standalone item correctly relabels the relevant fields and shows the right badge everywhere (box list, labels, manifest, QR text, detail view).
- [ ] Photos: can add multiple photos per box from camera or gallery, each with its own editable caption; photos persist correctly across app restarts; images are compressed, not stored full-size.
- [ ] QR codes on labels and in Box Detail scan correctly and contain the expected text (spot-check a few against `qrTextForBox`'s expected output).
- [ ] Printing labels and the manifest produces a correct PDF via the native print/share sheet.
- [ ] Export (single move and full backup) produces a file shareable via the native share sheet.
- [ ] Import correctly detects single-move vs. full-backup files, and tapping an exported `.json` file shared from another app (e.g. WhatsApp) opens Packing Manifest's import flow directly.
- [ ] Merging an imported move creates a new combined move with both lists intact and tagged by `sourceOwner`, while **both original moves remain completely unchanged**.
- [ ] Deleting a box or a move asks for confirmation and sends it to Trash, never deletes it outright; Trash correctly restores or permanently purges; "original move no longer exists" is handled gracefully, not a crash.
- [ ] "Empty trash permanently" and "Delete ALL data" both require typing the exact confirmation word, and "Delete ALL data" leaves a safety copy before wiping.
- [ ] Last-entry/last-edit timestamps update correctly and are shown per move on the Moves screen.
- [ ] Theme choice (Light/Dark) persists after fully closing and reopening the app.
- [ ] Golden test values for `engine.dart` all pass as automated tests.
- [ ] Launcher icon displays correctly and uncropped on both a circular-mask and square-mask launcher.
- [ ] CI is green: analyze, test, and the debug APK build artifact all succeed.

## DELIVERABLES

1. Complete Flutter project, committed to this repository.
2. Passing CI (GitHub Actions) with the debug APK available as a downloadable artifact.
3. `BLOCKERS.md` and/or `DECISIONS.md` if either was needed (may be absent/empty if nothing came up).
4. `HANDOVER.md` summarizing final status.
5. A short `README.md` with: what the app does, the permissions it needs and why (in plain language R can read if curious), how to build it locally (`flutter build apk`), and where to find the latest APK artifact in CI.
