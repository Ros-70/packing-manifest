import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/task_category.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/toast.dart';

Future<void> showCategoryManagerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _CategoryManagerSheet(),
  );
}

class _CategoryManagerSheet extends StatefulWidget {
  const _CategoryManagerSheet();

  @override
  State<_CategoryManagerSheet> createState() => _CategoryManagerSheetState();
}

class _CategoryManagerSheetState extends State<_CategoryManagerSheet> {
  final _newCatController = TextEditingController();

  @override
  void dispose() {
    _newCatController.dispose();
    super.dispose();
  }

  Future<void> _addCategory() async {
    final name = _newCatController.text.trim();
    if (name.isEmpty) {
      showToast(context, 'Enter a category name');
      return;
    }
    await context.read<AppState>().addTaskCategory(name);
    if (!mounted) return;
    _newCatController.clear();
    showToast(context, 'Category added');
  }

  Future<void> _renameCategory(TaskCategory cat) async {
    final controller = TextEditingController(text: cat.name);
    final appState = context.read<AppState>();
    final c = context.colors;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename category'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Category name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isEmpty) {
                Navigator.of(ctx).pop();
                return;
              }
              await appState.renameTaskCategory(cat.id, newName);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCategory(TaskCategory cat) async {
    final state = context.read<AppState>();
    if (state.activeMove.taskCategories.length <= 1) {
      showToast(context, "Can't delete your only category");
      return;
    }
    await showConfirmDialog(
      context,
      title: 'Delete "${cat.name}"?',
      message: 'Any tasks in this category will move to the first remaining '
          "category — they won't be deleted.",
      confirmLabel: 'Delete',
      onConfirm: () async {
        await state.deleteTaskCategory(cat.id);
        if (mounted) showToast(context, 'Category deleted');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final c = context.colors;
    final categories = state.activeMove.taskCategories;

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
            Text('Task categories',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.ink)),
            const SizedBox(height: 4),
            Text(
              'Rename or remove categories, or add a new one for your own task list.',
              style: TextStyle(fontSize: 12, color: c.sub),
            ),
            const SizedBox(height: 12),
            for (final cat in categories)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: c.bg,
                  border: Border.all(color: c.line),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(cat.name, style: TextStyle(fontSize: 13.5, color: c.ink)),
                    ),
                    IconButton(
                      icon: Icon(Icons.edit_outlined, size: 18, color: c.sub),
                      onPressed: () => _renameCategory(cat),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline, size: 18, color: c.danger),
                      onPressed: () => _deleteCategory(cat),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newCatController,
                    decoration: const InputDecoration(hintText: 'New category name'),
                    onSubmitted: (_) => _addCategory(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
                  onPressed: _addCategory,
                  child: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }
}
