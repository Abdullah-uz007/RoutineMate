import 'package:flutter/material.dart';

/// RoutineMate "garden sticker" design system: warm paper, ink outlines,
/// hard shadows and bold garden colours.
abstract final class AppTheme {
  // Brand colours (same in light and dark).
  static const Color tomato = Color(0xFFFF5A36);
  static const Color sunflower = Color(0xFFFFC632);
  static const Color leaf = Color(0xFF17A35E);
  static const Color cobalt = Color(0xFF3A5BFF);
  static const Color lilac = Color(0xFFC6B3FF);
  static const Color blush = Color(0xFFFF9EBB);
  static const Color mint = Color(0xFF9FE3C6);
  static const Color ink = Color(0xFF17140F);
  static const Color paper = Color(0xFFFFF4E0);

  // Kept for older code paths.
  static const Color primary = tomato;
  static const Color primaryDark = ink;
  static const Color primarySoft = Color(0xFFFFE6DC);
  static const Color accent = leaf;
  static const Color danger = Color(0xFFE0362A);
  static const Color warning = Color(0xFFE2620E);
  static const Color skyBlue = Color(0xFF7CC6FE);
  static const Color sunset = Color(0xFFFFB27A);
  static const Color garden = leaf;
  static const Color flowerPink = blush;
  static const Color flowerGold = sunflower;
  static const Color background = paper;
  static const Color surface = Colors.white;
  static const Color border = ink;
  static const Color textMain = ink;
  static const Color textMuted = Color(0xFF6B6255);

  static const String display = 'Bricolage';
  static const String body = 'DMSans';

  static ThemeData get light => _build(RM.light, Brightness.light);
  static ThemeData get dark => _build(RM.dark, Brightness.dark);

  static ThemeData _build(RM c, Brightness b) {
    final base = ThemeData(brightness: b, useMaterial3: true, fontFamily: body);
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c.line, width: 2),
    );
    return base.copyWith(
      extensions: [c],
      scaffoldBackgroundColor: c.paper,
      colorScheme: ColorScheme.fromSeed(
        seedColor: tomato,
        brightness: b,
        primary: tomato,
        onPrimary: ink,
        secondary: sunflower,
        onSecondary: ink,
        surface: c.card,
        onSurface: c.text,
        onSurfaceVariant: c.muted,
        error: danger,
      ),
      textTheme: base.textTheme
          .apply(fontFamily: body, bodyColor: c.text, displayColor: c.text)
          .copyWith(
            headlineLarge: TextStyle(
              fontFamily: display,
              fontWeight: FontWeight.w800,
              fontSize: 34,
              height: 1.05,
              color: c.text,
              letterSpacing: -0.8,
            ),
            headlineMedium: TextStyle(
              fontFamily: display,
              fontWeight: FontWeight.w800,
              fontSize: 28,
              height: 1.1,
              color: c.text,
              letterSpacing: -0.6,
            ),
            titleLarge: TextStyle(
              fontFamily: display,
              fontWeight: FontWeight.w700,
              fontSize: 20,
              color: c.text,
              letterSpacing: -0.3,
            ),
            titleMedium: TextStyle(
              fontFamily: display,
              fontWeight: FontWeight.w700,
              fontSize: 16.5,
              color: c.text,
              letterSpacing: -0.2,
            ),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.paper,
        foregroundColor: c.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: display,
          fontWeight: FontWeight.w800,
          fontSize: 22,
          color: c.text,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: c.line, width: 2),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: TextStyle(color: c.muted, fontWeight: FontWeight.w600),
        floatingLabelStyle: TextStyle(
          color: c.text,
          fontWeight: FontWeight.w700,
        ),
        prefixIconColor: c.text,
        suffixIconColor: c.text,
        border: outline,
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: const BorderSide(color: tomato, width: 2.5),
        ),
        errorBorder: outline.copyWith(
          borderSide: const BorderSide(color: danger, width: 2),
        ),
        focusedErrorBorder: outline.copyWith(
          borderSide: const BorderSide(color: danger, width: 2.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        contentTextStyle: const TextStyle(
          fontFamily: body,
          fontWeight: FontWeight.w600,
          color: paper,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: sunflower, width: 2),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: c.line, width: 2),
        ),
        titleTextStyle: TextStyle(
          fontFamily: display,
          fontWeight: FontWeight.w800,
          fontSize: 22,
          color: c.text,
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 8,
        activeTrackColor: c.text,
        inactiveTrackColor: c.text.withValues(alpha: 0.15),
        thumbColor: tomato,
        overlayColor: tomato.withValues(alpha: 0.18),
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 11,
          elevation: 0,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: tomato),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: TextStyle(color: c.text, fontWeight: FontWeight.w600),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.text,
          textStyle: const TextStyle(
            fontFamily: body,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tomato,
          foregroundColor: ink,
          textStyle: const TextStyle(
            fontFamily: display,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: c.line, width: 2),
          ),
        ),
      ),
    );
  }
}

