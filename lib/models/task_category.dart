/// A named task category (e.g. "Before moving day"). Unlike the old
/// hard-coded before/day/after enum, these live per-move and can be
/// added, renamed or deleted by the user.
class TaskCategory {
  final String id;
  final String name;

  TaskCategory({required this.id, required this.name});

  TaskCategory copyWith({String? name}) =>
      TaskCategory(id: id, name: name ?? this.name);

  factory TaskCategory.fromJson(Map<String, dynamic> json) => TaskCategory(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
      };
}

/// The three categories every move starts with — same ids the prototype's
/// before/day/after used, so existing exported/imported data (where tasks'
/// `cat` field is one of these strings) keeps matching correctly.
List<TaskCategory> defaultTaskCategories() => [
      TaskCategory(id: 'before', name: 'Before moving day'),
      TaskCategory(id: 'day', name: 'Moving day'),
      TaskCategory(id: 'after', name: 'After moving in'),
    ];
