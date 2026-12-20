// SVGs del canon — cadenas EXACTAS (defs compartidos + iconos + coronas + medalla).
// Se renderizan con flutter_svg a los mismos tamaños px que el HTML.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/widgets.dart';

/// defs compartidos — se prefijan a cada SVG que use url(#...)
const kDefs = '''
<defs>
<linearGradient id="gAmber" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFD166"/><stop offset=".55" stop-color="#FFB53D"/><stop offset="1" stop-color="#FF8A1F"/></linearGradient>
<linearGradient id="gCore" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF3D9"/><stop offset=".7" stop-color="#FFD166"/></linearGradient>
<linearGradient id="gStar" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFD166"/><stop offset=".55" stop-color="#FFB53D"/><stop offset="1" stop-color="#FF8A1F"/></linearGradient>
<linearGradient id="gT1" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F0C08A"/><stop offset=".55" stop-color="#C98A4B"/><stop offset="1" stop-color="#8A5426"/></linearGradient>
<linearGradient id="gT2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFD166"/><stop offset=".55" stop-color="#FFB53D"/><stop offset="1" stop-color="#FF8A1F"/></linearGradient>
<linearGradient id="gT3" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF3D9"/><stop offset=".6" stop-color="#FFD166"/><stop offset="1" stop-color="#FFB53D"/></linearGradient>
<linearGradient id="gT4" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset=".55" stop-color="#FFF3D9"/><stop offset="1" stop-color="#FFD166"/></linearGradient>
<linearGradient id="gT5" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset=".45" stop-color="#FFF8E8"/><stop offset="1" stop-color="#FFE9B8"/></linearGradient>
<linearGradient id="gOro" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE9B8"/><stop offset=".5" stop-color="#FFD166"/><stop offset="1" stop-color="#C9932A"/></linearGradient>
<linearGradient id="gPlata" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F4F6F8"/><stop offset=".5" stop-color="#C7CCD4"/><stop offset="1" stop-color="#8E97A3"/></linearGradient>
<linearGradient id="gBronce" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F0C08A"/><stop offset=".5" stop-color="#C98A4B"/><stop offset="1" stop-color="#8A5426"/></linearGradient>
<linearGradient id="gRibbon" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#E05127"/><stop offset=".55" stop-color="#C03A16"/><stop offset="1" stop-color="#8E2712"/></linearGradient>
<radialGradient id="gMolten" cx=".5" cy=".62" r=".68"><stop offset="0" stop-color="#FFF3D9"/><stop offset=".52" stop-color="#FFD166"/><stop offset="1" stop-color="#FF8A1F"/></radialGradient>
<linearGradient id="gMedFace" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF6DE"/><stop offset=".36" stop-color="#FFD166"/><stop offset=".7" stop-color="#E9A32F"/><stop offset="1" stop-color="#B9801F"/></linearGradient>
<radialGradient id="gMedFire" cx=".5" cy=".68" r=".62"><stop offset="0" stop-color="#FFF3D9"/><stop offset=".48" stop-color="#FFB53D"/><stop offset="1" stop-color="#FF8A1F"/></radialGradient>
</defs>''';

// ── LA LLAMA (marca de la casa) ──
const svgFlame24x28 = '<svg viewBox="0 0 24 28"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="url(#gAmber)"/><path d="M12 10.5C12 10.5 8.5 14.5 8.5 17.5a3.5 3.5 0 0 0 7 0C15.5 14.5 12 10.5 12 10.5Z" fill="url(#gCore)"/></svg>';

// llama de la tira (con gradiente elegible)
String svgFlameTira(String grad) => '<svg viewBox="0 0 24 28"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="url(#$grad)"/></svg>';

/// v1.7 · La llama de la tira con el gradiente PRE-DESATURADO — la MISMA
/// matemática del filtro CSS grayscale(g) brightness(b) del canon, horneada
/// en los stops. Sustituye al ColorFiltered (un saveLayer en GPU por llama,
/// SIEMPRE en pantalla) — pixel a pixel idéntico, a coste de pintar un path.
final _tiraFadedCache = <String, String>{};

