import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum ChipKind { neutral, fragile, essential, packed, halt, haltDone, noSticker, item, mothballs }

/// The small pill-shaped status chip used on box rows, labels, and the box
/// detail view — mirrors the prototype's `.chip` / `.chip.on-*` classes.
class StatusChip extends StatelessWidget {
  final IconData? icon;
  final String label;
  final ChipKind kind;

  const StatusChip({super.key, this.icon, required this.label, this.kind = ChipKind.neutral});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Color bg = c.chip;
    Color fg = c.sub;
    switch (kind) {
      case ChipKind.fragile:
      case ChipKind.noSticker:
        bg = c.dangerSoft;
        fg = c.danger;
        break;
      case ChipKind.essential:
        bg = c.starSoft;
        fg = c.star;
        break;
      case ChipKind.packed:
        bg = c.goodSoft;
        fg = c.good;
        break;
      case ChipKind.halt:
        bg = c.starSoft;
        fg = c.star;
        break;
      case ChipKind.haltDone:
        bg = c.goodSoft;
        fg = c.good;
        break;
      case ChipKind.item:
        bg = c.accentSoft;
        fg = c.accent;
        break;
      case ChipKind.mothballs:
        bg = c.goodSoft;
        fg = c.good;
        break;
      case ChipKind.neutral:
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(label,
                style: TextStyle(fontSize: 11, color: fg, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
