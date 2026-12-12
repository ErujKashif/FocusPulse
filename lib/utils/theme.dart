import 'package:flutter/material.dart';

/// Semantic bookish color tokens exposed via [Theme.of(context).extension<BookishColors>()].
@immutable
class BookishColors extends ThemeExtension<BookishColors> {
  const BookishColors({
    required this.xpGold,
    required this.streakFlame,
    required this.focusShieldGreen,
    required this.timerTrack,
    required this.heroGradientStart,
    required this.heroGradientEnd,
  });

  final Color xpGold;
  final Color streakFlame;
  final Color focusShieldGreen;
  final Color timerTrack;
  final Color heroGradientStart;
  final Color heroGradientEnd;

  static const light = BookishColors(
    xpGold: Color(0xFFD49A7E),
    streakFlame: Color(0xFFB76E52),
    focusShieldGreen: Color(0xFF7D9B76),
    timerTrack: Color(0xFFEAE0D5),
    heroGradientStart: Color(0xFFB76E52),
    heroGradientEnd: Color(0xFF8C4E37),
  );

  static const dark = BookishColors(
    xpGold: Color(0xFFE2AA8F),
    streakFlame: Color(0xFFD18B6C),
    focusShieldGreen: Color(0xFF93B38C),
    timerTrack: Color(0xFF453830),
    heroGradientStart: Color(0xFF453830),
    heroGradientEnd: Color(0xFF2D2520),
  );

  @override
  BookishColors copyWith({
    Color? xpGold,
    Color? streakFlame,
    Color? focusShieldGreen,
    Color? timerTrack,
    Color? heroGradientStart,
    Color? heroGradientEnd,
  }) {
    return BookishColors(
      xpGold: xpGold ?? this.xpGold,
      streakFlame: streakFlame ?? this.streakFlame,
      focusShieldGreen: focusShieldGreen ?? this.focusShieldGreen,
      timerTrack: timerTrack ?? this.timerTrack,
      heroGradientStart: heroGradientStart ?? this.heroGradientStart,
      heroGradientEnd: heroGradientEnd ?? this.heroGradientEnd,
    );
  }

  @override
  BookishColors lerp(ThemeExtension<BookishColors>? other, double t) {
    if (other is! BookishColors) return this;
    return BookishColors(
      xpGold: Color.lerp(xpGold, other.xpGold, t)!,
      streakFlame: Color.lerp(streakFlame, other.streakFlame, t)!,
      focusShieldGreen:
          Color.lerp(focusShieldGreen, other.focusShieldGreen, t)!,
      timerTrack: Color.lerp(timerTrack, other.timerTrack, t)!,
      heroGradientStart:
          Color.lerp(heroGradientStart, other.heroGradientStart, t)!,
      heroGradientEnd: Color.lerp(heroGradientEnd, other.heroGradientEnd, t)!,
    );
  }
}

/// Warm, welcoming, bookish Cream + Terracotta Material 3 Light & Dark themes.
class AppTheme {
  static ThemeData lightTheme() {
    const espressoInk = Color(0xFF42372F);
    final mutedInk = espressoInk.withValues(alpha: 0.72);

    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: const Color(0xFFB76E52),
      onPrimary: const Color(0xFFFFFFFF),
      primaryContainer: const Color(0xFFEAE0D5),
      onPrimaryContainer: espressoInk,
      secondary: const Color(0xFFD49A7E),
      onSecondary: espressoInk,
      secondaryContainer: const Color(0xFFEAE0D5),
      onSecondaryContainer: espressoInk,
      tertiary: const Color(0xFFD49A7E),
      onTertiary: espressoInk,
      tertiaryContainer: const Color(0xFFEAE0D5),
      onTertiaryContainer: espressoInk,
      error: const Color(0xFFB94A3E),
      onError: const Color(0xFFFFFFFF),
      surface: const Color(0xFFFFFFFF),
      onSurface: espressoInk,
      surfaceContainerHighest: const Color(0xFFEAE0D5),
      onSurfaceVariant: mutedInk,
      outline: const Color(0xFFD6C7B8),
      outlineVariant: const Color(0xFFEAE0D5),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFFAF6F0),
      bookishColors: BookishColors.light,
    );
  }

  static ThemeData darkTheme() {
    const parchmentCream = Color(0xFFF5EDE5);
    final mutedCream = parchmentCream.withValues(alpha: 0.72);

    final colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: const Color(0xFFD18B6C),
      onPrimary: const Color(0xFF201B18),
      primaryContainer: const Color(0xFF453830),
      onPrimaryContainer: parchmentCream,
      secondary: const Color(0xFFE2AA8F),
      onSecondary: const Color(0xFF201B18),
      secondaryContainer: const Color(0xFF453830),
      onSecondaryContainer: parchmentCream,
      tertiary: const Color(0xFFE2AA8F),
      onTertiary: const Color(0xFF201B18),
      tertiaryContainer: const Color(0xFF453830),
      onTertiaryContainer: parchmentCream,
      error: const Color(0xFFE57368),
      onError: const Color(0xFF201B18),
      surface: const Color(0xFF2D2520),
      onSurface: parchmentCream,
      surfaceContainerHighest: const Color(0xFF453830),
      onSurfaceVariant: mutedCream,
      outline: const Color(0xFF5A4A40),
      outlineVariant: const Color(0xFF453830),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFF201B18),
      bookishColors: BookishColors.dark,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBackgroundColor,
    required BookishColors bookishColors,
  }) {
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      extensions: [bookishColors],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w700,
          fontFamily: 'Georgia',
          color: colorScheme.onSurface,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: colorScheme.outlineVariant, width: 1.2),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colorScheme.outlineVariant, width: 1.2),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: buttonShape,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: buttonShape,
          elevation: 0,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: buttonShape,
          side: BorderSide(color: colorScheme.outlineVariant, width: 1.2),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surface,
        selectedColor: colorScheme.primaryContainer,
        side: BorderSide(color: colorScheme.outlineVariant, width: 1.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
    );
  }
}
