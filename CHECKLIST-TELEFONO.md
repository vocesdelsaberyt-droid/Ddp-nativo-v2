# CHECKLIST PARA TU TELÉFONO — v17.8.0 (OPERACIÓN RESCATE TOTAL)

> Compila primero (COMANDOS-BUILD.md — ahora con el guard de firma).
> Instala el APK Debug sobre tu build actual (no borra datos). Marca
> cada casilla con el resultado REAL. Lo que falle: pásame el paso
> exacto + qué decía la consola del guardián + (si puedes) 30 s de
> log ADB (sección J).
>
> **QUÉ CAMBIÓ RESPECTO A v17.7.2**: la cura del pase bloqueado era un
> NO-OP (r128 buscaba el recibo DONDE NO ESTÁ: el recibo es hermano de
> `.passes`, no hijo). v17.8.0 trae la ley r129 + una red de Dart a los
> 4 s + una red al RESUMIR el proceso — TRES capas que devuelven la
> casa a Home. Además: el fuego ya no se desplaza (congelado
> inmediato), el +X mide su blanco DOS veces antes de volar, el
> spotlight sólo abre con la home asentada, la carta ya no expulsa a
> mitad de un pase válido y las cuatro excepciones de la pantalla roja
> están curadas.

## A · P0 — EL PASE: NOMBRE CORRECTO + LAUNCHER LIBRE

- [ ] A1. **La prueba exacta**: Home → YouTube → hoja de dosis →
       2 min → YouTube abre → el recibo (los ~2,4 s que vive) dice
       **«YOUTUBE · 2 MIN»**, no «TikTok».
- [ ] A2. Tras conceder, ESPERA SIN TOCAR NADA unos 5 s: la hoja con
       su recibo SE CIERRA SOLA y la casa vuelve a Home (capa r129 a
       los 2,4 s; si no, la red de Dart a los 4 s).
- [ ] A3. Estando en YouTube, pulsa HOME (botón o gesto) → el launcher
       aparece **LIMPIO**: sin hoja, sin recibo, sin capa que trague
       toques. Iconos, desplazamiento y apertura: normales.
- [ ] A4. Vuelve a Home EN MEDIACIÓN rápida (entra a YouTube, pulsa
       Home, entra, pulsa Home ×3): cada vuelta muestra el launcher
       usable AL INSTANTE (la red del resume).
- [ ] A5. Repite A1–A3 con Instagram 5 min → «INSTAGRAM · 5 MIN».
- [ ] A6. Repite con TikTok 15 min → «TIKTOK · 15 MIN» (aquí SÍ es
       TikTok — la app REAL elegida).
- [ ] A7. Cambio rápido: hoja para YouTube → CANCELAR → hoja para
       Instagram → paga → el recibo dice INSTAGRAM (nunca el nombre
       de la selección anterior).
- [ ] A8. Abre RECIENTES con el pase vivo → vuelve a YouTube → el pase
       sigue corriendo (nadie te expulsa a mitad del pase).
- [ ] A9. **La carrera cerrada**: pide un pase y EN SEGUNDA fila toca
       otra restringida distinta mientras se abre la primera → ninguna
       carta se queda viva sobre el launcher expulsando.
- [ ] A10. Si la app elegida no responde (desinstálala a mitad de la
        hoja): el fuego cobrado te VUELVE ÍNTEGRO en la Home (las dos
        puertas Dart ahora reembolsan).

## B · EL FUEGO DE HOME — POSICIÓN FIJA

- [ ] B1. Mira el icono del fuego y su número: cambia la cantidad
       (gasta/pasa el día) 9→10→…: la LLAMA NO SE MUEVE ni un px; el
       número crece HACIA DENTRO de su ancho fijo.
- [ ] B2. Vuelve de YouTube (Home): el fuego está EXACTAMENTE donde
       estaba (antes: hasta 2 s de ventana con la llama desplazada).
- [ ] B3. En Ajustes cambia la tipografía (Sora ↔ Roboto ↔ Rajdhani):
       el reloj re-encuadra con la voz nueva, pero el FUEGO no se
       mueve en ningún instante.
- [ ] B4. Apaga y enciende la pantalla ×3 con Home visible: el fuego
       no baila.

## C · EL «+X» — VIAJA AL NÚMERO

- [ ] C1. Cancela un pase desde la carta flotante (VOLVER): los chips
       +X nacen y VIAJAN a la LAMA Y EL NÚMERO de la esquina —
       aterrizan donde el número ESTÁ (no arriba ni a la izquierda).
- [ ] C2. El número se actualiza UNA vez al aterrizar (el rodillo) y
       el háptico suena con el impacto (no doble).
- [ ] C3. Simula la notificación del fuego (Ajustes → taller): la
       cosecha vuela fila a fila AL número y el relevo es invisible.
- [ ] C4. Deja caer dos premios seguidos (comparte desde la carta dos
       veces): un vuelo por premio, sin duplicados ni chips huérfanos.
