#!/usr/bin/env bash
# v17.9.13 · E2E real de la casa (360x800, DPR 480) — LA CERTIFICACIÓN DE
# LOS 5 DEFECTOS DEL REDMI. El runner del emulador ejecuta su `script`
# LÍNEA A LÍNEA con sh -c: esta_corrida vive en UN bash invocado por él.
#
#   01 home reposo        · la divisoria respira (fecha 7,34dp · 45/100 6,42dp)
#   02 home revelada      · la frase larga de 2 líneas + las CUATRO
#   03 foto zoom          · doble toque → spring 2,5× (semántica «Zoom 2,5x»)
#   04 menú temporizador  · «DESINSTALAR» COMPLETO + la barra ámbar de 6 s
#   05 drag limitado      · dedo al infinito, la fila NO sale del contenedor
#   06 cajón sellos PASE  · juego/social/tienda SÍ · telegram/música NO
#   07 hoja de pases      · LA NUEVA: tokens + 4 dosis + TU MEDIDA + CANCELAR
#   08 cajón buscador     · cápsula encendida + riel A-Z a la derecha
set -e
cd "$GITHUB_WORKSPACE"
mkdir -p screenshots
adb shell wm size 1080x2400
adb shell wm density 480

# ── 0 · LA SIEMBRA DEL CAJÓN REAL (el defecto ④): cinco APKs de prueba ─
# juego / social / tienda llevarán PASE; telegram y música NO. Se instalan
# ANTES de la primera arranque de la casa (el catálogo del cajón respira
# del PackageManager en vivo).
bash "$GITHUB_WORKSPACE/tools/ci/semilla_testapps.sh"

adb install -r "$APK_PATH"
adb shell cmd package set-home-activity com.fuego.launcher/.ui.HomeActivity >/dev/null 2>&1 || true
adb shell pm disable-user --user 0 com.google.android.apps.wellbeing >/dev/null 2>&1 || true
adb shell pm disable-user --user 0 com.google.android.as >/dev/null 2>&1 || true
adb shell pm disable-user --user 0 com.google.android.as.oss >/dev/null 2>&1 || true
sleep 2

# ── 1 · SEMBRAR LA CASA: 4 favoritas + frase + bolsillo de 5 pases ─────
# (sin PASE manual: el sello de la v17.9.13 nace de LA LEY AUTOMÁTICA —
#  PaseLaw — igual que en el Redmi).
SEM_PKGS=""
for p in com.android.settings com.android.camera2 com.android.calculator2 com.android.deskclock com.fuego.test.music; do
  if adb shell pm list packages 2>/dev/null | tr -d '\r' | grep -q "^package:$p$"; then
    SEM_PKGS="$SEM_PKGS $p"
  fi
done
if [ "$(echo $SEM_PKGS | wc -w)" -lt 4 ]; then
  SEM_PKGS=$(adb shell cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER 2>/dev/null \
    | tr -d '\r' | grep -v 'activities found' | awk '{print $NF}' \
    | grep -E '^[a-zA-Z0-9_.]+$' | grep -v '^com.fuego.launcher$' | head -4 | tr '\n' ' ')
fi
echo "FAVORITAS SEMBRADAS: $SEM_PKGS"
FAV_JSON=$(echo $SEM_PKGS | python3 -c 'import sys,json; print(json.dumps(sys.stdin.read().split()))')
mkdir -p /tmp/seed
sembrar_casa() {
  local frase="$1"
  cat > /tmp/seed/FlutterSharedPreferences.xml <<XML
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
  <string name="flutter.fuego_favoritas">VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu!$FAV_JSON</string>
  <string name="flutter.fuego_phrase">$frase</string>
  <string name="flutter.fuego_phrase_rest">velo</string>
</map>
XML
  cat > /tmp/seed/fuego_fire_state.xml <<XML
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
  <int name="passes_available" value="5"/>
</map>
XML
  adb shell "run-as com.fuego.launcher sh -c 'mkdir -p shared_prefs'" || true
  adb shell "run-as com.fuego.launcher sh -c 'cat > shared_prefs/FlutterSharedPreferences.xml'" < /tmp/seed/FlutterSharedPreferences.xml
  adb shell "run-as com.fuego.launcher sh -c 'cat > shared_prefs/fuego_fire_state.xml'" < /tmp/seed/fuego_fire_state.xml
}
sembrar_casa "NO APAGARÉ MI FUEGO INTERIOR POR UNA DISTRACCIÓN"
echo "== SEMILLA =="; adb shell run-as com.fuego.launcher cat shared_prefs/FlutterSharedPreferences.xml || true

