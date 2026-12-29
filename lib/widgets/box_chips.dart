import 'package:flutter/widgets.dart';

import '../models/box_item.dart';
import 'status_chip.dart';

/// Builds the same set of status chips shown on a box row, in Box Detail,
/// and on the Manifest tab — ported from the prototype's repeated chip
/// markup in renderBoxes/openBoxDetail/renderManifest.
List<Widget> boxStatusChips(BoxItem b, {bool includePhotoCount = false}) {
  final chips = <Widget>[];
  if (b.sourceOwner != null) {
    chips.add(StatusChip(label: '👤 ${b.sourceOwner}'));
  }
  if (b.kind == BoxKind.item) {
    chips.add(const StatusChip(label: '🚲 Item', kind: ChipKind.item));
  }
  if (includePhotoCount && b.photos.isNotEmpty) {
    chips.add(StatusChip(label: '📷 ${b.photos.length}'));
  }
  if (b.fragile) {
    chips.add(const StatusChip(label: '⚠️ Fragile', kind: ChipKind.fragile));
  }
  if (b.fragile && !b.fragileSticker) {
    chips.add(
        const StatusChip(label: '🏷️ No sticker', kind: ChipKind.noSticker));
  }
  if (b.essential) {
    chips.add(const StatusChip(label: '⭐ Essentials', kind: ChipKind.essential));
  }
  if (b.mothballs) {
    chips.add(const StatusChip(label: '🛡️ Mothballs added', kind: ChipKind.mothballs));
  }
  if (b.haltStop) {
    chips.add(StatusChip(
      label: b.haltDone ? '↺ Repacked at halt' : '⏸ Open at halt',
      kind: b.haltDone ? ChipKind.haltDone : ChipKind.halt,
    ));
  }
  chips.add(StatusChip(
    label: b.packed ? '📦 Packed' : 'Not packed',
    kind: b.packed ? ChipKind.packed : ChipKind.neutral,
  ));
  chips.add(StatusChip(
    label: b.arrived ? '✅ Arrived' : 'Not arrived',
    kind: b.arrived ? ChipKind.packed : ChipKind.neutral,
  ));
  return chips;
}
