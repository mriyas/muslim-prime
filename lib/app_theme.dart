import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// The banner artwork and gold buttons use this pair in both modes.
const pine = Color(0xff104e43);
const gold = Color(0xffffdf9b);

extension PrimeTheme on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
}

extension PrimeSurfaces on ColorScheme {
  bool get _dark => brightness == Brightness.dark;

  Color get goldSurface =>
      _dark ? const Color(0xff3d3220) : const Color(0xfffff4de);
  Color get blueSurface =>
      _dark ? const Color(0xff1d3243) : const Color(0xffeaf4fa);
  Color get violetSurface =>
      _dark ? const Color(0xff322d46) : const Color(0xffeeecfa);
  Color get violet => _dark ? const Color(0xffcec2ff) : const Color(0xff554798);
  Color get blue => _dark ? const Color(0xffa8d6ff) : const Color(0xff265a85);
  Color get brass => _dark ? gold : const Color(0xff865b1e);
  Color get readingSurface => _dark ? surface : const Color(0xfffffdf7);
}

SystemUiOverlayStyle systemBars(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
      .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
      );
}

ThemeData primeTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = ColorScheme.fromSeed(
    seedColor: pine,
    brightness: brightness,
    primary: dark ? const Color(0xff91e2c6) : pine,
    onPrimary: dark ? const Color(0xff06382d) : Colors.white,
    primaryContainer: dark ? const Color(0xff1b4338) : const Color(0xffe1f2ea),
    onPrimaryContainer: dark ? const Color(0xffc7f4e3) : pine,
    secondaryContainer: dark
        ? const Color(0xff275345)
        : const Color(0xffcceadd),
    onSecondaryContainer: dark ? const Color(0xffdcf8ed) : pine,
    surface: dark ? const Color(0xff0e1917) : const Color(0xfff6f6f0),
    surfaceContainer: dark ? const Color(0xff192824) : Colors.white,
    surfaceContainerHigh: dark
        ? const Color(0xff233530)
        : const Color(0xffedf5f0),
    surfaceContainerHighest: dark
        ? const Color(0xff304740)
        : const Color(0xffdfece5),
    onSurface: dark ? const Color(0xffe5f2ec) : const Color(0xff173c33),
    onSurfaceVariant: dark ? const Color(0xffb1c9bf) : const Color(0xff506a63),
    outlineVariant: dark ? const Color(0xff374d46) : const Color(0xffe4ebe6),
  );
  final fieldBorder = OutlineInputBorder(
    borderSide: BorderSide.none,
    borderRadius: BorderRadius.circular(16),
  );
  return ThemeData(
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    cardTheme: CardThemeData(color: colors.surfaceContainer),
    dividerTheme: DividerThemeData(color: colors.outlineVariant, thickness: 1),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      side: BorderSide.none,
      backgroundColor: colors.surfaceContainer,
      selectedColor: colors.secondaryContainer,
      labelStyle: TextStyle(
        color: colors.onSurface,
        fontWeight: FontWeight.w600,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerHigh,
      border: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: colors.primary, width: 1.3),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: colors.primary,
      textColor: colors.onSurface,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surfaceContainer,
      indicatorColor: colors.secondaryContainer,
      elevation: 0,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      systemOverlayStyle: systemBars(brightness),
      scrolledUnderElevation: 0,
    ),
  );
}
