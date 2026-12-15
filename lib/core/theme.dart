import 'package:material_ui/material_ui.dart';

/// Dark, high-contrast theme sized for a car head unit: big touch targets
/// and large type that can be read at a glance.
class G5Theme {
  static const background = Color(0xFF0B0D10);
  static const surface = Color(0xFF16191E);
  static const surfaceHigh = Color(0xFF20242B);
  static const accent = Color(0xFF3D8BFF);
  static const textMuted = Color(0xFF9AA3AE);
  static const danger = Color(0xFFFF5A5F);
  static const ok = Color(0xFF3DDC97);
  static const warn = Color(0xFFFFB547);

  static ThemeData build() {
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
    ).copyWith(primary: accent, surface: surface);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        elevation: 0,
        toolbarHeight: 72,
        titleTextStyle: TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(56, 56), iconSize: 30),
      ),
      listTileTheme: const ListTileThemeData(
        minVerticalPadding: 12,
        titleTextStyle: TextStyle(fontSize: 20, color: Colors.white),
        subtitleTextStyle: TextStyle(fontSize: 15, color: textMuted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 60),
          textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 20),
      ),
    );
  }
}
