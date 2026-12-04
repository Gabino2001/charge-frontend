import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Styles de texte réutilisables (titres Oswald, chiffres Space Mono).
class AppText {
  AppText._();

  static TextStyle display(double size, {Color color = AppColors.chalk, double letterSpacing = 0.6, FontWeight weight = FontWeight.w600, double? height}) {
    return GoogleFonts.oswald(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle mono(double size, {Color color = AppColors.chalk, FontWeight weight = FontWeight.w700}) {
    return GoogleFonts.spaceMono(fontSize: size, fontWeight: weight, color: color);
  }

  static TextStyle body(double size, {Color color = AppColors.chalk, FontWeight weight = FontWeight.w400, double? height}) {
    return GoogleFonts.inter(fontSize: size, fontWeight: weight, color: color, height: height);
  }

  /// Petit libellé en capitales espacées (sections, métadonnées).
  static TextStyle overline({Color color = AppColors.steel}) {
    return GoogleFonts.oswald(
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 1.6,
      color: color,
    );
  }
}

class AppTheme {
  AppTheme._();

  static const double radius = 16;
  static const double radiusSmall = 12;

  static ThemeData dark() {
    final ColorScheme scheme = const ColorScheme.dark(
      primary: AppColors.red,
      onPrimary: AppColors.chalk,
      secondary: AppColors.blue,
      onSecondary: AppColors.chalk,
      tertiary: AppColors.yellow,
      surface: AppColors.surface,
      onSurface: AppColors.chalk,
      error: AppColors.red,
      onError: AppColors.chalk,
      outline: AppColors.border,
    );

    final TextTheme base = GoogleFonts.interTextTheme(ThemeData.dark().textTheme).apply(
      bodyColor: AppColors.chalk,
      displayColor: AppColors.chalk,
    );

    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.ink,
      canvasColor: AppColors.ink,
      textTheme: base,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.ink,
        foregroundColor: AppColors.chalk,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppText.display(20),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceAlt,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: border(AppColors.border),
        enabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.blueText, 1.6),
        errorBorder: border(AppColors.red),
        focusedErrorBorder: border(AppColors.red, 1.6),
        labelStyle: AppText.body(14, color: AppColors.steel),
        floatingLabelStyle: AppText.body(13, color: AppColors.blueText, weight: FontWeight.w500),
        hintStyle: AppText.body(14, color: AppColors.steel.o(0.7)),
        helperStyle: AppText.body(12, color: AppColors.steel),
        errorStyle: AppText.body(12, color: AppColors.red),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.red,
          foregroundColor: AppColors.chalk,
          disabledBackgroundColor: AppColors.surfaceAlt,
          disabledForegroundColor: AppColors.steel,
          minimumSize: const Size(64, 54),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSmall)),
          textStyle: AppText.display(16, letterSpacing: 1),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.chalk,
          minimumSize: const Size(64, 54),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSmall)),
          textStyle: AppText.display(16, letterSpacing: 1),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.blueText,
          minimumSize: const Size(48, 44),
          textStyle: AppText.body(14, weight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.chalk,
          minimumSize: const Size(44, 44),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceAlt,
        contentTextStyle: AppText.body(14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        modalBackgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.border,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.red.o(0.18),
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((Set<WidgetState> states) {
          final bool selected = states.contains(WidgetState.selected);
          return AppText.display(12, color: selected ? AppColors.chalk : AppColors.steel, letterSpacing: 0.8, weight: FontWeight.w500);
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((Set<WidgetState> states) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? AppColors.red : AppColors.steel, size: 24);
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.red.o(0.18),
        selectedIconTheme: const IconThemeData(color: AppColors.red),
        unselectedIconTheme: const IconThemeData(color: AppColors.steel),
        selectedLabelTextStyle: AppText.display(12, letterSpacing: 0.8),
        unselectedLabelTextStyle: AppText.display(12, color: AppColors.steel, letterSpacing: 0.8),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceAlt,
        selectedColor: AppColors.red.o(0.2),
        side: const BorderSide(color: AppColors.border),
        labelStyle: AppText.body(13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.red,
        linearTrackColor: AppColors.surfaceAlt,
        circularTrackColor: AppColors.surfaceAlt,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((Set<WidgetState> s) => s.contains(WidgetState.selected) ? AppColors.chalk : AppColors.steel),
        trackColor: WidgetStateProperty.resolveWith<Color>((Set<WidgetState> s) => s.contains(WidgetState.selected) ? AppColors.green : AppColors.surfaceAlt),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color>((Set<WidgetState> s) => s.contains(WidgetState.selected) ? AppColors.red : Colors.transparent),
        checkColor: WidgetStatePropertyAll<Color>(AppColors.chalk),
        side: const BorderSide(color: AppColors.steel, width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      listTileTheme: const ListTileThemeData(iconColor: AppColors.steel, textColor: AppColors.chalk),
    );
  }
}