- [ ] C5. Gira/redimensiona si puedes (split-screen): el blanco sigue
       siendo el número real.

## D · ONBOARDING / SPOTLIGHT (el que existe — el rediseño de la Liga va aparte)

- [ ] D1. Fuerza el tour de repaso (Ajustes): la Home se ve DETRÁS del
       onboarding, nítida y en su sitio.
- [ ] D2. El paso FUEGO: el spotlight abre SOBRE la llama real (ni
       arriba ni desplazado).
- [ ] D3. Avanza por los 7 pasos: ninguna tarjeta tapa su spotlight y
       las flechas siguen apuntando a su elemento.

## E · COMPARTIR — TREGUA DE 30 s

- [ ] E1. Carta flotante → botón COMPARTIR → el selector nativo abre.
- [ ] E2. Vuelve a Home y ENTRA a una restringida DISTINTA dentro de
       los 30 s: entra LIBRE (sin carta, sin peaje).
- [ ] E3. Sal del selector SIN compartir y espera 31 s → la
       restricción vuelve sola (sin bucle compartir→carta→compartir).
- [ ] E4. Repite el compartir DOS veces seguidas: la tregua NO se
       reinicia (una sola cuenta).
- [ ] E5. Mata la app desde Recientes con la tregua viva y vuelve:
       si quedaban segundos, siguen contando (no resucita).
- [ ] E6. Comparte desde la propia casa (semana) → misma tregua.
- [ ] E7. Al terminar la tregua: ni pases ocultos ni autorizaciones
       raras en la pantalla de pases.

## F · VENTANAS — NADA BLOQUEA EL LAUNCHER

- [ ] F1. Deja que la carta .85 muera sola (15 s sin tocar): se
       recoge sola y el launcher respira.
- [ ] F2. Bloquea/desbloquea la pantalla con la carta viva y con el
       pase vivo: ninguna capa queda pegada.
- [ ] F3. Entra al navegador de la casa, abre un enlace, vuelve:
       ninguna ventana fantasma.
- [ ] F4. El velo negro de la expulsión (pase agotado): se desvanece
       y el launcher acepta toques enseguida.
- [ ] F5. Usa el launcher 2 minutos seguidos tras un pase cancelado:
       ninguna ventana interactiva reaparece sola.

## G · ECONOMÍA — SIN COBROS FANTASMA

- [ ] G1. Ajustes → placa de versión: dice **v17.8.0** (no 8.0.0).
- [ ] G2. Pide un pase con el fuego justo al límite: el coste es el
       del dial (la interpolación), sin gratis.
- [ ] G3. Modo Difícil + quinta batalla del día: la fricción paga
       hasta el tope (12) y NO lanza pantallazo rojo.
- [ ] G4. Cambia la HORA del sistema hacia atrás con la tregua
       activa y apágala: el banco no se recarga gratis.

## H · REDIMIENTO / ESTABILIDAD

- [ ] H1. La Home abierta 10 min: sin jank visible en el reloj ni en
       la llama.
- [ ] H2. Abre/cierra el cajón y la carta varias veces: sin fugas de
       ventanas ni parpadeos.
- [ ] H3. Sin pantallazo rojo en todo el recorrido (si aparece uno:
       sección J — con la versión nueva del CrashGuard sabremos
       exactamente qué build lo emitió).

## I · PUBLICACIÓN (antes de subir a Play)

- [ ] I1. La build de RELEASE pide firma: sin `keys/keystore.properties`
       FALLA con instrucciones (correcto). Con las claves: firma.
- [ ] I2. Prueba de fuego local (opcional):
       `flutter build appbundle -- -Pfuego.permitirFirmaDebug=1`
       — SÓLO para pruebas, jamás subir esa a Play.
- [ ] I3. Verifica el manifest combinado:
       `aapt dump xmltree app.aab AndroidManifest.xml` → SIN
       VpnService, SIN BIND_VPN_SERVICE.
- [ ] I4. Data Safety de Play: la app ya NO declara cleartext global
       (NSC loopback-only); sin VPN que declarar.

## J · CAPTURA ADB DE 30 s (si algo falla)

```
adb logcat -c && adb logcat -v time Fuego:* FlutterAgent:* AndroidRuntime:E *:S
# reproduce el fallo 30 s y para con Ctrl+C
```
Mándame el log + el paso exacto. La escoba del zombi y la salida de la
hoja dejan líneas con su nombre («ZOMBI de carta», «TREGUA DEL
COMPARTIR», «CONCESIÓN TRANQUILA») — el culpante se delata solo.

## K · v17.9.0 · OPERACIÓN CALIDAD MÁXIMA (día fijo, animación, hoja, monje)

Prueba estas 14 cosas en orden. Todo lo marcado «medido» ya pasó en el
laboratorio web (Chromium con la casa real servida); aquí se confirma en
tu teléfono. Conviene hacer K1-K11 con la MISMA sesión del día.

