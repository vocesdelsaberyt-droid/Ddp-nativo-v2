# PROMPT-OPERATIVO-AGENTE.md — Protocolo operativo de la intervención

## 0. Decisión de base (registrada, con evidencia)

Adjuntos recibidos:
1. `FUEGO-FUENTE-v15.7.0-EDITABLE.zip` — SHA-256 `28d44c21…fbe6352`, archivos 2026-11-16, pubspec `15.7.0+157000`.
2. `MEJOR FUEGO 2…zip` — SHA-256 `dc29303c…47d5a09e`, archivos 2026-11-25→2026-12-04, pubspec `17.6.2+1706002`.
3. Vídeo `video5819189560864679904.mp4` (53,45 s, 576×1280, grabado 2026-12-08 ~23:40).

**Base de trabajo elegida: v17.6.2 (`MEJOR FUEGO 2`)**, por:
- Es la última línea que compila de verdad («LA QUE COMPILA»: el build real del Director del 3-12-2026 cerró 2 errores de compilación; `docs-v17/CORRECCIONES-COMPILACION-v17.txt`).
- El vídeo (8-12) muestra una app descendiente de esa línea (mismos sistemas: centinela, libro del guardián, Liga, duelo, ceremonia; costes de pase 2/5/12/20 idénticos).
- El mandato ordena conservar la evolución («El proyecto actual ha tenido una evolución importante. Conserva las funcionalidades que ya funcionan»): v15.7.0 perdería todo v16.x–v17.x (pases web por dominio, DomainRules, Liga viva, doppelpass, escudos, monk persistente, SQL v7…).

**Referencia (solo lectura): v15.7.0** — comparación de módulos pertinentes (ancla/centinela: IDÉNTICO en ambas, mecanismo v15.6; sin versión «más fiable» que rescatar).

**Caveat honesto**: la app instalada del vídeo contiene «PASES · 3 AL DÍA» + «TU MEDIDA (1-30 min, próximamente)», literales que NO existen en NINGUNO de los dos ZIP. La build del Director es más moderna que ambos adjuntos. La entrega parte de v17.7.0 (base v17.6.2 + esta intervención); «TU MEDIDA» no se inventa (es un teaser desactivado «PRÓXIMAMENTE» en el vídeo; se documenta en el informe).

Puntos de restauración: ZIPs originales intactos en `upload/` + `work/SHA256-ORIGINALES.txt`; working copy con git (`work/base`), commit inicial `71262ae`.

## 1. Restricciones duras

- **NO compilar Android**: ni `flutter build/run`, ni `gradle assemble/bundle`, ni generar APK/AAB, ni instalar. Compilación y validación física: el Director.
- Permitido: `flutter pub get`, `flutter analyze`, `flutter test`, estática de Kotlin, revisión de manifest, tests de contrato.
- No borrar datos de usuario; no desinstalar; no pedir permisos innecesarios.
- No maquillar resultados: cada test ejecutado queda con su cifra real; lo no ejecutado se lista como no ejecutado.

## 2. Investigación oficial verificada (fuentes abiertas y contrastadas)

