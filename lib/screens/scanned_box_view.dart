import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/box_qr.dart';
import '../engine/engine.dart';
import '../models/box_item.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/box_chips.dart';

/// What the scanner shows for a label it has read. If the box is in the
/// current list this is the box as it is now, with buttons to tick it off;
/// otherwise it is whatever the label itself says.
class ScannedBoxView extends StatelessWidget {
  final ScannedBox scanned;
  final VoidCallback onScanAnother;

  const ScannedBoxView({super.key, required this.scanned, required this.onScanAnother});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final state = context.watch<AppState>();
    final matches = state.boxesWithLabel(scanned.qrId);
    final box = matches.firstOrNull;
    final otherMove = box == null ? state.otherMoveWithLabel(scanned.qrId) : null;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.card,
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(14),
              ),
              child: SingleChildScrollView(
                child: box != null
                    ? _BoxNow(box: box)
                    : Text(scanned.text,
                        style: TextStyle(fontSize: 14, color: c.ink, height: 1.5)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (box == null)
            _Note(otherMove != null
                ? 'This box is in another of your lists, "${otherMove.name}". '
                    'Switch to that list to tick it off.'
                : "This box isn't in your lists on this phone, so it can't be "
                    'ticked off here. This is what its label says.')
          else if (state.activeMoveLocked)
            const _Note('This move is marked done, so its boxes are locked. '
                'Reopen it on the Moves tab to tick boxes off.')
          else ...[
            if (matches.length > 1)
              _Note('This box is in the combined list ${matches.length} times. '
                  'Ticking it off here ticks all of them.'),
            Row(
              children: [
                Expanded(
                  child: _TickButton(
                    label: 'Packed',
                    ticked: box.packed,
                    onTap: () => state.markLabelledBox(scanned.qrId, packed: !box.packed),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TickButton(
                    label: 'Arrived',
                    ticked: box.arrived,
                    onTap: () => state.markLabelledBox(scanned.qrId, arrived: !box.arrived),
                  ),
                ),
              ],
            ),
          ],
          if (otherMove != null)
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
              onPressed: () => state.switchMove(otherMove.id),
              child: const Text('Switch to that list'),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
                  onPressed: onScanAnother,
                  child: const Text('Scan another'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BoxNow extends StatelessWidget {
  final BoxItem box;
  const _BoxNow({required this.box});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final route = routeText(box.from, box.to);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${box.kind == BoxKind.item ? 'Item' : 'Box'} #${box.number}',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: c.ink)),
        if (route.isNotEmpty)
          Text(route, style: TextStyle(fontSize: 15, color: c.sub)),
        const SizedBox(height: 10),
        Wrap(spacing: 5, runSpacing: 5, children: boxStatusChips(box)),
        const SizedBox(height: 12),
        Text(box.contents.isNotEmpty ? box.contents : 'No contents listed',
            style: TextStyle(fontSize: 14, color: c.ink, height: 1.5)),
        if (box.haltStop && box.haltNotes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text('At the halt: ${box.haltNotes}',
                style: TextStyle(fontSize: 14, color: c.star, height: 1.5)),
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
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
      icon: Icon(ticked ? Icons.check_box : Icons.check_box_outline_blank),
      onPressed: onTap,
      label: Text(label),
    );
  }
}

class _Note extends StatelessWidget {
  final String text;
  const _Note(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text,
          style: TextStyle(fontSize: 12.5, color: context.colors.sub, height: 1.4)),
    );
  }
}
