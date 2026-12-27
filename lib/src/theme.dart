import 'dart:io';

import 'package:material_ui/material_ui.dart';

class AppColors {
  static const seedColor = Color(0xFFa7e3fb);

  /// Pastels to pick from. New habits start with the first, the colour of the
  /// app.
  static const List<HabitColor> habitColors = [
    HabitColor(
      'Blue',
      seedColor,
      Color(0xFF62BDE3),
    ),
    HabitColor(
      'Lavender',
      Color(0xFFCDBDFF),
      Color(0xFFA48DEB),
    ),
    HabitColor(
      'Pink',
      Color(0xFFFFB8D9),
      Color(0xFFEF85B6),
    ),
    HabitColor(
      'Coral',
      Color(0xFFFFB5A7),
      Color(0xFFF08A78),
    ),
    HabitColor(
      'Peach',
      Color(0xFFFFD0A1),
      Color(0xFFEFA65A),
    ),
    HabitColor(
      'Yellow',
      Color(0xFFFBE796),
      Color(0xFFE6C34A),
    ),
    HabitColor(
      'Green',
      Color(0xFFBCE8A4),
      Color(0xFF84C162),
    ),
    HabitColor(
      'Mint',
      Color(0xFFA3EBD0),
      Color(0xFF55BF9D),
    ),
  ];
}

/// A colour to pick for a habit.
class HabitColor {
  const HabitColor(this.name, this.color, this.onLightTheme);

  final String name;

  /// Saved with the habit, and how it looks in the dark theme.
  final Color color;

  /// A deeper pastel that stands in for [color] in the light theme, where that
  /// would hardly show.
  final Color onLightTheme;
}

abstract final class AppTheme {
  static const _fontFamily = 'Figtree';
  static final _cache = <(Brightness, Color), ThemeData>{};

  static final light = seeded(Brightness.light, AppColors.seedColor);
  static final dark = seeded(Brightness.dark, AppColors.seedColor);

  /// The app theme, with its colours derived from [seed].
  static ThemeData seeded(Brightness brightness, Color seed) =>
      _cache.putIfAbsent((brightness, seed), () => _build(brightness, seed));

  static ThemeData _build(Brightness brightness, Color seed) {
    var colors = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    if (brightness == Brightness.dark) {
      colors = colors.copyWith(surface: Colors.black);
    }
    final typography = Typography.material2025(
      platform: Platform.isIOS ? TargetPlatform.iOS : TargetPlatform.android,
      colorScheme: colors,
    );
    const expressive = StyleVariant.material3Expressive;

    final theme = ThemeData(
      colorScheme: colors,
      typography: typography,
      fontFamily: _fontFamily,
      scaffoldBackgroundColor: colors.surface,
      filledButtonTheme: const FilledButtonThemeData(variant: expressive),
      iconButtonTheme: const IconButtonThemeData(variant: expressive),
      textButtonTheme: const TextButtonThemeData(variant: expressive),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        scrolledUnderElevation: 0,
        backgroundColor: colors.surface,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceContainerLow,
        showDragHandle: true,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
    return theme.copyWith(
      textTheme: _withHeavyHeadings(theme.textTheme),
      // Matches the weight of the text.
      iconTheme: theme.iconTheme.copyWith(weight: 600),
    );
  }
}

TextTheme _withHeavyHeadings(TextTheme text) {
  TextStyle? heavy(TextStyle? style) =>
      style?.copyWith(fontWeight: FontWeight.w800);
  return text.copyWith(
    displayMediumEmphasized: heavy(text.displayMediumEmphasized),
    displaySmallEmphasized: heavy(text.displaySmallEmphasized),
    headlineLargeEmphasized: heavy(text.headlineLargeEmphasized),
    headlineMediumEmphasized: heavy(text.headlineMediumEmphasized),
    headlineSmallEmphasized: heavy(text.headlineSmallEmphasized),
    titleLargeEmphasized: heavy(text.titleLargeEmphasized),
  );
}

/// How the colour picked for a habit is drawn.
abstract final class HabitStyle {
  /// Black and white text have the same contrast, about 4.5:1, with a colour
  /// of this luminance.
  static const _midLuminance = 0.18;

  /// About that of the colours in [HabitColor.onLightTheme].
  static const _maxLuminanceOnLight = 0.45;

  /// [habitColor] as it looks in the current theme.
  static Color color(BuildContext context, Color habitColor) =>
      Theme.of(context).brightness == Brightness.dark
      ? habitColor
      : onLightTheme(habitColor);

  static Color onLightTheme(Color habitColor) {
    for (final option in AppColors.habitColors) {
      if (option.color == habitColor) return option.onLightTheme;
    }

    // Picked before 0.5.0, which replaced the colours to choose from.
    var hsl = HSLColor.fromColor(habitColor);
    while (hsl.toColor().computeLuminance() > _maxLuminanceOnLight) {
      hsl = hsl.withLightness(hsl.lightness - 0.01);
    }
    return hsl.toColor();
  }

  /// For text and icons on top of [color].
  static Color onColor(Color color) =>
      color.computeLuminance() > _midLuminance ? Colors.black : Colors.white;
}
