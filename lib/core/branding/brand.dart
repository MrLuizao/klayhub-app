import 'package:flutter/material.dart';

@immutable
class BrandConfig extends ThemeExtension<BrandConfig> {
  const BrandConfig({
    required this.id,
    required this.appName,
    required this.tagline,
    required this.background,
    required this.surface,
    required this.cardBorder,
    required this.accent,
    this.accentDark = const Color(0xFF4037C1),
    required this.textPrimary,
    required this.textSecondary,
    this.occupancyLow = const Color(0xFF10B981),
    this.occupancyMedium = const Color(0xFFF59E0B),
    this.occupancyHigh = const Color(0xFFEF4444),
    this.useGradients = false,
  });

  final String id;
  final String appName;
  final String tagline;
  final Color background;
  final Color surface;
  final Color cardBorder;
  final Color accent;
  final Color accentDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color occupancyLow;
  final Color occupancyMedium;
  final Color occupancyHigh;
  final bool useGradients;

  /// Decoración de acento configurable: sólida por defecto, o con degradado
  /// únicamente si el cliente habilita `useGradients = true`.
  BoxDecoration accentDecoration({
    required BorderRadius borderRadius,
  }) =>
      useGradients
          ? BoxDecoration(
              borderRadius: borderRadius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [accent, accentDark],
              ),
            )
          : BoxDecoration(
              borderRadius: borderRadius,
              color: accent,
            );

  static const Color logoIndigo = Color(0xFF1E22AA);
  static const Color logoViolet = Color(0xFF2D35D6);
  static const Color logoPink = Color(0xFFB1D600);

  static const List<Color> logoGradientColors = [
    logoIndigo,
    logoViolet,
    logoPink,
  ];

  Color occupancyFor(double ratio) {
    if (ratio < 0.5) return occupancyLow;
    if (ratio <= 0.8) return occupancyMedium;
    return occupancyHigh;
  }

  String occupancyLabelFor(double ratio) {
    if (ratio < 0.5) return 'BAJO';
    if (ratio <= 0.8) return 'MEDIO';
    return 'ALTO';
  }

  /// Color del aliado si lo define, o el acento de la marca.
  Color allyAccent(int? brandColor) =>
      brandColor != null ? Color(brandColor) : accent;

  /// Texto legible sobre [bg]: oscuro en fondos claros, blanco en oscuros.
  Color readableOn(Color bg) =>
      bg.computeLuminance() > 0.45 ? background : Colors.white;

  @override
  BrandConfig copyWith() => this;

  @override
  BrandConfig lerp(covariant BrandConfig? other, double t) =>
      t < 0.5 ? this : (other ?? this);
}

extension BrandContext on BuildContext {
  BrandConfig get brand => Theme.of(this).extension<BrandConfig>()!;
}
