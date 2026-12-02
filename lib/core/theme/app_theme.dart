import 'package:material_ui/material_ui.dart';

class BrandColors {
  static const primary = Color(0xFF176B52);
  static const primaryLight = Color(0xFFE5F1EB);
  static const primaryDark = Color(0xFF104B3B);

  static const gold = Color(0xFFD5A64B);
  static const goldLight = Color(0xFFFAF2DF);

  static const lightBackground = Color(0xFFF5F7F4);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceAlt = Color(0xFFEDF2ED);

  static const darkBackground = Color(0xFF111B17);
  static const darkSurface = Color(0xFF1C2923);
  static const darkSurfaceAlt = Color(0xFF26362E);

  static const textPrimary = Color(0xFF20342B);
  static const textSecondary = Color(0xFF718078);
  static const textDark = Color(0xFFF0F5F1);
  static const textDarkSecondary = Color(0xFFAABBB1);

  static const success = Color(0xFF23845B);
  static const warning = Color(0xFFD99527);
  static const danger = Color(0xFFD94B4B);
  static const info = Color(0xFF3986B5);

  static const border = Color(0xFFE5EBE5);
  static const darkBorder = Color(0xFF34463B);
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

    return _buildTheme(
      scheme: scheme,
      background: BrandColors.lightBackground,
      foreground: BrandColors.textPrimary,
      secondaryText: BrandColors.textSecondary,
      isDark: false,
    );
  }

  static ThemeData dark() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: BrandColors.primary,
          brightness: Brightness.dark,
        ).copyWith(
          primary: const Color(0xFF65C49A),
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

    return _buildTheme(
      scheme: scheme,
      background: BrandColors.darkBackground,
      foreground: BrandColors.textDark,
      secondaryText: BrandColors.textDarkSecondary,
      isDark: true,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color background,
    required Color foreground,
    required Color secondaryText,
    required bool isDark,
  }) {
    final borderColor = isDark ? BrandColors.darkBorder : BrandColors.border;

    OutlineInputBorder inputBorder(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    final baseTextTheme =
        (isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme)
            .apply(bodyColor: foreground, displayColor: foreground);

    final polishedTextTheme = baseTextTheme.copyWith(
      headlineLarge: baseTextTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1.1,
      ),
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
      ),
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(height: 1.4),
      bodySmall: baseTextTheme.bodySmall?.copyWith(height: 1.35),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      cardColor: scheme.surface,
      textTheme: polishedTextTheme,

      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: foreground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 64,
        titleTextStyle: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.55,
          color: foreground,
        ),
        iconTheme: IconThemeData(color: foreground, size: 22),
      ),

      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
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
          horizontal: 17,
          vertical: 16,
        ),
        hintStyle: TextStyle(color: secondaryText, fontSize: 14),
        labelStyle: TextStyle(
          color: secondaryText,
          fontWeight: FontWeight.w500,
        ),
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
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: foreground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.22 : 0.10),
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
            size: selected ? 24 : 22,
            color: selected ? scheme.primary : secondaryText,
          );
        }),
      ),

      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surface,
        elevation: 5,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(17),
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
        elevation: 5,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: borderColor),
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: scheme.surface,
        elevation: 8,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),

      listTileTheme: ListTileThemeData(
        iconColor: secondaryText,
        textColor: foreground,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? BrandColors.darkSurfaceAlt
            : BrandColors.textPrimary,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: isDark
            ? BrandColors.darkSurfaceAlt
            : BrandColors.lightSurfaceAlt,
        selectedColor: BrandColors.primaryLight,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        labelStyle: TextStyle(color: foreground, fontWeight: FontWeight.w600),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.primary.withValues(alpha: 0.12),
      ),
    );
  }
}
