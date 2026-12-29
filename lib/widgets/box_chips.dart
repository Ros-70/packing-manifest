import 'package:flutter/material.dart';

import '../engine/box_items.dart';
import '../models/box_item.dart';
import 'status_chip.dart';

/// The status chips shown on a box row, in the box's own screen and after
/// scanning its label.
List<Widget> boxStatusChips(BoxItem b, {bool includePhotoCount = false}) {
  final items = b.kind == BoxKind.box ? itemsIn(b) : const <ContentItem>[];
  final out = items.where((i) => i.isOut).length;
  return [
    if (b.sourceOwner != null)
      StatusChip(icon: Icons.person_outline, label: b.sourceOwner!),
    if (b.kind == BoxKind.item)
      const StatusChip(
          icon: Icons.chair_outlined, label: 'Item', kind: ChipKind.item),
    if (includePhotoCount && b.photos.isNotEmpty)
      StatusChip(icon: Icons.photo_camera_outlined, label: '${b.photos.length}'),
    if (b.fragile)
      const StatusChip(
          icon: Icons.wine_bar_outlined, label: 'Fragile', kind: ChipKind.fragile),
    if (b.fragile && !b.fragileSticker)
      const StatusChip(
          icon: Icons.label_off_outlined, label: 'No sticker', kind: ChipKind.noSticker),
    if (b.essential)
      const StatusChip(
          icon: Icons.star_outline, label: 'Essentials', kind: ChipKind.essential),
    if (b.mothballs)
      const StatusChip(
          icon: Icons.shield_outlined, label: 'Mothballs added', kind: ChipKind.mothballs),
    if (b.haltStop)
      StatusChip(
        icon: b.haltDone ? Icons.replay : Icons.pause_circle_outline,
        label: b.haltDone ? 'Repacked at halt' : 'Open at halt',
        kind: b.haltDone ? ChipKind.haltDone : ChipKind.halt,
      ),
    if (out > 0)
      StatusChip(
        icon: Icons.outbox_outlined,
        label: out == items.length ? 'Everything taken out' : '$out taken out',
        kind: ChipKind.halt,
      ),
    StatusChip(
      icon: b.packed ? Icons.check : null,
      label: b.packed ? 'Packed' : 'Not packed',
      kind: b.packed ? ChipKind.packed : ChipKind.neutral,
    ),
    StatusChip(
      icon: b.arrived ? Icons.check : null,
      label: b.arrived ? 'Arrived' : 'Not arrived',
      kind: b.arrived ? ChipKind.packed : ChipKind.neutral,
    ),
  ];
}
