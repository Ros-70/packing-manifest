import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../engine/engine.dart';
import '../engine/qr_crypto.dart';
import '../models/box_item.dart';
import '../pdfgen/pdf_builder.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/locked_move_banner.dart';
import '../widgets/toast.dart';
import 'scan_box_sheet.dart';

class LabelsTab extends StatelessWidget {
  const LabelsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final c = context.colors;
    final mv = state.activeMove;
    final boxes = sortedBoxes(mv);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        const LockedMoveBanner(),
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
              Text('Printable box labels',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.ink)),
              const SizedBox(height: 6),
              Text(
                'One label per box — box number, destination room, and a scannable '
                "QR code linking to that box's full contents. Print and stick one on each carton. "
                "The code is encrypted, so only this app's own scanner can read it back — a "
                "generic QR scanner app just sees unreadable text, to keep your things safe from "
                'prying eyes.',
                style: TextStyle(fontSize: 12, color: c.sub),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
                  onPressed: boxes.isEmpty
                      ? null
                      : () => Printing.layoutPdf(
                            onLayout: (format) => buildLabelsPdf(mv).save(),
                          ),
                  child: const Text('🖨️ Print all labels'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                  onPressed: () => showScanBoxSheet(context),
                  child: const Text("📷 Scan a box's QR code"),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (boxes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(
              children: [
                const Text('🏷️', style: TextStyle(fontSize: 34)),
                const SizedBox(height: 8),
                Text('Add some boxes first — labels appear here automatically.',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: c.sub)),
              ],
            ),
          )
        else
          for (final b in boxes)
            _LabelCard(box: b, move: mv, locked: state.activeMoveLocked),
      ],
    );
  }
}

class _LabelCard extends StatelessWidget {
  final BoxItem box;
  final dynamic move;
  final bool locked;
  const _LabelCard({required this.box, required this.move, required this.locked});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final flags = <String>[];
    if (box.kind == BoxKind.item) flags.add('ITEM');
    if (box.fragile) flags.add('FRAGILE');
    if (box.essential) flags.add('ESSENTIALS');
    if (box.haltStop) flags.add('OPEN AT HALT');
    final rt = routeText(box.from, box.to);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFCCCCCC)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          QrImageView(
            data: encryptQrPayload(qrTextForBox(move, box)),
            size: 84,
            backgroundColor: Colors.white,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('#${box.number}',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black)),
                if (rt.isNotEmpty)
                  Text(rt, style: const TextStyle(fontSize: 12, color: Color(0xFF555555))),
                if (flags.isNotEmpty)
                  Text(flags.join(' · '),
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFFAA3333), fontWeight: FontWeight.bold)),
                if (box.fragile) ...[
                  const SizedBox(height: 7),
                  SizedBox(
                    height: 28,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: box.fragileSticker ? c.chip : c.dangerSoft,
                        foregroundColor: box.fragileSticker ? c.ink : c.danger,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        textStyle: const TextStyle(fontSize: 11.5),
                      ),
                      onPressed: () async {
                        if (locked) {
                          showToast(context, lockedMoveToastMessage);
                          return;
                        }
                        await context.read<AppState>().toggleFragileSticker(box.id);
                        if (context.mounted) {
                          showToast(context,
                              box.fragileSticker ? 'Sticker marked as not applied' : 'Sticker marked as applied');
                        }
                      },
                      child: Text(box.fragileSticker ? '✅ Sticker applied' : '🏷️ Mark sticker applied'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
