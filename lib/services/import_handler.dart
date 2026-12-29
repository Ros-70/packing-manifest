import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/toast.dart';

/// Shared import-confirmation flow for both the manual "Import" file picker
/// on the Backup & merge screen and files received via Android's
/// "Open with… / Share to…" (ACTION_SEND / ACTION_VIEW). Detects which of
/// the two export `type` values the payload has and asks accordingly.
Future<void> handleImportPayload(
    BuildContext context, Map<String, dynamic> payload) async {
  final state = context.read<AppState>();
  final type = payload['type'];

  if (type == 'packing-manifest-move' && payload['move'] != null) {
    final move = payload['move'] as Map<String, dynamic>;
    final name = move['name'] as String? ?? 'this list';
    await showConfirmDialog(
      context,
      title: 'Import "$name"',
      message: 'Merge it with your current active list into one new combined '
          'list, or add it alongside your other lists, untouched. Either way, '
          'nothing of yours is changed.',
      confirmLabel: 'Add as new list',
      danger: false,
      extraButtons: [
        ConfirmExtraButton(
          label: 'Merge with current list',
          onPressed: () async {
            await state.mergeImportedMove(move);
            if (context.mounted) {
              showToast(context, 'Combined list created — your original lists are untouched');
            }
          },
        ),
      ],
      onConfirm: () async {
        await state.addImportedMoveAsNew(move);
        if (context.mounted) showToast(context, 'Added as a new, separate list');
      },
    );
  } else if (type == 'packing-manifest-backup' && payload['db'] != null) {
    final db = payload['db'] as Map<String, dynamic>;
    await showConfirmDialog(
      context,
      title: 'Restore full backup?',
      message: 'This replaces everything currently in the app with the '
          'contents of this backup file. A safety copy of what you have now '
          'is kept first, just in case.',
      confirmLabel: 'Replace everything',
      typeWord: 'REPLACE',
      onConfirm: () async {
        try {
          await state.restoreBackup(db);
          if (context.mounted) showToast(context, 'Backup restored');
        } catch (_) {
          if (context.mounted) {
            showToast(context, "Couldn't restore that backup — nothing was changed");
          }
        }
      },
    );
  } else {
    showToast(context, "That file isn't a recognised packing-manifest export");
  }
}
