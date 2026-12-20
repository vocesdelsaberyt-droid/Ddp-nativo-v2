// lib/screens/blacklist_editor_screen.dart
// ─────────────────────────────────────────────────────────────────
// FUEGO v2.8.6 — EDITOR DE APPS BLOQUEADAS (reconstruido desde cero)
//
// Lista de apps bloqueadas por el usuario. Bloqueo permanente:
// la app NO se puede abrir NUNCA, ni con pase. Para desbloquear,
// el usuario confirma con un diálogo premium (sin fricción de 30s).
//
// v6.0.2 (SPRINT T3 · matriz EL CATÁLOGO): elegir enemigos es un
// ACTO DE IDENTIDAD (➕A10), no de configuración. Dos capas:
//   · La línea de doctrina bajo el header — el bando es suyo.
//   · El diálogo de desbloqueo pregunta LO QUE HAY QUE PREGUNTAR
//     (pregunta calibrada Voss): «¿La echa de menos o solo la
//     recuerda?» — separa la necesidad del antojo ANTES de ceder.
//     La respuesta la da el usuario a sí mismo; el diálogo solo
//     la provoca (cero vergüenza, cero juicio).
//
// UX:
//   • Toggle instantáneo para BLOQUEAR (un toque).
//   • Diálogo de confirmación premium para DESBLOQUEAR.
//   • Buscador con normalización de tildes.
//   • Sección "BLOQUEADAS" arriba, "DISPONIBLES" abajo.
//   • Contador en el header.
//
// Lugar: lib/screens/blacklist_editor_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_model.dart';
import '../services/fire_service.dart';
import '../theme/fuego_tokens.dart';

class BlacklistEditorScreen extends StatefulWidget {
  const BlacklistEditorScreen({super.key});

  @override
  State<BlacklistEditorScreen> createState() => _BlacklistEditorScreenState();
}

class _BlacklistEditorScreenState extends State<BlacklistEditorScreen> {
  String _searchQuery = '';

