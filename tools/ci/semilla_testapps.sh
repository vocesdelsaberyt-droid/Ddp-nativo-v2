#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════
# FUEGO v17.9.12 · LA SIEMBRA REAL DEL CAJÓN (el defecto ④ del Redmi).
#
# El emulador limpio no tiene juegos, ni redes, ni tiendas — y la captura
# 06 de la certificación exige la verdad: juego/social/tienda CON su sello
# PASE y Telegram/música SIN él. Este builder crea CINCO APKs mínimos
# (aapt2 + javac + d8 + apksigner — todo lo que ya respira en el runner)
# y los instala en el emulador ANTES de arrancar la casa:
#
#   com.fuego.test.game     «Prueba Ajedrez»  appCategory="game"
#   com.fuego.test.social   «Prueba Redes»    appCategory="social"
#   com.fuego.test.tienda   «Prueba Tienda»   (heurística tienda de r80)
#   com.fuego.test.telegram «Prueba Telegram» (protegida — jamás PASE)
#   com.fuego.test.music    «Prueba Música»   appCategory="audio"
#
# Uso: bash tools/ci/semilla_testapps.sh  (requiere SDK + Java + adb)
# ═══════════════════════════════════════════════════════════════════════
set -e
SDK="${ANDROID_HOME:-/usr/local/lib/android/sdk}"
BT=$(ls -d "$SDK"/build-tools/*/ | sort -V | tail -n 1)
AAPT2="${BT}aapt2"
D8="${BT}d8"
APKSIGNER="${BT}apksigner"
PLATFORM=$(ls -d "$SDK"/platforms/android-*/ 2>/dev/null | sort -V | tail -n 1)
ANDROID_JAR="${PLATFORM}android.jar"
OUT="$PWD/semilla"
mkdir -p "$OUT"
KS="$GITHUB_WORKSPACE/keys/fuego-debug.keystore"
KS_PASS="android"          # la llave fija de la casa (debug, PKCS12)
KS_ALIAS="androiddebugkey"

command -v javac >/dev/null || { echo "javac ausente"; exit 1; }
test -f "$ANDROID_JAR" || { echo "android.jar ausente: $ANDROID_JAR"; exit 1; }

WORK=$(mktemp -d)
mkdir -p "$WORK/java/com/fuego/test/seed" "$WORK/res/values" "$WORK/classes"
cat > "$WORK/java/com/fuego/test/seed/Boot.java" <<'JAVA'
package com.fuego.test.seed;
public class Boot {
}
JAVA
cat > "$WORK/res/values/strings.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<resources><string name="app_name">Semilla</string></resources>
XML
javac -source 8 -target 8 -bootclasspath "$ANDROID_JAR" \
  -d "$WORK/classes" "$WORK/java/com/fuego/test/seed/Boot.java" 2>/dev/null \
  || javac -bootclasspath "$ANDROID_JAR" -d "$WORK/classes" "$WORK/java/com/fuego/test/seed/Boot.java"
# v17.9.12-r17 · EL CUARTO DEL DEX: d8 exige que el directorio de salida
# EXISTA (sin él: «Error: Invalid output: …/dex» y la siembra muere).
mkdir -p "$WORK/dex"
"$D8" --min-api 24 --output "$WORK/dex" $(find "$WORK/classes" -name "*.class")

manifest() {  # $1 pkg · $2 label · $3 appCategory ("" = ninguna)
  local CAT=""
  if [ -n "$3" ]; then CAT="android:appCategory=\"$3\""; fi
  cat > "$WORK/AndroidManifest.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="$1" android:versionCode="1" android:versionName="1.0">
  <uses-sdk android:minSdkVersion="24" android:targetSdkVersion="34"/>
  <application android:label="$2" android:icon="@android:drawable/sym_def_app_icon" $CAT>
    <activity android:name=".seed.Boot" android:exported="true">
      <intent-filter>
        <action android:name="android.intent.action.MAIN"/>
        <category android:name="android.intent.category.LAUNCHER"/>
      </intent-filter>
    </activity>
  </application>
</manifest>
XML
}

build_apk() {  # $1 pkg · $2 label · $3 appCategory
  manifest "$1" "$2" "$3"
  "$AAPT2" compile --dir "$WORK/res" -o "$WORK/res.zip"
  "$AAPT2" link -o "$OUT/$1.apk" -I "$ANDROID_JAR" \
    --manifest "$WORK/AndroidManifest.xml" "$WORK/res.zip"
  (cd "$WORK/dex" && zip -q "$OUT/$1.apk" classes.dex)
  "$APKSIGNER" sign --ks "$KS" --ks-pass "pass:$KS_PASS" \
    --ks-key-alias "$KS_ALIAS" --out "$OUT/$1-signed.apk" "$OUT/$1.apk"
  mv "$OUT/$1-signed.apk" "$OUT/$1.apk"
  echo "SEMILLA construida: $1 ($2, cat=$3)"
}

build_apk com.fuego.test.game    "Prueba Ajedrez"  "game"
build_apk com.fuego.test.social  "Prueba Redes"    "social"
build_apk com.fuego.test.tienda  "Prueba Tienda"   ""
build_apk com.fuego.test.telegram "Prueba Telegram" ""
build_apk com.fuego.test.music   "Prueba Música"   "audio"

echo "== INSTALACIÓN EN EL EMULADOR =="
for p in game social tienda telegram music; do
  adb install -r "$OUT/com.fuego.test.$p.apk"
done
adb shell pm list packages | grep "com.fuego.test" || true
echo "SEMILLA: 5 apps de prueba viven en el emulador"
