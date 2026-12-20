// FUEGO · LA LIGA — Fase 1 · port 1:1 del canon FUEGO-v37.19.html
// Tokens de diseño — valores EXACTOS de :root (líneas 553-611 del canon).
import 'package:flutter/material.dart';
import '../../theme/fuego_tokens.dart';

class F {
  // ── Base OLED (casa FUEGO) ──
  static const bg = Color(0xFF0B0B0B);
  static const elev1 = Color(0xFF141414);
  static const elev2 = Color(0xFF1A1A1A);
  static const elev3 = Color(0xFF222222);

  // ── Familia ámbar (4 capas de la llama) ──
  static const amberDeep = FColors.flame;
  static const amber = FColors.ember;
  static const gold = FColors.gold;
  static const cream = Color(0xFFFFF3D9);
  static const orange = FColors.flame; // --orange == amber-deep en el canon

  // ── Texto ──
  static const textHi = Color(0xFFFFF3D9);
  static const textMid = Color(0xFFC9C2B4);
  static const textLow = Color(0xFF8A8579);
  static const textDim = Color(0xFF6E695C);

  // ── Glass (tier-sol: valores calientes) ──
  static const glass = Color(0x14FFF4D9); // rgba(255,244,217,0.075)
  static const glassStrong = Color(0x20FFF4D9); // 0.125
  // v17: con-aire (goldAt no puede ser const) → getter, el patrón
  // de FColors para toda la paleta viva.
  static Color get glassBorder => FColors.goldAt(0.22); // rgba(255,209,102,0.22)
  static Color get glassBorderStrong => FColors.goldAt(0.42); // 0.42

  // ── Semántico ──
  static const risk = Color(0xFFFF5A3C);
  static const win = Color(0xFF3FD97E);

  // ── Metales de podio ──
  static const oroA = Color(0xFFFFE9B8);
  static const oroB = FColors.gold;
  static const oroC = Color(0xFFC9932A);
  static const plataA = Color(0xFFF4F6F8);
  static const plataB = Color(0xFFC7CCD4);
  static const plataC = Color(0xFF8E97A3);
  static const bronceA = Color(0xFFF0C08A);
  static const bronceB = Color(0xFFC98A4B);
  static const bronceC = Color(0xFF8A5426);

  // ── Tipos (Sora = voz de la casa · Bebas = fanfarria · Anton = marcador) ──
  static const fontDisplay = 'Bebas Neue';
  static const fontNum = 'Anton';
  static const fontUi = 'Inter';
  static const fontData = 'Sora';
  static const fontMono = 'JetBrains Mono';

  // ── Geometría ──
  static const radiusCard = 12.0;
  static const radiusChip = 999.0;
  // v4.2 · el TELÉFONO del canon es 393×851 TOTAL; la PANTALLA (.screen,
  // lo que mide .theScreen) es 371×829 — el canvas de la app.
  static const phoneW = 393.0;
  static const phoneH = 851.0;
  static const screenW = 371.0;
  static const screenH = 829.0;
}

// Colores puntuales usados por componentes concretos (extraídos del CSS).
class CX {
  static const duCardBg = Color(0xFF101013);
  static const paFacts = Color(0xFF8A8A90);
  static const paFactsDim = Color(0xFF5F5F66);
  static const paVerdict = Color(0xFFEDEDEE);
  static const hotRed = Color(0xFFFF6A55);
  static const metaBg = Color(0xFFA59C87); // .lg-title .meta
  static const chipYouInk = Color(0xFF241300);
  static const stickyGlass1 = Color(0xCC362A18); // rgba(54,42,24,0.74)
  static const stickyGlass2 = Color(0xAD241C10); // rgba(36,28,16,0.68)
  static const dangerRk = Color(0xFFB07564);
}
