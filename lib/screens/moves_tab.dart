import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/engine.dart';
import '../models/move.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/toast.dart';
import 'backup_screen.dart';
import 'new_move_sheet.dart';
import 'trash_screen.dart';

/// The Moves tab — lists every move, and is also the home for the
/// functions that used to hide behind a top-bar icon (Trash, Backup &
/// merge) so they're reachable from the ordinary bottom tab bar instead.
class MovesTab extends StatelessWidget {
  const MovesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final c = context.colors;
    final moves = [...state.data.moves]..sort((a, b) => b.createdAt - a.createdAt);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        for (final m in moves) _MoveCard(move: m, isActive: m.id == state.data.activeMoveId),
        const SizedBox(height: 4),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
          onPressed: () => showNewMoveSheet(context),
          child: const Text('+ Start a new move'),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const TrashScreen())),
                child: const Text('🗑 Trash'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const BackupScreen())),
                child: const Text('💾 Backup & merge'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

Future<void> _showRenameDialog(BuildContext context, Move move) async {
  final appState = context.read<AppState>();
  final controller = TextEditingController(text: move.name);
  final c = context.colors;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Rename this move'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Move name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
          onPressed: () async {
            final newName = controller.text.trim();
            if (newName.isEmpty) {
              Navigator.of(ctx).pop();
              return;
            }
            // Rename (the real dart:io write) first, pop after — mirrors
            // the Add/Edit Box sheet's Save button, which the same async-
            // gap-before-pop ordering works reliably for.
            await appState.renameMove(move.id, newName);
            if (ctx.mounted) Navigator.of(ctx).pop();
            if (context.mounted) showToast(context, 'Move renamed');
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

class _MoveCard extends StatelessWidget {
  final Move move;
  final bool isActive;
  const _MoveCard({required this.move, required this.isActive});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final state = context.read<AppState>();
    final rt = routeText(move.from, move.to);
    final routeLine = rt.isNotEmpty
        ? (move.halt.isNotEmpty ? rt.replaceAll(' → ', ' → ${move.halt} → ') : rt)
        : (move.halt.isNotEmpty ? 'Halt: ${move.halt}' : '');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: isActive ? c.accent : c.line, width: isActive ? 1.5 : 1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(move.name,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14.5, color: c.ink)),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => _showRenameDialog(context, move),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(Icons.edit_outlined, size: 15, color: c.sub),
                          ),
                        ),
                      ],
                    ),
                    if (routeLine.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(routeLine, style: TextStyle(fontSize: 12, color: c.sub)),
                      ),
                  ],
                ),
              ),
              if (isActive)
                _Badge(text: 'ACTIVE', bg: c.goodSoft, fg: c.good)
              else if (move.status == MoveStatus.completed)
                _Badge(text: 'DONE', bg: c.chip, fg: c.sub),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('${move.boxes.length} box${move.boxes.length == 1 ? '' : 'es'}',
                  style: TextStyle(fontSize: 11, color: c.sub)),
              if (move.date.isNotEmpty) ...[
                const SizedBox(width: 10),
                Text(move.date, style: TextStyle(fontSize: 11, color: c.sub)),
              ],
            ],
          ),
          if (move.ownerName.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(color: c.chip, borderRadius: BorderRadius.circular(999)),
                child: Text('👤 ${move.ownerName}', style: TextStyle(fontSize: 10.5, color: c.sub, fontWeight: FontWeight.w600)),
              ),
            ),
          if (move.importedAt != null)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                '📥 Imported ${fmtWhen(move.importedAt)}'
                '${move.combinedFrom != null ? ' — combined from "${move.combinedFrom!.a}" + "${move.combinedFrom!.b}"' : ''}',
                style: TextStyle(fontSize: 10.5, color: c.sub, height: 1.5),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              'Last entry: ${fmtWhen(move.lastEntryAt)}\nLast edit: ${fmtWhen(move.lastEditAt)}',
              style: TextStyle(fontSize: 10.5, color: c.sub, height: 1.5),
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: c.chip, foregroundColor: c.ink, padding: const EdgeInsets.symmetric(vertical: 10)),
                  onPressed: () => state.switchMove(move.id),
                  child: const Text('Switch to this move', style: TextStyle(fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 6),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: c.chip, foregroundColor: c.ink, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                onPressed: () => state.toggleMoveDone(move.id),
                child: Text(move.status == MoveStatus.completed ? 'Reopen' : 'Mark done',
                    style: const TextStyle(fontSize: 12.5)),
              ),
              const SizedBox(width: 6),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: c.dangerSoft, foregroundColor: c.danger, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                onPressed: () async {
                  if (state.data.moves.length == 1) {
                    showToast(context, "Can't delete your only move");
                    return;
                  }
                  await showConfirmDialog(
                    context,
                    title: 'Delete this move?',
                    message: '"${move.name}" and its ${move.boxes.length} box(es) will be moved to Trash, '
                        'not erased — you can restore it later.',
                    confirmLabel: 'Delete',
                    onConfirm: () async {
                      final ok = await state.deleteMove(move.id);
                      if (context.mounted) {
                        showToast(context, ok ? 'Move sent to trash' : "Can't delete your only move");
                      }
                    },
                  );
                },
                child: const Text('Delete', style: TextStyle(fontSize: 12.5)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  const _Badge({required this.text, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: TextStyle(fontSize: 10, color: fg, fontWeight: FontWeight.w700)),
    );
  }
}
