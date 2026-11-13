import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../engine/qr_crypto.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/toast.dart';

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
/// its contents. Any QR code that isn't a (correctly encrypted, intact)
/// Packing Manifest code is reported as unreadable rather than guessed at.
class ScanBoxSheet extends StatefulWidget {
  const ScanBoxSheet({super.key});

  @override
  State<ScanBoxSheet> createState() => _ScanBoxSheetState();
}

class _ScanBoxSheetState extends State<ScanBoxSheet> {
  final _controller = MobileScannerController();
  bool _handling = false;
  String? _decodedText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handling || _decodedText != null) return;
    final raw = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
    if (raw == null) return;
    _handling = true;
    final decoded = decryptQrPayload(raw);
    if (decoded == null) {
      showToast(context, "That doesn't look like a Packing Manifest QR code.");
      _handling = false;
      return;
    }
    setState(() => _decodedText = decoded);
  }

  void _scanAnother() {
    setState(() {
      _decodedText = null;
      _handling = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Scan a box label')),
      body: _decodedText != null
          ? _ResultView(text: _decodedText!, onScanAnother: _scanAnother)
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
      backgroundColor: c.bg,
    );
  }
}

class _ResultView extends StatelessWidget {
  final String text;
  final VoidCallback onScanAnother;
  const _ResultView({required this.text, required this.onScanAnother});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.card,
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(14),
              ),
              child: SingleChildScrollView(
                child: Text(text, style: TextStyle(fontSize: 14, color: c.ink, height: 1.5)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                  onPressed: onScanAnother,
                  child: const Text('Scan another'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
