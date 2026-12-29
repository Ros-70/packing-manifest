// The separate items in a box's contents, and which of them have been taken
// out. Contents stay one piece of text; `BoxItem.takenOut` holds the text of
// each item that is out.

import '../models/box_item.dart';

class ContentItem {
  final String name;
  final bool isOut;
  const ContentItem(this.name, {required this.isOut});
}

/// Splits at commas, semicolons and new lines, but not inside brackets
/// ("cups (blue, large)") or within a number ("₹1,000").
List<String> splitItems(String contents) {
  final items = <String>[];
  final current = StringBuffer();
  var depth = 0;

  void finish() {
    final item = current.toString().replaceFirst(RegExp(r'^\s*[-•*]\s+'), '').trim();
    if (item.isNotEmpty) items.add(item);
    current.clear();
  }

  bool isDigit(int i) =>
      i >= 0 && i < contents.length && RegExp(r'\d').hasMatch(contents[i]);

  for (var i = 0; i < contents.length; i++) {
    final ch = contents[i];
    if (ch == '\n') {
      depth = 0;
      finish();
      continue;
    }
    if (ch == '(' && contents.indexOf(')', i) != -1) depth++;
    if (ch == ')' && depth > 0) depth--;
    final splits = ch == ';' || (ch == ',' && !(isDigit(i - 1) && isDigit(i + 1)));
    if (splits && depth == 0) {
      finish();
    } else {
      current.write(ch);
    }
  }
  finish();
  return items;
}

List<ContentItem> itemsIn(BoxItem box) {
  final out = [...box.takenOut];
  return [
    for (final name in splitItems(box.contents))
      ContentItem(name, isOut: out.remove(name)),
  ];
}

List<String> itemsTakenOut(BoxItem box) =>
    [for (final i in itemsIn(box)) if (i.isOut) i.name];

/// The new `takenOut` after taking out, or putting back, the item at [index].
List<String> withItemToggled(BoxItem box, int index) => [
      for (final (i, item) in itemsIn(box).indexed)
        if (item.isOut != (i == index)) item.name,
    ];

/// The new `takenOut` after the contents text was edited. Items that are gone
/// from the text are dropped; one that was only reworded keeps its mark.
List<String> takenOutAfterEdit(BoxItem before, String newContents) {
  final old = itemsIn(before);
  final now = splitItems(newContents);
  final result = <String>[];
  final unclaimed = [...now];
  for (final (i, item) in old.indexed) {
    if (!item.isOut) continue;
    if (unclaimed.remove(item.name)) {
      result.add(item.name);
    } else if (now.length == old.length && !old.any((o) => o.name == now[i])) {
      result.add(now[i]);
    }
  }
  return result;
}
