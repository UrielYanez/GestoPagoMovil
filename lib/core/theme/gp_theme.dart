import 'package:flutter/material.dart';
import 'gp_colors.dart';

class GpTheme {
  GpTheme._();

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final bg = isDark ? GpColors.darkBackground : GpColors.lightBackground;
    final surface = isDark ? GpColors.darkSurface : GpColors.lightSurface;
    final surfaceSec =
        isDark ? GpColors.darkSurfaceSecondary : GpColors.lightSurfaceSecondary;
    final fieldBg = isDark ? GpColors.darkFieldBg : GpColors.lightSurface;
    final border = isDark ? GpColors.darkBorder : GpColors.lightBorder;
    final fg = isDark ? GpColors.darkForeground : GpColors.lightForeground;
    final muted = isDark ? GpColors.darkMuted : GpColors.lightMuted;
    final placeholder =
        isDark ? GpColors.darkPlaceholder : GpColors.lightPlaceholder;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: GpColors.accent,
      onPrimary: GpColors.accentForeground,
      secondary: surfaceSec,
      onSecondary: fg,
      error: GpColors.danger,
      onError: Colors.white,
      surface: surface,
      onSurface: fg,
      outline: border,
      surfaceContainerHighest: surfaceSec,
      onSurfaceVariant: muted,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      canvasColor: surface,
      cardColor: surface,
      dividerColor: border,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: fg,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: fg,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fieldBg,
        hintStyle: TextStyle(color: placeholder, fontSize: 14),
        labelStyle: TextStyle(color: muted, fontSize: 13),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: GpColors.accent, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: GpColors.danger, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: GpColors.danger, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: GpColors.accent,
          foregroundColor: GpColors.accentForeground,
          elevation: 0,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          side: BorderSide(color: border),
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: GpColors.accent.withValues(alpha: isDark ? 0.22 : 0.30),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(
              color: isDark ? GpColors.accent : GpColors.accentForeground,
            );
          }
          return IconThemeData(color: muted);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isDark ? GpColors.accent : fg,
            );
          }
          return TextStyle(fontSize: 11, color: muted);
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

extension GpThemeContextExt on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get gpBackground =>
      isDark ? GpColors.darkBackground : GpColors.lightBackground;
  Color get gpSurface => isDark ? GpColors.darkSurface : GpColors.lightSurface;
  Color get gpSurfaceSecondary =>
      isDark ? GpColors.darkSurfaceSecondary : GpColors.lightSurfaceSecondary;
  Color get gpBorder => isDark ? GpColors.darkBorder : GpColors.lightBorder;
  Color get gpForeground =>
      isDark ? GpColors.darkForeground : GpColors.lightForeground;
  Color get gpMuted => isDark ? GpColors.darkMuted : GpColors.lightMuted;
}
