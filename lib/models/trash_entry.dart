import 'box_item.dart';
import 'move.dart';

class TrashedBox {
  final BoxItem box;
  final String moveId;
  final String moveName;
  final int deletedAt;

  TrashedBox({
    required this.box,
    required this.moveId,
    required this.moveName,
    required this.deletedAt,
  });

  factory TrashedBox.fromJson(Map<String, dynamic> json) => TrashedBox(
        box: BoxItem.fromJson(json['box'] as Map<String, dynamic>),
        moveId: json['moveId'] as String? ?? '',
        moveName: json['moveName'] as String? ?? '',
        deletedAt: json['deletedAt'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'box': box.toJson(),
        'moveId': moveId,
        'moveName': moveName,
        'deletedAt': deletedAt,
      };
}

class TrashedMove {
  final Move move;
  final int deletedAt;

  TrashedMove({required this.move, required this.deletedAt});

  factory TrashedMove.fromJson(Map<String, dynamic> json) => TrashedMove(
        move: Move.fromJson(json['move'] as Map<String, dynamic>),
        deletedAt: json['deletedAt'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'move': move.toJson(),
        'deletedAt': deletedAt,
      };
}

class Trash {
  final List<TrashedBox> boxes;
  final List<TrashedMove> moves;

  Trash({List<TrashedBox>? boxes, List<TrashedMove>? moves})
      : boxes = boxes ?? [],
        moves = moves ?? [];

  factory Trash.empty() => Trash(boxes: [], moves: []);

  factory Trash.fromJson(Map<String, dynamic>? json) {
    if (json == null) return Trash.empty();
    return Trash(
      boxes: (json['boxes'] as List<dynamic>? ?? [])
          .map((b) => TrashedBox.fromJson(b as Map<String, dynamic>))
          .toList(),
      moves: (json['moves'] as List<dynamic>? ?? [])
          .map((m) => TrashedMove.fromJson(m as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'boxes': boxes.map((b) => b.toJson()).toList(),
        'moves': moves.map((m) => m.toJson()).toList(),
      };
}
