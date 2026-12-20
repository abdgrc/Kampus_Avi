import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/entities/quest_task.dart';

/// Retro karanlık gizem RPG renk paleti ("Protokol: Sessiz Kampüs").
abstract final class PixelColors {
  static const Color bgDark = Color(0xFF0D1117);
  static const Color surface = Color(0xFF161B22);
  static const Color dialogueWhite = Color(0xFFFFFFFF);
  static const Color dialogueBorder = Color(0xFF000000);
  static const Color dialogueText = Color(0xFF111111);

  static const Color locked = Color(0xFF6E7681);
  static const Color ready = Color(0xFF3FB950);
  static const Color inProgress = Color(0xFFD29922);
  static const Color completed = Color(0xFF58A6FF);
  static const Color error = Color(0xFFF85149);

  static const Color borderMuted = Color(0xFF30363D);
  static const Color textPrimary = Color(0xFFE6EDF3);
  static const Color textSecondary = Color(0xFF8B949E);

  /// Görev yaşam döngüsü durumuna karşılık gelen standart piksel durum rengini döndürür.
  static Color forStatus(TaskStatus status) {
    switch (status) {
      case TaskStatus.locked:
        return locked;
      case TaskStatus.ready:
        return ready;
      case TaskStatus.inProgress:
        return inProgress;
      case TaskStatus.completed:
        return completed;
    }
  }
}

/// 16-bit karanlık gizem RPG uygulama teması ve piksel kenarlık yardımcıları.
abstract final class PixelTheme {
  /// Keskin köşeli (BorderRadius.zero) ve kalın çerçeveli karanlık tema üretir.
  static ThemeData darkTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    final pixelTextTheme = _buildTextTheme(base.textTheme);

    return base.copyWith(
      scaffoldBackgroundColor: PixelColors.bgDark,
      canvasColor: PixelColors.bgDark,
      colorScheme: const ColorScheme.dark(
        primary: PixelColors.ready,
        onPrimary: PixelColors.dialogueBorder,
        secondary: PixelColors.completed,
        onSecondary: PixelColors.dialogueBorder,
        tertiary: PixelColors.inProgress,
        surface: PixelColors.surface,
        onSurface: PixelColors.textPrimary,
        error: PixelColors.error,
        onError: PixelColors.dialogueWhite,
        outline: PixelColors.borderMuted,
      ),
      textTheme: pixelTextTheme,
      primaryTextTheme: pixelTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: PixelColors.surface,
        foregroundColor: PixelColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        shape: const Border(
          bottom: BorderSide(color: PixelColors.borderMuted, width: 2),
        ),
        titleTextStyle: pixelTextTheme.titleLarge?.copyWith(
          color: PixelColors.textPrimary,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
        ),
      ),
      cardTheme: const CardThemeData(
        color: PixelColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: PixelColors.borderMuted, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: PixelColors.ready,
          foregroundColor: PixelColors.dialogueBorder,
          disabledBackgroundColor: PixelColors.surface,
          disabledForegroundColor: PixelColors.locked,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: PixelColors.dialogueBorder, width: 2),
          ),
          textStyle: GoogleFonts.pixelifySans(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.6,
          ).copyWith(fontFamilyFallback: const ['monospace']),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: PixelColors.textPrimary,
          disabledForegroundColor: PixelColors.locked,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          side: const BorderSide(color: PixelColors.borderMuted, width: 2),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
          textStyle: GoogleFonts.pixelifySans(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ).copyWith(fontFamilyFallback: const ['monospace']),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: PixelColors.completed,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
          textStyle: GoogleFonts.pixelifySans(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ).copyWith(fontFamilyFallback: const ['monospace']),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PixelColors.bgDark,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: pixelTextTheme.bodyMedium?.copyWith(
          color: PixelColors.locked,
        ),
        labelStyle: pixelTextTheme.bodyMedium?.copyWith(
          color: PixelColors.textSecondary,
        ),
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: PixelColors.borderMuted, width: 2),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: PixelColors.borderMuted, width: 2),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: PixelColors.ready, width: 2.5),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: PixelColors.error, width: 2.5),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: PixelColors.error, width: 2.5),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: PixelColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: PixelColors.dialogueWhite, width: 2),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: PixelColors.surface,
        contentTextStyle: pixelTextTheme.bodyMedium?.copyWith(
          color: PixelColors.textPrimary,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: PixelColors.completed, width: 2),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: const DividerThemeData(
        color: PixelColors.borderMuted,
        thickness: 2,
        space: 1,
      ),
    );
  }

  /// Retro piksel çerçeveli konteyner dekorasyonu (gölgeli 16-bit panel stili).
  static BoxDecoration pixelPanelDecoration({
    Color backgroundColor = PixelColors.surface,
    Color borderColor = PixelColors.borderMuted,
    double borderWidth = 2,
    bool hardShadow = true,
  }) {
    return BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.zero,
      border: Border.all(color: borderColor, width: borderWidth),
      boxShadow: hardShadow
          ? const [
              BoxShadow(
                color: PixelColors.dialogueBorder,
                offset: Offset(4, 4),
                blurRadius: 0,
              ),
            ]
          : null,
    );
  }

  static TextTheme _buildTextTheme(TextTheme base) {
    final googleTheme = GoogleFonts.pixelifySansTextTheme(base);

    TextStyle? applyFallback(TextStyle? style, Color color) {
      return style?.copyWith(
        color: color,
        fontFamilyFallback: const ['monospace'],
      );
    }

    return googleTheme.copyWith(
      displayLarge: applyFallback(googleTheme.displayLarge, PixelColors.textPrimary),
      displayMedium: applyFallback(googleTheme.displayMedium, PixelColors.textPrimary),
      displaySmall: applyFallback(googleTheme.displaySmall, PixelColors.textPrimary),
      headlineLarge: applyFallback(googleTheme.headlineLarge, PixelColors.textPrimary),
      headlineMedium: applyFallback(googleTheme.headlineMedium, PixelColors.textPrimary),
      headlineSmall: applyFallback(googleTheme.headlineSmall, PixelColors.textPrimary),
      titleLarge: applyFallback(googleTheme.titleLarge, PixelColors.textPrimary),
      titleMedium: applyFallback(googleTheme.titleMedium, PixelColors.textPrimary),
      titleSmall: applyFallback(googleTheme.titleSmall, PixelColors.textPrimary),
      bodyLarge: applyFallback(googleTheme.bodyLarge, PixelColors.textPrimary),
      bodyMedium: applyFallback(googleTheme.bodyMedium, PixelColors.textPrimary),
      bodySmall: applyFallback(googleTheme.bodySmall, PixelColors.textSecondary),
      labelLarge: applyFallback(googleTheme.labelLarge, PixelColors.textPrimary),
      labelMedium: applyFallback(googleTheme.labelMedium, PixelColors.textSecondary),
      labelSmall: applyFallback(googleTheme.labelSmall, PixelColors.textSecondary),
    );
  }
}
