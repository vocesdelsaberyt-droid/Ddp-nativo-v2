// ═══ LA FIRMA · v37.20 — datos puros del canon (FUEGO-FUENTE v14.10.2) ═══
// Cinco sellos que llegan con su estación, se forjan UNA vez por
// temporada y visten tu fila, tu hoja y tu podio. Sin dependencias:
// app_state y los widgets beben de aquí (sin ciclos de import).
import 'dart:math' as math;

class FirmaDef {
  final String k, nm, tag, hue, hue2;
  final List<int>? opens; // [mes, día] — null = LA CASA (siempre)
  const FirmaDef(this.k, this.nm, this.tag, this.hue, this.hue2, this.opens);
}

const kFirmaLib = <FirmaDef>[
  FirmaDef('casa', 'LA CASA', 'LA DE SIEMPRE', '#FFB53D', '#FFD166', null),
  FirmaDef('hoja', 'LA HOJA', 'OTOÑO', '#FF7E4A', '#FFB08A', [8, 1]),
  FirmaDef('escarcha', 'LA ESCARCHA', 'INVIERNO', '#9FD8FF', '#DCEEFF', [11, 1]),
  FirmaDef('brote', 'EL BROTE', 'PRIMAVERA', '#A8E063', '#D2F2A6', [2, 1]),
  FirmaDef('sol', 'EL SOL', 'VERANO', '#FFE08A', '#FFF6CF', [5, 1]),
];

FirmaDef firmaDef(String k) =>
    kFirmaLib.firstWhere((f) => f.k == k, orElse: () => kFirmaLib.first);

const kFirmaMes = [
  'ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN',
  'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'
];

/// El ancla del canon: 1 SEP 2026 — las estaciones nacen desde ahí.
final DateTime kFirmaAnchor = DateTime(2026, 8, 1);

DateTime? firmaOpensAt(String k) {
  final f = firmaDef(k);
  if (f.opens == null) return null;
  var d = DateTime(kFirmaAnchor.year, f.opens![0], f.opens![1]);
  if (d.isBefore(kFirmaAnchor)) d = DateTime(d.year + 1, d.month, d.day);
  return d;
}

bool firmaUnlocked(String k, DateTime now) {
  final d = firmaOpensAt(k);
  return d == null || !now.isBefore(d);
}

String firmaCellLock(String k) {
  final d = firmaOpensAt(k);
  return d == null ? '' : 'EL 1 ${kFirmaMes[d.month - 1]}';
}

String firmaSeasonOf(DateTime d) {
  final m = d.month;
  return m >= 9 ? 'otoño' : (m >= 6 ? 'verano' : (m >= 3 ? 'primavera' : 'invierno'));
}

String firmaSeasonKey(DateTime now) =>
    '${now.year}-${const {'otoño': 'O', 'invierno': 'I', 'primavera': 'P', 'verano': 'V'}[firmaSeasonOf(now)]}';

DateTime firmaNextSeasonDate(DateTime now) {
  final m = now.month;
  if (m >= 9) return DateTime(now.year, 12, 1);
  if (m >= 6) return DateTime(now.year, 9, 1);
  if (m >= 3) return DateTime(now.year, 6, 1);
  return DateTime(now.year, 3, 1);
}

String firmaNextLabel(DateTime now) =>
    'EL 1 ${kFirmaMes[firmaNextSeasonDate(now).month - 1]}';

int firmaDaysLeft(DateTime now) =>
    math.max(1, firmaNextSeasonDate(now).difference(now).inDays + 1);

// ── FIRMA_SIGILS (canon 1314-1320) — letra por letra ──
const kFirmaSigils = <String, String>{
  'casa':
      '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2.2c1.3 4.2-3.4 5.9-3.4 9.7a3.4 3.4 0 0 0 6.8 0c0-2-1.05-3.1-1.05-5 3.1 2 5 5 5 8a7.35 7.35 0 0 1-14.7 0c0-5.6 5.6-7.2 7.35-12.7z" fill="currentColor"/><path d="M12 11.2c.75 1.6-.95 2.2-.95 3.55a.95.95 0 0 0 1.9 0c0-1.35-.95-1.95-.95-3.55z" fill="#FFF3D9" opacity=".92"/></svg>',
  'hoja':
      '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 21.4c0-6.4 1.7-10.9 8.6-13.9-.6 8-3.4 12.4-8.6 13.9z" fill="currentColor"/><path d="M12 21.4c0-6.4-1.7-10.9-8.6-13.9.6 8 3.4 12.4 8.6 13.9z" fill="currentColor" opacity=".58"/><path d="M12 21.4c.5-5 2.1-8.6 5.8-11.3" stroke="#FFE3D2" stroke-width="1" stroke-linecap="round" fill="none" opacity=".85"/><path d="M12 21.4V9.6" stroke="#FFE3D2" stroke-width="1" stroke-linecap="round" opacity=".85"/></svg>',
  'escarcha':
      '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" aria-hidden="true"><path d="M12 2.4v19.2M3.3 7.2l17.4 9.6M20.7 7.2 3.3 16.8"/><path d="M12 5.8 9.9 3.7M12 5.8l2.1-2.1M12 18.2l-2.1 2.1M12 18.2l2.1 2.1M5.4 8.9l-2.9-.6M5.4 8.9l.3 2.9M18.6 15.1l2.9.6M18.6 15.1l-.3-2.9M18.6 8.9l2.9-.6M18.6 8.9l-.3 2.9M5.4 15.1l-2.9.6M5.4 15.1l.3-2.9"/></svg>',
  'brote':
      '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 21.6v-8.4" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" fill="none"/><path d="M12 13.2C12 8.6 8.7 5.8 3.4 5.5 3.9 11 7.4 13.8 12 13.2z" fill="currentColor"/><path d="M12 11.1c0-4.1 2.7-6.5 8.2-6.9C19.8 8.7 17 11.2 12 11.1z" fill="currentColor" opacity=".58"/></svg>',
  'sol':
      '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="4.5" fill="currentColor"/><g stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M12 1.9v2.9M12 19.2v2.9M1.9 12h2.9M19.2 12h2.9M4.7 4.7l2 2M17.3 17.3l2 2M19.3 4.7l-2 2M6.7 17.3l-2 2"/></g><circle cx="10.6" cy="10.6" r="1.35" fill="#FFF9E0"/></svg>',
};