  /// Normaliza texto: minúsculas + sin tildes.
  String _normalize(String s) {
    final map = <String, String>{
      'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u',
      'Á': 'a', 'É': 'e', 'Í': 'i', 'Ó': 'o', 'Ú': 'u',
      'ü': 'u', 'Ü': 'u', 'ñ': 'n', 'Ñ': 'n',
    };
    final lower = s.toLowerCase();
    final buf = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      buf.write(map[ch] ?? ch);
    }
    return buf.toString();
  }

  /// Muestra el diálogo premium de confirmación para desbloquear.
  /// Devuelve true si el usuario confirma, false si cancela.
  Future<bool> _showUnblockConfirmDialog(String appLabel) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: FColors.bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(2),
            side:       BorderSide(color: FColors.hairline, width: 0.5),
          ),
          titlePadding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
          contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title:       Text(
            'Desbloquear app',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w400,
              color: FColors.ink,
              letterSpacing: 0.3,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                '$appLabel volverá a estar disponible.',
                style:       TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w300,
                  color: FColors.ink2,
                  height: 1.5,
                ),
              ),
              // v6.0.2 (T3): LA PREGUNTA CALIBRADA — Voss aplicado al
              // momento exacto de la tentación de deshacer el bando.
              // No juzga, no prohíbe: distingue. La necesidad pasa el
              // examen; el antojo, leído en voz alta, se desenmascara.
              const SizedBox(height: 8),
              Text(
                '¿La echas de menos, o solo la recuerdas?',
                style:       TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: FColors.pearl,
                  height: 1.5,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: FColors.hairline, width: 0.5),
                ),
                child:       Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 12,
                      color: FColors.ink3,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Si es una app restringida (YouTube, WhatsApp, juegos), seguirá pidiendo pase para abrirse.',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                          color: FColors.fog,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              child:       Text(
                'Cancelar',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: FColors.ink2,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              child:       Text(
                'Desbloquear',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: FColors.leaf,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        );
      },
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final fire = context.watch<FireService>();
    final apps = fire.installedApps;

    // Filtrar por búsqueda normalizada.
    final filtered = _searchQuery.isEmpty
        ? apps
        : apps
            .where((a) => _normalize(a.label).contains(_normalize(_searchQuery)))
            .toList();

    // Separar en bloqueadas y no bloqueadas.
    final blocked = filtered.where((a) => a.isBlacklisted).toList();
    final unblocked = filtered.where((a) => !a.isBlacklisted).toList();

    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Header ─────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: [
                  // v6.6.0 (LA BRASA · ÁREA TÁCTIL): el «←» desnudo
                  // medía ~25×22 — envoltorio 44×44 (canon táctil).
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.centerLeft,
                      child:       Text(
                        '←',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w300,
                          color: FColors.ink2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                        Text(
                    'APPS BLOQUEADAS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 4,
                      color: FColors.ink3,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${blocked.length} bloqueadas',
                    style:       TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      color: FColors.ink3,
                    ),
                  ),
                ],
              ),
            ),

            // ─── Subtítulo explicativo ─────────────────────────
            // v6.0.2 (T3): EL CATÁLOGO como acto de identidad — la
            // línea de doctrina primero (el bando es suyo), la regla
            // mecánica después (la utilidad no desaparece).
                  Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cada bloqueo es una declaración: esto no entra en mi vida.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: FColors.ink2,
                      height: 1.5,
                      letterSpacing: 0.2,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Las apps bloqueadas no se pueden abrir nunca, ni con pase.',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: FColors.ink3,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            // ─── Barra de búsqueda ──────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Row(
                children: [
                        Icon(Icons.search, size: 16, color: FColors.ink3),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => _searchQuery = v),
                      style:       TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w300,
                        color: FColors.ink,
                      ),
                      decoration:       InputDecoration(
                        hintText: 'Buscar app…',
                        hintStyle: TextStyle(
                          color: FColors.ink3,
                          fontSize: 14,
                          fontWeight: FontWeight.w300,
                        ),
                        enabledBorder: UnderlineInputBorder(
                          borderSide:
                              BorderSide(color: FColors.hairline, width: 0.5),
                        ),
                        focusedBorder: UnderlineInputBorder(
                          borderSide:
                              BorderSide(color: FColors.ink2, width: 0.5),
                        ),
                        contentPadding: EdgeInsets.symmetric(vertical: 8),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // ─── Lista de apps ──────────────────────────────────
            Expanded(
              child: blocked.isEmpty && unblocked.isEmpty
                  ?       Center(
                      child: Text(
                        'No se encontraron apps',
                        style: TextStyle(
                          fontSize: 12,
                          color: FColors.ink3,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      // v2.9.13 FIX: cálculo de itemCount simplificado.
                      // Antes, cuando blocked.isEmpty, el index math daba
                      // adjustedIndex = -1 → RangeError crash.
                      itemCount: blocked.length +
                          unblocked.length +
                          (blocked.isNotEmpty ? 1 : 0) + // header BLOQUEADAS
                          (blocked.isNotEmpty && unblocked.isNotEmpty ? 1 : 0), // header DISPONIBLES
                      itemBuilder: (context, index) {
                        // Caso 1: no hay bloqueadas → solo apps disponibles.
                        if (blocked.isEmpty) {
                          return _appRow(unblocked[index]);
                        }
                        // Caso 2: hay bloqueadas.
                        // Index 0 = header BLOQUEADAS.
                        if (index == 0) {
                          return _sectionHeader('BLOQUEADAS');
                        }
                        // Indices 1..blocked.length = apps bloqueadas.
                        if (index <= blocked.length) {
                          return _appRow(blocked[index - 1]);
                        }
                        // Index blocked.length+1 = header DISPONIBLES (si hay unblocked).
                        int unblockedStart = blocked.length + 1;
                        if (unblocked.isNotEmpty && index == unblockedStart) {
                          return _sectionHeader('DISPONIBLES');
                        }
                        // Apps disponibles.
                        int unblockedIndex = index - unblockedStart - 1;
                        if (unblockedIndex >= 0 && unblockedIndex < unblocked.length) {
                          return _appRow(unblocked[unblockedIndex]);
                        }
                        // Fallback (no debería llegar aquí).
                        return const SizedBox.shrink();
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String label) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        label,
        style:       TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w400,
          letterSpacing: 2,
          color: FColors.ink3,
        ),
      ),
    );
  }

  Widget _appRow(AppItem app) {
    return Consumer<FireService>(builder: (context, fire, _) {
      final blocked = fire.isBlacklisted(app.packageName);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            // Icono de estado (candado o nada).
            SizedBox(
              width: 16,
              child: blocked
                  ?       Icon(
                      Icons.lock,
                      size: 11,
                      color: FColors.ash,
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 8),
            // Nombre de la app.
            Expanded(
              child: Text(
                app.label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w300,
                  color: blocked
                      ? FColors.ash
                      : FColors.ink,
                  letterSpacing: 0.2,
                  decoration:
                      blocked ? TextDecoration.lineThrough : TextDecoration.none,
                  decorationColor: FColors.ink3,
                ),
              ),
            ),
            // Etiqueta de estado.
            if (blocked)
                    Padding(
                padding: EdgeInsets.only(right: 12),
                child: Text(
                  'BLOQUEADA',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w400,
                    color: FColors.ash,
                    letterSpacing: 1,
                  ),
                ),
              ),
            // Toggle minimalista.
            // v6.0.2 (T3): key por paquete — el diálogo de la
            // pregunta calibrada se puede probar sin frágiles
            // búsquedas por posición.
            GestureDetector(
              key: ValueKey('catalog_toggle_${app.packageName}'),
              onTap: () async {
                if (blocked) {
                  // Desbloquear: diálogo de confirmación premium.
                  final confirmed =
                      await _showUnblockConfirmDialog(app.label);
                  if (!confirmed) return;
                  await fire.requestUnblock(app.packageName);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${app.label} desbloqueada'),
                      backgroundColor: FColors.leafDim,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                } else {
                  // Bloquear: instantáneo.
                  await fire.addToBlacklist(app.packageName);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${app.label} bloqueada'),
                      backgroundColor: FColors.ashDim,
                      duration: const Duration(seconds: 1),
                    ),
                  );
                }
              },
              child: Container(
                // v6.3.0 (AUDITORÍA · ÁREA TÁCTIL): el toggle medía
                // 40×22 — el control MÁS usado de la pantalla, por
                // debajo del mínimo Material (48×48). El área de
                // toque crece a 48×48 con el toggle visual centrado.
                constraints: const BoxConstraints(
                    minWidth: 48, minHeight: 48),
                alignment: Alignment.center,
                child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                width: 40,
                height: 22,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: blocked
                        ? FColors.ash
                        : FColors.hairline,
                    width: 0.5,
                  ),
                  color: blocked
                      ? FColors.ash.withValues(alpha: 0.2)
                      : Colors.transparent,
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  alignment: blocked
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: blocked
                          ? FColors.ash
                          : FColors.ink3,
                      boxShadow: blocked
                          ? [
                              BoxShadow(
                                color:
                                    FColors.ash.withValues(alpha: 0.4),
                                blurRadius: 6,
                                spreadRadius: 0,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
