import 'package:flutter/material.dart';

/// Spacing and the few colours ColorScheme has no slot for.
@immutable
class Tokens extends ThemeExtension<Tokens> {
  const Tokens({required this.border, required this.skeleton});

  final Color border;
  final Color skeleton;
  final Color snackAction = const Color(0xFFF5A524);
  final double sm = 8, md = 12, lg = 16, radius = 12;

  @override
  Tokens copyWith() => this;

  @override
  Tokens lerp(Tokens? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

/// Light by default, like the wireframe. The settings sheet switches it.
final themeMode = ValueNotifier(ThemeMode.light);

extension ThemeX on BuildContext {
  Tokens get tokens => Theme.of(this).extension<Tokens>()!;
  ColorScheme get scheme => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}

abstract final class AppTheme {
  // Palette from the brief.
  static const _brand = Color(0xFF0891B2);
  static const _tint = Color(0xFFE6F6FA);
  static const _ink = Color(0xFF0F2530);
  static const _danger = Color(0xFFE5484D);

  static final light = _build(
    ColorScheme.fromSeed(
      seedColor: _brand,
      primary: _brand,
      primaryContainer: _tint,
      surface: Colors.white,
      onSurface: _ink,
      onSurfaceVariant: const Color(0xFF6B7785),
      error: _danger,
      inverseSurface: _ink,
    ),
    const Tokens(border: Color(0xFFDDE3EA), skeleton: Color(0xFFDDE2EC)),
  );

  static final dark = _build(
    ColorScheme.fromSeed(
      seedColor: _brand,
      brightness: Brightness.dark,
      primary: _brand,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFF16323F),
      surface: _ink,
      onSurface: _tint,
      onSurfaceVariant: const Color(0xFF9DB0BC),
      error: _danger,
      inverseSurface: _tint,
    ),
    const Tokens(border: Color(0xFF28475A), skeleton: Color(0xFF16323F)),
  );

  static ThemeData _build(ColorScheme scheme, Tokens tokens) {
    final text = ThemeData(colorScheme: scheme).textTheme;
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        actionTextColor: tokens.snackAction,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
