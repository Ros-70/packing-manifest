import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A brief message at the bottom of the screen, with an Undo button if
/// [onUndo] is given.
void showToast(BuildContext context, String message, {VoidCallback? onUndo}) {
  final c = context.colors;
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: c.bg, fontSize: 12.5)),
        backgroundColor: c.ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: Duration(milliseconds: onUndo == null ? 2200 : 5000),
        margin: const EdgeInsets.only(bottom: 80, left: 24, right: 24),
        action: onUndo == null
            ? null
            : SnackBarAction(label: 'Undo', textColor: c.bg, onPressed: onUndo),
      ),
    );
}
