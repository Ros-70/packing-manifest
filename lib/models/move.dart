import 'box_item.dart';
import 'combined_from.dart';
import 'task_category.dart';
import 'task_item.dart';
import '../util/uid.dart';

enum MoveStatus { active, completed }

MoveStatus moveStatusFromString(String? s) =>
    s == 'completed' ? MoveStatus.completed : MoveStatus.active;

String moveStatusToString(MoveStatus s) =>
    s == MoveStatus.completed ? 'completed' : 'active';

class Move {
  final String id;
  final String name;
  final String from;
  final String to;
  final String date;
  final String halt;
  final MoveStatus status;
  final int createdAt;
  final String ownerName;
  final int? lastEntryAt;
  final int? lastEditAt;
  final int? importedAt;
  final CombinedFrom? combinedFrom;
  final List<BoxItem> boxes;
  final List<TaskItem> tasks;
  final List<TaskCategory> taskCategories;

  Move({
    required this.id,
    required this.name,
    this.from = '',
    this.to = '',
    this.date = '',
    this.halt = '',
    this.status = MoveStatus.active,
    required this.createdAt,
    this.ownerName = '',
    this.lastEntryAt,
    this.lastEditAt,
    this.importedAt,
    this.combinedFrom,
    List<BoxItem>? boxes,
    List<TaskItem>? tasks,
    List<TaskCategory>? taskCategories,
  })  : boxes = boxes ?? [],
        tasks = tasks ?? [],
        taskCategories = taskCategories ?? defaultTaskCategories();

  Move copyWith({
    String? name,
    String? from,
    String? to,
    String? date,
    String? halt,
    MoveStatus? status,
    String? ownerName,
    int? lastEntryAt,
    int? lastEditAt,
    int? importedAt,
    CombinedFrom? combinedFrom,
    List<BoxItem>? boxes,
    List<TaskItem>? tasks,
    List<TaskCategory>? taskCategories,
  }) {
    return Move(
      id: id,
      name: name ?? this.name,
      from: from ?? this.from,
      to: to ?? this.to,
      date: date ?? this.date,
      halt: halt ?? this.halt,
      status: status ?? this.status,
      createdAt: createdAt,
      ownerName: ownerName ?? this.ownerName,
      lastEntryAt: lastEntryAt ?? this.lastEntryAt,
      lastEditAt: lastEditAt ?? this.lastEditAt,
      importedAt: importedAt ?? this.importedAt,
      combinedFrom: combinedFrom ?? this.combinedFrom,
      boxes: boxes ?? this.boxes,
      tasks: tasks ?? this.tasks,
      taskCategories: taskCategories ?? this.taskCategories,
    );
  }

  /// Returns a deep copy of this move with a fresh id, and fresh ids for
  /// every box and task it contains — used by import/merge so copied data
  /// never collides with existing local ids.
  Move cloneWithFreshIds() {
    return Move(
      id: uid(),
      name: name,
      from: from,
      to: to,
      date: date,
      halt: halt,
      status: status,
      createdAt: createdAt,
      ownerName: ownerName,
      lastEntryAt: lastEntryAt,
      lastEditAt: lastEditAt,
      importedAt: importedAt,
      combinedFrom: combinedFrom,
      boxes: boxes.map((b) => b.withId(uid())).toList(),
      tasks: tasks
          .map((t) => TaskItem(
                id: uid(),
                cat: t.cat,
                text: t.text,
                done: t.done,
                custom: t.custom,
              ))
          .toList(),
      taskCategories:
          taskCategories.map((c) => TaskCategory(id: c.id, name: c.name)).toList(),
    );
  }

  static Move fresh(String name,
      {String from = '',
      String to = '',
      String date = '',
      String halt = '',
      String ownerName = ''}) {
    return Move(
      id: uid(),
      name: name.isEmpty ? 'Packing List' : name,
      from: from,
      to: to,
      date: date,
      halt: halt,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      ownerName: ownerName,
      taskCategories: defaultTaskCategories(),
      tasks: defaultTaskSeeds
          .map((t) => TaskItem(
                id: uid(),
                cat: t['cat']!,
                text: t['text']!,
              ))
          .toList(),
    );
  }

  factory Move.fromJson(Map<String, dynamic> json) {
    final categories = (json['taskCategories'] as List<dynamic>?)
        ?.map((c) => TaskCategory.fromJson(c as Map<String, dynamic>))
        .toList();
    return Move(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Packing List',
      from: json['from'] as String? ?? '',
      to: json['to'] as String? ?? '',
      date: json['date'] as String? ?? '',
      halt: json['halt'] as String? ?? '',
      status: moveStatusFromString(json['status'] as String?),
      createdAt:
          json['createdAt'] as int? ?? DateTime.now().millisecondsSinceEpoch,
      ownerName: json['ownerName'] as String? ?? '',
      lastEntryAt: json['lastEntryAt'] as int?,
      lastEditAt: json['lastEditAt'] as int?,
      importedAt: json['importedAt'] as int?,
      combinedFrom: json['combinedFrom'] == null
          ? null
          : CombinedFrom.fromJson(json['combinedFrom'] as Map<String, dynamic>),
      boxes: (json['boxes'] as List<dynamic>? ?? [])
          .map((b) => BoxItem.fromJson(b as Map<String, dynamic>))
          .toList(),
      tasks: (json['tasks'] as List<dynamic>? ?? [])
          .map((t) => TaskItem.fromJson(t as Map<String, dynamic>))
          .toList(),
      // Older/imported data from before categories were editable has no
      // taskCategories field — fall back to the original before/day/after.
      taskCategories:
          (categories != null && categories.isNotEmpty) ? categories : defaultTaskCategories(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'from': from,
        'to': to,
        'date': date,
        'halt': halt,
        'status': moveStatusToString(status),
        'createdAt': createdAt,
        'ownerName': ownerName,
        'lastEntryAt': lastEntryAt,
        'lastEditAt': lastEditAt,
        'importedAt': importedAt,
        'combinedFrom': combinedFrom?.toJson(),
        'boxes': boxes.map((b) => b.toJson()).toList(),
        'tasks': tasks.map((t) => t.toJson()).toList(),
        'taskCategories': taskCategories.map((c) => c.toJson()).toList(),
      };
}