- **FGS desde background** (developer.android.com/develop/background-work/services/fgs/restrictions-bg-start): la exención `SYSTEM_ALERT_WINDOW` existe; en Android 15+ (targetSdk 35) exige además **una ventana overlay VISIBLE** en el momento del arranque. → El CENTINELA (1 px, alfa 0,02) y el ANCLA son la estrategia correcta para mantener elegibilidad de FGS; el ancla INVISIBLE de reposo NO cuenta como ventana visible (documentado en el informe).
- **Android 15** (behavior-changes-15): tope `dataSync` 6 h/24 h compartido; `Service.onTimeout`; BOOT_COMPLETED NO puede lanzar FGS dataSync/camera/mediaPlayback/phoneCall/mediaProjection/microphone. MuroService usa `specialUse` (no afectado por el tope dataSync, pero exige declaración honesta — ya presente en el manifest).
- **Untrusted touch (Android 12+)** (medium.com/androiddevelopers «Untrusted Touch Events»): ventanas `TYPE_APPLICATION_OVERLAY` con `FLAG_NOT_TOUCHABLE` dejan pasar toques pero con límites; ventanas transparentes sin UI y ventanas excesivamente grandes son señal de mala fe. → La CARTA es táctil (NO usa NOT_TOUCHABLE: decide), el CENTINELA es 1 px con NOT_TOUCH_MODAL (los toques fuera pasan) — patrón legal y no engañoso. Se audita que ninguna ventana sea «invisible que intercepta entradas».
- **UsageStatsManager vs AccessibilityService** (developer.android.com/reference + práctica de blockers): queryEvents es la fuente canónica; `UsageEvents.Event` tipos MOVE_TO_FOREGROUND(1)/MOVE_TO_BACKGROUND(2)/USER_INTERACTION(7). FUEGO ya usa lectura dual (queryEvents + lastTimeUsed cada 5 ticks) + re-barrido 30 s — se conserva.
- **Impeller/Skia** (docs.flutter.dev/perf + issue flutter#76180): el proyecto ya desactiva Impeller (meta-data `EnableImpeller=false`) por regresión documentada con TextureViews/WebView. El jank de primeros frames se aborda con: precalentamiento (ya existe para la carta .85), RepaintBoundary, listas perezosas y evitar rebuilds globales — auditar y reforzar sin reactivar Impeller.
- **VpnService en Google Play** (support.google.com/googleplay/android-developer/answer/18265346): política de VPN y declaraciones — la exclusión limpia de la primera versión es el camino correcto (mandato §9).

## 3. Método de trabajo por fases (respetando el mandato §11)

A — Diagnóstico forense (adjuntos + vídeo + código, tabla de hallazgos).
B — Diseño (máquina de estados, tregua de compartir con identificador/idempotencia/reloj monotónico, tipografía con contrato único).
C — Reparación por prioridades (P0 pase flotante y tregua → P1 resto), cada cambio con razón + prueba.
D — Auditoría adversarial independiente (subagentes SOLO LECTURA; buscan problemas, no validan).
E — Validación sin compilar Android (analyze/test/estática/contratos + verificación de integridad).
F — Revisión visual de lo verificable + protocolo de validación física para el Director.

Reglas de taller:
- Un solo escritor por archivo (yo); subagentes de auditoría sin permisos de escritura.
- Cada fix commit de git con mensaje que explica la causa raíz.
- Los números del informe salen de ejecuciones reales (cifras exactas), nunca de estimaciones.

## 4. Mapa rápido del sistema P0 (verificado en código)

- `MuroService` (FGS specialUse): tick 1 s, lectura dual UsageStats, re-barrido 30 s, USER_TOUCH como «ojo verdadero», trampa split, purga al vencer pase, asedio PiP, consola viva.
- `PaseFlotante`: CARTA .85 (WebView servida de assets bajo `appassets.androidplatform.net`), ANCLA (ventana pre-añadida en primer plano, MIUI-safe), CENTINELA (1 px alfa 0,02, WATCH_OUTSIDE_TOUCH → tick instantáneo).
- `FireState`: única fuente de verdad en disco (pase activo/expiración/alcance, bolsillo, enemigas, peaje, tregua semanal, colas de contabilidad).
- `Autoridad.juzgar`: veredicto único (PERMITIDO / EXPULSA_NO_CUBIERTO / CARTA).
- Compartir actual: `fl-cta-50` (carta del oro) → `FuegoFlotante.shareText` → ACTION_SEND con chooser. **Sin tregua**: al elegir una app restringida como destino, el Muro la bloquea al instante (bug P0-2 confirmado en código).

## 5. Entregables previstos (mandate §14)

ZIP de fuentes final + SHA-256 + tamaño/nº archivos + verificación de integridad + changelog + auditoría de hallazgos + causas raíz + informe del pase flotante + diagramas de estados (pase y compartir) + informe de rendimiento + informe visual (solo lo realmente probado) + comparación tipográfica + informe de tests con cifras + lista de pruebas NO realizadas + matriz de compatibilidad Android/OEM + informe de exclusión de VPN + checklist para el teléfono + comandos de compilación Debug + procedimiento de verificación del AAB.
