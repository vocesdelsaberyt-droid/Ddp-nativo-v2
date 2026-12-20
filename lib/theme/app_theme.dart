// lib/theme/app_theme.dart
// ═════════════════════════════════════════════════════════════════════
// v6.4.0 «LA PIEL» — EL TEMA REAL.
//
// La versión anterior definía 6 colores y 5 estilos de texto que
// NINGUNA pantalla consultaba (0 usos de Theme.of en 22.000 líneas):
// el tema era nominal. Esta versión tema los COMPONENTES: cada
// diálogo, snackbar, bottom sheet, botón e input de la app hereda
// la misma piel sin tocar una sola pantalla.
//
// Doctrina visual (la casa monócroma + el fuego como único acento):
//   · Diálogos: superficie #161616, radio 14, hairline de borde.
//   · Snackbars: flotantes, superficieAlt, radio 12 — nada de
//     barras pegadas abajo con sombras duras.
//   · Botones primarios: ÉMBAR sólido con tinta oscura (el único
//     lugar donde el fuego se vuelve táctil).
//   · Inputs: subrayado hairline que se enciende en ámbar al foco.
//   · Todo lo demás respira en la paleta de FColors.
//
// Lugar: lib/theme/app_theme.dart
// ═════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import 'fuego_tokens.dart';

export 'fuego_tokens.dart';

class AppTheme {
  // La casa habla Sora de principio a fin (directiva de marca del
  // Director, v4.8.0). Los números monumentales siguen siendo
  // BebasNeue como acento display donde la pantalla lo pida.
  static const String _font = 'Sora';

  static ThemeData get dark {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: _font,
      scaffoldBackgroundColor: FColors.bg,
      colorScheme:       ColorScheme.dark(
        surface: FColors.surface,
        onSurface: FColors.ink,
        primary: FColors.ember,
        onPrimary: FColors.bg,
        secondary: FColors.ink2,
        onSecondary: FColors.bg,
        tertiary: FColors.ink3,
        error: FColors.ash,
        onError: FColors.bg,
        outline: FColors.border,
        outlineVariant: FColors.hairline,
        surfaceContainerHighest: FColors.surfaceAlt,
      ),
      splashFactory: InkSparkle.splashFactory,
      splashColor: FColors.ember.withOpacity(0.05),
      highlightColor: FColors.ember.withOpacity(0.04),
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );

