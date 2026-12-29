class TaskItem {
  final String id;

  /// The id of a TaskCategory in this task's move (see task_category.dart).
  /// A plain string, not an enum, so new categories can be added at
  /// runtime without a data-model change.
  final String cat;
  final String text;
  final bool done;
  final bool custom;

  TaskItem({
    required this.id,
    required this.cat,
    required this.text,
    this.done = false,
    this.custom = false,
  });

  TaskItem copyWith({String? cat, String? text, bool? done, bool? custom}) =>
      TaskItem(
        id: id,
        cat: cat ?? this.cat,
        text: text ?? this.text,
        done: done ?? this.done,
        custom: custom ?? this.custom,
      );

  TaskItem withId(String newId) => TaskItem(
      id: newId, cat: cat, text: text, done: done, custom: custom);

  factory TaskItem.fromJson(Map<String, dynamic> json) => TaskItem(
        id: json['id'] as String,
        cat: json['cat'] as String? ?? 'before',
        text: json['text'] as String? ?? '',
        done: json['done'] as bool? ?? false,
        custom: json['custom'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'cat': cat,
        'text': text,
        'done': done,
        'custom': custom,
      };
}

const List<Map<String, String>> defaultTaskSeeds = [
  {
    'cat': 'before',
    'text': 'Notify change of address (bank, Aadhaar, insurance)'
  },
  {
    'cat': 'before',
    'text': 'Schedule electricity/water/gas disconnection at old place'
  },
  {
    'cat': 'before',
    'text': 'Schedule electricity/water/gas connection at new place'
  },
  {'cat': 'before', 'text': 'Transfer or cancel broadband/DTH'},
  {'cat': 'before', 'text': 'Arrange movers / truck booking'},
  {
    'cat': 'before',
    'text':
        'Keep an essentials bag separate (medicines, chargers, documents)'
  },
  {'cat': 'day', 'text': 'Hand over old house keys'},
  {'cat': 'day', 'text': 'Final walk-through of old house'},
  {'cat': 'day', 'text': 'Count boxes loaded onto the truck'},
  {'cat': 'day', 'text': 'Collect new house keys'},
  {
    'cat': 'after',
    'text': 'Count boxes unloaded — match against boxes loaded'
  },
  {'cat': 'after', 'text': 'Unpack essentials box first'},
  {
    'cat': 'after',
    'text': 'Update address with employer / schools / subscriptions'
  },
];