String svgFlameTiraFaded(String grad, double gray, double bright) {
  final key = '$grad|$gray|$bright';
  return _tiraFadedCache.putIfAbsent(key, () {
    final open = kDefs.indexOf('<linearGradient id="$grad"');
    if (open < 0) return svgFlameTira(grad);
    final close = kDefs.indexOf('</linearGradient>', open);
    final src = kDefs.substring(open, close);
    final stops =
        RegExp(r'<stop offset="([^"]+)" stop-color="#([0-9A-Fa-f]{6})"\s*/>')
            .allMatches(src)
            .map((m) => (m.group(1)!, m.group(2)!))
            .toList();
    if (stops.isEmpty) return svgFlameTira(grad);
    final buf = StringBuffer();
    for (final (off, hex) in stops) {
      final r = int.parse(hex.substring(0, 2), radix: 16);
      final g = int.parse(hex.substring(2, 4), radix: 16);
      final b = int.parse(hex.substring(4, 6), radix: 16);
      // CSS grayscale: luma ITU-R BT.709 → luma·gray + c·(1−gray), ×bright
      final luma = .2126 * r + .7152 * g + .0722 * b;
      int c(double v) => (v * bright).round().clamp(0, 255);
      final out = [
        c(luma * gray + r * (1 - gray)),
        c(luma * gray + g * (1 - gray)),
        c(luma * gray + b * (1 - gray)),
      ].map((v) => v.toRadixString(16).padLeft(2, '0').toUpperCase()).join();
      buf.write('<stop offset="$off" stop-color="#$out"/>');
    }
    final id = 'f$grad${(gray * 100).round()}${(bright * 100).round()}';
    return '<svg viewBox="0 0 24 28"><defs><linearGradient id="$id" x1="0" y1="0" x2="0" y2="1">$buf</linearGradient></defs>'
        '<path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="url(#$id)"/></svg>';
  });
}


const svgFlameSlot = '<svg viewBox="0 0 24 28"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linejoin="round"/></svg>';
const svgChevUp = '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M12 4l8 9h-5v9h-6v-9H4l8-9z"/></svg>';
const svgChevDown = '<svg viewBox="0 0 24 24" fill="currentColor" style="transform:rotate(180deg)"><path d="M12 4l8 9h-5v9h-6v-9H4l8-9z"/></svg>';
const svgChevDownPlain = '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M12 20l-8-9h5v-9h6v9h5l-8 9z"/></svg>';
const svgClock = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2.5" stroke-linecap="round"/></svg>';
const svgSwords = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M3.5 3.5 20.5 20.5"/><path d="M20.5 3.5 3.5 20.5"/><path d="M3.5 3.5h4M3.5 3.5v4"/><path d="M20.5 3.5h-4M20.5 3.5v4"/></svg>';
const svgWarFlag = '<svg viewBox="0 0 24 24" fill="none"><path d="M5 21V4" stroke="currentColor" stroke-width="2" stroke-linecap="round"/><path d="M5 5h13l-3.5 4L18 13H5" fill="#FFD166" stroke="#C9932A" stroke-width="1.2" stroke-linejoin="round"/></svg>';
const svgArrowUpSmall = '<svg viewBox="0 0 24 24" fill="#FFD166"><path d="M12 3l8 9h-5v9h-6v-9H4l8-9z"/></svg>';

