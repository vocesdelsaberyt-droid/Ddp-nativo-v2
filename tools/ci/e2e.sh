#!/usr/bin/env bash
# v17.9.11 · E2E real de la casa (360x800, DPR 480).
# El runner del emulador ejecuta su `script` LÍNEA A LÍNEA con sh -c:
# los `for`/funciones multilínea morían. Esta_corrida vive en UN bash.
set -e
cd "$GITHUB_WORKSPACE"
mkdir -p screenshots
adb shell wm size 1080x2400
adb shell wm density 480
adb install -r "$APK_PATH"
adb shell cmd package set-home-activity com.fuego.launcher/.ui.HomeActivity >/dev/null 2>&1 || true
adb shell pm disable-user --user 0 com.google.android.apps.wellbeing >/dev/null 2>&1 || true
adb shell pm disable-user --user 0 com.google.android.as >/dev/null 2>&1 || true
adb shell pm disable-user --user 0 com.google.android.as.oss >/dev/null 2>&1 || true
sleep 2

# ── 0 · SEMBRAR LA CASA REAL: 4 favoritas + 1 PASE + frase ──
# La verdad de la casa nace en las MISMAS llaves que lee la app
# (FlutterSharedPreferences + fuego_fire_state). Sin simular nada.
SEM_PKGS=""
for p in com.android.settings com.android.camera2 com.android.calculator2 com.android.deskclock; do
  if adb shell pm list packages 2>/dev/null | tr -d '\r' | grep -q "^package:$p$"; then
    SEM_PKGS="$SEM_PKGS $p"
  fi
done
if [ "$(echo $SEM_PKGS | wc -w)" -lt 4 ]; then
  # El --brief de query-activities imprime «13 activities found:» y luego
  # «Activity #0: ... com.android.calendar»: el paquete es el ÚLTIMO token.
  SEM_PKGS=$(adb shell cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER 2>/dev/null \
    | tr -d '\r' | grep -v 'activities found' | awk '{print $NF}' \
    | grep -E '^[a-zA-Z0-9_.]+$' | grep -v '^com.fuego.launcher$' | head -4 | tr '\n' ' ')
fi
echo "FAVORITAS SEMBRADAS: $SEM_PKGS"
FAV_JSON=$(echo $SEM_PKGS | python3 -c 'import sys,json; print(json.dumps(sys.stdin.read().split()))')
PASE_PKG=$(echo $SEM_PKGS | awk '{print $1}')
PASE_JSON=$(python3 -c 'import json,sys; print(json.dumps([sys.argv[1]]))' "$PASE_PKG")
echo "PASE SEMBRADO EN: $PASE_PKG"
mkdir -p /tmp/seed
sembrar_casa() {
  local frase="$1"
  cat > /tmp/seed/FlutterSharedPreferences.xml <<XML
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
  <string name="flutter.fuego_favoritas">VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu!$FAV_JSON</string>
  <string name="flutter.fuego_phrase">$frase</string>
  <string name="flutter.fuego_phrase_rest">velo</string>
  <string name="flutter.fuego_ci_pase">VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu!$PASE_JSON</string>
</map>
XML
  cat > /tmp/seed/fuego_fire_state.xml <<XML
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
  <string-set name="restricted_apps">
    <string>$PASE_PKG</string>
  </string-set>
</map>
XML
  # adb shell une los argumentos con espacios y PIERDE las comillas del
  # sh -c: hay que pasarle UN solo string con las comillas internas.
  adb shell "run-as com.fuego.launcher sh -c 'mkdir -p shared_prefs'" || true
  adb shell "run-as com.fuego.launcher sh -c 'cat > shared_prefs/FlutterSharedPreferences.xml'" < /tmp/seed/FlutterSharedPreferences.xml
  adb shell "run-as com.fuego.launcher sh -c 'cat > shared_prefs/fuego_fire_state.xml'" < /tmp/seed/fuego_fire_state.xml
}
sembrar_casa "NO APAGARÉ MI FUEGO INTERIOR POR UNA DISTRACCIÓN"
echo "== SEMILLA =="; adb shell run-as com.fuego.launcher cat shared_prefs/FlutterSharedPreferences.xml || true

