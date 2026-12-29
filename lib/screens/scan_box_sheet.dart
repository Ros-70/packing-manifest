import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../engine/box_qr.dart';
import '../state/app_state.dart';
import '../widgets/app_screen.dart';
import '../widgets/toast.dart';
import 'scanned_box_view.dart';

/// Shows the one-sentence permission explainer the very first time the
/// scanner is opened, then pushes the camera-preview screen.
Future<void> showScanBoxSheet(BuildContext context) async {
  final state = context.read<AppState>();
  if (!state.scanExplainerShown) {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Camera access'),
        content: const Text(
            "To scan a box's QR code, Packing Manifest needs permission "
            'to use your camera.'),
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
    if (proceed != true) return;
    await state.markScanExplainerShown();
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => const ScanBoxSheet(),
  ));
}

/// A camera-preview screen that decrypts a scanned box QR code and shows
/// the box, ready to be ticked off. Any QR code that isn't a (correctly encrypted, intact)
/// Packing Manifest code is reported as unreadable rather than guessed at.
class ScanBoxSheet extends StatefulWidget {
  const ScanBoxSheet({super.key});

  @override
  State<ScanBoxSheet> createState() => _ScanBoxSheetState();
}

class _ScanBoxSheetState extends State<ScanBoxSheet> {
  final _controller = MobileScannerController();
  ScannedBox? _scanned;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_scanned != null) return;
    final codes = capture.barcodes.map((b) => b.rawValue).nonNulls;
    if (codes.isEmpty) return;
    final box = codes.map(readBoxQr).nonNulls.firstOrNull;
    if (box == null) {
      showToast(context, "That doesn't look like a Packing Manifest QR code.");
      return;
    }
    setState(() => _scanned = box);
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Scan a box label',
      body: _scanned != null
          ? ScannedBoxView(
              scanned: _scanned!,
              onScanAnother: () => setState(() => _scanned = null),
            )
          : Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(controller: _controller, onDetect: _onDetect),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 24,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        "Point your camera at a box's QR label",
                        style: TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