# v17.9.13-r34 · LA CORONACIÓN DE LA VERDAD: tras la siembra (installs que
# SÍ deben morir si fallan) el riel vivo pasa a set +e — r33 murió con exit
# 124 en la sección 08 porque un `D=$(timeout … adb shell cat …)` hereda el
# 124 del timeout bajo set -e y un hipo de adb mató la corrida entera a
# cuatro capturas del final. A partir de aquí NINGÚN hipo mata: el juez
# único del verde/rojo es la certificación Python (certificar_8.py), que
# decide con la verdad medida, no con la salud del cristal.
set +e

# v17.9.13-r27 · EL MATADOR DEL ANR AJENO: la casa ya es la HOME del
# cristal — el launcher del sistema (Quickstep/Launcher3) sobra y es la
# fuente del ANR que rebiene cada 5 s bajo SwiftShader (cada rebote cuelga
# los dumps y la corrida entera). La casa manda: el ajeno, SIN VIDA.
adb shell cmd package set-home-activity com.fuego.launcher/.ui.HomeActivity >/dev/null 2>&1 || true
LANZ=$(timeout 10 adb shell cmd package resolve-activity --brief -c android.intent.category.HOME 2>/dev/null \
  | tr -d '\r' | grep -v '^com.fuego.launcher' | grep -v '^$' | grep -oE '^[a-zA-Z0-9_.]+/[a-zA-Z0-9_.$]+' | head -1 | cut -d/ -f1) || true
echo "LANZADOR AJENO DETECTADO: ${LANZ:-ninguno}"
if [ -n "$LANZ" ]; then
  timeout 12 adb shell pm disable-user --user 0 "$LANZ" >/dev/null 2>&1 || true
  echo "LANZADOR AJENO SIN VIDA: $LANZ"
fi

