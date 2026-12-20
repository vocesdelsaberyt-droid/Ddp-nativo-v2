// lib/models/app_model.dart
// ───────────────────────────
// Modelo simple para representar una app instalada del dispositivo.
// Lugar: lib/models/app_model.dart

class AppItem {
  final String packageName;
  final String label;
  final bool isBlacklisted;
  // v8.0.0 «LA CASA ENTERA»: el icono REAL de la app (bytes del
  // launcher bitmap) — el cajón de la .88 lo pinta como máscara
  // monocroma (ColorFilter srcIn), igual que su .dr-ico-real.
  final List<int>? iconBytes;

  AppItem({
    required this.packageName,
    required this.label,
    this.isBlacklisted = false,
    this.iconBytes,
  });

  factory AppItem.fromMap(Map<String, dynamic> m) => AppItem(
        packageName: m['packageName'] as String,
        label: m['label'] as String,
        isBlacklisted: (m['isBlacklisted'] as bool?) ?? false,
      );

  Map<String, dynamic> toMap() => {
        'packageName': packageName,
        'label': label,
        'isBlacklisted': isBlacklisted,
      };
}
