import 'package:material_ui/material_ui.dart';

/// Centralized color tokens for the Karobar "Premium Dark (Violet & Gold)" theme.
abstract final class KarobarColors {
  static const bgCanvas = Color(0xFF0B0A14);
  static const bgSurface = Color(0xFF161426);
  static const bgSurfaceElevated = Color(0xFF1E1B33);
  static const borderSubtle = Color(0xFF2A2545);

  static const accentPrimary = Color(0xFF7C3AED);
  static const accentPrimaryHover = Color(0xFF9333EA);
  static const accentSecondary = Color(0xFFF59E0B);
  static const accentSecondaryLight = Color(0xFFFBBF24);

  static const textPrimary = Color(0xFFF8FAFC);
  static const textSecondary = Color(0xFF94A3B8);

  // Semantic status tokens tuned for dark obsidian contrast
  static const success = Color(0xFF10B981);
  static const warning = accentSecondary;
  static const danger = Color(0xFFEF4444);

  static const double cardRadius = 16;
  static const double inputRadius = 14;
}

/// Builds the centralized Material 3 dark theme for Karobar (کاروبار).
abstract final class KarobarTheme {
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: KarobarColors.accentPrimary,
      onPrimary: KarobarColors.textPrimary,
      secondary: KarobarColors.accentSecondary,
      onSecondary: KarobarColors.bgCanvas,
      surface: KarobarColors.bgSurface,
      onSurface: KarobarColors.textPrimary,
      error: KarobarColors.danger,
      onError: KarobarColors.textPrimary,
      outline: KarobarColors.borderSubtle,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: KarobarColors.bgCanvas,
      canvasColor: KarobarColors.bgCanvas,
      dividerColor: KarobarColors.borderSubtle,
      appBarTheme: const AppBarTheme(
        backgroundColor: KarobarColors.bgSurface,
        foregroundColor: KarobarColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: KarobarColors.bgSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KarobarColors.cardRadius),
          side: const BorderSide(color: KarobarColors.borderSubtle),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: KarobarColors.bgSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: KarobarColors.borderSubtle),
        ),
        titleTextStyle: const TextStyle(
          color: KarobarColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: const TextStyle(
          color: KarobarColors.textSecondary,
          fontSize: 14,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: KarobarColors.bgSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: KarobarColors.bgSurface,
        indicatorColor: KarobarColors.accentPrimary.withValues(alpha: 0.24),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? KarobarColors.textPrimary
                : KarobarColors.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? KarobarColors.accentPrimary
                : KarobarColors.textSecondary,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: KarobarColors.accentPrimary,
          foregroundColor: KarobarColors.textPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ).copyWith(
          overlayColor: WidgetStateProperty.all(
            KarobarColors.accentPrimaryHover.withValues(alpha: 0.28),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: KarobarColors.textPrimary,
          side: const BorderSide(color: KarobarColors.borderSubtle),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: KarobarColors.accentSecondaryLight,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KarobarColors.bgCanvas,
        labelStyle: const TextStyle(color: KarobarColors.textSecondary),
        hintStyle: const TextStyle(color: KarobarColors.textSecondary),
        prefixIconColor: KarobarColors.textSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KarobarColors.inputRadius),
          borderSide: const BorderSide(color: KarobarColors.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KarobarColors.inputRadius),
          borderSide: const BorderSide(color: KarobarColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KarobarColors.inputRadius),
          borderSide: const BorderSide(
            color: KarobarColors.accentPrimary,
            width: 1.5,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: KarobarColors.bgCanvas,
        selectedColor: KarobarColors.accentPrimary,
        secondarySelectedColor: KarobarColors.accentPrimary,
        side: const BorderSide(color: KarobarColors.borderSubtle),
        labelStyle: const TextStyle(
          color: KarobarColors.textPrimary,
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: const TextStyle(
          color: KarobarColors.textPrimary,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: KarobarColors.bgSurfaceElevated,
        contentTextStyle: const TextStyle(color: KarobarColors.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: KarobarColors.borderSubtle),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? KarobarColors.textPrimary
              : KarobarColors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? KarobarColors.accentPrimary
              : KarobarColors.borderSubtle;
        }),
      ),
    );
  }

  /// Detects if [text] contains Arabic/Urdu characters to apply RTL alignment.
  static bool containsRtl(String text) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(text);
}
