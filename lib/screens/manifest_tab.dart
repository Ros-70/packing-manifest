import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../engine/engine.dart';
import '../pdfgen/pdf_builder.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/box_row.dart';
import '../widgets/toast.dart';

class ManifestTab extends StatelessWidget {
  const ManifestTab({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final c = context.colors;
    final mv = state.activeMove;
    final rooms = <String>{};
    for (final b in mv.boxes) {
      if (b.from.isNotEmpty) rooms.add(b.from);
      if (b.to.isNotEmpty) rooms.add(b.to);
    }
    final boxes = sortedBoxes(mv);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        Row(
          children: [
            Expanded(child: _Stat(num: '${mv.boxes.length}', label: 'total boxes')),
            const SizedBox(width: 10),
            Expanded(child: _Stat(num: '${rooms.length}', label: 'rooms')),
          ],
        ),
        const SizedBox(height: 12),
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
              Text('Full manifest',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.ink)),
              const SizedBox(height: 6),
              Text('Every box across this move, in one list — for sharing with movers or keeping as a backup.',
                  style: TextStyle(fontSize: 12, color: c.sub)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: manifestCopyText(mv)));
                        if (context.mounted) showToast(context, 'Manifest copied');
                      },
                      child: const Text('📋 Copy as text'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                      onPressed: () => Printing.layoutPdf(
                        onLayout: (format) async => (await buildManifestPdf(mv)).save(),
                      ),
                      child: const Text('🖨️ Print'),
                    ),
                  ),
                ],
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
                const Text('📋', style: TextStyle(fontSize: 34)),
                const SizedBox(height: 8),
                Text('No boxes in this move yet.', style: TextStyle(fontSize: 13, color: c.sub)),
              ],
            ),
          )
        else
          for (final b in boxes) BoxRow(box: b, showPhotoCount: false),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final String num;
  final String label;
  const _Stat({required this.num, required this.label});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          Text(num, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c.accent)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: c.sub)),
        ],
      ),
    );
  }
}
