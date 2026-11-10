import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';

/// Loads and displays a saved box photo by its relative filename.
class PhotoThumb extends StatelessWidget {
  final String filename;
  final double height;
  final BoxFit fit;

  const PhotoThumb({super.key, required this.filename, this.height = 78, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final photoStore = context.read<AppState>().photoStore;
    return FutureBuilder<Uint8List?>(
      future: photoStore.readBytes(filename),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Container(height: height, color: c.bg);
        }
        final bytes = snapshot.data;
        if (bytes == null) {
          return Container(
            height: height,
            color: c.bg,
            child: Icon(Icons.broken_image_outlined, color: c.sub),
          );
        }
        return Image.memory(bytes, height: height, width: double.infinity, fit: fit);
      },
    );
  }
}
