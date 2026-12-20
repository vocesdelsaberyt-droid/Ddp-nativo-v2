# PLAN DE MIGRACIÓN · LA HOME NATIVA EN FLUTTER PURO

Mandato del Director (10 dic 2025): *«Vamos a migrar la Home a
Flutter puro. Vamos a poner todo nativo, de la forma que sea. Así
iráá lo más fluido posible. Eso mismo hice con La Liga.»*

Modelo a imitar: **`lib/ligareal/`** — la Liga ya migrada a Flutter
puro por el propio Director. La Home seguirá su misma arquitectura.

---

## 0 · POR QUÉ (los números de hoy, medidos, no opinados)

La Home actual NO es Flutter: es un **WebView** que carga un bundle
Next.js (`assets/web85/`) y se parchea en caliente con **49 revisiones
encadenadas** (`_r80`…`_r131`) más el telar (puente Dart↔JS, 1.093
líneas) y la piedra (parche base, 129 líneas).

| Capa | Tamaño | Nota |
|---|---|---|
| `assets/web85/` | **7,3 MB · 154 archivos** | se va del APK casi entero |
| Revisiones `_r*` | 49 directorios | la «deuda de parches» que el Director quiere enterrar |
| `__telar.js` | 1.093 líneas | puente: desaparece |
| `lib/casa/` (Dart del WebView) | 9.630 líneas · 12 archivos | se reescribe lo vivo, se jubila lo muerto |

El costo en vida real de esta arquitectura es lo que ya documentamos:
el día y el fuego «bailaban» por SEIS escritores web peleando por el
mismo nodo (INFORME-VALIDACION-v17.9.0 §1) y curar cada detalle exigía
parches de navegador con laboratorio de píxeles. En Flutter puro, esos
problemas no existen: el día es un `Text` con `intl.DateFormat`,
inmóvil por construcción.

## 1 · QUÉ MUESTRA HOY LA HOME WEB (inventario funcional)

1. **El día** — «jueves, 9 de diciembre» (r130: formato + talla fija).
2. **El fuego** — número (odómetro), llama animada, ley de color, vuelo
   del «+X» hasta el contador (recuperado en v17.9.0).
3. **La hoja de pases** — selector de apps con pase activo, sin flash
   (r131), montaje medido en 16 ms.
4. **Brasas / cosecha / amanecer** — capas de narrativa visual
   (victorias, frases, día nuevo).
5. **Monje** — estado del silencio (DND) y su pulso honesto.
6. **Accesos** — liga, ajustes, navegante, apps favoritas.
7. **El tour** — paseo guiado por la casa (casa_tour, 1.339 líneas).
8. **Voces visuales** — tipografías/paleta elegibles (prefs visuales).

## 2 · QUÉ SE REUTILIZA (motores Flutter ya existentes)

| Pieza | Estado hoy | En la Home nativa |
|---|---|---|
| `ddp_odometer.dart` (rodillo numérico) | intacto, es la animación original | **motor directo** del contador |
| `vuelo_tour.dart` + `ddp_bonus_flight.dart` («+X» volador) | intactos | **motor directo** del vuelo |
| `fire_service.dart` / `fire_vault.dart` (economía) | intactos | fuente de datos directa, sin puente |
| `FireState.kt` + method channels | intactos | idénticos (la cura v17.9.1 no se toca) |
| `ligareal/` | migración de la Liga | **patrón arquitectónico** a imitar |
| `reloj_colgado.dart`, `mini_flame.dart`, `calm_flame.dart` | widgets Flutter sueltos | base de la llama/día nativos |

**Lo que se jubila:** WebView de la casa, telar, piedra, 49
revisiones `_r*`, y de `lib/casa/` quedan de referencias solo las
partes con lógica pura reutilizable (estado visual, colores de ley).
El **Navegante NO se toca** en esta migración: su WebView es navegador
real de páginas y sigue igual.

## 3 · ARQUITECTURA OBJETIVO (patrón ligareal)

```
lib/casanativa/
  casanativa_app.dart      · shell + navegación (patrón ligareal/shell)
  casa_canvas.dart         · fondo/amanecer (CustomPainter, sin DOM)
  dia_nativo.dart          · el día: Text + DateFormat — inmutable
  fuego_nativo.dart        · contador con odómetro + llama (CustomPainter)
  hoja_pases_nativa.dart   · la hoja en widgets (modal bottom sheet)
  brasas_nativas.dart      · cosecha/brasas
  monje_nativo.dart        · pulso DND (canal directo, sin web)
  accesos_nativos.dart     · liga/ajustes/navegante/favoritos
```

- **Cero `setState` globales**: cada pieza es `StatefulWidget` con su
  propio estado (la lección del día que bailaba en la web).
- **Cero JSON bridge**: los datos van de `FireService` directo al
  widget (el telar muere).
- El día se formatea UNA vez por día, no en cada tick: el baile del
  día es imposible por construcción.

## 4 · FASES (cada una compilable y entregable por separado)

| Fase | Qué | Medible de salida |
|---|---|---|
| **M1** Núcleo | shell + día + fuego (odómetro, llama, vuelo «+X») | día y fuego perfectos POR CONSTRUCCIÓN + screenshots píxel vs web |
| **M2** Hoja | hoja de pases nativa (cero flash, app real primer frame) | hoja abre < 1 frame de montaje; cero «TikTok» por diseño |
| **M3** Narrativa | brasas, cosecha, amanecer | paridad de frases/estados |
| **M4** Monje + accesos | pulso DND, liga, ajustes, favoritas | checklist §L/K en nativo |
| **M5** Tour | paseo guiado nativo | paridad de pasos |
| **M6** Jubilación | borrar WebView + telar + piedra + `_r*` (7,3 MB) | APK −7,3 MB; arranque medido antes/después |
| **M7** Limpieza | `flutter analyze` 0 avisos, banco de tests de paridad | verde |

## 5 · RIESGOS (honestos)

1. **Paridad visual**: la web tiene años de detalles finos. Cada fase
   entrega comparación píxel lado a lado antes de avanzar.
2. **No se puede compilar aquí** (regla del Director): cada fase se
   verifica con `analyze` + tests + evidencia estática, y el Director
   compila en su PC.
3. **El Navegante y la Liga no se tocan** hasta que la Home nativa
   esté en verde completo.

## 6 · CRONOLOGÍA PROPUESTA

Una fase por sesión de trabajo, empezando por **M1** en cuanto el
Director diga «empieza». v17.9.1 (compilable) es la base sobre la que
se monta todo.
