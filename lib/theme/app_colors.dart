import 'package:flutter/material.dart';

/// Ported verbatim from the HTML prototype's CSS custom properties
/// (`:root` and `:root[data-theme="dark"]` in packing-manifest-v2_0.html).
class AppColors {
  final Color bg;
  final Color card;
  final Color ink;
  final Color sub;
  final Color line;
  final Color accent;
  final Color accentInk;
  final Color accentSoft;
  final Color star;
  final Color starSoft;
  final Color danger;
  final Color dangerSoft;
  final Color good;
  final Color goodSoft;
  final Color chip;

  const AppColors({
    required this.bg,
    required this.card,
    required this.ink,
    required this.sub,
    required this.line,
    required this.accent,
    required this.accentInk,
    required this.accentSoft,
    required this.star,
    required this.starSoft,
    required this.danger,
    required this.dangerSoft,
    required this.good,
    required this.goodSoft,
    required this.chip,
  });

  static const light = AppColors(
    bg: Color(0xFFf6f3ef),
    card: Color(0xFFffffff),
    ink: Color(0xFF2b231a),
    sub: Color(0xFF7a6e5e),
    line: Color(0xFFe7e0d6),
    accent: Color(0xFFc0622c),
    accentInk: Color(0xFFffffff),
    accentSoft: Color(0xFFf3ddce),
    star: Color(0xFFb8860b),
    starSoft: Color(0xFFfaf0d4),
    danger: Color(0xFFc0432f),
    dangerSoft: Color(0xFFf7e2de),
    good: Color(0xFF2f7a4f),
    goodSoft: Color(0xFFe3f0e6),
    chip: Color(0xFFefe8dc),
  );

  static const dark = AppColors(
    bg: Color(0xFF19140f),
    card: Color(0xFF241c15),
    ink: Color(0xFFf1e9df),
    sub: Color(0xFFb7a994),
    line: Color(0xFF352a1f),
    accent: Color(0xFFe8864a),
    accentInk: Color(0xFF1a0f06),
    accentSoft: Color(0xFF3a2416),
    star: Color(0xFFe3b53c),
    starSoft: Color(0xFF3a3016),
    danger: Color(0xFFe8695a),
    dangerSoft: Color(0xFF3a1f19),
    good: Color(0xFF5cb37f),
    goodSoft: Color(0xFF1f3326),
    chip: Color(0xFF2d2419),
  );
}

/// InheritedWidget-free accessor: look up the current AppColors via Theme
/// extension.
class AppColorsExtension extends ThemeExtension<AppColorsExtension> {
  final AppColors colors;
  const AppColorsExtension(this.colors);

  @override
  AppColorsExtension copyWith({AppColors? colors}) =>
      AppColorsExtension(colors ?? this.colors);

  @override
  AppColorsExtension lerp(
      ThemeExtension<AppColorsExtension>? other, double t) {
    if (other is! AppColorsExtension) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColorsExtension>()!.colors;
}