- [ ] K1. Arranca la app y MIRA EL DÍA bajo el reloj: debe decir
       «jueves, 10 de diciembre» — con «de» — desde el primer momento,
       siempre la misma talla. Déjala abierta 2 min: el «de» NO
       desaparece ni cambia nada (antes lo perdías a los 15 s).
- [ ] K2. Gana fuego (resiste un muro, hora del monje o notificación):
       el día NO se mueve NI cambia de tamaño mientras sube el número.
- [ ] K3. Pasa 45→50→76→77→99→100: el contador rueda como tragaperras,
       el «+X» vuela HASTA el número (no se queda arriba) y el número
       final es el real. Prueba dos premios seguidos.
- [ ] K4. Gana fuego y vuelve rápido de otra pantalla mientras vuela:
       el vuelo no se congela ni se salta.
- [ ] K5. La LLAMA (icono) no baila al cambiar el fuego: su posición es
       fija; de 99 a 100 el número crece hacia la izquierda (correcto).
- [ ] K6. Abre la hoja de pases: NUNCA aparece «TikTok» — ni un frame.
       Dice la app real («YOUTUBE») o el neutro «EL PASE».
- [ ] K7. La hoja abre rápido (monta en 16 ms medido en la web) y su
       entrada no da tirones.
- [ ] K8. Abre y cierra la hoja de pases 3 veces: el día sigue clavado.
- [ ] K9. Cambia la voz tipográfica en Ajustes (Sora): el día re-mide
       UNA vez y queda fijo (sin bailes).
- [ ] K10. MONJE — sin el permiso «No molestar»: la casa te lo pide en
       Ajustes del sistema (comportamiento correcto).
- [ ] K11. MONJE — con el permiso: entra a una hora del monje, recibe
       una notificación de una app cualquiera: suena? No debería.
       Despliega el panel: la notificación ESTÁ (silenciosa) — eso es
       una LIMITACIÓN de Android, no un fallo (ver auditoría).
- [ ] K12. MONJE — mata la app desde Recientes EN PLENA sesión del
       monje, vuelve a entrar: el DND no queda huérfano (se restaura tu
       filtro; antes quedaba el silencio encendido para siempre).
- [ ] K13. Navegante: abre 2-3 páginas, vuelve: sin ventanas fantasma
       ni fugas (el vigía triplicado quedó en una sola verdad).
- [ ] K14. Sin pantallazo rojo en todo el recorrido (sección J si pasa).

Si algo falla: sección J (adb logcat 30 s) + dime el paso exacto.

## L · v17.9.1 · LA COMPILACIÓN CURADA (Kotlin · DND del monje)

> Qué se curó: `NotificationManager.setInterruptionFilter()` es VOID
> en Android (no devuelve Boolean): v17.9.0 lo usaba como condición
> en 3 sitios → 1 error de compilación (1526) y 2 respuestas `null`
> silenciosas hacia Dart. Verificado con kotlinc 2.2.20 (la versión
> exacta del proyecto) + android.jar API 36: **0 errores**.

- [ ] L1. `flutter build apk --debug` compila LIMPIO (antes moría en
       MainActivity.kt:1526:37).
- [ ] L2. MONJE — entra y sale: el DND se aplica y se RESTAURA tu
       filtro (el «success(true)» ahora es de verdad, no null).
- [ ] L3. MONJE — mata la app en plena sesión y reabre (K12): el DND
       huérfano se restaura — esta vía usa la MISMA cura que L2, así
       que si K12 pasó, L3 pasa.

## M · v17.9.2 · EL PERMISO MUERTO Y EL PHOTO PICKER

> Qué se curó: READ_MEDIA_IMAGES + READ_EXTERNAL_STORAGE eliminados
> del manifest (Google Play los rechaza para elegir UNA imagen
> puntual; estaban declarados pero NINGÚN código los usaba — el
> permiso estaba muerto). El canal de galería estrena el Photo Picker
> nativo en Android 13+. Verificado: 30 ficheros .kt compilados
> (EXIT=0), manifest sin rastro de los permisos, ningún plugin los
> inyecta. Detalles: INFORME-PERMISO-GALERIA-v17.9.2.md.

- [ ] M1. ANCLAJE VISUAL (fondo de la Home): elegir foto → sale el
       selector del sistema, la foto se encuadra y sobrevive a un
       reinicio (la copia permanente no cambia).
- [ ] M2. SUBIR FOTO (casa) y ESCUDO / FONDO DE TARJETA (Liga): en
       Android 13+ sale la REJILLA NUEVA de fotos (Photo Picker), sin
       pedir permiso; en Android 12 o menos, el selector de documentos
       de siempre.
- [ ] M3. Ajustes → Apps → FUEGO → Permisos: NO aparece «Fotos y
       vídeos» como permiso del que la app pueda pedir acceso.
- [ ] M4. (Opcional, PC) `apkanalyzer manifest print app-debug.apk |
       findstr READ_MEDIA` → sin salida: el APK final está limpio.
