import 'package:flutter/material.dart';

class Palette {
  Palette._();

  static const Color ink = Color(0xFF2C2723);
  static const Color cream = Color(0xFFFBF7F0);
  static const Color gold = Color(0xFFC9A87C);
  static const Color night = Color(0xFF101114);
}

const List<String> _serifFallback = <String>[
  'Noto Serif SC',
  'Noto Serif CJK SC',
  'Source Han Serif SC',
  'Songti SC',
  'serif',
];

TextStyle serifStyle({
  double size = 18,
  FontWeight weight = FontWeight.w500,
  Color color = Colors.white,
  double height = 1.6,
  double letterSpacing = 1.2,
}) {
  return TextStyle(
    fontFamily: 'serif',
    fontFamilyFallback: _serifFallback,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

TextStyle sansStyle({
  double size = 12,
  FontWeight weight = FontWeight.w400,
  Color color = Colors.white,
  double height = 1.5,
  double letterSpacing = 0.8,
}) {
  return TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Palette.night,
    colorScheme: const ColorScheme.dark(
      primary: Palette.gold,
      surface: Palette.ink,
      onPrimary: Palette.ink,
      secondary: Palette.cream,
    ),
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: Palette.cream,
      displayColor: Palette.cream,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.ink,
      contentTextStyle: TextStyle(
        color: Palette.cream,
        fontSize: 12,
        letterSpacing: 1,
      ),
    ),
  );
}