curar_anr() {
  for i in 1 2 3 4 5 6; do
    adb shell uiautomator dump /sdcard/probe.xml >/dev/null 2>&1 || true
    PROBE=$(adb shell cat /sdcard/probe.xml 2>/dev/null)
    if echo "$PROBE" | grep -q "isn.t responding"; then
      adb shell input tap 540 1460; sleep 10; continue
    fi
    return 0
  done
  return 0
}
esperar_home() {
  for t in 1 2 3 4 5 6 7 8; do
    adb shell uiautomator dump /sdcard/probe.xml >/dev/null 2>&1 || true
    D=$(adb shell cat /sdcard/probe.xml 2>/dev/null)
    echo "$D" | grep -q "isn.t responding" && { adb shell input tap 540 1460; sleep 8; continue; }
    echo "$D" | grep -q 'resource-id="anchor-photo"' && return 0
    adb shell am start -n com.fuego.launcher/.ui.HomeActivity >/dev/null 2>&1
    sleep 4
  done
  return 0
}
arrancar() {
  adb shell am force-stop com.fuego.launcher
  sleep 2
  adb shell am start -n com.fuego.launcher/.ui.HomeActivity
  sleep "${1:-20}"
  curar_anr
  esperar_home
}
revelar() {
  # El input swipe a veces no despierta el velo; el motionevent DOWN/UP
  # a 1 s sí. El curar_anr NO va aquí: su dump lento consumía los 5 s del
  # velo y el orden_antes del 05 ya salía en reposo (sin filas).
  adb shell input motionevent DOWN 540 1687
  sleep 1
  adb shell input motionevent UP 540 1687
  sleep 1
}
capturar() {
  # PRIMERO la captura (el velo de 5 s y el menú de 6 s son cortos bajo
  # SwiftShader); el XML para las aserciones se toma después.
  adb exec-out screencap -p > "screenshots/$1.png"
  adb shell uiautomator dump "/sdcard/$1.xml" >/dev/null 2>&1 || true
  adb pull "/sdcard/$1.xml" "screenshots/$1.xml" >/dev/null 2>&1 || true
  curar_anr
}

# ── 01 · HOME EN REPOSO (foto + dock; la frase y las apps veladas) ──
adb shell am start -n com.fuego.launcher/.ui.HomeActivity
sleep 45
curar_anr
esperar_home
capturar 01_home_reposo

# ── 02 · HOME REVELADA (arranque limpio + revelado: la primera
# pulsación larga tras el arranque del 01 no siempre despierta el velo)
arrancar 20
revelar
sleep 1
capturar 02_home_revelada

# ── 03 · FRASE CORTA (1 línea, centrada en su hueco reservado) ────
adb shell am force-stop com.fuego.launcher
sleep 2
sembrar_casa "RESPIRA Y SIGUE"
arrancar 20
revelar
sleep 1
capturar 03_home_frase_corta

# ── 04 · MENÚ CONTEXTUAL CON TEMPORIZADOR (5 chips + 6 s) ────────
adb shell input swipe 540 1687 540 1687 900
sleep 1
for t in 1 2 3 4 5; do
  adb shell uiautomator dump /sdcard/probe.xml >/dev/null 2>&1 || true
  D=$(adb shell cat /sdcard/probe.xml 2>/dev/null)
  echo "$D" | grep -q "DESINSTALAR" && ! echo "$D" | grep -q "isn.t responding" && break
  echo "$D" | grep -q "isn.t responding" && { adb shell input tap 540 1460; sleep 8; } || { adb shell input swipe 540 1687 540 1687 900; }
  sleep 2
done
capturar 04_home_menu_temporizador

# ── 05 · DRAG & DROP REAL (fila 1 → fila 3, con prueba visual) ────
arrancar 20
revelar
adb shell uiautomator dump /sdcard/orden_antes.xml >/dev/null 2>&1
adb pull /sdcard/orden_antes.xml screenshots/orden_antes.xml >/dev/null 2>&1 || true
adb shell input motionevent DOWN 540 1687
sleep 1
adb shell input motionevent MOVE 540 1800
adb shell input motionevent MOVE 540 1900
sleep 1
# El dump del orden FINAL se toma CON EL DEDO AÚN ABAJO: así el velo
# sigue abierto y las filas viven; luego se suelta y se captura el orden.
adb shell uiautomator dump /sdcard/orden_despues.xml >/dev/null 2>&1
adb pull /sdcard/orden_despues.xml screenshots/orden_despues.xml >/dev/null 2>&1 || true
adb shell input motionevent UP 540 1900
sleep 1
adb exec-out screencap -p > screenshots/05_home_drag_reordenado.png
adb shell uiautomator dump /sdcard/05_home_drag_reordenado.xml >/dev/null 2>&1
adb pull /sdcard/05_home_drag_reordenado.xml screenshots/05_home_drag_reordenado.xml >/dev/null 2>&1 || true
# persistencia: force-stop + relanzo, el orden debe seguir vivo
arrancar 20
revelar
adb shell uiautomator dump /sdcard/orden_reinicio.xml >/dev/null 2>&1
adb pull /sdcard/orden_reinicio.xml screenshots/orden_reinicio.xml >/dev/null 2>&1 || true