// ── statusbar ──
const svgSbSignal = '<svg viewBox="0 0 17 11" fill="#FFF3D9"><rect x="0" y="7" width="3" height="4" rx="1"/><rect x="4.5" y="5" width="3" height="6" rx="1"/><rect x="9" y="2.5" width="3" height="8.5" rx="1"/><rect x="13.5" y="0" width="3" height="11" rx="1"/></svg>';
const svgSbWifi = '<svg viewBox="0 0 15 11" fill="none" stroke="#FFF3D9" stroke-width="1.4" stroke-linecap="round"><path d="M1.5 9.5C3 7.8 5.2 6.8 7.5 6.8s4.5 1 6 2.7"/><path d="M4 7C5 5.9 6.2 5.3 7.5 5.3S10 5.9 11 7"/><circle cx="7.5" cy="9.4" r=".9" fill="#FFF3D9" stroke="none"/></svg>';
const svgSbBattery = '<svg viewBox="0 0 24 12"><rect x="0.5" y="0.5" width="19" height="11" rx="3.5" fill="none" stroke="#FFF3D9" stroke-opacity=".5"/><rect x="2" y="2" width="13" height="8" rx="2" fill="#FFF3D9"/><path d="M21.5 4v4c1.1-.3 1.8-1 1.8-2s-.7-1.7-1.8-2z" fill="#FFF3D9" fill-opacity=".5"/></svg>';

// ── tabbar ──
const svgTabLiga = '<svg viewBox="0 0 24 28"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="currentColor"/></svg>';
const svgTabTribu = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><circle cx="9" cy="8.2" r="3.2"/><path d="M3.2 19.5c.6-3.4 2.9-5.2 5.8-5.2s5.2 1.8 5.8 5.2"/><path d="M15.3 5.3a3.2 3.2 0 1 1 1.5 6.1"/><path d="M17 13.5c2.3.5 3.8 2.3 4.1 4.8"/></svg>';
const svgTabEstilo = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M3 8l4 4 5-7 5 7 4-4v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8z"/></svg>';

