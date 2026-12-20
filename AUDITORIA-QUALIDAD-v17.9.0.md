# AUDITORÍA DE CALIDAD v17.9.0 — RESUMEN OPERATIVO

Una página. El detalle vive en INFORME-VALIDACION-v17.9.0.md (qué se
corrigió y cómo se verificó) e INFORME-RENDIMIENTO-v17.9.0.md (mediciones,
inventario de tecnologías y arquitectura).

## Qué estaba mal (la causa de raíz, demostrada)

1. **El día tenía seis dueños.** El bundle React lo escribe SIN «de»
   («Jueves, 10 diciembre»); el telar lo corrige cada 15 s; r82 encoge la
   fuente iterativamente; r89 la encoge aunque quepa; r123 siembra tallas
   de 15 px; la piedra clava el caos. Resultado medido: el «de» aparece y
   desaparece, la talla baila 22→18→15 px y la llama salta 3,9 px porque
   la «alianza de los pies» re-anclaba la columna del fuego a un día que
   cambiaba de pie. Pasaba IGUAL en v17.7.2 y v17.8.0 (herida vieja).
2. **La animación de ganar fuego no estaba perdida: estaba ahogada.**
   El motor (rodillo tragaperras + vuelo del +X + Bézier + hápticos) es
   byte a byte el del ZIP bueno (v17.6.2). Lo que fallaba: el vuelo
   necesita dos lecturas estables del número y con el día bailando jamás
   convergían (hasta 2,3 s de espera) o aterrizaba en un blanco viejo.
3. **El flash de «TikTok» es diseño interno del bundle:** la hoja guarda
   la app elegida en `useState(null)` y la rellena en un `useEffect`
   posterior al primer paint: el primer frame pinta el demo siempre.
4. **El Monje usaba una variable volátil** para el filtro DND del
   usuario: si el proceso moría en plena sesión, el silencio quedaba
   encendido para siempre y el filtro original se perdía.
5. **El Navegante tenía un bloque triplicado por copy-paste** (el vigía
   del pase web corría tres veces por página).

## Qué se ha hecho (sin parches superficiales: causas de raíz)

| Cura | Dónde | Verificado |
|---|---|---|
| **r130 · El día, una sola voz**: texto siempre con «de» (pre-paint), talla determinista e idempotente desde la talla de diseño, sastres viejos desarmados por sus propias guardas, caché purgada al cargar la webfont | `assets/web85/_r130/r130.js` (nueva) | Laboratorio: 0/320 frames sin «de»; talla 15 px constante; llama fija ante números, hoja, voz y resize |
| **r131 · La hoja sin mentiras**: vestidor pre-paint de los 5 literales «TIKTOK»; neutro honesto hasta que llega la verdad; cura el display:none pegado de r128 | `assets/web85/_r131/r131.js` (nueva) | Laboratorio: 112 frames, 0 con TikTok |
| **La animación revive**: motor íntegro (idéntico al ZIP bueno) + el blanco del vuelo converge en 140 ms | (sin cambios de motor — no era su culpa) | Laboratorio: convergencia 2 lecturas incluso en pleno push |
| **DND huérfano curado**: filtro del usuario persistido + restauración al arrancar sin sesión viva | `MainActivity.kt` + `main.dart` | Revisión adversarial (permiso revocado / sin filtro / monje vivo) |
| **Vigía triplicado → una sola verdad** | `NaveganteActivity.kt` | Chequeo estructural Kotlin OK |
| **Banco de regresión** (19 tests: fases 1-4 + bundle intacto + orden de leyes) | `test/calidad_maxima_v1790_test.dart` | 19/19 verdes |

## Validación ejecutada (real y completa)

- `flutter pub get` OK · `flutter analyze` **0 errores** (135 infos = baseline
  exacto) · `flutter test` **987 tests: 975 pasan, 12 fallan** (los 12
  históricos del baseline, los mismos nombres — cero nuevos, cero omitidos).
- Bundle Next.js compilado INTACTO (360.370 bytes, clavado por test).
- Compilación Android: NO ejecutada (prohibida — la haces tú).

## Qué hacer ahora

1. Compila con COMANDOS-BUILD.md (firma release o debug explícito).
2. Recorre el CHECKLIST-TELEFONO.md **§K** (14 pasos, 10 minutos).
3. Si algo falla: sección J (adb logcat 30 s) + el paso exacto.

## Lo que NO se puede prometer (límites de Android, dichos con claridad)

- En modo Monje (DND solo-prioridad), las notificaciones siguen LLEGANDO
  al panel — silenciosas, sin sonido ni heads-up. Retirarlas del panel o
  bloquearlas por app requiere NotificationListenerService y un permiso
  especial del usuario: no está implementado y no se ha simulado.
- Las notificaciones del propio sistema (batería, USB) no se suprimen.
- Quedan 3 frames (≈50 ms) de asentamiento de la fuente al arranque en
  frío (FOUT estándar de toda web; el velo de arranque cubre buena parte).
- Los 12 tests históricos que fallaban desde ≤ v17.6 siguen fallando:
  es el baseline documentado y no se han tocado (no era este mandato).
