import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import 'import_handler.dart';

/// Wires up Android's "Open with… / Share to…" entry point (ACTION_SEND /
/// ACTION_VIEW for application/json and .json, declared in
/// AndroidManifest.xml) into the same import-confirmation flow as the
/// manual file picker — this is what makes the two-phone exchange
/// convenient rather than requiring R to dig through a Downloads folder.
class ShareImportListener {
  final GlobalKey<NavigatorState> navigatorKey;
  StreamSubscription<List<SharedMediaFile>>? _sub;

  ShareImportListener(this.navigatorKey);

  Future<void> start() async {
    try {
      final initial = await ReceiveSharingIntent.instance.getInitialMedia();
      if (initial.isNotEmpty) {
        await _handleFiles(initial);
        await ReceiveSharingIntent.instance.reset();
      }
    } catch (_) {
      // No initial shared file — not an error, just nothing to do.
    }

    _sub = ReceiveSharingIntent.instance.getMediaStream().listen(
      (files) => _handleFiles(files),
      onError: (_) {},
    );
  }

  Future<void> _handleFiles(List<SharedMediaFile> files) async {
    for (final f in files) {
      final isJson = f.path.toLowerCase().endsWith('.json') ||
          f.mimeType == 'application/json';
      if (!isJson) continue;
      try {
        final raw = await File(f.path).readAsString();
        final payload = jsonDecode(raw) as Map<String, dynamic>;
        final context = navigatorKey.currentContext;
        if (context != null && context.mounted) {
          await handleImportPayload(context, payload);
        }
      } catch (_) {
        // Not a readable/valid JSON file — ignore silently rather than
        // interrupting whatever R was doing when they tapped the file.
      }
    }
  }

  void dispose() {
    _sub?.cancel();
  }
}
