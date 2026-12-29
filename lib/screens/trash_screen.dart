import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/engine.dart';
import '../models/trash_entry.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_screen.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/toast.dart';

class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final c = context.colors;
    final trash = state.data.trash;
    final total = trash.boxes.length + trash.moves.length;
    final moves = [...trash.moves]..sort((a, b) => b.deletedAt - a.deletedAt);
    final boxes = [...trash.boxes]..sort((a, b) => b.deletedAt - a.deletedAt);

    return AppScreen(
      title: 'Trash',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text('Deleted boxes and moves land here first. Restore them, or remove them for good.',
              style: TextStyle(fontSize: 12, color: c.sub)),
          const SizedBox(height: 10),
          if (total == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  const Text('🗑', style: TextStyle(fontSize: 34)),
                  const SizedBox(height: 8),
                  Text('Trash is empty.', style: TextStyle(fontSize: 13, color: c.sub)),
                ],
              ),
            )
          else ...[
            for (final t in moves) _TrashedMoveCard(entry: t),
            for (final t in boxes) _TrashedBoxCard(entry: t),
          ],
          const SizedBox(height: 4),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: c.dangerSoft, foregroundColor: c.danger),
            onPressed: () async {
              if (total == 0) {
                showToast(context, 'Trash is already empty');
                return;
              }
              await showConfirmDialog(
                context,
                title: 'Empty trash permanently?',
                message: '$total item(s) in trash will be deleted for good. This cannot be undone.',
                confirmLabel: 'Empty trash',
                typeWord: 'DELETE',
                onConfirm: () async {
                  await context.read<AppState>().emptyTrash();
                  if (context.mounted) showToast(context, 'Trash emptied');
                },
              );
            },
            child: const Text('Empty trash permanently'),
          ),
        ],
      ),
    );
  }
}

class _TrashedMoveCard extends StatelessWidget {
  final TrashedMove entry;
  const _TrashedMoveCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final state = context.read<AppState>();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('📦 Move: ${entry.move.name}',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: c.ink)),
          const SizedBox(height: 3),
          Text('${entry.move.boxes.length} box(es) · deleted ${fmtWhen(entry.deletedAt)}',
              style: TextStyle(fontSize: 11, color: c.sub)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                  onPressed: () async {
                    await state.restoreTrashedMove(entry);
                    if (context.mounted) showToast(context, 'Move restored');
                  },
                  child: const Text('Restore'),
                ),
              ),
              const SizedBox(width: 6),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: c.dangerSoft, foregroundColor: c.danger),
                onPressed: () => showConfirmDialog(
                  context,
                  title: 'Delete forever?',
                  message: 'This move and its boxes cannot be recovered after this.',
                  confirmLabel: 'Delete forever',
                  onConfirm: () async {
                    await state.purgeTrashedMove(entry);
                    if (context.mounted) showToast(context, 'Removed permanently');
                  },
                ),
                child: const Text('Delete forever'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrashedBoxCard extends StatelessWidget {
  final TrashedBox entry;
  const _TrashedBoxCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final state = context.read<AppState>();
    final canRestore = state.trashedBoxCanRestore(entry);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                    text: '${entry.box.kind.name == "item" ? "🚲" : "📦"} #${entry.box.number} ',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: c.ink)),
                TextSpan(
                    text: 'from "${entry.moveName}"',
                    style: TextStyle(fontWeight: FontWeight.w400, fontSize: 13, color: c.sub)),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'deleted ${fmtWhen(entry.deletedAt)}'
            '${canRestore ? '' : " · original move no longer exists, can't restore"}',
            style: TextStyle(fontSize: 11, color: c.sub),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.chip,
                    foregroundColor: c.ink,
                    disabledBackgroundColor: c.chip.withValues(alpha: 0.5),
                    disabledForegroundColor: c.ink.withValues(alpha: 0.5),
                  ),
                  onPressed: canRestore
                      ? () async {
                          await state.restoreTrashedBox(entry);
                          if (context.mounted) showToast(context, 'Restored');
                        }
                      : null,
                  child: const Text('Restore'),
                ),
              ),
              const SizedBox(width: 6),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: c.dangerSoft, foregroundColor: c.danger),
                onPressed: () => showConfirmDialog(
                  context,
                  title: 'Delete forever?',
                  message:
                      'This ${entry.box.kind.name == "item" ? "item" : "box"} cannot be recovered after this.',
                  confirmLabel: 'Delete forever',
                  onConfirm: () async {
                    await state.purgeTrashedBox(entry);
                    if (context.mounted) showToast(context, 'Removed permanently');
                  },
                ),
                child: const Text('Delete forever'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