// ── coronas ──
const svgCrownNew = '<svg viewBox="0 0 76 52"><defs><linearGradient id="gCnGold" x1="38" y1="5" x2="38" y2="33" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFE9B8"/><stop offset="0.45" stop-color="#FFD166"/><stop offset="1" stop-color="#C9932A"/></linearGradient><linearGradient id="gCnBand" x1="38" y1="29" x2="38" y2="49" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFE9B8"/><stop offset="0.3" stop-color="#FFD166"/><stop offset="1" stop-color="#C9932A"/></linearGradient><radialGradient id="gCnGem" cx="0.5" cy="0.42" r="0.65" fx="0.36" fy="0.3"><stop offset="0" stop-color="#FFF3D9"/><stop offset="0.5" stop-color="#FFD166"/><stop offset="1" stop-color="#C9932A"/></radialGradient><radialGradient id="gCnRuby" cx="0.5" cy="0.42" r="0.65" fx="0.36" fy="0.3"><stop offset="0" stop-color="#FFD9C9"/><stop offset="0.45" stop-color="#E8563F"/><stop offset="1" stop-color="#8A2B1F"/></radialGradient><radialGradient id="gCnPearl" cx="0.5" cy="0.4" r="0.62" fx="0.37" fy="0.28"><stop offset="0" stop-color="#FFF3D9"/><stop offset="0.55" stop-color="#FFE9B8"/><stop offset="1" stop-color="#FFD166"/></radialGradient></defs><path d="M15 32.5 Q10.2 23.5 9 14 L13 14 L23.5 31 L34.2 11.5 L41.8 11.5 L52.5 31 L63 14 L67 14 Q65.8 23.5 61 32.5 Z" fill="url(#gCnGold)" stroke="#8A5426" stroke-width="2" stroke-linejoin="round"/><path d="M16.5 30 Q38 26.5 59.5 30 Q62 30 62 32.5 L63.5 45 Q63.5 48 60 48 Q38 50.3 16 48 Q12.5 48 12.5 45 L14 32.5 Q14 30 16.5 30 Z" fill="url(#gCnBand)" stroke="#8A5426" stroke-width="2" stroke-linejoin="round"/><path d="M18.5 31.8 Q38 29.5 57.5 31.8" fill="none" stroke="#FFF3D9" stroke-width="2" stroke-linecap="round" opacity="0.85"/><path d="M14 26.5 Q12.3 21.5 11.3 17.3" fill="none" stroke="#FFF3D9" stroke-width="2" stroke-linecap="round" opacity="0.75"/><path d="M62 26.5 Q63.7 21.5 64.7 17.3" fill="none" stroke="#FFF3D9" stroke-width="2" stroke-linecap="round" opacity="0.75"/><circle cx="38" cy="7.5" r="6.5" fill="url(#gCnPearl)" stroke="#8A5426" stroke-width="2"/><circle cx="11" cy="10" r="4.5" fill="url(#gCnGem)" stroke="#8A5426" stroke-width="2"/><circle cx="65" cy="10" r="4.5" fill="url(#gCnGem)" stroke="#8A5426" stroke-width="2"/><circle cx="38" cy="38.8" r="5.6" fill="url(#gCnRuby)" stroke="#8A5426" stroke-width="2"/><circle cx="36.3" cy="36.9" r="1.5" fill="#FFF3D9" opacity="0.95"/><circle cx="25.5" cy="38.8" r="1.7" fill="#FFF3D9" opacity="0.9"/><circle cx="50.5" cy="38.8" r="1.7" fill="#FFF3D9" opacity="0.9"/></svg>';
const svgCrownClassic = '<svg viewBox="0 0 24 24" fill="none"><path d="M3 8l4 4 5-7 5 7 4-4v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8z" fill="url(#gOro)" stroke="#8A5426" stroke-width=".8" stroke-linejoin="round"/><circle cx="12" cy="7" r="1.7" fill="#FFF3D9"/></svg>';
const svgCrownBrasa = '<svg viewBox="0 0 76 52"><defs><linearGradient id="gBrGold" x1="38" y1="12" x2="38" y2="32" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFE9B8"/><stop offset="0.45" stop-color="#FFD166"/><stop offset="1" stop-color="#C9932A"/></linearGradient><linearGradient id="gBrBand" x1="38" y1="29" x2="38" y2="49" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFE9B8"/><stop offset="0.3" stop-color="#FFD166"/><stop offset="1" stop-color="#C9932A"/></linearGradient><radialGradient id="gBrGem" cx="0.5" cy="0.42" r="0.65" fx="0.36" fy="0.3"><stop offset="0" stop-color="#FFF3D9"/><stop offset="0.5" stop-color="#FFD166"/><stop offset="1" stop-color="#C9932A"/></radialGradient><radialGradient id="gBrRuby" cx="0.5" cy="0.42" r="0.65" fx="0.36" fy="0.3"><stop offset="0" stop-color="#FFD9C9"/><stop offset="0.45" stop-color="#E8563F"/><stop offset="1" stop-color="#8A2B1F"/></radialGradient><linearGradient id="gBrFlame" x1="38" y1="8" x2="38" y2="31" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFD166"/><stop offset="0.55" stop-color="#FFB53D"/><stop offset="1" stop-color="#FF8A1F"/></linearGradient><linearGradient id="gBrCore" x1="38" y1="16" x2="38" y2="30" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFFDF2"/><stop offset="0.55" stop-color="#FFF3D9"/><stop offset="1" stop-color="#FFD166"/></linearGradient></defs><path d="M13.5 31.5 L10.6 16.5 L15.8 19.2 L21 30 Z" fill="url(#gBrGold)" stroke="#8A5426" stroke-width="2" stroke-linejoin="round"/><path d="M62.5 31.5 L65.4 16.5 L60.2 19.2 L55 30 Z" fill="url(#gBrGold)" stroke="#8A5426" stroke-width="2" stroke-linejoin="round"/><g transform="translate(21.2,7.9) scale(1.4)"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="url(#gBrFlame)" stroke="#8A5426" stroke-width="1.1" stroke-linejoin="round"/><path d="M12 10.5C12 10.5 8.5 14.5 8.5 17.5a3.5 3.5 0 0 0 7 0C15.5 14.5 12 10.5 12 10.5Z" fill="url(#gBrCore)"/><path d="M9.2 8.1C8.6 9.6 8.2 11 8.3 12.6" fill="none" stroke="#FFF3D9" stroke-width="1.1" stroke-linecap="round" opacity=".7"/></g><path d="M16.5 30 Q38 26.5 59.5 30 Q62 30 62 32.5 L63.5 45 Q63.5 48 60 48 Q38 50.3 16 48 Q12.5 48 12.5 45 L14 32.5 Q14 30 16.5 30 Z" fill="url(#gBrBand)" stroke="#8A5426" stroke-width="2" stroke-linejoin="round"/><path d="M18.5 31.8 Q38 29.5 57.5 31.8" fill="none" stroke="#FFF3D9" stroke-width="2" stroke-linecap="round" opacity="0.85"/><circle cx="11" cy="15" r="3.8" fill="url(#gBrGem)" stroke="#8A5426" stroke-width="1.8"/><circle cx="65" cy="15" r="3.8" fill="url(#gBrGem)" stroke="#8A5426" stroke-width="1.8"/><circle cx="38" cy="38.8" r="5.2" fill="url(#gBrRuby)" stroke="#8A5426" stroke-width="2"/><circle cx="36.4" cy="36.9" r="1.4" fill="#FFF3D9" opacity="0.95"/><circle cx="26" cy="38.8" r="1.6" fill="#FFF3D9" opacity="0.9"/><circle cx="50" cy="38.8" r="1.6" fill="#FFF3D9" opacity="0.9"/></svg>';
const svgCrownImperial = '<svg viewBox="0 0 76 52"><defs><linearGradient id="gImGold" x1="38" y1="20" x2="38" y2="36" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFE9B8"/><stop offset="0.45" stop-color="#FFD166"/><stop offset="1" stop-color="#C9932A"/></linearGradient><linearGradient id="gImBand" x1="38" y1="33" x2="38" y2="49" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFE9B8"/><stop offset="0.3" stop-color="#FFD166"/><stop offset="1" stop-color="#C9932A"/></linearGradient><radialGradient id="gImGem" cx="0.5" cy="0.42" r="0.65" fx="0.36" fy="0.3"><stop offset="0" stop-color="#FFF3D9"/><stop offset="0.5" stop-color="#FFD166"/><stop offset="1" stop-color="#C9932A"/></radialGradient><radialGradient id="gImRuby" cx="0.5" cy="0.42" r="0.65" fx="0.36" fy="0.3"><stop offset="0" stop-color="#FFD9C9"/><stop offset="0.45" stop-color="#E8563F"/><stop offset="1" stop-color="#8A2B1F"/></radialGradient><radialGradient id="gImOrb" cx="0.42" cy="0.34" r="0.72" fx="0.36" fy="0.28"><stop offset="0" stop-color="#FFFDF2"/><stop offset="0.55" stop-color="#FFE9B8"/><stop offset="1" stop-color="#FFD166"/></radialGradient></defs><path d="M13.5 34.5 L10.6 21.5 L15.8 24 L20.8 33 Z" fill="url(#gImGold)" stroke="#8A5426" stroke-width="2" stroke-linejoin="round"/><path d="M62.5 34.5 L65.4 21.5 L60.2 24 L55.2 33 Z" fill="url(#gImGold)" stroke="#8A5426" stroke-width="2" stroke-linejoin="round"/><path d="M22.5 34.5 L20.8 27 L25.6 28.8 L28.6 33.5 Z" fill="url(#gImGold)" stroke="#8A5426" stroke-width="1.6" stroke-linejoin="round"/><path d="M53.5 34.5 L55.2 27 L50.4 28.8 L47.4 33.5 Z" fill="url(#gImGold)" stroke="#8A5426" stroke-width="1.6" stroke-linejoin="round"/><path d="M15.5 35 C17.5 20.5 26.5 11.5 38 9.8" fill="none" stroke="url(#gImGold)" stroke-width="4" stroke-linecap="round"/><path d="M15.5 35 C17.5 20.5 26.5 11.5 38 9.8" fill="none" stroke="#8A5426" stroke-width="1.4" stroke-linecap="round" opacity=".65"/><path d="M60.5 35 C58.5 20.5 49.5 11.5 38 9.8" fill="none" stroke="url(#gImGold)" stroke-width="4" stroke-linecap="round"/><path d="M60.5 35 C58.5 20.5 49.5 11.5 38 9.8" fill="none" stroke="#8A5426" stroke-width="1.4" stroke-linecap="round" opacity=".65"/><circle cx="38" cy="8.2" r="4.6" fill="url(#gImOrb)" stroke="#8A5426" stroke-width="1.8"/><ellipse cx="38" cy="8.2" rx="4.6" ry="1.7" fill="none" stroke="#8A5426" stroke-width="1" opacity=".55"/><path d="M34.6 6.4 C35.4 5.2 36.6 4.7 37.8 4.9" fill="none" stroke="#FFFDF2" stroke-width="1.2" stroke-linecap="round" opacity=".9"/><path d="M16.5 33.5 Q38 30.8 59.5 33.5 Q62 33.5 62 36 L63.5 45 Q63.5 48 60 48 Q38 50.3 16 48 Q12.5 48 12.5 45 L14 36 Q14 33.5 16.5 33.5 Z" fill="url(#gImBand)" stroke="#8A5426" stroke-width="2" stroke-linejoin="round"/><path d="M18.5 35.2 Q38 32.8 57.5 35.2" fill="none" stroke="#FFF3D9" stroke-width="2" stroke-linecap="round" opacity="0.85"/><circle cx="38" cy="40.8" r="4.6" fill="url(#gImRuby)" stroke="#8A5426" stroke-width="1.8"/><circle cx="36.6" cy="39.1" r="1.3" fill="#FFF3D9" opacity="0.95"/><circle cx="27" cy="40.8" r="1.9" fill="url(#gImGem)" stroke="#8A5426" stroke-width="1"/><circle cx="49" cy="40.8" r="1.9" fill="url(#gImGem)" stroke="#8A5426" stroke-width="1"/></svg>';

