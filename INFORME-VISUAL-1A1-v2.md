# FASE 2 · VISUAL 1:1 v2 — «El velo y la esquina»

Los 6 fallos visuales del dispositivo, corregidos contra el ORIGINAL
RENDERIZADO (mock bridge + captura 393×851@3x + layout_spec.json con
55 nodos medidos + render virtual del Compose con diff píxel a píxel),
no contra CSS leído a mano. Base: VISUAL-1A1 (compiló y abrió sin
crashes). Núcleo intocable intacto (MainActivity/FireState/MuroService/
VigilanteService/PaseFlotante/NaveganteActivity/proguard).

## Las 6 correcciones (verdad medida)

1. **Foto ancla** — ventana 361×(área−frase)dp, radio **10px** (la mat
   de r82), `ContentScale.Crop + Center`, grayscale (ColorMatrix), león
   de la casa por defecto; la frase pasa a bloque ESTÁTICO BAJO la foto
   (20dp colchón, +12 aire, Bebas 24sp/27,36) sin velo degradado (el
   original vivo no lo pinta: computed background none).
2. **Fecha** — ley r81: **MAYÚSCULAS** (text-transform: uppercase; el
   DOM del telar vive en minúsculas), auto-encogido eJ contra el ancho
   de la columna del reloj (22→15sp, suelo 11), W300, ls 0,37px FIJO,
   caja 1,32em; el reloj caja 0,97em (85,36dp) para que el Roboto de
   Android (1,1719em) no desplace la vertical 18dp.
3. **El velo** — reposo: filas+frase+divisoria baja OCULTAS (zona negra
   pura, jamás volcado del catálogo); pulsación larga (~500ms) revela
   (0,6s) y la casa lo vuelve a velar a los **5 s** (ley eN); sin
   arrastre ni menú abierto. Filas solo interactivas reveladas.
4. **Sin tabbar** — FuegoTabBar.kt BORRADO (16 archivos ui/*.kt);
   abajo SOLO el dock26: **48dp** medidos, 9,5sp ls 2,47px al 45%,
   colchón 16/10, a sangre + navigationBarsPadding. La Liga abre con
   swipe ← (canon view=liga → LigaScreen WebView nativa, Fase 3).
5. **Insignia del fuego (r82)** — capa ABSOLUTA arriba-derecha,
   **-68,2dp del cabezal** (fuera del flujo: no estira el cabezal);
   caja 108×148 +8dp visual (r86), número 34/11,5sp (preset r62
   PERFECTA) a -0,64dp; **LA LEY DEL ALFA AL CUADRADO**: flama.js
   dibuja las auras S(color, mult) con multiplicadores fracciones del
   propio alfa → centro a·a (glow 0,0625, no 0,25). El alfa fuerte con
   corte en 0,5 era EL ARO CIRCULAR. Ahora: alfa² + cola gaussiana
   (hasta 0,63) + desenfoque de 5 toques (BLUR_TAPS) en las lenguas.
6. **Vertical exacta** — 32+121,2+14,5+388,8+12,5+204+24+48 = **851**.
   Dock y under-empty a sangre; anchor-outer sangra 8px (foto a 16dp).

## Paridad (render virtual de la matemática Kotlin vs original)

Frase velada 3,04/255 · apps 0,00 · dock 8,24 · divisoria 10,06 ·
centroides de la insignia a 1–2,3dp · glow exterior (r≥50) ≈0. El
resto es motor de fuentes (FreeType vs Skia): las POSICIONES están
clavadas con lineHeight explícitos (0,97/1,32/1,5em).

## Dif contra VISUAL-1A1

10 modificados · 1 borrado (FuegoTabBar.kt) · 695 entradas.
La defensa del ClassCastException (lectura multiforma de SharedPreferences)
y el fix FuegoType:98 (TextStyle sin overflow) siguen dentro.
Auditoría estática doble: LIMPIA (imports, recursos, when exhaustivo,
núcleo intocable, applicationId).
