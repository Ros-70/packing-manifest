import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../engine/box_qr.dart';
import '../engine/engine.dart';
import '../models/box_item.dart';
import '../pdfgen/pdf_builder.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/empty_state.dart';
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
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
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
                '14 labels to an A4 page. Each shows the box number, rooms, handling '
                'notes and a QR code. What is inside the box is only in the code, '
                'which other scanner apps cannot read.',
                style: TextStyle(fontSize: 12, color: c.sub),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
                  onPressed: boxes.isEmpty
                      ? null
                      : () => Printing.layoutPdf(
                            onLayout: (format) async =>
                                (await buildLabelsPdf(mv)).save(),
                          ),
                  icon: const Icon(Icons.print_outlined, size: 20),
                  label: const Text('Print all labels'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink, iconColor: c.ink),
                  onPressed: () => showScanBoxSheet(context),
                  icon: const Icon(Icons.qr_code_scanner, size: 20),
                  label: const Text('Scan a box label'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (boxes.isEmpty)
          const EmptyState(
              icon: Icons.qr_code_2,
              text: 'Add some boxes first. Their labels appear here automatically.')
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
    final flags = labelFlags(box);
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
            data: boxQrPayload(move, box),
            errorCorrectionLevel: QrErrorCorrectLevel.M,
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
                    height: 30,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: Size.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                      child: Text(box.fragileSticker ? 'Sticker applied' : 'Mark sticker applied'),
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