// ── LA MEDALLA DEL VOLCÁN (coinSVG del canon) ──
const _medalFlame = 'M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z';
const _medalCore = 'M12 10.5C12 10.5 8.5 14.5 8.5 17.5a3.5 3.5 0 0 0 7 0C15.5 14.5 12 10.5 12 10.5Z';
const _medalVena = 'M13.1 4.4C14.7 7.5 16 10.2 16 13.2C16 15.6 14.9 17.3 13.1 18.2';
const _medalTrf = 'translate(10 14.9) scale(.52) translate(-12 -13.5)';
const _ribL = 'M4.5 .5 L8.1 .5 L10 8.7 L7 8.7 Z';
const _ribR = 'M15.5 .5 L11.9 .5 L10 8.7 L13 8.7 Z';
const svgCoin = '''<svg viewBox="0 0 20 23"><g class="coin-sm">
<path d="$_ribL" fill="url(#gRibbon)" stroke="#5E1708" stroke-width=".4" stroke-linejoin="round"/>
<path d="$_ribR" fill="url(#gRibbon)" stroke="#5E1708" stroke-width=".4" stroke-linejoin="round"/>
<path d="M6.2 .9 L8.4 8.2" fill="none" stroke="#FFD166" stroke-width=".34" stroke-linecap="round" opacity=".8"/>
<path d="M13.8 .9 L11.6 8.2" fill="none" stroke="#FFD166" stroke-width=".34" stroke-linecap="round" opacity=".8"/>
<circle cx="10" cy="14.9" r="8.2" fill="#5C2F05"/>
<circle cx="10" cy="14.9" r="7.7" fill="url(#gOro)"/>
<circle cx="10" cy="14.9" r="7.7" fill="none" stroke="rgba(255,250,235,.55)" stroke-width=".38"/>
<circle cx="10" cy="14.9" r="6.5" fill="none" stroke="rgba(122,71,14,.5)" stroke-width=".5"/>
<path d="M3.4 17.6 A7 7 0 0 0 16.6 17.6" fill="none" stroke="rgba(74,38,6,.4)" stroke-width="1.6" stroke-linecap="round"/>
<path d="$_medalFlame" fill="#462806" transform="$_medalTrf"/>
<path d="$_medalFlame" fill="none" stroke="rgba(255,233,184,.55)" stroke-width=".5" transform="$_medalTrf"/>
<circle cx="12" cy="17" r="4.6" fill="url(#gMolten)" opacity=".45" transform="$_medalTrf"/>
<path d="$_medalVena" fill="none" stroke="#FFE9B8" stroke-width="1.3" stroke-linecap="round" opacity=".95" transform="$_medalTrf"/>
<path d="$_medalCore" fill="url(#gMolten)" transform="$_medalTrf"/>
<circle cx="12" cy="17.5" r=".7" fill="#FFF9E8" transform="$_medalTrf"/>
<ellipse cx="6.2" cy="9.4" rx="2.1" ry=".75" fill="#FFFFFF" opacity=".7" transform="rotate(-28 6.2 9.4)"/>
<circle cx="11.2" cy="9.8" r=".5" fill="#FFFFFF"/>
</g></svg>''';

