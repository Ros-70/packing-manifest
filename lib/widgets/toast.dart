import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

void showToast(BuildContext context, String message) {
  final c = context.colors;
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: c.bg, fontSize: 12.5)),
        backgroundColor: c.ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
        duration: const Duration(milliseconds: 1600),
        margin: const EdgeInsets.only(bottom: 80, left: 60, right: 60),
      ),
    );
}
