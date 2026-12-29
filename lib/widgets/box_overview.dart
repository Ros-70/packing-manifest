import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/box_items.dart';
import '../engine/engine.dart';
import '../models/box_item.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'box_chips.dart';

/// Everything about a box at a glance, with its contents as a list of items
/// that can be taken out and put back. Shown when a box is opened and when
/// its label is scanned.
class BoxOverview extends StatelessWidget {
  final BoxItem box;
  const BoxOverview({super.key, required this.box});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final route = routeText(box.from, box.to);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (route.isNotEmpty) ...[
          Text(route,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.ink)),
          const SizedBox(height: 8),
        ],
        Wrap(spacing: 5, runSpacing: 5, children: boxStatusChips(box)),
        if (box.haltStop && box.haltNotes.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text('Take out at the halt: ${box.haltNotes}',
              style: TextStyle(fontSize: 13, color: c.star, height: 1.4)),
        ],
        const SizedBox(height: 14),
        Divider(height: 1, color: c.line),
        const SizedBox(height: 12),
        if (box.contents.isEmpty)
          Text('No contents listed', style: TextStyle(fontSize: 13.5, color: c.sub))
        else if (box.kind == BoxKind.item)
          Text(box.contents, style: TextStyle(fontSize: 14, color: c.ink, height: 1.4))
        else
          _ItemList(box: box),
      ],
    );
  }
}

class _ItemList extends StatelessWidget {
  final BoxItem box;
  const _ItemList({required this.box});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final state = context.read<AppState>();
    final items = itemsIn(box);
    final outCount = items.where((i) => i.isOut).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                outCount == 0
                    ? 'Contents · ${items.length} item${items.length == 1 ? '' : 's'}'
                    : 'Contents · $outCount of ${items.length} taken out',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.ink),
              ),
            ),
            if (outCount > 1)
              TextButton(
                onPressed: () => state.putAllItemsBack(box.id),
                child: const Text('Put all back'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (final (i, item) in items.indexed)
          Row(
            children: [
              Icon(item.isOut ? Icons.outbox_outlined : Icons.check_circle_outline,
                  size: 18, color: item.isOut ? c.star : c.good),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.name,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.3,
                    color: item.isOut ? c.sub : c.ink,
                    decoration: item.isOut ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                    foregroundColor: item.isOut ? c.star : c.accent),
                onPressed: () => state.toggleItemTakenOut(box.id, i),
                child: Text(item.isOut ? 'Put back' : 'Take out'),
              ),
            ],
          ),
      ],
    );
  }
}

/// Two large buttons that tick a box Packed or Arrived straight away.
class PackedArrivedButtons extends StatelessWidget {
  final BoxItem box;
  const PackedArrivedButtons({super.key, required this.box});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return Row(
      children: [
        Expanded(
          child: _TickButton(
            label: 'Packed',
            ticked: box.packed,
            onTap: () => state.markLabelledBox(box.qrId, packed: !box.packed),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _TickButton(
            label: 'Arrived',
            ticked: box.arrived,
            onTap: () => state.markLabelledBox(box.qrId, arrived: !box.arrived),
          ),
        ),
      ],
    );
  }
}

class _TickButton extends StatelessWidget {
  final String label;
  final bool ticked;
  final VoidCallback onTap;
  const _TickButton({required this.label, required this.ticked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: ticked ? c.goodSoft : c.chip,
        foregroundColor: ticked ? c.good : c.ink,
        iconColor: ticked ? c.good : c.ink,
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      icon: Icon(ticked ? Icons.check_box : Icons.check_box_outline_blank),
      onPressed: onTap,
      label: Text(label),
    );
  }
}
