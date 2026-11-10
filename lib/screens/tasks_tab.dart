import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/task_item.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/locked_move_banner.dart';
import '../widgets/toast.dart';
import 'category_manager_sheet.dart';
import 'task_sheet.dart';

class TasksTab extends StatelessWidget {
  const TasksTab({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final c = context.colors;
    final mv = state.activeMove;
    final locked = state.activeMoveLocked;
    final done = mv.tasks.where((t) => t.done).length;
    final left = mv.tasks.length - done;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        const LockedMoveBanner(),
        Row(
          children: [
            Expanded(child: _Stat(num: '$done', label: 'tasks done')),
            const SizedBox(width: 10),
            Expanded(child: _Stat(num: '$left', label: 'tasks left')),
          ],
        ),
        const SizedBox(height: 12),
        for (final cat in mv.taskCategories) ...[
          if (mv.tasks.any((t) => t.cat == cat.id)) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 8, left: 2),
              child: Text(cat.name.toUpperCase(),
                  style: TextStyle(fontSize: 11, color: c.sub, letterSpacing: .3)),
            ),
            for (final t in mv.tasks.where((t) => t.cat == cat.id))
              _TaskRow(task: t, locked: locked),
          ],
        ],
        const SizedBox(height: 4),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: c.chip,
            foregroundColor: c.ink,
            minimumSize: const Size.fromHeight(44),
          ),
          onPressed: () {
            if (locked) {
              showToast(context, lockedMoveToastMessage);
            } else {
              showAddTaskSheet(context);
            }
          },
          child: const Text('+ Add custom task'),
        ),
        const SizedBox(height: 8),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: c.chip,
            foregroundColor: c.ink,
            minimumSize: const Size.fromHeight(44),
          ),
          onPressed: () {
            if (locked) {
              showToast(context, lockedMoveToastMessage);
            } else {
              showCategoryManagerSheet(context);
            }
          },
          child: const Text('⚙️ Manage categories'),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final String num;
  final String label;
  const _Stat({required this.num, required this.label});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          Text(num, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c.accent)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: c.sub)),
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  final TaskItem task;
  final bool locked;
  const _TaskRow({required this.task, required this.locked});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final state = context.read<AppState>();

    void guarded(VoidCallback action) {
      if (locked) {
        showToast(context, lockedMoveToastMessage);
      } else {
        action();
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => guarded(() => state.toggleTaskDone(task.id)),
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: task.done ? c.good : null,
                border: Border.all(color: task.done ? c.good : c.line, width: 2),
                borderRadius: BorderRadius.circular(7),
              ),
              child: task.done
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              task.text,
              style: TextStyle(
                fontSize: 13.5,
                color: task.done ? c.sub : c.ink,
                decoration: task.done ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, size: 16, color: c.sub),
            onPressed: () => guarded(() => state.deleteTask(task.id)),
          ),
        ],
      ),
    );
  }
}
