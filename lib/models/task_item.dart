enum TaskCat { before, day, after }

TaskCat taskCatFromString(String s) {
  switch (s) {
    case 'day':
      return TaskCat.day;
    case 'after':
      return TaskCat.after;
    default:
      return TaskCat.before;
  }
}

String taskCatToString(TaskCat c) {
  switch (c) {
    case TaskCat.before:
      return 'before';
    case TaskCat.day:
      return 'day';
    case TaskCat.after:
      return 'after';
  }
}

String taskCatLabel(TaskCat c) {
  switch (c) {
    case TaskCat.before:
      return 'Before moving day';
    case TaskCat.day:
      return 'Moving day';
    case TaskCat.after:
      return 'After moving in';
  }
}

class TaskItem {
  final String id;
  final TaskCat cat;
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

  TaskItem copyWith({TaskCat? cat, String? text, bool? done, bool? custom}) =>
      TaskItem(
        id: id,
        cat: cat ?? this.cat,
        text: text ?? this.text,
        done: done ?? this.done,
        custom: custom ?? this.custom,
      );

  factory TaskItem.fromJson(Map<String, dynamic> json) => TaskItem(
        id: json['id'] as String,
        cat: taskCatFromString(json['cat'] as String? ?? 'before'),
        text: json['text'] as String? ?? '',
        done: json['done'] as bool? ?? false,
        custom: json['custom'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'cat': taskCatToString(cat),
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
