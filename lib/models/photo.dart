class BoxPhoto {
  final String id;
  final String filename;
  final String caption;

  BoxPhoto({required this.id, required this.filename, this.caption = ''});

  BoxPhoto copyWith({String? filename, String? caption}) => BoxPhoto(
        id: id,
        filename: filename ?? this.filename,
        caption: caption ?? this.caption,
      );

  factory BoxPhoto.fromJson(Map<String, dynamic> json) => BoxPhoto(
        id: json['id'] as String,
        filename: json['filename'] as String? ?? '',
        caption: json['caption'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'filename': filename,
        'caption': caption,
      };
}
