import 'package:flutter/material.dart';

import 'page_transitions.dart';
import 'tokens.dart';

// Monta o tema do app
ThemeData buildVellumTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: VellumColors.ink,
    onPrimary: VellumColors.page,
    secondary: VellumColors.vermillion,
    onSecondary: VellumColors.page,
    error: VellumColors.vermillion,
    onError: VellumColors.page,
    surface: VellumColors.page,
    onSurface: VellumColors.ink,
  );

  const textTheme = TextTheme(
    displayLarge: VellumType.cover,
    headlineMedium: VellumType.title,
    titleMedium: VellumType.subtitle,
    bodyLarge: VellumType.body,
    bodyMedium: VellumType.small,
    labelSmall: VellumType.section,
    labelMedium: VellumType.data,
  );

  const sharp = RoundedRectangleBorder(borderRadius: BorderRadius.zero);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: VellumColors.page,
    canvasColor: VellumColors.page,
    textTheme: textTheme,
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: vellumPageTransitions,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: VellumColors.ink, size: 20),
      titleTextStyle: VellumType.title,
    ),
    dividerTheme: DividerThemeData(
      color: VellumColors.sepia.withValues(alpha: 0.35),
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: false,
      isDense: true,
      contentPadding: EdgeInsets.only(top: 6, bottom: 10),
      labelStyle: VellumType.section,
      floatingLabelStyle: TextStyle(
        fontFamily: VellumFonts.utility,
        fontSize: 11,
        letterSpacing: 1.6,
        color: VellumColors.ink,
      ),
      hintStyle: TextStyle(
        fontFamily: VellumFonts.body,
        fontSize: 16,
        color: Color(0x998A6E4B),
      ),
      errorStyle: TextStyle(
        fontFamily: VellumFonts.utility,
        fontSize: 11,
        letterSpacing: 1.2,
        color: VellumColors.vermillion,
      ),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: Color(0x668A6E4B), width: 1),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: VellumColors.ink, width: 1.6),
      ),
      errorBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: VellumColors.vermillion, width: 1),
      ),
      focusedErrorBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: VellumColors.vermillion, width: 1.6),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(sharp),
        side: const WidgetStatePropertyAll(
          BorderSide(color: VellumColors.ink, width: 1),
        ),
        foregroundColor: const WidgetStatePropertyAll(VellumColors.ink),
        backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: VellumFonts.utility,
            fontSize: 12,
            letterSpacing: 1.6,
            fontWeight: FontWeight.w500,
          ),
        ),
        overlayColor: WidgetStatePropertyAll(
          VellumColors.ink.withValues(alpha: 0.06),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(sharp),
        backgroundColor: const WidgetStatePropertyAll(VellumColors.ink),
        foregroundColor: const WidgetStatePropertyAll(VellumColors.page),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: VellumFonts.utility,
            fontSize: 12,
            letterSpacing: 1.6,
            fontWeight: FontWeight.w500,
          ),
        ),
        overlayColor: WidgetStatePropertyAll(
          VellumColors.page.withValues(alpha: 0.12),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(sharp),
        foregroundColor: const WidgetStatePropertyAll(VellumColors.ink),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: VellumFonts.utility,
            fontSize: 12,
            letterSpacing: 1.4,
          ),
        ),
        overlayColor: WidgetStatePropertyAll(
          VellumColors.ink.withValues(alpha: 0.06),
        ),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: VellumColors.page,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: VellumColors.sepia, width: 1),
      ),
      titleTextStyle: VellumType.title,
      contentTextStyle: VellumType.body,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: VellumColors.ink,
      contentTextStyle: const TextStyle(
        fontFamily: VellumFonts.body,
        fontSize: 14,
        color: VellumColors.page,
      ),
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: VellumColors.ink,
    ),
  );
}
