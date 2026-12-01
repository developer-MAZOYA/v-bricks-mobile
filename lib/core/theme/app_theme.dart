import 'package:material_ui/material_ui.dart';

class BrandColors {
  static const primary = Color(0xFF176B52);
  static const primaryLight = Color(0xFFE3F0E9);
  static const primaryDark = Color(0xFF104B3B);

  static const gold = Color(0xFFD5A64B);
  static const goldLight = Color(0xFFFAF1DC);

  static const lightBackground = Color(0xFFF5F6F1);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceAlt = Color(0xFFEDF1EB);

  static const darkBackground = Color(0xFF151F1B);
  static const darkSurface = Color(0xFF202B27);
  static const darkSurfaceAlt = Color(0xFF293630);

  static const textPrimary = Color(0xFF26332D);
  static const textSecondary = Color(0xFF718078);
  static const textDark = Color(0xFFF0F4F0);
  static const textDarkSecondary = Color(0xFFABB8B0);

  static const success = Color(0xFF23845B);
  static const warning = Color(0xFFD99527);
  static const danger = Color(0xFFD94B4B);
  static const info = Color(0xFF3986B5);

  static const border = Color(0xFFE2E8E1);
  static const darkBorder = Color(0xFF37453D);
}

class AppTheme {
  static ThemeData light() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: BrandColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: BrandColors.primary,
          onPrimary: Colors.white,
          primaryContainer: BrandColors.primaryLight,
          onPrimaryContainer: BrandColors.primaryDark,
          secondary: BrandColors.gold,
          onSecondary: BrandColors.textPrimary,
          tertiary: BrandColors.info,
          surface: BrandColors.lightSurface,
          onSurface: BrandColors.textPrimary,
          error: BrandColors.danger,
          outline: BrandColors.border,
          outlineVariant: BrandColors.border,
        );

    return _base(
      scheme,
      BrandColors.lightBackground,
      BrandColors.textPrimary,
      BrandColors.textSecondary,
      false,
    );
  }

  static ThemeData dark() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: BrandColors.primary,
          brightness: Brightness.dark,
        ).copyWith(
          primary: const Color(0xFF55B58B),
          onPrimary: const Color(0xFF102A20),
          primaryContainer: const Color(0xFF294B3C),
          onPrimaryContainer: const Color(0xFFD4F1E1),
          secondary: BrandColors.gold,
          onSecondary: BrandColors.textPrimary,
          tertiary: const Color(0xFF78B7D8),
          surface: BrandColors.darkSurface,
          onSurface: BrandColors.textDark,
          error: const Color(0xFFFF7777),
          outline: BrandColors.darkBorder,
          outlineVariant: BrandColors.darkBorder,
        );

    return _base(
      scheme,
      BrandColors.darkBackground,
      BrandColors.textDark,
      BrandColors.textDarkSecondary,
      true,
    );
  }

  static ThemeData _base(
    ColorScheme scheme,
    Color background,
    Color foreground,
    Color secondaryText,
    bool isDark,
  ) {
    final borderColor = isDark ? BrandColors.darkBorder : BrandColors.border;

    OutlineInputBorder inputBorder(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      cardColor: scheme.surface,

      textTheme:
          (isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme)
              .apply(bodyColor: foreground, displayColor: foreground),

      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: foreground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: foreground,
        ),
      ),

      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(17),
          side: BorderSide(color: borderColor),
        ),
      ),

      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
        space: 1,
      ),

      iconTheme: IconThemeData(color: secondaryText, size: 22),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        hintStyle: TextStyle(color: secondaryText),
        labelStyle: TextStyle(color: secondaryText),
        border: inputBorder(borderColor),
        enabledBorder: inputBorder(borderColor),
        focusedBorder: inputBorder(scheme.primary, width: 1.7),
        errorBorder: inputBorder(scheme.error),
        focusedErrorBorder: inputBorder(scheme.error, width: 1.7),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size.fromHeight(50),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size.fromHeight(50),
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.22 : 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            color: selected ? scheme.primary : secondaryText,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? scheme.primary : secondaryText,
          );
        }),
      ),

      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surface,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: borderColor),
        ),
        textStyle: TextStyle(
          color: foreground,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
      ),

      listTileTheme: ListTileThemeData(
        iconColor: secondaryText,
        textColor: foreground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? BrandColors.darkSurfaceAlt
            : BrandColors.textPrimary,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: isDark
            ? BrandColors.darkSurfaceAlt
            : BrandColors.lightSurfaceAlt,
        selectedColor: BrandColors.primaryLight,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.primary.withValues(alpha: 0.12),
      ),

      extensions: const [],
    );
  }
}