    return base.copyWith(
      // ── LA VOZ TIPOGRÁFICA (los 10 roles de FT sobre Material) ──
      textTheme:       TextTheme(
        // El reloj.
        displayLarge: FT.display,
        // La cifra de ceremonia.
        displayMedium: FT.hero,
        // Encabezado grande de sección.
        displaySmall: TextStyle(
          fontFamily: _font,
          fontSize: 24,
          fontWeight: FontWeight.w300,
          letterSpacing: -0.5,
          color: FColors.ink,
        ),
        // Título de pantalla.
        headlineMedium: FT.title,
        // Título de tarjeta.
        titleLarge: FT.titleSm,
        // Subtítulo denso.
        titleMedium: TextStyle(
          fontFamily: _font,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.15,
          color: FColors.ink,
        ),
        titleSmall: TextStyle(
          fontFamily: _font,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.2,
          color: FColors.ink,
        ),
        // Cuerpo generoso.
        bodyLarge: TextStyle(
          fontFamily: _font,
          fontSize: 15,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.15,
          height: 1.5,
          color: FColors.ink,
        ),
        // El cuerpo de la casa.
        bodyMedium: FT.body,
        bodySmall: FT.caption,
        // Botones y acciones.
        labelLarge: TextStyle(
          fontFamily: _font,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
          color: FColors.pearl,
        ),
        labelMedium: TextStyle(
          fontFamily: _font,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.5,
          color: FColors.ink2,
        ),
        labelSmall: FT.micro,
      ).apply(
        fontFamily: _font,
        bodyColor: FColors.ink,
        displayColor: FColors.ink,
      ),

      // ── ICONOGRAFÍA ──
      iconTheme:       IconThemeData(color: FColors.ink2, size: 22),
      primaryIconTheme:       IconThemeData(color: FColors.ember, size: 22),

      // ── APP BAR: transparente sobre la casa, sin sombras ──
      appBarTheme:       AppBarTheme(
        backgroundColor: FColors.bg,
        foregroundColor: FColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: FT.title,
      ),

      // ── DIÁLOGOS: la carta formal de la casa ──
      dialogTheme:       DialogThemeData(
        backgroundColor: FColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(FR.r14)),
          side: BorderSide(color: FColors.hairline, width: 0.5),
        ),
        titleTextStyle: TextStyle(
          fontFamily: _font,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
          color: FColors.ink,
        ),
        contentTextStyle: FT.bodyDim,
        actionsPadding: EdgeInsets.symmetric(horizontal: FS.s8, vertical: FS.s12),
      ),

      // ── SNACKBARS: susurros flotantes, no megáfonos ──
      snackBarTheme:       SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: FColors.surfaceAlt,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(FR.r12)),
          side: BorderSide(color: FColors.hairline, width: 0.5),
        ),
        contentTextStyle: TextStyle(
          fontFamily: _font,
          fontSize: 13,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.2,
          color: FColors.ink,
        ),
        actionTextColor: FColors.ember,
        insetPadding: EdgeInsets.symmetric(horizontal: FS.s24, vertical: FS.s12),
      ),

      // ── BOTTOM SHEETS: llegan suaves, se van solos ──
      bottomSheetTheme:       BottomSheetThemeData(
        backgroundColor: FColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalBackgroundColor: FColors.surface,
        modalElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(FR.r16)),
        ),
        dragHandleColor: FColors.ink3,
        dragHandleSize: Size(36, 3),
        modalBarrierColor: Color(0xD90B0B0B),
      ),

      // ── BOTONES: el fuego solo se toca donde importa ──
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FColors.ember,
          foregroundColor: FColors.bg,
          disabledBackgroundColor: FColors.surfaceAlt,
          disabledForegroundColor: FColors.ink3,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: FS.s24, vertical: FS.s16),
          minimumSize: const Size(64, 52),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(FR.r12)),
          ),
          textStyle: const TextStyle(
            fontFamily: _font,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: FColors.pearl,
          padding: const EdgeInsets.symmetric(horizontal: FS.s12, vertical: FS.s8),
          minimumSize: const Size(48, 44),
          textStyle: const TextStyle(
            fontFamily: _font,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: FColors.ink,
          side:       BorderSide(color: FColors.border, width: 0.5),
          padding: const EdgeInsets.symmetric(horizontal: FS.s20, vertical: FS.s16),
          minimumSize: const Size(64, 52),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(FR.r12)),
          ),
          textStyle: const TextStyle(
            fontFamily: _font,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: FColors.ink2,
          minimumSize: const Size(48, 48),
          iconSize: 22,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(FR.r12)),
          ),
        ),
      ),

      // ── LISTAS: filas que respiran a 48 ──
      listTileTheme:       ListTileThemeData(
        iconColor: FColors.ink2,
        textColor: FColors.ink,
        contentPadding: EdgeInsets.symmetric(horizontal: FS.s24),
        minLeadingWidth: FS.s24,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(FR.r8)),
        ),
        titleTextStyle: FT.titleSm,
        subtitleTextStyle: FT.bodyDim,
      ),

      // ── INPUTS: subrayado quieto, foco ámbar ──
      inputDecorationTheme: InputDecorationTheme(
        hintStyle:       TextStyle(
          fontFamily: _font,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.2,
          color: FColors.ink3,
        ),
        labelStyle:       TextStyle(
          fontFamily: _font,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: FColors.ink2,
        ),
        floatingLabelStyle:       TextStyle(
          fontFamily: _font,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.5,
          color: FColors.ember,
        ),
        errorStyle:       TextStyle(
          fontFamily: _font,
          fontSize: 11,
          fontWeight: FontWeight.w400,
          color: FColors.ash,
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: FS.s12),
        isDense: true,
        enabledBorder:       UnderlineInputBorder(
          borderSide: BorderSide(color: FColors.hairline, width: 0.5),
        ),
        focusedBorder:       UnderlineInputBorder(
          borderSide: BorderSide(color: FColors.ember, width: 0.5),
        ),
        errorBorder:       UnderlineInputBorder(
          borderSide: BorderSide(color: FColors.ash, width: 0.5),
        ),
        focusedErrorBorder:       UnderlineInputBorder(
          borderSide: BorderSide(color: FColors.ash, width: 1),
        ),
      ),

      // ── LÍNEAS Y TABLAS ──
      dividerTheme:       DividerThemeData(
        color: FColors.hairline,
        thickness: 0.5,
        space: 0.5,
      ),

      // ── MENÚS EMERGENTES ──
      popupMenuTheme:       PopupMenuThemeData(
        color: FColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: Color(0xF00B0B0B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(FR.r12)),
          side: BorderSide(color: FColors.hairline, width: 0.5),
        ),
        textStyle: FT.bodyDim,
        position: PopupMenuPosition.under,
      ),

      // ── SWITCHES Y CONTROLES: el ámbar como estado ──
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return FColors.bg;
          return FColors.ink2;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return FColors.ember;
          return FColors.surfaceAlt;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return FColors.ember;
          return FColors.border;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return FColors.ember;
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return FColors.bg;
          return FColors.ink3;
        }),
        side:       BorderSide(color: FColors.border, width: 1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FR.r2),
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return FColors.ember;
          return FColors.ink3;
        }),
      ),

      // ── PROGRESO: el fuego avanza ──
      progressIndicatorTheme:       ProgressIndicatorThemeData(
        color: FColors.ember,
        linearTrackColor: FColors.surfaceAlt,
        circularTrackColor: FColors.surfaceAlt,
      ),

      // ── SELECCIÓN DE TEXTO: cursor ámbar ──
      textSelectionTheme:       TextSelectionThemeData(
        cursorColor: FColors.ember,
        selectionColor: FColors.emberAt(0.2),
        selectionHandleColor: FColors.ember,
      ),

      // ── TABS: sin TabBar en la app — el tema no declara lo que no
      // se usa (cero superficie de versiones). ──

      // ── TOOLBAR DE SELECCIÓN / OTROS ──
      tooltipTheme:       TooltipThemeData(
        decoration: BoxDecoration(
          color: FColors.surfaceAlt,
          borderRadius: BorderRadius.all(Radius.circular(FR.r6)),
          border: Border.fromBorderSide(
            BorderSide(color: FColors.hairline, width: 0.5),
          ),
        ),
        textStyle: FT.caption,
        padding: EdgeInsets.symmetric(horizontal: FS.s12, vertical: FS.s8),
      ),
    );
  }
}