// ── sello azul ──
const svgTickVe = '<svg viewBox="0 0 12 12" fill="none"><path d="M2.1 6.3 4.5 8.7 9.9 3.3" stroke="#FFFFFF" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"/></svg>';
const svgSpark = '<svg width="7" height="7" viewBox="0 0 8 8" fill="none"><path d="M4,0 L4.9,3.1 L8,4 L4.9,4.9 L4,8 L3.1,4.9 L0,4 L3.1,3.1 Z" fill="#FFD166"/></svg>';
const svgCrownSmall = '<svg width="10" height="8" viewBox="0 0 24 18" fill="none"><path d="M2 16 L4.5 6 L9 11 L12 2 L15 11 L19.5 6 L22 16 Z" fill="#FFD166"/><circle cx="12" cy="2" r="1.6" fill="#FFF3D9"/></svg>';
const svgFlameDark = '<svg viewBox="0 0 24 28" width="14" height="16"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="#2B1400"/></svg>';
const svgCtaFlame = '<svg viewBox="0 0 11 13" fill="none"><path d="M5.5,0.5 C6.7,3 10,4.2 10,7.3 C10,10.2 8,12.5 5.5,12.5 C3,12.5 1,10.2 1,7.3 C1,4.2 4.3,3 5.5,0.5 Z" fill="#241300"/><path d="M5.5,5 C6.2,6.6 8,7.2 8,9 C8,10.7 6.9,11.8 5.5,11.8 C4.1,11.8 3,10.7 3,9 C3,7.2 4.8,6.6 5.5,5 Z" fill="#FFD166" opacity=".85"/></svg>';
const svgShieldMini = '<svg viewBox="0 0 12 14" width="9" height="10"><path d="M6 .5 11 2.5V7c0 3.5-2.2 5.8-5 6.8C3.2 12.8 1 10.5 1 7V2.5L6 .5Z" fill="none" stroke="currentColor" stroke-width="1.3"/></svg>';

