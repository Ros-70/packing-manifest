import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../models/photo.dart';
import '../state/app_state.dart';
import '../util/uid.dart';

enum PhotoSource { camera, gallery }

/// Shows the one-sentence permission explainer the very first time a photo
/// is added (per Hard Requirement 2), then lets the user pick a camera
/// shot or one-or-more gallery photos, compresses each, and saves it to
/// the app's local photos/ folder. Returns the newly created BoxPhoto
/// list (already persisted as files — caller just attaches them to a box).
Future<List<BoxPhoto>> pickAndStorePhotos(BuildContext context) async {
  final state = context.read<AppState>();

  if (!state.data.photoExplainerShown) {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Camera & photo access'),
        content: const Text(
            'To attach photos to a box, Packing Manifest needs permission '
            'to use your camera and photos.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (proceed != true) return [];
    await state.markPhotoExplainerShown();
  }

  if (!context.mounted) return [];
  final source = await showModalBottomSheet<PhotoSource>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: const Text('Take a photo'),
            onTap: () => Navigator.of(ctx).pop(PhotoSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.of(ctx).pop(PhotoSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null) return [];

  final picker = ImagePicker();
  final List<XFile> picked;
  try {
    if (source == PhotoSource.camera) {
      final shot = await picker.pickImage(source: ImageSource.camera);
      picked = shot == null ? [] : [shot];
    } else {
      picked = await picker.pickMultiImage();
    }
  } catch (_) {
    return [];
  }
  if (picked.isEmpty) return [];

  final result = <BoxPhoto>[];
  for (final file in picked) {
    try {
      final bytes = await file.readAsBytes();
      final filename = await state.photoStore.saveCompressed(bytes);
      result.add(BoxPhoto(id: uid(), filename: filename, caption: ''));
    } catch (_) {
      // Skip any image that fails to read/compress rather than aborting
      // the whole batch.
    }
    await _deleteTemporaryCopy(file.path);
  }
  return result;
}

/// The picker hands over a full-size temporary copy. Only ever deletes from
/// the app's own temporary folder, never the original in the gallery.
Future<void> _deleteTemporaryCopy(String path) async {
  try {
    final temp = await getTemporaryDirectory();
    if (p.isWithin(temp.path, path)) await File(path).delete();
  } catch (_) {
    // Android clears the temporary folder itself sooner or later.
  }
}
