import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/move.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/toast.dart';

/// Starts a new move, or changes the details of [editing].
Future<void> showMoveSheet(BuildContext context, {Move? editing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MoveSheet(editing: editing),
  );
}

class _MoveSheet extends StatefulWidget {
  final Move? editing;
  const _MoveSheet({this.editing});

  @override
  State<_MoveSheet> createState() => _MoveSheetState();
}

class _MoveSheetState extends State<_MoveSheet> {
  late final _name = TextEditingController(text: widget.editing?.name);
  late final _owner = TextEditingController(text: widget.editing?.ownerName);
  late final _from = TextEditingController(text: widget.editing?.from);
  late final _to = TextEditingController(text: widget.editing?.to);
  late final _halt = TextEditingController(text: widget.editing?.halt);
  late final _date = TextEditingController(text: widget.editing?.date);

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

  Move? _boxesFrom;

  Future<void> _pickDate() async {
    final first = DateTime(2000), last = DateTime(2100);
    final current = DateTime.tryParse(_date.text);
    final picked = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDate:
          current != null && current.isAfter(first) && current.isBefore(last)
              ? current
              : DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() => _date.text = picked.toIso8601String().split('T').first);
    }
  }

  Future<void> _save() async {
    final state = context.read<AppState>();
    final editing = widget.editing;
    if (editing != null) {
      await state.updateMoveDetails(
        editing.id,
        name: _name.text,
        from: _from.text.trim(),
        to: _to.text.trim(),
        date: _date.text.trim(),
        halt: _halt.text.trim(),
        ownerName: _owner.text.trim(),
      );
    } else {
      await state.createMove(
        name: _name.text.trim().isEmpty ? 'New move' : _name.text.trim(),
        from: _from.text.trim(),
        to: _to.text.trim(),
        date: _date.text.trim(),
        halt: _halt.text.trim(),
        ownerName: _owner.text.trim(),
        boxesFrom: _boxesFrom,
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, editing != null ? 'Move details saved' : 'New move created');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final movesWithBoxes = widget.editing != null
        ? const <Move>[]
        : context.read<AppState>().data.moves.where((m) => m.boxes.isNotEmpty).toList();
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
              Text(widget.editing != null ? 'Move details' : 'New move',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.ink)),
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
              if (_date.text.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => setState(_date.clear),
                    child: const Text('Clear date'),
                  ),
                ),
              if (movesWithBoxes.isNotEmpty) ...[
                _FieldLabel('Start with the boxes from'),
                DropdownButtonFormField<Move?>(
                  isExpanded: true,
                  value: _boxesFrom,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('None — start empty')),
                    for (final m in movesWithBoxes)
                      DropdownMenuItem(
                        value: m,
                        child: Text('${m.name} (${m.boxes.length})',
                            overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (m) => setState(() => _boxesFrom = m),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 6, 2, 10),
                  child: Text(
                    'For moving again with the same boxes. Copies them with their '
                    'contents and photos, remembers what was taken out of each, '
                    'and their printed labels keep working.',
                    style: TextStyle(fontSize: 12, color: c.sub, height: 1.4),
                  ),
                ),
              ],
              const SizedBox(height: 4),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
                onPressed: _save,
                child: Text(widget.editing != null ? 'Save' : 'Create move'),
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

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4, left: 2),
      child: Text(text.toUpperCase(),
          style: TextStyle(fontSize: 11, color: context.colors.sub)),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FieldLabel(label),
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