/// Theme-dependent colours, read with `RM.of(context)`.
@immutable
class RM extends ThemeExtension<RM> {
  const RM({
    required this.paper,
    required this.card,
    required this.text,
    required this.muted,
    required this.line,
    required this.shadow,
    required this.soft,
  });

  final Color paper; // page background
  final Color card; // card surface
  final Color text; // main text
  final Color muted; // secondary text
  final Color line; // outlines
  final Color shadow; // hard offset shadow
  final Color soft; // subtle fill (tracks, empty states)

  static const light = RM(
    paper: AppTheme.paper,
    card: Colors.white,
    text: AppTheme.ink,
    muted: Color(0xFF6B6255),
    line: AppTheme.ink,
    shadow: AppTheme.ink,
    soft: Color(0xFFF6E7CB),
  );

  static const dark = RM(
    paper: Color(0xFF14110D),
    card: Color(0xFF221E18),
    text: Color(0xFFFFF4E0),
    muted: Color(0xFFB9AC97),
    line: Color(0xFFFFF4E0),
    shadow: Color(0xFF000000),
    soft: Color(0xFF2E2820),
  );

  static RM of(BuildContext context) =>
      Theme.of(context).extension<RM>() ?? light;

  @override
  RM copyWith({
    Color? paper,
    Color? card,
    Color? text,
    Color? muted,
    Color? line,
    Color? shadow,
    Color? soft,
  }) => RM(
    paper: paper ?? this.paper,
    card: card ?? this.card,
    text: text ?? this.text,
    muted: muted ?? this.muted,
    line: line ?? this.line,
    shadow: shadow ?? this.shadow,
    soft: soft ?? this.soft,
  );

  @override
  RM lerp(RM? other, double t) {
    if (other == null) return this;
    return RM(
      paper: Color.lerp(paper, other.paper, t)!,
      card: Color.lerp(card, other.card, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      soft: Color.lerp(soft, other.soft, t)!,
    );
  }
}

/// Colours for each routine category: a bold fill and its accent.
class CategoryStyle {
  const CategoryStyle(this.fill, this.accent, this.icon);
  final Color fill;
  final Color accent;
  final IconData icon;

  static CategoryStyle of(String category) => switch (category) {
    'Study' => const CategoryStyle(
      Color(0xFFC8D3FF),
      AppTheme.cobalt,
      Icons.menu_book_rounded,
    ),
    'Health' => const CategoryStyle(
      Color(0xFFBDEFD3),
      AppTheme.leaf,
      Icons.favorite_rounded,
    ),
    'Personal' => const CategoryStyle(
      Color(0xFFFFD7A8),
      AppTheme.warning,
      Icons.self_improvement_rounded,
    ),
    _ => const CategoryStyle(
      Color(0xFFE6DCFF),
      Color(0xFF6A4BD8),
      Icons.star_rounded,
    ),
  };
}
