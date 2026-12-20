// lib/screens/favorite_apps_editor_screen.dart
// ───────────────────────────────────────────────
// EDITOR DE APLICACIONES FAVORITAS DEL ESCRITORIO
//
// Muestra 4 ranuras verticales (Posición 1–4). Al pulsar una ranura,
// despliega la lista alfabética de apps instaladas (excluyendo blacklist)
// para que el usuario seleccione cuál fijar en esa posición de la Home.
//
// Restricción: una app en la Lista Negra NO puede ser favorita.
//
// Lugar: lib/screens/favorite_apps_editor_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/app_catalog.dart';
import '../services/fire_service.dart';
import '../theme/fuego_tokens.dart';

class FavoriteAppsEditorScreen extends StatefulWidget {
  const FavoriteAppsEditorScreen({super.key});

  @override
  State<FavoriteAppsEditorScreen> createState() =>
      _FavoriteAppsEditorScreenState();
}

class _FavoriteAppsEditorScreenState extends State<FavoriteAppsEditorScreen> {
  int? _selectingSlot;

  // v6.3.0 (AUDITORÍA · PARIDAD): el selector de apps NO tenía
  // buscador (el editor de lista negra SÍ lo tiene) — con 150+ apps
  // instaladas era un scroll interminable. Mismo buscador de casa.
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fire = context.watch<FireService>();
    final labels = fire.favoriteLabels;

    // Si estamos seleccionando una ranura, mostrar lista de apps.
    if (_selectingSlot != null) {
      return _buildAppSelector(fire, _selectingSlot!);
    }

    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: [
                  // v6.6.0 (LA BRASA · ÁREA TÁCTIL): 44×44.
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.centerLeft,
                      child:       Text('←',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w300,
                              color: FColors.ink2)),
                    ),
                  ),
                  const SizedBox(width: 16),
                        Text('APPS DEL ESCRITORIO',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 4,
                          color: FColors.ink3)),
                ],
              ),
            ),
            // v6.0.2 (T3 · matriz Favoritas: ➕A5 IKEA): la home la
            // CONSTRUYE el usuario — y lo que uno construye con sus
            // propias manos, lo cuida (Norton: el trabajo propio
            // revaloriza el objeto). Registro USTED: la ceremonia de
            // construirse el escritorio merece el mismo registro que
            // el resto del bautismo.
                  Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Text(
                'Su escritorio lo construye usted. Elija las 4 apps que '
                'de verdad necesita — lo que uno construye, lo cuida.',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: FColors.ink2,
                    height: 1.5,
                    letterSpacing: 0.2),
              ),
            ),
            const SizedBox(height: 16),

            // 4 ranuras verticales
            for (int i = 0; i < 4; i++)
              _buildSlot(context, fire, i, labels[i]),
          ],
        ),
      ),
    );
  }

  Widget _buildSlot(
      BuildContext context, FireService fire, int index, String label) {
    return GestureDetector(
      onTap: () => setState(() => _selectingSlot = index),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        decoration:       BoxDecoration(
          border: Border(
              bottom: BorderSide(color: FColors.hairline, width: 0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'POSICIÓN ${index + 1}',
                  style:       TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 2,
                      color: FColors.ink3),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w300,
                    color: label == '— elegir —'
                        ? FColors.ink3
                        : FColors.ink,
                  ),
                ),
              ],
            ),
                  Icon(Icons.chevron_right, size: 18, color: FColors.ink3),
          ],
        ),
      ),
    );
  }

  Widget _buildAppSelector(FireService fire, int slotIndex) {
    // Filtrar apps que NO están en la lista negra (y el buscador).
    // v6.9.13 (EL NAVEGANTE SE VA DE LA HOME): los navegadores tampoco
    // se ofrecen — el Director los quitó del escritorio. La puerta del
    // navegador es la BÚSQUEDA rápida (desliza arriba en la home) y el
    // cajón (con su peaje). Cero magia invisible: el filtro se dice
    // abajo, donde ocurre (regla de la casa).
    final q = _query.trim().toLowerCase();
    final availableApps = fire.installedApps
        .where((a) => !fire.isBlacklisted(a.packageName))
        .where((a) => !AppCatalog.isBrowserPackage(a.packageName))
        .where((a) => q.isEmpty || a.label.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: [
                  // v6.6.0 (LA BRASA · ÁREA TÁCTIL): 44×44.
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selectingSlot = null),
                    child: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.centerLeft,
                      child:       Text('←',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w300,
                              color: FColors.ink2)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text('POSICIÓN ${slotIndex + 1}',
                      style:       TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 4,
                          color: FColors.ink3)),
                ],
              ),
            ),
            // v6.0.2 (T3): la restricción se explica DONDE ocurre —
            // aquí, en la lista que no muestra a los enemigos. La
            // honestidad del filtro a la vista (regla: cero magia
            // invisible).
                  Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              child: Text(
                'Sus enemigos declarados no aparecen en esta lista: lo que no '
                'entra en su vida, tampoco entra en su escritorio.',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: FColors.ink3,
                    height: 1.4),
              ),
            ),
            // v6.3.0 (AUDITORÍA · BUSCADOR): paridad con el editor de
            // lista negra — buscar por nombre en lugar de scrollear
            // 150 apps a oscuras.
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                textInputAction: TextInputAction.search,
                style:       TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w300,
                    color: FColors.ink),
                decoration:       InputDecoration(
                  hintText: 'Buscar app…',
                  hintStyle: TextStyle(
                      fontSize: 11, color: FColors.ink3),
                  enabledBorder: OutlineInputBorder(
                    borderSide:
                        BorderSide(color: FColors.hairline, width: 0.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide:
                        BorderSide(color: FColors.ember, width: 0.5),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                ),
              ),
            ),
            // Lista de apps disponibles
            Expanded(
              // v6.3.0 (AUDITORÍA · ESTADO VACÍO): sin apps que mostrar,
              // la pantalla quedaba EN BLANCO — ahora explica qué pasa
              // (sin regaño, con salida).
              child: availableApps.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          q.isEmpty
                              ? 'No hay apps disponibles para el escritorio.'
                              : 'Ninguna app coincide con «$q».',
                          textAlign: TextAlign.center,
                          style:       TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: FColors.ink3,
                            height: 1.6,
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: availableApps.length,
                itemBuilder: (context, index) {
                  final app = availableApps[index];
                  final isSelected = slotIndex < fire.favoritePackages.length &&
                      fire.favoritePackages[slotIndex] == app.packageName;
                  return GestureDetector(
                    onTap: () async {
                      await fire.setFavoriteApp(slotIndex, app.packageName);
                      if (!mounted) return;
                      setState(() => _selectingSlot = null);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${app.label} fijada en posición ${slotIndex + 1}'),
                          backgroundColor: FColors.surface,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        border: Border(
                            bottom: BorderSide(
                                color: isSelected
                                    ? FColors.pearl
                                    : FColors.hairline,
                                width: 0.5)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // v6.6.0 (LA BRASA · OVERFLOW): etiqueta envuelta
                          // en Expanded — nombres largos («Samsung Smart
                          // Things») desbordaban la Row (ellipsis
                          // inútil sin constraint). Patrón del cajón.
                          Expanded(
                            child: Text(
                              app.label,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w300,
                                color: isSelected
                                    ? FColors.pearl
                                    : FColors.ink,
                              ),
                            ),
                          ),
                          if (isSelected)
                                  Icon(Icons.check, size: 14, color: FColors.pearl),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
