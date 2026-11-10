import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/toast.dart';

Future<void> showAddTaskSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _TaskSheet(),
  );
}

class _TaskSheet extends StatefulWidget {
  const _TaskSheet();

  @override
  State<_TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<_TaskSheet> {
  final _textController = TextEditingController();
  String? _catId;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      showToast(context, 'Enter a task');
      return;
    }
    final state = context.read<AppState>();
    final catId = _catId ?? state.activeMove.taskCategories.first.id;
    await state.addTask(text, catId);
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, 'Task added');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final categories = context.watch<AppState>().activeMove.taskCategories;
    final selectedId = _catId ?? categories.first.id;
    return SafeArea(
      child: Container(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        ),
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            Text('Add task', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.ink)),
            const SizedBox(height: 12),
            TextField(
              controller: _textController,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'e.g. Transfer electricity connection'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: selectedId,
              items: [
                for (final cat in categories)
                  DropdownMenuItem(value: cat.id, child: Text(cat.name)),
              ],
              onChanged: (v) => setState(() => _catId = v ?? categories.first.id),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
              onPressed: _save,
              child: const Text('Add task'),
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
    );
  }
}
