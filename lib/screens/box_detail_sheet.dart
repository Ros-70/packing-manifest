import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../engine/box_qr.dart';
import '../models/box_item.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_screen.dart';
import '../widgets/box_overview.dart';
import '../widgets/locked_move_banner.dart';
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
      return const AppScreen(
        title: 'Box',
        body: Center(child: Text('This box no longer exists.')),
      );
    }
    final b = box.first;
    final locked = state.activeMoveLocked;

    return AppScreen(
      title: '${b.kind == BoxKind.item ? 'Item' : 'Box'} #${b.number}',
      actions: [
        if (!locked)
          TextButton.icon(
            onPressed: () => _edit(context),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit'),
          ),
        const SizedBox(width: 8),
      ],
      bottomBar: locked ? null : PackedArrivedButtons(box: b),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const LockedMoveBanner(),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.card,
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(14),
            ),
            child: BoxOverview(box: b),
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
          const SizedBox(height: 18),
          Center(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(14),
              ),
              child: QrImageView(
                data: boxQrPayload(mv, b),
                size: 200,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
                backgroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'The same code as on the printed label. Only Packing Manifest can read it.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: c.sub),
          ),
        ],
      ),
    );
  }

  /// Comes back to this screen after saving, or to the list after deleting.
  Future<void> _edit(BuildContext context) async {
    final state = context.read<AppState>();
    await showBoxSheet(context, boxId: boxId);
    if (context.mounted && !state.activeMove.boxes.any((b) => b.id == boxId)) {
      Navigator.of(context).pop();
    }
  }
}
