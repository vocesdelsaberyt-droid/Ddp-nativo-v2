# Laboratorio de la casa · v17.9.0

Banco de verificación REAL de la capa web (usado para curar y medir el
día, el fuego y la hoja de pases). No forma parte del APK: son las
herramientas + la evidencia en bruto.

## Cómo reproducir las mediciones

```bash
# 1 · servir la casa real (con la inyección exacta del servidor Dart:
#     pulso + BOOT + telar + piedra + aliento)
python3 servir_casa.py ../../assets/web85 8123

# 2 · medir geometría (día/reloj/llama/número) en el tiempo
#     (arranque · cambios de número · hoja de pases · voz)
python3 medir.py http://127.0.0.1:8123/ salida.json
python3 analizar.py salida.json

# 3 · pruebas específicas
python3 flash_test.py          # 0 frames sin «de» / talla estable
python3 test_tiktok_flash.py  # 0 frames con TIKTOK
python3 test_zonas.py         # convergencia del blanco del vuelo (140 ms)
python3 test_resize.py        # redimensionado
python3 cuenta_mutaciones.py  # salud de observadores (117/3 s = baseline)
```

Requisitos: Python 3 + Playwright (chromium). Requiere además la ruta
`_kMedir` idéntica a `lib/casa/casa_tour.dart` (ya alineada).

## Evidencia en bruto incluida

- `medidas_v1772.json` — la base v17.7.2 ANTES de la cura (617 muestras:
  el «de» desaparece, talla 18→15 px, llama salta 3,9 px — medido).
- `medidas_v1780.json` — la base v17.8.0 ANTES de la cura (619 muestras:
  el mismo baile — herida compartida, no regresión nueva).
- `medidas_final_r130_r131.json` — CON las leyes r130+r131 (619 muestras:
  solo cambian el número y el crecimiento 99→100; día/llama fijos).
