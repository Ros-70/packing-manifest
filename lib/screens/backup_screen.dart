import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../engine/engine.dart';
import '../services/import_handler.dart';
import '../state/app_state.dart';
import '../storage/app_store.dart';
import '../theme/app_colors.dart';
import '../widgets/app_screen.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/toast.dart';

class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  Future<void> _shareJson(
      BuildContext context, Map<String, dynamic> payload, String filename) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(payload));
    try {
      await Share.shareXFiles([XFile(file.path)], text: filename);
    } finally {
      // The share sheet works from its own copy; this one holds every photo.
      if (await file.exists()) await file.delete();
    }
  }

  String _slug(String s) => s.replaceAll(RegExp(r'[^a-z0-9]+', caseSensitive: false), '-');

  Future<void> _exportMove(BuildContext context) async {
    final state = context.read<AppState>();
    final payload = await state.exportMovePayload();
    final name = state.activeMove.name.isEmpty ? 'move' : state.activeMove.name;
    if (context.mounted) {
      await _shareJson(context, payload, 'packing-list-${_slug(name)}.json');
      if (context.mounted) showToast(context, 'List exported');
    }
  }

  Future<void> _exportAll(BuildContext context) async {
    final state = context.read<AppState>();
    final payload = await state.exportBackupPayload();
    if (context.mounted) {
      await _shareJson(context, payload, 'packing-manifest-backup.json');
      if (context.mounted) showToast(context, 'Full backup exported');
    }
  }

  Future<void> _pickAndImport(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null) return;
    try {
      final raw = await File(path).readAsString();
      final payload = jsonDecode(raw) as Map<String, dynamic>;
      if (context.mounted) await handleImportPayload(context, payload);
    } catch (_) {
      if (context.mounted) showToast(context, "That file isn't a valid backup/export");
    }
  }

  Future<void> _deleteAllData(BuildContext context) async {
    final state = context.read<AppState>();
    await showConfirmDialog(
      context,
      title: 'Delete ALL data?',
      message: 'Every move, box and task on this phone will be erased. A safety '
          'copy is saved first, so you can undo this from "Safety copies" on '
          'this screen.',
      confirmLabel: 'Delete everything',
      typeWord: 'DELETE',
      onConfirm: () async {
        await state.deleteAllData();
        if (context.mounted) {
          showToast(context, 'All data deleted — a safety copy was saved on this device');
          Navigator.of(context).maybePop();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppScreen(
      title: 'Backup & merge',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _Card(
            title: 'Export',
            subtitle: "Save a file you can send to the other packer's phone, or keep as a backup.",
            child: Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                    onPressed: () => _exportMove(context),
                    child: const Text('Export this list'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                    onPressed: () => _exportAll(context),
                    child: const Text('Export everything'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _Card(
            title: 'Import',
            subtitle: 'Bring in a file exported from the other phone, or restore a backup. '
                'You can also just tap a shared .json file in WhatsApp or email — it opens '
                'straight into this same import flow.',
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
              onPressed: () => _pickAndImport(context),
              child: const Text('Choose file to import'),
            ),
          ),
          const SizedBox(height: 10),
          const _SafetyCopies(),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.card,
              border: Border.all(color: c.danger),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Danger zone', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.danger)),
                const SizedBox(height: 6),
                Text('Erase every move, box and task in this app, on this phone. A safety copy is kept automatically before this runs.',
                    style: TextStyle(fontSize: 12, color: c.sub)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: c.dangerSoft, foregroundColor: c.danger),
                    onPressed: () => _deleteAllData(context),
                    child: const Text('Delete ALL data'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lists the automatic safety copies, or nothing at all if there are none.
class _SafetyCopies extends StatelessWidget {
  const _SafetyCopies();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final c = context.colors;
    return FutureBuilder<List<SafetyCopy>>(
      future: state.listSafetyCopies(),
      builder: (context, snapshot) {
        final copies = snapshot.data ?? const <SafetyCopy>[];
        if (copies.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _Card(
            title: 'Safety copies',
            subtitle: 'Saved automatically just before a restore or "Delete ALL '
                'data". They are only on this phone and go if you uninstall the '
                'app, so still export a backup now and then.',
            child: Column(
              children: [
                for (final copy in copies)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${fmtWhen(copy.savedAt.millisecondsSinceEpoch)}\n'
                          '${copy.moveCount} move(s), ${copy.boxCount} box(es)',
                          style: TextStyle(fontSize: 12, color: c.ink, height: 1.4),
                        ),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                        onPressed: () => handleImportPayload(context, copy.payload),
                        child: const Text('Restore'),
                      ),
                      IconButton(
                        tooltip: 'Delete this safety copy',
                        icon: Icon(Icons.delete_outline, color: c.danger),
                        onPressed: () => showConfirmDialog(
                          context,
                          title: 'Delete this safety copy?',
                          message: 'It will be erased for good, along with any '
                              'photos that only it still uses. Your current '
                              'lists are not affected.',
                          confirmLabel: 'Delete safety copy',
                          onConfirm: () => state.deleteSafetyCopy(copy),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  const _Card({required this.title, required this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.ink)),
          const SizedBox(height: 6),
          Text(subtitle, style: TextStyle(fontSize: 12, color: c.sub)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
