import 'package:flutter/material.dart';

import '../engine/box_items.dart';
import '../engine/engine.dart';
import '../models/box_item.dart';
import '../theme/app_colors.dart';
import 'box_chips.dart';

/// A single box/item row — ported from the prototype's `.boxrow` markup.
/// Used on the Boxes tab (tappable, shows photo count chip) and the
/// Manifest tab (not tappable).
class BoxRow extends StatelessWidget {
  final BoxItem box;
  final VoidCallback? onTap;
  final bool showPhotoCount;

  const BoxRow({super.key, required this.box, this.onTap, this.showPhotoCount = true});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rt = routeText(box.from, box.to);
    final contents = box.contents.replaceAll(RegExp(r'\n+'), ' · ');
    final out = box.kind == BoxKind.box ? itemsTakenOut(box) : const <String>[];
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: c.card,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(13),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: c.accentSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('#${box.number}',
                          style: TextStyle(
                              color: c.accent,
                              fontWeight: FontWeight.w800,
                              fontSize: 13)),
                    ),
                    if (rt.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(rt,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: c.ink)),
                      ),
                    ],
                  ],
                ),
                if (contents.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(contents,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.sub)),
                ],
                if (out.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('Taken out: ${out.join(', ')}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12, color: c.star, fontWeight: FontWeight.w600)),
                ],
                const SizedBox(height: 7),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: boxStatusChips(box, includePhotoCount: showPhotoCount),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
