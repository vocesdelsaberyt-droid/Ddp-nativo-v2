# COMANDOS DE COMPILACIÓN Y VERIFICACIÓN · v17.8.0

## 1 · Antes de compilar (el análisis que aquí no se pudo ejecutar)

```bash
cd <proyecto>
flutter pub get
flutter analyze     # OBJETIVO: 0 ERRORES (135 warnings+infos preexistentes
                    # — idénticos al baseline v17.7.2; esta entrega los
                    # dejó donde estaban)
flutter test        # 911 tests · 899 pasan · 12 preexistentes en rojo
                    # (SIM retirado v17.6.0 ×7 + literales evolucionados
                    # ×5) — los MISMOS del baseline, ninguno nuevo
```

## 2 · Compilación DEBUG (la que valida el checklist)

```bash
flutter build apk --debug
# APK en: build/app/outputs/flutter-apk/app-debug.apk

# Instalar (encima de tu build; NO borra datos):
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

## 3 · Release / AAB (cuando el checklist esté verde)

**v17.8.0 · EL GUARD DE FIRMA**: el release YA NO firma debug en
silencio. Una APK/AAB firmada con la llave DEBUG y subida a Play
bloquearía TODAS las actualizaciones futuras (la firma es
irreconciliable). Por eso:

```bash
# SIN keys/keystore.properties la build FALLA con instrucciones
# (correcto). Copia tu llave y sus claves (ver keys/LEEME-SEGURIDAD.txt
# y keys/keystore.properties.PLANTILLA):
#   keys/fuego-release.keystore + keys/keystore.properties
flutter build appbundle --release
# AAB en: build/app/outputs/bundle/release/app-release.aab

# Para PRUEBAS LOCALES sin publicar (jamás la subas a Play):
flutter build appbundle -- -Pfuego.permitirFirmaDebug=1
```

## 4 · Verificación del AAB (que la VPN NO viaja — reproducible)

```bash
AAPT=$(ls -1 $HOME/Android/Sdk/build-tools/*/aapt2 | tail -1)

# 1) El merged manifest NO declara el servicio VPN ni su permiso:
$AAPT dump xmltree --file AndroidManifest.xml build/app/outputs/bundle/release/app-release.aab \
  | grep -i -E "VpnService|BIND_VPN" || echo "✓ SIN VPN en el manifest"

$AAPT dump permissions build/app/outputs/bundle/release/app-release.aab \
  | grep -i BIND_VPN || echo "✓ SIN BIND_VPN_SERVICE"

# 2) Ninguna clase de VPN en el bundle:
unzip -p build/app/outputs/bundle/release/app-release.aab classes*.dex 2>/dev/null \
  | strings | grep -c "EscudoVpnService" ; echo "(0 esperado)"

# 3) El motor de dominios SÍ viaja (pases web del Navegante):
unzip -p build/app/outputs/bundle/release/app-release.aab classes*.dex 2>/dev/null \
  | strings | grep -c "DomainRules" ; echo "(>0 esperado)"
```

## 5 · Firmas de integridad de la entrega

El ZIP de la candidata lleva su SHA-256 en el mensaje de entrega;
verifícalo antes de compilar:

```bash
sha256sum <zip>    # debe dar EXACTAMENTE el publicado
unzip -t <zip>     # integridad del archivo (0 errores)
```

## 6 · Si algo falla en tu PC

- Error de compilación Kotlin/Dart: mándame el texto EXACTO del error
  (archivo:línea) — se corrige en la siguiente iteración quirúrgica.
- `flutter analyze` con issues nuevos: mándame la lista; aquí se
  validó con parseo completo + contratos, pero el analizador ve más
  (imports no usados, promociones de tipos…).
- La consola del guardián (notificación permanente) es tu primer
  diagnóstico en el teléfono: «tN · EN · pase · P/V/C · uso/ov/bat».