# ── 06 · CAJÓN CON SELLO PASE ──────────────────────────────────────
adb shell input touchscreen swipe 900 1200 150 1200 300
sleep 3
for t in 1 2 3 4 5; do
  adb shell uiautomator dump /sdcard/probe.xml >/dev/null 2>&1 || true
  D=$(adb shell cat /sdcard/probe.xml 2>/dev/null)
  echo "$D" | grep -q "PASE" && ! echo "$D" | grep -q "isn.t responding" && break
  echo "$D" | grep -q "isn.t responding" && { adb shell input tap 540 1460; sleep 8; } || { adb shell input touchscreen swipe 900 1200 150 1200 300; }
  sleep 2
done
capturar 06_cajon_sello_pase

# ── 07 · LA HOJA DE PASES ABierta (toca la fila PASE) ────────────
adb shell uiautomator dump /sdcard/ui_tap.xml >/dev/null 2>&1 || true
adb pull /sdcard/ui_tap.xml /tmp/ui_tap.xml >/dev/null 2>&1 || true
TAP=$(python3 - <<'PY'
import re
try:
    t = open('/tmp/ui_tap.xml', encoding='utf-8', errors='replace').read()
except Exception:
    t = ''
m = re.search(r'<node[^>]*text="PASE"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', t)
if m:
    x1, y1, x2, y2 = map(int, m.groups())
    print((x1 + x2) // 2, (y1 + y2) // 2)
PY
)
if [ -n "$TAP" ]; then adb shell input tap $TAP; else adb shell input tap 540 500; fi
sleep 22
curar_anr
capturar 07_hoja_pases_abierta

# ── 08 · CAJÓN + BUSCADOR + RIEL A-Z ─────────────────────────────
adb shell input keyevent 4
sleep 3
adb shell input touchscreen swipe 900 1200 150 1200 300
sleep 3
adb shell input tap 540 280
sleep 2
adb shell input text "A"
sleep 2
for t in 1 2 3; do
  adb shell uiautomator dump /sdcard/probe.xml >/dev/null 2>&1 || true
  D=$(adb shell cat /sdcard/probe.xml 2>/dev/null)
  echo "$D" | grep -q 'resource-id="dr-rail"' && break
  adb shell input tap 540 280; sleep 2; adb shell input text "A"; sleep 2
done
capturar 08_cajon_buscador_riel

# ── 09 · gfxinfo: scroll del cajón + medición de frames ─────────
adb shell dumpsys gfxinfo com.fuego.launcher reset >/dev/null 2>&1
adb shell input touchscreen swipe 540 1500 540 500 250
sleep 1
adb shell input touchscreen swipe 540 500 540 1500 250
sleep 1
adb shell input touchscreen swipe 540 1500 540 500 250
sleep 2
adb shell dumpsys gfxinfo com.fuego.launcher > screenshots/gfxinfo.txt

# ── 10 · monkey 250 + guardián de crashes ───────────────────────
timeout 180 adb shell monkey -p com.fuego.launcher -c android.intent.category.LAUNCHER --throttle 150 -v 250 > screenshots/monkey_log.txt || echo "monkey interrumpido (no fatal)" >> screenshots/monkey_log.txt
adb logcat -d -s AndroidRuntime:E > screenshots/crashes_logcat.txt || true
sh -c 'if grep -q "Process: com.fuego.launcher" screenshots/crashes_logcat.txt; then echo "CRASH DE LA CASA DETECTADO:"; grep -B3 "Process: com.fuego.launcher" screenshots/crashes_logcat.txt; fi' || true
[ -s screenshots/crashes_logcat.txt ] || echo "(logcat sin entradas AndroidRuntime — guardian limpio)" > screenshots/crashes_logcat.txt
