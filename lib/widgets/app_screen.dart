import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

const String appName = 'Packing Manifest';

class AppNameText extends StatelessWidget {
  const AppNameText({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      appName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        height: 1.3,
        fontWeight: FontWeight.w700,
        color: context.colors.accent,
      ),
    );
  }
}

/// The frame for every full screen opened on top of the tabs: the app's name
/// above the screen's title, and a body that stays clear of Android's
/// navigation buttons (Android 15 and later draws apps underneath them).
class AppScreen extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget>? actions;

  /// Buttons that stay in view below the scrolling [body].
  final Widget? bottomBar;

  const AppScreen({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.bottomBar,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        actions: actions,
        shape: Border(bottom: BorderSide(color: c.line)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppNameText(),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 18, height: 1.25, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(child: body),
            if (bottomBar != null)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: BoxDecoration(
                  color: c.card,
                  border: Border(top: BorderSide(color: c.line)),
                ),
                child: bottomBar,
              ),
          ],
        ),
      ),
    );
  }
}
