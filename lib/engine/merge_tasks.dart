import '../models/move.dart';
import '../models/task_category.dart';
import '../util/uid.dart';

/// Joins two moves' checklists into [combined]. A task on both lists appears
/// once, ticked if either person has ticked it.
Move withMergedTasks(Move combined, {required Move mine, required Move theirs}) {
  final categories = [...mine.taskCategories];
  final theirCategoryToOurs = <String, String>{};
  for (final cat in theirs.taskCategories) {
    // The same id is the same category, even if one person renamed it.
    final match = categories.where((c) => c.id == cat.id).firstOrNull ??
        categories.where((c) => _sameText(c.name, cat.name)).firstOrNull;
    if (match == null) categories.add(TaskCategory(id: cat.id, name: cat.name));
    theirCategoryToOurs[cat.id] = match?.id ?? cat.id;
  }

  final tasks = [for (final t in mine.tasks) t.withId(uid())];
  for (final t in theirs.tasks) {
    final cat = theirCategoryToOurs[t.cat] ?? categories.first.id;
    final i = tasks.indexWhere((m) => m.cat == cat && _sameText(m.text, t.text));
    if (i == -1) {
      tasks.add(t.copyWith(cat: cat).withId(uid()));
    } else if (t.done) {
      tasks[i] = tasks[i].copyWith(done: true);
    }
  }
  return combined.copyWith(tasks: tasks, taskCategories: categories);
}

bool _sameText(String a, String b) =>
    a.trim().toLowerCase() == b.trim().toLowerCase();