// ── ojo del mando / ajustes ──
const svgEye = '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M4 7h9M17 7h3"/><circle cx="15" cy="7" r="2.4"/><path d="M4 17h3M11 17h9"/><circle cx="9" cy="17" r="2.4"/></svg>';
const svgSearch = '<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><circle cx="11" cy="11" r="7"/><path d="M20 20l-3.8-3.8"/></svg>';
const svgShare = '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v12M7 8l5-5 5 5M4 15v4a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-4"/></svg>';
const svgBack = '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M15 5l-7 7 7 7"/></svg>';

// ── iconos de hojas (x, chevrons, más) ──
const svgChevRight = '<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12h14"/><path d="M13 6l6 6-6 6"/></svg>';
const svgChevDownSmall = '<svg viewBox="0 0 24 24" width="9" height="9" fill="currentColor"><path d="M4 8l8 8 8-8z"/></svg>';

/// v4.3 · REGRESSION FIX (la «llama delante de las estrellas» y los
/// iconos del engranaje sin dibujo): flutter_svg IGNORA los atributos
/// width/height del <svg> raíz — sin tamaño a nivel de widget, el icono
/// se pintaba al TAMAÑO DEL viewBox (24×28 en vez de 7×8.5, 24×24 en
/// cajas de 26…). Ahora svg() lee el width/height del raíz y los aplica
/// como tamaño de widget cuando el llamador no los fija.
double? _rootSvgAttr(String s, String attr) {
  // v4.3 · buscar SOLO dentro del primer tag <svg …> (kDefs se antepone
  // y el raíz puede caer más allá de cualquier ventana fija)
  final open = s.indexOf('<svg');
  if (open < 0) return null;
  var close = s.indexOf('>', open);
  if (close < 0) close = s.length;
  final head = s.substring(open, close);
  final m = RegExp('$attr="([0-9]+(?:\\.[0-9]+)?)"').firstMatch(head);
  return m == null ? null : double.tryParse(m.group(1)!);
}

