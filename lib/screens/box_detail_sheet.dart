import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../engine/box_qr.dart';
import '../engine/engine.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/box_chips.dart';
import '../widgets/photo_thumb.dart';
import 'box_sheet.dart';

Future<void> showBoxDetailSheet(BuildContext context, String boxId) {
  return Navigator.of(context).push(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => BoxDetailSheet(boxId: boxId),
  ));
}

class BoxDetailSheet extends StatelessWidget {
  final String boxId;
  const BoxDetailSheet({super.key, required this.boxId});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final c = context.colors;
    final mv = state.activeMove;
    final box = mv.boxes.where((b) => b.id == boxId).toList();
    if (box.isEmpty) {
      // Box was deleted (e.g. from another screen) while this was open.
      return Scaffold(
        appBar: AppBar(title: const Text('Box')),
        body: const Center(child: Text('This box no longer exists.')),
      );
    }
    final b = box.first;
    final rt = routeText(b.from, b.to);
    final qrText = boxQrPayload(mv, b);

    return Scaffold(
      appBar: AppBar(
        title: Text('${b.kind.name == 'item' ? 'Item #' : 'Box #'}${b.number}'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: QrImageView(
                    data: qrText,
                    size: 200,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: 260,
                  child: Text(
                    "Scan with Packing Manifest's own scanner (Labels tab) to see this box's "
                    'contents again — handy once boxes are stacked and unlabeled. This code is '
                    "encrypted, so a generic QR scanner app can't read it.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: c.sub),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.card,
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (rt.isNotEmpty)
                  Text(rt, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.ink)),
                if (rt.isNotEmpty) const SizedBox(height: 6),
                Text(
                  b.contents.isNotEmpty ? b.contents : 'No contents listed',
                  style: TextStyle(fontSize: 13, color: c.sub),
                ),
                if (b.haltStop) ...[
                  const SizedBox(height: 9),
                  Text(
                    '⏸ ${b.haltDone ? 'Repacked at halt' : 'Open at the interim halt'}'
                    '${b.haltNotes.isNotEmpty ? ' — ${b.haltNotes}' : ''}',
                    style: TextStyle(fontSize: 12.5, color: c.star),
                  ),
                ],
                const SizedBox(height: 9),
                Wrap(spacing: 5, runSpacing: 5, children: boxStatusChips(b)),
              ],
            ),
          ),
          if (b.photos.isNotEmpty) ...[
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.1,
              children: [
                for (final photo in b.photos)
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: c.line),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Expanded(child: PhotoThumb(filename: photo.filename, height: double.infinity)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                          child: Text(photo.caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: c.sub)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              if (!state.activeMoveLocked) ...[
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                    onPressed: () {
                      Navigator.of(context).pop();
                      showBoxSheet(context, boxId: b.id);
                    },
                    child: const Text('✏️ Edit'),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
