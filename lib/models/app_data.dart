import '../util/uid.dart';
import 'move.dart';
import 'trash_entry.dart';

enum AppTheme { light, dark }

AppTheme appThemeFromString(String? s) =>
    s == 'dark' ? AppTheme.dark : AppTheme.light;

String appThemeToString(AppTheme t) => t == AppTheme.dark ? 'dark' : 'light';

class AppData {
  AppTheme theme;
  String? activeMoveId;
  List<Move> moves;
  Trash trash;

  /// Whether the one-sentence "why we need this" photo permission
  /// explainer has already been shown once. Persisted so it only ever
  /// shows on the very first photo add.
  bool photoExplainerShown;

  /// Same idea, for the first time the in-app QR scanner is opened.
  bool scanExplainerShown;

  AppData({
    this.theme = AppTheme.light,
    this.activeMoveId,
    List<Move>? moves,
    Trash? trash,
    this.photoExplainerShown = false,
    this.scanExplainerShown = false,
  })  : moves = moves ?? [],
        trash = trash ?? Trash.empty();

  Move activeMove() {
    return moves.firstWhere(
      (m) => m.id == activeMoveId,
      orElse: () => moves.first,
    );
  }

  factory AppData.fresh() {
    final m = Move.fresh('Packing List');
    return AppData(theme: AppTheme.light, activeMoveId: m.id, moves: [m]);
  }

  factory AppData.fromJson(Map<String, dynamic> json) {
    final data = AppData(
      theme: appThemeFromString(json['theme'] as String?),
      activeMoveId: json['activeMoveId'] as String?,
      moves: (json['moves'] as List<dynamic>? ?? [])
          .map((m) => Move.fromJson(m as Map<String, dynamic>))
          .toList(),
      trash: Trash.fromJson(json['trash'] as Map<String, dynamic>?),
      photoExplainerShown: json['photoExplainerShown'] as bool? ?? false,
      scanExplainerShown: json['scanExplainerShown'] as bool? ?? false,
    );
    data._migrate();
    return data;
  }

  /// Mirrors the prototype's migrateDB(): fills in fields/collections that
  /// might be missing from an older or hand-edited JSON document.
  void _migrate() {
    if (moves.isEmpty) {
      final m = Move.fresh('Packing List');
      moves = [m];
      activeMoveId = m.id;
    }
    if (activeMoveId == null || !moves.any((m) => m.id == activeMoveId)) {
      activeMoveId = moves.first.id;
    }
    moves.forEach(_giveDuplicateIdsFreshOnes);
  }

  /// Versions before 1.1 could give two boxes in an imported list the same
  /// id, which made deleting one of them delete both.
  static void _giveDuplicateIdsFreshOnes(Move move) {
    final boxIds = <String>{};
    for (var i = 0; i < move.boxes.length; i++) {
      if (!boxIds.add(move.boxes[i].id)) {
        move.boxes[i] = move.boxes[i].withId(uid());
      }
    }
    final taskIds = <String>{};
    for (var i = 0; i < move.tasks.length; i++) {
      if (!taskIds.add(move.tasks[i].id)) {
        move.tasks[i] = move.tasks[i].withId(uid());
      }
    }
  }

  Map<String, dynamic> toJson() => {
        'theme': appThemeToString(theme),
        'activeMoveId': activeMoveId,
        'moves': moves.map((m) => m.toJson()).toList(),
        'trash': trash.toJson(),
        'photoExplainerShown': photoExplainerShown,
        'scanExplainerShown': scanExplainerShown,
      };
}