/// Render de un SVG del canon a tamaño exacto (px lógicos).
/// v4.4 · EL COLOR ES DEL CANON: en el HTML el chip pone `color:var(--amber)`
/// y SOLO los glifos con fill/stroke="currentColor" lo heredan; los que
/// traen sus propios colores (la llama gAmber+gCore del engranaje, los
/// leños #C9A05C/#A87B43 con testas #E9D3A8) se pintan SIEMPRE así.
/// Antes un ColorFilter srcIn aplastaba TODO a un tono plano: la llama
/// perdía su núcleo y los leños sus testas — «cuadrados naranjas sin
/// dibujo» (queja del dueño, r8). Ahora: sustitución literal de
/// currentColor→color y NINGÚN filtro que aplaste los colores propios.
Widget svg(String raw, {double? w, double? h, Color? color}) {
  // v4.4 · GRADIENTES DE VERDAD: el kDefs COMPLETO inyectado mataba el
  // parse y ANTEPUESTO no resolvía url(#gAmber)/url(#gCore) — las llamas
  // perdían gradiente y núcleo (los iconos del engranaje como siluetas
  // planas: «cuadrados naranjas sin dibujo»). Ahora: SOLO los gradientes
  // referenciados, extraídos por indexOf, inyectados TRAS el '>' del raíz
  // (replaceRange(close, close, …) los metía DENTRO del tag: svg en blanco).
  var withDefs = raw;
  if (raw.contains('url(#') && !raw.contains('<defs>')) {
    final ids = RegExp(r'url\(#([A-Za-z0-9_]+)\)').allMatches(raw).map((m) => m.group(1)!).toSet();
    final buf = StringBuffer('<defs>');
    for (final id in ids) {
      for (final tag in const ['linearGradient', 'radialGradient']) {
        final openTag = '<$tag id="$id"';
        final i = kDefs.indexOf(openTag);
        if (i < 0) continue;
        final j = kDefs.indexOf('</$tag>', i);
        if (j < 0) continue;
        buf.write(kDefs.substring(i, j + '</$tag>'.length));
      }
    }
    buf.write('</defs>');
    final open = raw.indexOf('<svg');
    final close = raw.indexOf('>', open);
    if (close >= 0 && buf.length > 12) {
      withDefs = raw.replaceRange(close + 1, close + 1, buf.toString());
    }
  }
  if (color != null && withDefs.contains('currentColor')) {
    final hex = color.toARGB32()
        .toRadixString(16)
        .padLeft(8, '0')
        .substring(2); // sin alfa: los svg del canon usan color sólido
    withDefs = withDefs.replaceAll('currentColor', '#$hex');
  }
  // v4.3 · el tamaño del raíz manda si el llamador no lo fija
  final rootW = _rootSvgAttr(withDefs, 'width');
  final rootH = _rootSvgAttr(withDefs, 'height');
  return SvgPicture.string(
    withDefs,
    width: w ?? rootW,
    height: h ?? rootH,
  );
}
