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

  const AppScreen({super.key, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppNameText(),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, height: 1.25),
            ),
          ],
        ),
      ),
      body: SafeArea(top: false, child: body),
    );
  }
}
