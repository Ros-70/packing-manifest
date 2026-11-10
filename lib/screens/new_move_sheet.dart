import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/toast.dart';

Future<void> showNewMoveSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _NewMoveSheet(),
  );
}

class _NewMoveSheet extends StatefulWidget {
  const _NewMoveSheet();

  @override
  State<_NewMoveSheet> createState() => _NewMoveSheetState();
}

class _NewMoveSheetState extends State<_NewMoveSheet> {
  final _name = TextEditingController();
  final _owner = TextEditingController();
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _halt = TextEditingController();
  final _date = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _owner.dispose();
    _from.dispose();
    _to.dispose();
    _halt.dispose();
    _date.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDate: DateTime.now(),
    );
    if (picked != null) {
      _date.text = picked.toIso8601String().split('T').first;
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim().isEmpty ? 'New move' : _name.text.trim();
    await context.read<AppState>().createMove(
          name: name,
          from: _from.text.trim(),
          to: _to.text.trim(),
          date: _date.text.trim(),
          halt: _halt.text.trim(),
          ownerName: _owner.text.trim(),
        );
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, 'New move created');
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
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              Text('New move', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.ink)),
              const SizedBox(height: 12),
              _Field(label: 'Move name', controller: _name, hint: 'e.g. Delhi → Mumbai, Dec 2026'),
              _Field(label: 'Packed by (your name, optional)', controller: _owner, hint: 'e.g. Rohan'),
              _Field(label: 'Moving from', controller: _from, hint: 'Old address / area'),
              _Field(label: 'Moving to', controller: _to, hint: 'New address / area'),
              _Field(label: 'Interim halt (optional)', controller: _halt, hint: 'Temporary storage / stop, if any'),
              GestureDetector(
                onTap: _pickDate,
                child: _Field(label: 'Move date', controller: _date, hint: 'Tap to pick a date', enabled: false),
              ),
              const SizedBox(height: 4),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
                onPressed: _save,
                child: const Text('Create move'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final bool enabled;

  const _Field({required this.label, required this.controller, required this.hint, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4, left: 2),
            child: Text(label.toUpperCase(), style: TextStyle(fontSize: 11, color: c.sub)),
          ),
          TextField(
            controller: controller,
            enabled: enabled,
            decoration: InputDecoration(hintText: hint),
          ),
        ],
      ),
    );
  }
}
