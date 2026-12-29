import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class ConfirmExtraButton {
  final String label;
  final bool accent;
  final FutureOr<void> Function() onPressed;

  ConfirmExtraButton(
      {required this.label, required this.onPressed, this.accent = true});
}

/// The app's one reusable confirm dialog — a bottom sheet with a title,
/// message, a primary action (destructive red, or accent-colored when
/// [danger] is false), a Cancel button, an optional typed-word
/// confirmation gate, and an optional second action button. Used for every
/// destructive or multi-choice confirmation in the app.
Future<void> showConfirmDialog(
  BuildContext context, {
  required String title,
  String message = '',
  String confirmLabel = 'Confirm',
  bool danger = true,
  String? typeWord,
  List<ConfirmExtraButton> extraButtons = const [],
  required FutureOr<void> Function() onConfirm,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ConfirmSheet(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      danger: danger,
      typeWord: typeWord,
      extraButtons: extraButtons,
      onConfirm: onConfirm,
    ),
  );
}

class _ConfirmSheet extends StatefulWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final bool danger;
  final String? typeWord;
  final List<ConfirmExtraButton> extraButtons;
  final FutureOr<void> Function() onConfirm;

  const _ConfirmSheet({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.danger,
    required this.typeWord,
    required this.extraButtons,
    required this.onConfirm,
  });

  @override
  State<_ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends State<_ConfirmSheet> {
  final _typeController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _typeController.dispose();
    super.dispose();
  }

  void _onConfirmPressed() {
    final word = widget.typeWord;
    if (word != null &&
        _typeController.text.trim().toUpperCase() != word.toUpperCase()) {
      setState(() => _error = 'Type "$word" exactly to confirm');
      return;
    }
    Navigator.of(context).pop();
    widget.onConfirm();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      child: Container(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        ),
        padding: EdgeInsets.fromLTRB(
            16, 12, 16, 26 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: c.line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Text(widget.title,
                  style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700, color: c.ink)),
              if (widget.message.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(widget.message,
                    style: TextStyle(fontSize: 13.5, color: c.sub, height: 1.5)),
              ],
              if (widget.typeWord != null) ...[
                const SizedBox(height: 10),
                TextField(
                  key: const Key('confirmTypeWordField'),
                  controller: _typeController,
                  decoration: InputDecoration(
                    hintText: 'Type ${widget.typeWord} to confirm',
                    errorText: _error,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('confirmPrimaryButton'),
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        widget.danger ? c.dangerSoft : c.accent,
                    foregroundColor: widget.danger ? c.danger : c.accentInk,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: _onConfirmPressed,
                  child: Text(widget.confirmLabel,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.chip,
                    foregroundColor: c.ink,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
              if (widget.extraButtons.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final eb in widget.extraButtons)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: eb.accent ? c.accent : c.chip,
                              foregroundColor: eb.accent ? c.accentInk : c.ink,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                            onPressed: () {
                              Navigator.of(context).pop();
                              eb.onPressed();
                            },
                            child: Text(eb.label,
                                textAlign: TextAlign.center,
                                style:
                                    const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
