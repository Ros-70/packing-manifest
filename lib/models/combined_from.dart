class CombinedFrom {
  final String a;
  final String b;
  final int importedAt;

  CombinedFrom({required this.a, required this.b, required this.importedAt});

  factory CombinedFrom.fromJson(Map<String, dynamic> json) => CombinedFrom(
        a: json['a'] as String? ?? '',
        b: json['b'] as String? ?? '',
        importedAt: json['importedAt'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'a': a,
        'b': b,
        'importedAt': importedAt,
      };
}