# v17.9.13-r22 · EL BOTÓN «CLOSE APP» POR SUS BOUNDS: el ANR ajeno de
# Quickstep (el launcher del sistema que la casa sustituye) reviene cada
# 5 s si se le da «Wait» — la cura es MATARLO (aerr_close) y seguir con la
# casa. Sin Quickstep no hay ANR que vuelva.
toca_anr() {
  local D="$1" BOX NUMS
  BOX=$(echo "$D" | tr '<' '\n' | grep 'aerr_close' \
    | grep -o 'bounds="\[[0-9]*,[0-9]*\]\[[0-9]*,[0-9]*\]"' | head -1)
  [ -n "$BOX" ] || BOX=$(echo "$D" | tr '<' '\n' | grep 'aerr_wait' \
    | grep -o 'bounds="\[[0-9]*,[0-9]*\]\[[0-9]*,[0-9]*\]"' | head -1)
  if [ -n "$BOX" ]; then
    NUMS=$(echo "$BOX" | sed 's/[^0-9]/ /g')
    set -- $NUMS
    timeout 12 adb shell input tap $(( ($1 + $3) / 2 )) $(( ($2 + $4) / 2 ))
  else
    timeout 12 adb shell input tap 540 1386
  fi
}
revivir() {  # v17.9.13-r31 · EL GUARDIÁN DE LA CONEXIÓN: si el dispositivo
  # se fue (adb en «waiting for device» eterno mató r30 a las 6 h), se
  # revive ACOTADO: wait-for-device con tope · reinicio del server adb ·
  # reboot del emulador · espera de boot. Jamás un wait infinito.
  timeout -k 5 15 adb get-state >/dev/null 2>&1 && return 0
  echo "revivir: dispositivo sordo — kill-server + start-server"
  timeout -k 5 15 adb kill-server >/dev/null 2>&1 || true
  timeout -k 5 20 adb start-server >/dev/null 2>&1 || true
  sleep 5
  timeout -k 5 30 adb wait-for-device 2>/dev/null || true
  timeout -k 5 15 adb get-state >/dev/null 2>&1 && return 0
  echo "revivir: sigue sordo — reboot del emulador"
  timeout -k 5 15 adb reboot >/dev/null 2>&1 || true
  for b in $(seq 1 30); do
    B=$(timeout -k 5 10 adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r\n ') || true
    [ "$B" = "1" ] && { echo "revivir: boot completado en el intento $b"; return 0; }
    sleep 6
  done
  echo "revivir: emulador sin vida tras reboot (la corrida sigue, la verdad manda)"
  return 1
}
curar_anr() {
  for i in 1 2 3 4; do
    timeout 20 adb shell uiautomator dump /sdcard/probe.xml >/dev/null 2>&1 || true
    PROBE=$(timeout -k 5 10 adb shell cat /sdcard/probe.xml 2>/dev/null) || true
    if echo "$PROBE" | grep -q "isn.t responding"; then
      toca_anr "$PROBE"; sleep 4; continue
    fi
    return 0
  done
  return 0
}
esperar_home() {
  for t in 1 2 3 4 5 6 7 8; do
    timeout 20 adb shell uiautomator dump /sdcard/probe.xml >/dev/null 2>&1 || true
    D=$(timeout -k 5 10 adb shell cat /sdcard/probe.xml 2>/dev/null) || true
    echo "$D" | grep -q "isn.t responding" && { toca_anr "$D"; sleep 4; continue; }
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
  timeout 12 adb shell input motionevent DOWN 540 1687
  sleep 1
  timeout 12 adb shell input motionevent UP 540 1687
  sleep 1
}
capturar() {
  # v17.9.13-r19 · EL GUARDIÁN DEL SERVIDOR adb: si la conexión respira
  # mal, el server renace antes de la captura; y el screencap reienta UNA
  # vez (los hipo de adb bajo SwiftShader no matan la certificación).
  adb get-state >/dev/null 2>&1 || { adb start-server >/dev/null 2>&1 || true; sleep 5; }
  # v17.9.13-r30 · EL DUMP PRIMERO: la semántica manda y envejece (el velo
  # re-duerme, la barra vive 6 s) — el dump nace ANTES y el PNG después.
  revivir || true
  timeout 20 adb shell uiautomator dump "/sdcard/$1.xml" >/dev/null 2>&1 || true
  timeout -k 5 30 adb pull "/sdcard/$1.xml" "screenshots/$1.xml" >/dev/null 2>&1 || true
  # v17.9.13-r28 · EL DUMP COMPLETO: bajo la casa viva los dumps salen
  # PARCIALES (la llama invalida nodos) — si el árbol respira raquítico,
  # se dumpea OTRA vez y la última verdad manda.
  # v17.9.13-r31 · EL CONTEO SANO: grep -c con 0 hallazgos sale con código
  # 1 y «|| echo 0» devolvía DOS líneas (0\n0) — el [ ] moría con «integer
  # expected» y el salvavidas jamás corría. awk cuenta siempre UNA línea.
  NODOS=$(awk '{n+=gsub(/<node/,"")} END{print n+0}' "screenshots/$1.xml" 2>/dev/null) || true
  if [ "${NODOS:-0}" -lt 12 ]; then
    sleep 2
    timeout 20 adb shell uiautomator dump "/sdcard/$1.xml" >/dev/null 2>&1 || true
    timeout -k 5 30 adb pull "/sdcard/$1.xml" "screenshots/$1.xml" >/dev/null 2>&1 || true
  fi
  timeout 25 adb exec-out screencap -p > "screenshots/$1.png" || { sleep 3; timeout 25 adb exec-out screencap -p > "screenshots/$1.png"; }
  curar_anr
}
doble_toque() {  # v17.9.13-r24 · LOS DOS TOQUES EN PARALELO DESDE EL HOST:
  # el arranque de cada `input` en el emulador cuesta ~300 ms — dos `input
  # tap` seguidos distaban MÁS del doble-toque (300 ms) del detector y la
  # foto leía dos toques sueltos. Los cuatro motionevents parten del host
  # (roundtrips locales ~30 ms) con huecos de 80/180 ms — dentro del aire.
  timeout 12 adb shell input motionevent DOWN $1 $2 &
  sleep 0.08
  timeout 12 adb shell input motionevent UP $1 $2
  sleep 0.18
  timeout 12 adb shell input motionevent DOWN $1 $2 &
  sleep 0.08
  timeout 12 adb shell input motionevent UP $1 $2
  wait
}

# ── v18.0.1 · EL CAJÓN ENTRA AUN CON SWIFTSHADER DESPISTADO ───────────
# La corrida del tag v17.9.14 lo delató (24 PASS · 26 FAIL · toda la
# cascada 06/07/08 muerta tras UN solo swipe): el `input touchscreen swipe`
# de 300 ms muere sin cruzar el slop del pager cuando el emulador degrada
# los MOVE bajo SwiftShader (el WARN del flujo 05 es el mismo morro).
# La ley nueva: 600 ms y hasta 4 intentos, con sondeo del riel entre
# intentos — JAMÁS keyevent 4 dentro del bucle (el ATRÁS sin BackHandler
# en la home mata la actividad y la casa entera se apaga).
abre_cajon() {
  for i in 1 2 3 4; do
    timeout 12 adb shell input touchscreen swipe 150 1200 900 1200 600
    sleep 3
    timeout 20 adb shell uiautomator dump /sdcard/cajon_probe.xml >/dev/null 2>&1 || true
    D=$(timeout -k 5 10 adb shell cat /sdcard/cajon_probe.xml 2>/dev/null) || true
    if echo "$D" | grep -q 'dr-rail\|dr-buscador\|Prueba'; then
      echo "CAJÓN abierto (intento $i)"
      return 0
    fi
    echo "cajón dormido (intento $i) — el dedo repite"
  done
  echo "AVISO: el cajón no abrió tras 4 intentos (SwiftShader)"
}

# ── 01 · HOME EN REPOSO (foto + dock; la divisoria respira) ────────────
adb shell am start -n com.fuego.launcher/.ui.HomeActivity
sleep 45
curar_anr
esperar_home
capturar 01_home_reposo

# ── 02 · EL ZOOM DE LA FOTO (doble toque → 2,5×, defecto ②) ────────────
ZOOM_OK=0
for t in 1 2 3 4; do
  doble_toque 540 1032
  sleep 4
  timeout 20 adb shell uiautomator dump /sdcard/zoom.xml >/dev/null 2>&1 || true
  D=$(timeout -k 5 10 adb shell cat /sdcard/zoom.xml 2>/dev/null) || true
  if echo "$D" | grep -q "Zoom 2,5x"; then ZOOM_OK=1; break; fi
  # v17.9.13-r24 · EL PULSO DEL INTENTO en el log (la verdad del desc para
  # el siguiente ciclo, sin sakar la casa del cristal: jamás ATRÁS aquí).
  echo "ZOOM intento $t: $(echo "$D" | grep -o 'Zoom [0-9,]*x' | head -1)"
done
capturar 03_home_foto_zoom
if [ "$ZOOM_OK" = "1" ]; then
  echo "ZOOM 2,5x vivo en la semántica — PASS"
else
  echo "FALLO: la semántica de la foto no reportó «Zoom 2,5x» tras el doble toque"
fi
# devolver la foto a su 1,0× para el resto de la corrida (solo si el zoom
# despertó — con el gesto muerto, un doble toque más la abriría sin cura)
if [ "$ZOOM_OK" = "1" ]; then
  doble_toque 540 1032
  sleep 3
fi

# ── 03 · HOME REVELADA (arranque limpio + revelado: frase 2 líneas) ────
# v17.9.13-r32 · LA CACERÍA DEL VELO: r31 lo midió — la revelación despierta
# ~a la mitad de las veces bajo SwiftShader (la sección 05 la vio viva, la
# 02 la durmió dos veces seguidas). Nada de capturar a ciegas: cada intento
# revela, SONDEA y si las CUATRO + la frase larga respiran en el probe, el
# probe MISMO es la captura (la ventana de 5 s del velo no perdona al
# capturar completo). Cuatro intentos y la verdad manda.
arrancar 20
REVELA_OK=0
for t in 1 2 3 4; do
  revelar
  timeout 20 adb shell uiautomator dump /sdcard/probe.xml >/dev/null 2>&1 || true
  D=$(timeout -k 5 10 adb shell cat /sdcard/probe.xml 2>/dev/null) || true
  # v17.9.13-r33 · EL CONTEO DE OCURRENCIAS: el XML del dump llega en UNA
  # sola línea — contar LÍNEAS (grep -c · awk /pat/{n++}) siempre decía 1
  # y vetaba cacerías verdaderas. gsub cuenta lo que de verdad hay.
  FILAS=$(awk '{n+=gsub(/home-app-row/,"")} END{print n+0}' <<< "$D") || true
  echo "REVELA intento $t: filas=$FILAS frase_larga=$(echo "$D" | grep -c 'NO APAGARÉ' | head -1)"
  echo "$D" | grep -q "isn.t responding" && { toca_anr "$D"; sleep 4; arrancar 12; continue; }
  if [ "$FILAS" -ge 3 ] && echo "$D" | grep -q "NO APAGARÉ"; then
    # LA CAZA INMEDIATA: el probe YA ES el XML revelado; el PNG nace ahora
    timeout -k 5 30 adb pull /sdcard/probe.xml screenshots/02_home_revelada.xml >/dev/null 2>&1 || true
    timeout 25 adb exec-out screencap -p > screenshots/02_home_revelada.png || true
    REVELA_OK=1
    break
  fi
  sleep 1
done
if [ "$REVELA_OK" != "1" ]; then
  echo "REVELA: los cuatro intentos la durmieron — captura residual y verdad manda"
  capturar 02_home_revelada
fi
curar_anr

# ── 04 · MENÚ CONTEXTUAL CON TEMPORIZADOR («DESINSTALAR» entero) ───────
# v17.9.13 · EL MENÚ NACE CON EL DEDO AÚN APOYADO (el defecto ③ del Redmi):
# la casa abre la barra a los 500 ms, sin esperar a que el dedo suelte. El
# dump y el PNG se toman CON EL DEDO ABAJO — la verdad del gesto real.
MENU_OK=0
for t in 1 2 3; do
  curar_anr
  # revelar la zona (toque corto) y esperar a que las filas respiren
  timeout 12 adb shell input motionevent DOWN 540 1687
  sleep 0.8
  timeout 12 adb shell input motionevent UP 540 1687
  sleep 0.6
  # EL DEDO SE QUEDA APOYADO: a los 500 ms nace la barra contextual.
  timeout 12 adb shell input motionevent DOWN 540 1687
  sleep 1.4
  # la captura vive MIENTRAS EL DEDO RESPIRA: dump primero, PNG después
  rm -f screenshots/04_home_menu_temporizador.xml
  timeout 20 adb shell uiautomator dump /sdcard/04_home_menu_temporizador.xml >/dev/null 2>&1 || true
  adb pull /sdcard/04_home_menu_temporizador.xml screenshots/04_home_menu_temporizador.xml >/dev/null 2>&1 || true
  if grep -q "DESINSTALAR" screenshots/04_home_menu_temporizador.xml 2>/dev/null; then
    timeout 25 adb exec-out screencap -p > screenshots/04_home_menu_temporizador.png || true
    MENU_OK=1
  fi
  timeout 12 adb shell input motionevent UP 540 1687
  if [ "$MENU_OK" = "1" ]; then break; fi
  echo "MENU intento $t (dedo abajo): $(grep -c DESINSTALAR screenshots/04_home_menu_temporizador.xml 2>/dev/null || true)"
  sleep 2
done
if [ "${MENU_OK:-0}" = "0" ]; then
  # respaldo: la barra sigue viva tras soltar (su temporizador de 6 s)
  capturar 04_home_menu_temporizador
fi

# ── 05 · DRAG LIMITADO (el defecto ③: el dedo al infinito) ─────────────
arrancar 20
revelar
timeout 20 adb shell uiautomator dump /sdcard/orden_antes.xml >/dev/null 2>&1
adb pull /sdcard/orden_antes.xml screenshots/orden_antes.xml >/dev/null 2>&1 || true
# Fila 1 abajo; el dedo baja HASTA EL FONDO DEL CRISTAL (y=2300, el pie de
# la cuarta fila vive a ~2270): la caja de la fila JAMÁS cruza ese pie.
timeout 12 adb shell input motionevent DOWN 540 1687
sleep 1
timeout 12 adb shell input motionevent MOVE 540 1900
timeout 12 adb shell input motionevent MOVE 540 2100
timeout 12 adb shell input motionevent MOVE 540 2300
timeout 12 adb shell input motionevent MOVE 540 2300
sleep 1
# EL ORDEN FINAL SE DUMPEA CON EL DEDO AÚN ABAJO: la fila flotante vive.
timeout 20 adb shell uiautomator dump /sdcard/orden_despues.xml >/dev/null 2>&1
adb pull /sdcard/orden_despues.xml screenshots/orden_despues.xml >/dev/null 2>&1 || true
timeout 25 adb exec-out screencap -p > screenshots/05_home_drag_limitado.png
timeout 12 adb shell input motionevent UP 540 2300
sleep 1
timeout 20 adb shell uiautomator dump /sdcard/05_home_drag_limitado.xml >/dev/null 2>&1
adb pull /sdcard/05_home_drag_limitado.xml screenshots/05_home_drag_limitado.xml >/dev/null 2>&1 || true
# persistencia: force-stop + relanzo, el orden debe seguir vivo
arrancar 20
revelar
timeout 20 adb shell uiautomator dump /sdcard/orden_reinicio.xml >/dev/null 2>&1
adb pull /sdcard/orden_reinicio.xml screenshots/orden_reinicio.xml >/dev/null 2>&1 || true

# ── 06 · CAJÓN CON SELLOS PASE DE VERDAD (el defecto ④) ────────────────
abre_cajon
sleep 1
# v17.9.13-r21 · UN SOLO RIEL CHICO: el clúster «Prueba» vive justo bajo
# el plegue (Ajedrez asomaba a 696dp con la fila cortada); 233dp de riel
# lo centra entero con su sello. El sondeo reienta CHICO (jamás el salto
# de r20 que dejó el clúster tres pantallas arriba).
timeout 12 adb shell input touchscreen swipe 540 1900 540 1200 300
sleep 2
for t in 1 2 3 4 5; do
  timeout 20 adb shell uiautomator dump /sdcard/probe.xml >/dev/null 2>&1 || true
  D=$(timeout -k 5 10 adb shell cat /sdcard/probe.xml 2>/dev/null) || true
  echo "$D" | grep -q "Prueba Ajedrez" && ! echo "$D" | grep -q "isn.t responding" && break
  echo "$D" | grep -q "isn.t responding" && { toca_anr "$D"; sleep 8; } || { timeout 12 adb shell input touchscreen swipe 540 1900 540 1200 300; }
  sleep 2
done
capturar 06_cajon_sello_pase

# ── 07 · LA HOJA DE PASES NUEVA (el defecto ⑤: toca la fila del juego) ─
timeout 20 adb shell uiautomator dump /sdcard/ui_tap.xml >/dev/null 2>&1 || true
adb pull /sdcard/ui_tap.xml /tmp/ui_tap.xml >/dev/null 2>&1 || true
TAP=$(python3 - <<'PY'
import re
try:
    t = open('/tmp/ui_tap.xml', encoding='utf-8', errors='replace').read()
except Exception:
    t = ''
m = re.search(r'<node[^>]*text="Prueba Ajedrez"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', t)
if m:
    x1, y1, x2, y2 = map(int, m.groups())
    print((x1 + x2) // 2, (y1 + y2) // 2)
PY
)
if [ -n "$TAP" ]; then timeout 12 adb shell input tap $TAP; else timeout 12 adb shell input tap 540 500; fi
sleep 5
curar_anr
capturar 07_hoja_pases_abierta

# ── 08 · CAJÓN + BUSCADOR + RIEL A-Z ─────────────────────────────────
timeout 12 adb shell input keyevent 4
sleep 2
timeout 12 adb shell input keyevent 4
sleep 3
abre_cajon
sleep 1
timeout 12 adb shell input tap 540 280
sleep 2
timeout 12 adb shell input text "A"
sleep 2
for t in 1 2 3; do
  timeout 20 adb shell uiautomator dump /sdcard/probe.xml >/dev/null 2>&1 || true
  D=$(timeout -k 5 10 adb shell cat /sdcard/probe.xml 2>/dev/null) || true
  echo "$D" | grep -q 'resource-id="dr-rail"' && break
  timeout 12 adb shell input tap 540 280; sleep 2; timeout 12 adb shell input text "A"; sleep 2
done
capturar 08_cajon_buscador_riel

# ── 09 · gfxinfo: scroll del cajón + medición de frames ─────────
adb shell dumpsys gfxinfo com.fuego.launcher reset >/dev/null 2>&1
timeout 12 adb shell input touchscreen swipe 540 1500 540 500 250
sleep 1
timeout 12 adb shell input touchscreen swipe 540 500 540 1500 250
sleep 1
timeout 12 adb shell input touchscreen swipe 540 1500 540 500 250
sleep 2
adb shell dumpsys gfxinfo com.fuego.launcher > screenshots/gfxinfo.txt

# ── 10 · monkey 250 + guardián de crashes ───────────────────────
# v17.9.13-r31 · EL MONKEY DOMADO: --ignore-* para que no aborte, sin
# teclas de sistema (pct-syskeys 0 — la fuente del suicide del emulador
# bajo SwiftShader) y CON timeout -k (el TERM que adb ignora en su espera
# jamás mató el proceso y r30 colgó 5,5 h en «waiting for device»).
timeout -k 5 180 adb shell monkey -p com.fuego.launcher -c android.intent.category.LAUNCHER --throttle 150 --ignore-crashes --ignore-timeouts --ignore-security-exceptions --pct-syskeys 0 -v 250 > screenshots/monkey_log.txt || echo "monkey interrumpido (no fatal)" >> screenshots/monkey_log.txt
revivir || true
timeout -k 5 60 adb logcat -d -s AndroidRuntime:E > screenshots/crashes_logcat.txt || true
sh -c 'if grep -q "Process: com.fuego.launcher" screenshots/crashes_logcat.txt; then echo "CRASH DE LA CASA DETECTADO:"; grep -B3 "Process: com.fuego.launcher" screenshots/crashes_logcat.txt; fi' || true
[ -s screenshots/crashes_logcat.txt ] || echo "(logcat sin entradas AndroidRuntime — guardian limpio)" > screenshots/crashes_logcat.txt

# ── 11 · LA CERTIFICACIÓN DE LOS 8 (Python: geometría y sellos) ────────
# v17.9.13-r34 · EL ÚNICO JUEZ: con el riel en set +e ningún hipo adb
# decide el verde/rojo — la certificación manda y su exit es el exit del
# riel entero (0 = los ocho verdes · 1 = la lista de defectos).
python3 "$GITHUB_WORKSPACE/tools/ci/certificar_8.py" screenshots
exit $?
