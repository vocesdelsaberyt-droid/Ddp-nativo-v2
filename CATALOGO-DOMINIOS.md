# CATÁLOGO DE DOMINIOS RESTRINGIDOS · v3
### FUEGO v16.2.1 · F4.1 §2 — política, alcance y mantenimiento

**Fuente de verdad:** `DomainRules.kt` (Kotlin, aplicado por la puerta del
Navegante, la concesión `web:dominio` y la siembra del Escudo de Red).
**Espejo:** `lib/services/domain_rules.dart` (tests/UI). **Versión: 3.**
**Fecha del curado inicial: 2026-12-01.**

## 1 · Por qué existe este documento
El informe de Fase 4 reconoció que las categorías **PORN** y **JUEGOS**
estaban «preparadas y vacías». El Director ordenó (F4.1 §2) completar la
arquitectura **y los datos** para que las categorías funcionen de verdad:
una categoría vacía presentada como implementada no cumple el requisito.

## 2 · Contenido del catálogo v3 (conteo verificable)
| Categoría | Raíces | Notas |
|---|---|---|
| SOCIAL | 19 | 15 del canon v16.2.0 + whatsapp.com, telegram.org, snapchat.com, linkedin.com (altas v16.2.1) |
| PORN | 10 | Contenido con restricción de edad. Curado inicial de las raíces más conocidas del segmento. **Este documento NO enumera las direcciones** (orden del Director): el listado vive en el código, donde la función lo exige |
| JUEGOS | 29 | Plataformas y portales de videojuegos (Steam, Epic, Roblox, portales web…). Listado completo en `DomainRules.kt` |
| OTROS | 3 | Compras del canon .85 (AliExpress, Amazon) |
| **Total** | **61** | |

La verificación del conteo vive en `test/fase4_1_test.dart`
(`conteoPorCategoriaDart()` ≥ 19/10/29/3) y el test de coherencia exige
que cada dominio del espejo Dart exista en el Kotlin.

## 3 · ALCANCE HONESTO (lo que NO promete)
- La clasificación cubre **exactamente estas 61 raíces + sus subdominios**
  por sufijo con punto (`m.youtube.com` cubierto; `youtube.com.evil.com` y
  `notyoutube.com` NO). **No es «todo Internet»** y no se afirma cobertura
  universal.
- Una página **sin clasificar es NEUTRA**: no se convierte en «permitida»
  ni en «restringida» por regla ambigua. La puerta del Navegante la juzga
  igual (el pase web por dominio manda).
- Falsos negativos posibles: dominios del segmento NO incluidos en el
  curado inicial seguirán siendo neutros hasta la próxima versión del
  catálogo. Falsos positivos: un dominio incluido con uso legítimo para
  alguien (p. ej. un dominio de compras en OTROS) — el pase por dominio
  es la válvula del usuario.
- La cobertura de **subdominios de terceros** (CDNs de vídeo, acortadores
  y redirecciones) NO es clasificación: la puerta re-juzga cada destino
  real de navegación (goBack/redirecciones/iframes — ver NaveganteActivity).

## 4 · Normalización (canonización del host)
`DomainRules.hostCanonico` / `hostCanonicoDart`: minúsculas, sin
path/query/credenciales/puerto, sin punto final, **IDN→punycode**
(`java.net.IDN` en Kotlin). Devuelve null si el host no sobrevive.

## 5 · Protección contra homógrafos
Un dominio restringido escrito con glifos «parecidos» no debe escapar:
- Si el host trae `xn--` o no-ASCII, se des-pliega (`IDN.toUnicode`) y se
  **dobla** con la tabla `CONFUSABLES` (cirílico/griego más comunes) y el
  bloque latino de ancho completo (U+FF01–FF5E) antes de comparar.
- `уoutube.com` (у cirílica) → doblado → `youtube.com` → SOCIAL.
- **Limitación documentada:** NO es la tabla Unicode completa de
  confusables; scripts poco habituales pueden escapar de la dobla (la
  página quedaría neutra — nunca «permitida» por ello: la puerta sigue).
- El **pase por dominio** no hereda a homógrafos: la concesión compara
  hosts canónicos exactos, así que un pase de `youtube.com` no autoriza
  su copia cirílica.

## 6 · Política de actualización (sin servicios de pago)
- El catálogo es **curado por el dueño del producto**: no hay descarga
  automática ni dependencia de servicios externos (gratuitos o de pago).
  El catálogo funciona 100 % sin conexión, localmente.
- **Mecanismo de actualización:** editar `DomainRules.kt` + el espejo
  `domain_rules.dart`, incrementar `VERSION`, y dejar que el test de
  coherencia (fase4_1_test.dart) falle si algo diverge. El bump de
  versión **re-siembra** el Escudo de Red automáticamente
  (`EscudoEstado.kt`: `sembrado_v < VERSION`).
- Criterios de alta sugeridos: dominio raíz estable y conocido del
  segmento; subdominios cubiertos por sufijo (no dar de alta subdominios
  sueltos); retirada solo por error demostrado (falso positivo).
- Cadencia recomendada: revisión por versión mayor de la app, o ante un
  bypass reportado por un usuario.

## 7 · Contrato Dart/Kotlin
Ambos lados comparten versión (3) y las mismas 61 raíces + la misma tabla
de confusables. El test de contrato lo exige entrada por entrada. La
decodificación punycode (xn--) vive solo en Kotlin (documentado en el
espejo): Dart dobla hosts ya-Unicode.
