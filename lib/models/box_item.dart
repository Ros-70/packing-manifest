import '../util/uid.dart';
import 'photo.dart';

enum BoxKind { box, item }

BoxKind boxKindFromString(String? s) =>
    s == 'item' ? BoxKind.item : BoxKind.box;

String boxKindToString(BoxKind k) => k == BoxKind.item ? 'item' : 'box';

class BoxItem {
  final String id;
  final String number;
  final BoxKind kind;
  final String from;
  final String to;
  final String contents;
  final bool fragile;
  final bool fragileSticker;
  final bool essential;
  final bool packed;
  final bool haltStop;
  final String haltNotes;
  final bool haltDone;
  final bool arrived;
  final bool mothballs;
  final List<BoxPhoto> photos;
  final String? sourceOwner;

  /// Set on a box copied from another list (import or merge): the id its
  /// printed label carries, which stays the same however often it's copied.
  final String? labelId;

  /// Items taken out while the rest stayed packed away, worded as in
  /// [contents]. Read and changed through `engine/box_items.dart`.
  final List<String> takenOut;

  BoxItem({
    required this.id,
    required this.number,
    this.kind = BoxKind.box,
    this.from = '',
    this.to = '',
    this.contents = '',
    this.fragile = false,
    this.fragileSticker = false,
    this.essential = false,
    this.packed = false,
    this.haltStop = false,
    this.haltNotes = '',
    this.haltDone = false,
    this.arrived = false,
    this.mothballs = false,
    List<BoxPhoto>? photos,
    this.sourceOwner,
    this.labelId,
    this.takenOut = const [],
  }) : photos = photos ?? [];

  /// The id inside this box's QR code.
  String get qrId => labelId ?? id;

  BoxItem copyWith({
    String? number,
    BoxKind? kind,
    String? from,
    String? to,
    String? contents,
    bool? fragile,
    bool? fragileSticker,
    bool? essential,
    bool? packed,
    bool? haltStop,
    String? haltNotes,
    bool? haltDone,
    bool? arrived,
    bool? mothballs,
    List<BoxPhoto>? photos,
    String? sourceOwner,
    List<String>? takenOut,
  }) {
    return BoxItem(
      id: id,
      number: number ?? this.number,
      kind: kind ?? this.kind,
      from: from ?? this.from,
      to: to ?? this.to,
      contents: contents ?? this.contents,
      fragile: fragile ?? this.fragile,
      fragileSticker: fragileSticker ?? this.fragileSticker,
      essential: essential ?? this.essential,
      packed: packed ?? this.packed,
      haltStop: haltStop ?? this.haltStop,
      haltNotes: haltNotes ?? this.haltNotes,
      haltDone: haltDone ?? this.haltDone,
      arrived: arrived ?? this.arrived,
      mothballs: mothballs ?? this.mothballs,
      photos: photos ?? this.photos,
      sourceOwner: sourceOwner ?? this.sourceOwner,
      labelId: labelId,
      takenOut: takenOut ?? this.takenOut,
    );
  }

  /// A copy for another list, still matched by the original's label.
  BoxItem copyWithFreshId() => _withIds(uid(), qrId);

  /// This box at the start of another move: not packed or arrived yet, and
  /// standing in the room it was last moved to. What was taken out of it is
  /// remembered, so it can be put back.
  BoxItem readyForNextMove() => copyWithFreshId().copyWith(
        from: to.isNotEmpty ? to : from,
        to: '',
        packed: false,
        arrived: false,
        haltStop: false,
        haltNotes: '',
        haltDone: false,
      );

  BoxItem withId(String newId) => _withIds(newId, labelId);

  BoxItem _withIds(String newId, String? newLabelId) => BoxItem(
        id: newId,
        number: number,
        kind: kind,
        from: from,
        to: to,
        contents: contents,
        fragile: fragile,
        fragileSticker: fragileSticker,
        essential: essential,
        packed: packed,
        haltStop: haltStop,
        haltNotes: haltNotes,
        haltDone: haltDone,
        arrived: arrived,
        mothballs: mothballs,
        photos: photos,
        sourceOwner: sourceOwner,
        labelId: newLabelId,
        takenOut: takenOut,
      );

  factory BoxItem.fromJson(Map<String, dynamic> json) => BoxItem(
        id: json['id'] as String,
        number: json['number']?.toString() ?? '',
        kind: boxKindFromString(json['kind'] as String?),
        from: json['from'] as String? ?? '',
        to: json['to'] as String? ?? '',
        contents: json['contents'] as String? ?? '',
        fragile: json['fragile'] as bool? ?? false,
        fragileSticker: json['fragileSticker'] as bool? ?? false,
        essential: json['essential'] as bool? ?? false,
        packed: json['packed'] as bool? ?? false,
        haltStop: json['haltStop'] as bool? ?? false,
        haltNotes: json['haltNotes'] as String? ?? '',
        haltDone: json['haltDone'] as bool? ?? false,
        arrived: json['arrived'] as bool? ?? false,
        mothballs: json['mothballs'] as bool? ?? false,
        photos: (json['photos'] as List<dynamic>? ?? [])
            .map((p) => BoxPhoto.fromJson(p as Map<String, dynamic>))
            .toList(),
        sourceOwner: json['sourceOwner'] as String?,
        labelId: json['labelId'] as String?,
        takenOut: (json['takenOut'] as List<dynamic>? ?? []).cast<String>().toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'kind': boxKindToString(kind),
        'from': from,
        'to': to,
        'contents': contents,
        'fragile': fragile,
        'fragileSticker': fragileSticker,
        'essential': essential,
        'packed': packed,
        'haltStop': haltStop,
        'haltNotes': haltNotes,
        'haltDone': haltDone,
        'arrived': arrived,
        'mothballs': mothballs,
        'photos': photos.map((p) => p.toJson()).toList(),
        if (sourceOwner != null) 'sourceOwner': sourceOwner,
        if (labelId != null) 'labelId': labelId,
        if (takenOut.isNotEmpty) 'takenOut': takenOut,
      };
}
