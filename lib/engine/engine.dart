// Pure, UI-free business logic ported verbatim from the HTML prototype's
// <script> block (packing-manifest-v2_0.html). No widget or platform
// dependency belongs in this file — see the golden test values in
// packing-manifest-flutter-prompt-v1_0.md.

import 'package:intl/intl.dart';

import '../models/box_item.dart';
import '../models/move.dart';
import 'box_items.dart';

/// routeText(from, to) — ported verbatim.
String routeText(String? from, String? to) {
  final f = (from ?? '').trim();
  final t = (to ?? '').trim();
  if (f.isNotEmpty && t.isNotEmpty) return '$f → $t';
  if (f.isNotEmpty) return f;
  if (t.isNotEmpty) return t;
  return '';
}

/// The status flags printed on labels and in the manifest. Every printout
/// takes its flags from here, so a new flag can't be missed on one of them.
List<String> statusFlags(BoxItem b) => [
      if (b.fragile) b.fragileSticker ? 'FRAGILE' : 'FRAGILE - NO STICKER YET',
      if (b.essential) 'ESSENTIALS',
      if (b.mothballs) 'MOTHBALLS',
      if (b.haltStop) b.haltDone ? 'REPACKED AT HALT' : 'OPEN AT HALT',
    ];

List<String> labelFlags(BoxItem b) =>
    [if (b.kind == BoxKind.item) 'ITEM', ...statusFlags(b)];

/// The readable text inside a box's QR code. Contents go last because
/// that is the part cut short when a code would become too dense to scan.
String qrTextForBox(Move move, BoxItem box) {
  final lines = <String>[
    'PACKING MANIFEST',
    '${box.kind == BoxKind.item ? 'Item #' : 'Box #'}${box.number}',
  ];
  final rt = routeText(box.from, box.to);
  if (rt.isNotEmpty) lines.add(rt);
  lines.add('Move: ${move.name}');
  if (box.fragile) {
    lines.add(box.fragileSticker
        ? 'FRAGILE (sticker on)'
        : 'FRAGILE - NO STICKER YET');
  }
  if (box.essential) lines.add('ESSENTIALS BOX');
  if (box.mothballs) lines.add('MOTHBALLS ADDED');
  if (box.haltStop) {
    lines.add(
        box.haltDone ? 'Repacked at halt' : 'OPEN AT HALT: ${box.haltNotes}');
  }
  if (box.contents.isNotEmpty) {
    lines.add('Contents: ${box.contents.replaceAll(RegExp(r'\n+'), ' · ')}');
  }
  return lines.join('\n');
}

/// boxSortKey(box) — leading digits of box.number, parsed as int; boxes
/// with no leading digits sort last (999999).
int boxSortKey(BoxItem b) {
  final m = RegExp(r'^(\d+)').firstMatch(b.number);
  if (m == null) return 999999;
  return int.tryParse(m.group(1)!) ?? 999999;
}

/// sortedBoxes(move) — ported verbatim.
List<BoxItem> sortedBoxes(Move move) {
  final list = [...move.boxes];
  list.sort((a, b) {
    final ka = boxSortKey(a), kb = boxSortKey(b);
    if (ka != kb) return ka - kb;
    return a.number.compareTo(b.number);
  });
  return list;
}

enum BoxFilter { all, essential, unpacked, notArrived, itemsOut, halt, nosticker }

/// matchesFilter(box, filter) — ported verbatim.
bool matchesFilter(BoxItem b, BoxFilter filter) {
  switch (filter) {
    case BoxFilter.essential:
      return b.essential;
    case BoxFilter.unpacked:
      return !b.packed;
    case BoxFilter.notArrived:
      return !b.arrived;
    case BoxFilter.itemsOut:
      return itemsTakenOut(b).isNotEmpty;
    case BoxFilter.halt:
      return b.haltStop;
    case BoxFilter.nosticker:
      return b.fragile && !b.fragileSticker;
    case BoxFilter.all:
      return true;
  }
}

/// matchesSearch(box, searchText) — case-insensitive substring match.
bool matchesSearch(BoxItem b, String searchText) {
  if (searchText.isEmpty) return true;
  final hay = [b.number, b.from, b.to, b.contents, b.haltNotes]
      .join(' ')
      .toLowerCase();
  return hay.contains(searchText.toLowerCase());
}

/// manifestAsText(move) — ported verbatim, including exact flag wording.
String manifestAsText(Move move) {
  final headRoute = routeText(move.from, move.to);
  final lines = <String>['PACKING MANIFEST — ${move.name}'];
  if (headRoute.isNotEmpty) {
    lines.add(move.halt.isNotEmpty
        ? headRoute.replaceAll(' → ', ' → ${move.halt} → ')
        : headRoute);
  } else if (move.halt.isNotEmpty) {
    lines.add('Halt: ${move.halt}');
  }
  lines.add('');
  for (final b in sortedBoxes(move)) {
    final flags = statusFlags(b);
    final rt = routeText(b.from, b.to);
    final kindLabel = b.kind == BoxKind.item ? 'Item' : 'Box';
    final head = StringBuffer('$kindLabel #${b.number}');
    if (rt.isNotEmpty) head.write(': $rt');
    if (flags.isNotEmpty) head.write('  [${flags.join(', ')}]');
    lines.add(head.toString());
    if (b.contents.isNotEmpty) {
      lines.add('   ${b.contents.replaceAll(RegExp(r'\n+'), ', ')}');
    }
    if (b.haltStop && b.haltNotes.isNotEmpty) {
      lines.add('   At halt, take out: ${b.haltNotes}');
    }
  }
  return lines.join('\n');
}

/// Plain version of the manifest for the Manifest tab's "Copy as text"
/// button — just box numbers and contents, with none of the status flags
/// manifestAsText() includes (those are for the printed sheet, not a quick
/// list to paste elsewhere).
String manifestCopyText(Move move) {
  final lines = <String>[];
  for (final b in sortedBoxes(move)) {
    final kindLabel = b.kind == BoxKind.item ? 'Item' : 'Box';
    final contents = b.contents.replaceAll(RegExp(r'\n+'), ', ');
    lines.add(contents.isNotEmpty
        ? '$kindLabel #${b.number}: $contents'
        : '$kindLabel #${b.number}');
  }
  return lines.join('\n');
}

/// fmtWhen(timestampMillis) — localized date + localized short time.
String fmtWhen(int? ts) {
  if (ts == null || ts == 0) return '—';
  final d = DateTime.fromMillisecondsSinceEpoch(ts);
  final datePart = DateFormat('d MMM y').format(d);
  final timePart = DateFormat('h:mm a').format(d).toLowerCase();
  return '$datePart, $timePart';
}

/// Suggests the next plain-numeric box number: one more than the highest
/// purely-numeric box.number currently in the move, else "1".
String nextBoxNumber(Move move) {
  var max = 0;
  for (final b in move.boxes) {
    final m = RegExp(r'^(\d+)$').firstMatch(b.number);
    if (m != null) {
      final n = int.tryParse(m.group(1)!) ?? 0;
      if (n > max) max = n;
    }
  }
  return (max + 1).toString();
}

bool sameBoxNumber(String a, String b) =>
    a.trim().toLowerCase() == b.trim().toLowerCase();

/// Every number used by more than one box in [move], in box order.
List<String> duplicateBoxNumbers(Move move) {
  final seen = <String>{};
  final duplicates = <String, String>{};
  for (final b in sortedBoxes(move)) {
    final key = b.number.trim().toLowerCase();
    if (!seen.add(key)) duplicates.putIfAbsent(key, () => b.number);
  }
  return duplicates.values.toList();
}
