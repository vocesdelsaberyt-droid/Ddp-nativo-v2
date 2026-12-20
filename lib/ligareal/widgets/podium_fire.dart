// ═══ EL CAMPO · EL BORDE DEL TRONO — puerto del canvas del podio ═══
// Fuente: FUEGO-v37.19 líneas 15000-15700. DOS ESTILOS como el canon
// (dispatch 15649: `G.flame ? drawFlameBorder : drawBorder`):
// · LLAMA — EL CABLE blanco-caliente continuo, racimos de filamentos
//   con huecos, EL PULSO que corre el cable, el baño y el aliento.
// · ELÉCTRICO (canon drawBorder 15032-15168) — la CÉLULA que DESCARGA:
//   rastro residual roto, ARCOS jagged cada 160-420ms (máx 4 vivos)
//   con HORQUILLAS, parpadeo con MICRO-APAGONES, FLASHES de ignición
//   y CHISPORROTEO que vuela desde el impacto — con SU LLAMA (pal1).
// EL RESCOLDO (drawBed + drawEmbers) vive en ambos, como el canon.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' as ui show FrameTiming, SchedulerBinding;

import '../engine/flame.dart';
import '../engine/quieta.dart';
import '../engine/rng.dart';

class _Fil {
  double bx, by, ang, lean, h, w, curve, ph, sp, dim;
  // v14.53 · LA GEOMETRÍA CUESTA UNA VEZ — cos/sin del ángulo de cada
  // muestra son CONSTANTES por filamento (ang y lean nacen fijos al
  // construir el racimo): se cachean aquí y el frame deja de pagar
  // 3 trig × 8 muestras × cada filamento × 30 fps.
  final List<double> cosA, sinA;
  _Fil(this.bx, this.by, this.ang, this.lean, this.h, this.w, this.curve, this.ph, this.sp, this.dim)
      : cosA = List<double>.generate(8, (s) => math.cos(_angDe(s, ang, lean))),
        sinA = List<double>.generate(8, (s) => math.sin(_angDe(s, ang, lean)));
  static double _angDe(int s, double ang, double lean) {
    final u = s / 7;
    return ang + lean * u * u;
  }
}

class _Cluster {
  final double x, y, nx, ny, h, ph, sp;
  final String e;
  final int ci;
  final List<_Fil> fils;
  double lick = 0;
  bool k2 = false;
  _Cluster(this.x, this.y, this.nx, this.ny, this.e, this.h, this.ci, this.fils, this.ph, this.sp);
}

class _Ember {
  double x, y, vx, vy, r, age, max, ph, tf;
  bool warm;
  _Ember(this.x, this.y, this.vx, this.vy, this.r, this.max, this.ph, this.tf, this.warm)
      : age = 0;
}

/// El canvas del podio: recibe los rects de las tarjetas (coordenadas
/// del podio) y la paleta del campeón. El bleed expande el lienzo para
/// que EL ALIENTO respire fuera del podio.
class PodiumFireCanvas extends StatefulWidget {
  final Rect card1, card2, card3;
  final double p1Today;
  final String p1Name;
  final double bleed;
  /// v4.6 · 'flame' | 'electric' — el trono y el panel eligen (canon
  /// 15649). 'classic' jamás llega aquí (el podio no lo monta).
  final String style;
  const PodiumFireCanvas({
    super.key,
    required this.card1,
    required this.card2,
    required this.card3,
    required this.p1Today,
    required this.p1Name,
    this.style = 'flame',
    this.bleed = 34,
  });

  @override
  State<PodiumFireCanvas> createState() => _PodiumFireCanvasState();
}

class _PodiumFireCanvasState extends State<PodiumFireCanvas> {
  _PainterData? _data;

  // v14.25 · EL BORDE SIN REBUILDS NI FUGAS — el ZIP añadía un
  // addListener DENTRO de build(): cada rebuild enganchaba OTRO
  // oyente (nunca se quitaba) y cada latido del motor llamaba a
  // setState N veces — el borde del podio se volvía MÁS pesado a
  // cada rato (tirones crecientes). Hoy el PINTOR escucha al motor
  // (CustomPaint(repaint:)): cero setState, cero fugas, la misma
  // matemática del borde letra por letra.
  @override
  Widget build(BuildContext context) {
    _data ??= _PainterData();
    // v4.6 · RepaintBoundary: el borde arde a 60fps sin arrastrar al
    // podio entero a la rasterización — capa propia del compositor.
    return RepaintBoundary(
      child: CustomPaint(
        painter: _FirePainter(_data!, widget),
        size: Size.infinite,
      ),
    );
  }
}

class _BedEmber {
  double x, y, vx, vy, r, age, max, ph, tf;
  int kind;
  bool popped = false;
  _BedEmber(this.x, this.y, this.kind, this.vx, this.vy, this.r, this.max, this.ph, this.tf)
      : age = 0;
}

/// v4.6 · EL ARCO ELÉCTRICO (canon 15090-15100): camino jagged con sus
/// horquillas — nace, parpadea y muere en .18-.45s.
class _Arc {
  final List<Offset> pts;
  final List<List<Offset>> forks;
  double age;
  final double max, seed;
  _Arc(this.pts, this.forks, this.age, this.max, this.seed);
}

/// El FLASH de ignición del nacimiento del arco (luz blanca puntual).
class _Flash {
  final Offset at;
  double age;
  final double max;
  _Flash(this.at, this.age, this.max);
}

class _PainterData {
  _PainterData();
  List<Offset>? rr;
  Rect? rrKey;
  List<_Cluster>? clusters;
  Rect? flKey;
  final List<_Ember> fbe = [];
  final List<_BedEmber> bedEmbers = [];
  final List<double> bedChannelsAlive = [];
  double accE = 0, nextBurst = 2.6, accSg = 0, accFl = 0, nextFl = .5;
  // v4.6 · estado ELÉCTRICO (canon 14680): descargas y flashes.
  // v14.47 · LA PRIMERA DESCARGA NACE YA (.11 s): al llegar al
  // eléctico el borde SE VE desde el primer latido — la célula vive
  // descargando, no esperando media segundo en negro.
  double accArc = 0, nextArc = .11;
  int arcsBorn = 0, arcCursor = 0;
  final List<_Arc> arcs = [];
  final List<_Flash> flashes = [];
  Mulberry32 rng = Mulberry32(1);
  Mulberry32 bedRng = Mulberry32(90210);
  // v14.39 · LOS PATHS DE SIEMPRE — el cable (el lazo de 5 capas)
  // y los 18 tramos que respiran tenían GEOMETRÍA FIJA: la casa los
  // re-construía en CADA frame. Hoy nacen UNA vez con el cajón y
  // viven cacheados: el frame sólo cambia el ALFA que respira.
  ui.Path? cablePath;
  List<ui.Path>? segPaths;
  // v14.39 · la ventana del surge (la cabeza del pulso).
  int surgeIdx = -999999;
  ui.Path? surgePath;
  // v14.39 · LA PALETA CACHEADA — withVitality(palAt(...)) era una
  // lluvia de lerps por frame: hoy se calcula al mudar de campeón.
  double palKey = -1;
  Pal? palViva;
  // v14.40 · EL PAINT DE LOS TRAMOS — uno solo, mutado por frame
  // (antes: un Paint nuevo por tramo por frame — GC puro).
  final ui.Paint segPaint = ui.Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 2.6
    ..blendMode = BlendMode.plus;
  // v14.40 · EL PAINT DE LOS FILAMENTOS — el mismo trato (4 Paint
  // por filamento por frame morían aquí).
  final ui.Paint smoothPaint = ui.Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..blendMode = BlendMode.plus;
  // v14.38 · LA CADENCIA HONESTA — el «now» del último paint: el dt
  // de la simulación es el tiempo REAL transcurrido (la brasa avanza
  // a velocidad de verdad, pinte a 30 o a 60).
  double lastNow = 0;
  // v14.53 · EL GOBERNADOR DEL TRONO — LOD del campo (0 pleno ·
  // 1 sin halos exteriores · 2 sin lenguas), su media de coste (ms)
  // y su histéresis de subida. El borde JAMÁS ahoga al fotograma.
  double emaMs = 0;
  int lod = 0;
  int lodStable = 0;
  // v14.53 · LOS COLORES DE LA PALETA — _col() creaba un Color NUEVO
  // por trazo del campo (cientos por frame: GC puro). Nacen UNA vez
  // por campeón, junto a la paleta viva.
  Color colMid = const Color(0x00000000);
  Color colOuter = const Color(0x00000000);
  Color colHot = const Color(0x00000000);
  Color colSegBase = const Color(0x00000000);
  // v14.53 · LOS PINTORES ETERNOS — cable/surge, brasas, línea de
  // suelo, estela y cruz: cero Paint nuevos por frame.
  final ui.Paint wirePaint = ui.Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.miter
    ..blendMode = BlendMode.plus;
  final ui.Paint brasaPaint = ui.Paint()..blendMode = BlendMode.plus;
  final ui.Paint brasaCorePaint = ui.Paint()..blendMode = BlendMode.plus;
  final ui.Paint bedLinePaint = ui.Paint()
    ..strokeWidth = 1
    ..strokeCap = StrokeCap.round
    ..blendMode = BlendMode.plus;
  final ui.Paint estelaPaint = ui.Paint()
    ..strokeCap = StrokeCap.round
    ..blendMode = BlendMode.plus;
  final ui.Paint cruzPaint = ui.Paint()
    ..strokeWidth = .55
    ..blendMode = BlendMode.plus;
}

/// v14.38 · LA CADENCIA DEL CANON (30 fps) — el borde del podio es
/// el pintor más caro de la Liga (partículas, arcos, segmentos,
/// BlendMode.plus). A 60 fps ahogaba al móvil modesto y «ralentizaba
/// toda la liga». La cadencia del canon para las llamas mini ES
/// 30 fps — la brasa es orgánica y lenta: a 30 fps el movimiento es
/// INDISTINGUIBLE (misma calidad visual, la mitad de coste). El dt
/// de la simulación se compensa con el reloj real: nada se mueve a
/// cámara lenta.
class _CadenciaCanon extends ChangeNotifier {
  _CadenciaCanon(this._src) {
    _src.addListener(_latido);
  }
  final Listenable _src;
  DateTime _ultimo = DateTime.now();

  void _latido() {
    // v14.49 · EL FRENO — con el pager en marcha (swipe entre tabs,
    // puerta a casa) el borde NO repinta: su capa congela el último
    // frame y TODO el presupuesto del fotograma es del gesto. La
    // brasa retoma su marcha al soltar — sin salto (el reloj es real).
    // v14.51 · LA HOJA TAMBIÉN FRENA — con un perfil/la sheet del
    // botín abiertos (pantalla opaca encima) el borde DESCANSA:
    // pintar luz bajo una hoja cerrada es puro derroche («los
    // perfiles van lentos», denuncia del Director).
    if (LigaQuieta.frenada || bordePodioCubierto) return;
    final ahora = DateTime.now();
    // v14.56 · con el raster frenado, la cadencia baja a 20 fps:
    // la brasa es orgánica — a 20 es indistinguible y el gesto
    // respira el fotograma ENTERO.
    if (ahora.difference(_ultimo).inMilliseconds >=
        (PodiumFireOidoRaster.activo ? 50 : 33)) {
      _ultimo = ahora;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _src.removeListener(_latido);
    super.dispose();
  }
}

final _cadenciaCanon = _CadenciaCanon(FlameEngine.I);

/// v14.56 · EL OÍDO DEL RASTER — el gobernador de la v14.53 medía
/// el coste del pintor en el HILO UI (Stopwatch), pero el coste
/// REAL del borde (BlendMode.plus sobre una capa grande) vive en el
/// HILO RASTER: invisible al cronómetro, el LOD jamás bajaba en el
/// móvil cuyo cuello es la GPU — y los swipes tropezaban con el
/// borde a plena luz (denuncia del Director). Hoy la casa escucha
/// los FrameTiming OFICIALES: raster sostenido > ~19,5 ms → el LOD
/// cae a 2 y la cadencia respira a 20 fps; 3 s de fotogramas sanos
/// y el pleno vuelve solo. MISMA MATEMÁTICA, MISMA LUZ.
class PodiumFireOidoRaster {
  PodiumFireOidoRaster._();
  static bool _instalado = false;
  static bool activo = false; // el freno del raster vive
  static double _ema = 0;
  static int _buenos = 0;

  static void _onTimings(List<ui.FrameTiming> lista) {
    for (final t in lista) {
      final raster = t.rasterDuration.inMicroseconds / 1000.0;
      _ema = _ema <= 0 ? raster : _ema * .85 + raster * .15;
      if (_ema > 19.5) {
        if (!activo) {
          activo = true;
        }
        _buenos = 0;
      } else if (activo && _ema < 13.5) {
        if (++_buenos > 180) {
          activo = false; // 3 s sanos: el pleno vuelve
          _buenos = 0;
        }
      }
    }
  }

  static void instalar() {
    if (_instalado) return;
    _instalado = true;
    try {
      ui.SchedulerBinding.instance.addTimingsCallback(_onTimings);
    } catch (_) {}
  }

  static void retirar() {
    if (!_instalado) return;
    _instalado = false;
    activo = false;
    _ema = 0;
    _buenos = 0;
    try {
      ui.SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    } catch (_) {}
  }
}

/// v14.51 · la hoja cubre el podio (perfil/botín): el borde descansa.
/// Lo fija el shell con cada rebuild (chromeCede) — una pantalla
/// opaca encima no paga luz debajo.
bool bordePodioCubierto = false;

/// v14.51 · EL BORDE PRECARGADO — orden del Director: «el borde de
/// la llama… tiene que ir precargado y no consumir nada». Los
/// sprites de luz (los drawImageRect del camino rápido) se hornean
/// ANTES del primer latido del podio: la primera vez que el trono
/// arde ya pinta por textura — cero shaders de calentamiento en el
/// fotograma. La paleta cálida del canon + las estrellas del arco
/// eléctrico, listas de fábrica (las llamas propias del campeón se
/// hornean al vuelo, como siempre).
void precalentarBordePodio() {
  const calides = [
    0xFFFFB53D, 0xFFFF8A1F, 0xFFFFD166, 0xFFFFE9B8, 0xFFE0421B,
    0xFFFFF3D6, 0xFFFF6A1A, 0xFFFF4E14, 0xFFFFE080, 0xFFA8690F,
    0xFF7AC8FF, 0xFFF4F6F8, 0xFFF0C08A, 0xFFC98A4B,
  ];
  for (final c in calides) {
    _FirePainter.hornear(C(((c >> 16) & 255).toDouble(),
        ((c >> 8) & 255).toDouble(), (c & 255).toDouble(), 1));
  }
}

class _FirePainter extends CustomPainter {
  final _PainterData d;
  final PodiumFireCanvas w;
  // v14.25 · el motor manda: cada latido = UN repaint directo.
  // v14.38 · A LA CADENCIA DEL CANON — 30 fps con dt compensado
  // (la misma llama, la mitad de coste: la Liga respira).
  _FirePainter(this.d, this.w) : super(repaint: _cadenciaCanon);

  Pal get _pal {
    // v14.39 · LA PALETA VIVA — calculada UNA vez por campeón/día
    // (antes: una lluvia de lerps en cada frame).
    if (d.palKey != w.p1Today || d.palViva == null) {
      d.palKey = w.p1Today;
      d.palViva = withVitality(palAt(evoToday(w.p1Today)), .95);
      // v14.53 · los colores vivos de la paleta, UNA vez por campeón
      // (antes: un Color nuevo por trazo, cada frame, para siempre).
      final p = d.palViva!;
      final hw = C.lerp(p.core, C(255, 255, 255), .35);
      d.colMid = _col(p.mid);
      d.colOuter = _col(p.outer);
      d.colHot = _col(hw);
      d.colSegBase = _col(C.lerp(p.innerHot, hw, .35));
    }
    return d.palViva!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final (t, now) = FlameEngine.I.clock();
    // v14.38 · dt REAL — el tiempo transcurrido desde el último
    // paint (clásico 33 ms a 30 fps): la brasa avanza a velocidad
    // de verdad, nunca en cámara lenta.
    final dt = d.lastNow <= 0 ? .016 : (now - d.lastNow).clamp(8, 100) / 1000;
    d.lastNow = now;
    if (d.rr == null || d.rrKey != w.card1) {
      d.rrKey = w.card1;
      d.rr = _rrPts(w.card1, 12, 7.5);
      d.rng = Mulberry32(seedHash(w.p1Name) * 7 + 13);
      d.clusters = _buildClusters(w.card1, d.rr!, d.rng);
      _hornearPaths();
    }
    // v14.49 · EL BORDE DEL ZIP, OTRA VEZ — el horno del gif MUERE:
    // su tira a media resolución ablandaba el resplandor (el Director
    // lo vio: «que sea el mismo que el original») y su cocido —2
    // frames POR PAINT— era EL tirón del swipe. Hoy el borde pinta
    // el CAMINO VIVO de siempre (vectores crisp a resolución de
    // pantalla, la letra del zip) y el FRENO lo congela durante los
    // gestos: cero coste cuando el dedo viaja, el 100 % de la luz
    // cuando reposa.
    canvas.save();
    canvas.translate(w.bleed, w.bleed);
    // v14.53 · EL GOBERNADOR — el coste real del frame, medido: una
    // media móvil decide el LOD del campo. Si el borde le roba más de
    // ~7,5 ms al fotograma, baja un escalón; si sobra presupuesto
    // (3 s estable), sube. MISMA LUZ en el móvil fuerte; en el modesto
    // el trono arde sin robarle un solo frame a los fuegos del duelo.
    final sw = Stopwatch()..start();
    _draw(canvas, now, dt);
    sw.stop();
    canvas.restore();
    final ms = sw.elapsedMicroseconds / 1000.0;
    d.emaMs = d.emaMs <= 0 ? ms : d.emaMs * .88 + ms * .12;
    // v14.56 · EL RASTER MANDA — si el FrameTiming oyó fotogramas
    // perdidos, el LOD cae YA a 2 (el cronómetro del UI no veía el
    // coste de la GPU: ahí nacían los swipes tropezados).
    if (PodiumFireOidoRaster.activo && d.lod < 2) {
      d.lod = 2;
      d.lodStable = 0;
    } else if (d.emaMs > 7.5 && d.lod < 2) {
      d.lod++;
      d.emaMs = 4; // no encadenar dos caídas por la misma racha
      d.lodStable = 0;
    } else if (d.emaMs < 3.2 && d.lod > 0) {
      if (++d.lodStable > 90) {
        d.lod--;
        d.emaMs = 5.5; // histéresis: que cueste volver a caer
        d.lodStable = 0;
      }
    } else {
      d.lodStable = 0;
    }
  }


  /// v14.39 · EL HORNEADO DE PATHS — el lazo del cable (5 capas)
  /// y los 18 tramos nacen UNA vez por cajón: geometría fija, el
  /// costo de construcción se paga una sola vez.
  void _hornearPaths() {
    final rr = d.rr!;
    final nP = rr.length;
    // el cable: el lazo cerrado.
    final cable = ui.Path()..moveTo(rr[0].dx, rr[0].dy);
    for (int i = 1; i < nP; i++) {
      cable.lineTo(rr[i].dx, rr[i].dy);
    }
    cable.close();
    d.cablePath = cable;
    // los 18 tramos que respiran.
    const seg = 18;
    final per = math.max(2, nP ~/ seg);
    final paths = <ui.Path>[];
    for (int sg = 0; sg < seg; sg++) {
      final a = sg * per, z = math.min(nP - 1, (sg + 1) * per);
      final p = ui.Path()..moveTo(rr[a].dx, rr[a].dy);
      for (int q = a + 1; q <= z; q++) {
        p.lineTo(rr[q].dx, rr[q].dy);
      }
      paths.add(p);
    }
    d.segPaths = paths;
  }

  /// v14.40 · EL HORNEADO DE LA MADRE — el lazo estático entero
  /// (las 5 capas del cable + los dos lambidos + el aliento + las
  /// 4 esquinas) grabado en UNA imagen a plena luz (fl=1). El frame
  /// la pinta con UN drawImage (plus, alfa=fl): la pila aditiva
  /// escala lineal — MISMA LUZ, la octava parte del trabajo. Cuece

  /// v14.39 · LA VENTANA DEL PULSO — path de 19 puntos alrededor
  /// del índice del surge, cacheado: se re-hornea SOLO cuando el
  /// cometa cruza a la siguiente casilla del contorno.
  ui.Path _pathVentana(int centro, int nP) {
    if (d.surgeIdx == centro && d.surgePath != null) return d.surgePath!;
    final rr = d.rr!;
    final p = ui.Path();
    var primero = true;
    for (int q = -9; q <= 9; q++) {
      final pt = rr[((centro + q) % nP + nP) % nP];
      if (primero) {
        p.moveTo(pt.dx, pt.dy);
        primero = false;
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    d.surgeIdx = centro;
    d.surgePath = p;
    return p;
  }

  /// Strokes de un path YA construido (el cable, los tramos).
  void _strokePath(Canvas c, ui.Path path, Color style, double w, double a) {
    if (a <= .012) return;
    // v14.53 · el pintor eterno — el cable (5) y el pulso (3) eran 8
    // Paint nuevos por frame: uno, mutado. MISMO trazo.
    d.wirePaint
      ..color = style.withAlpha((clampN(a, 0, 1) * 255).round())
      ..strokeWidth = w;
    c.drawPath(path, d.wirePaint);
  }

  // ── rrPts: el trazado redondeado del cajón ──
  List<Offset> _rrPts(Rect b, double rad, double step) {
    final pts = <Offset>[];
    final x1 = b.right, y1 = b.bottom;
    void corner(double cx, double cy, double a0, double a1) {
      final seg = math.max(2, ((a1 - a0).abs() * rad / step).round());
      for (int i = 0; i <= seg; i++) {
        final a = a0 + (a1 - a0) * i / seg;
        pts.add(Offset(cx + math.cos(a) * rad, cy + math.sin(a) * rad));
      }
    }

    void side(double ax, double ay, double bx, double by) {
      final dist = (Offset(bx, by) - Offset(ax, ay)).distance;
      final seg = math.max(1, (dist / step).round());
      for (int i = 1; i <= seg; i++) {
        pts.add(Offset(ax + (bx - ax) * i / seg, ay + (by - ay) * i / seg));
      }
    }

    side(b.left + b.width / 2, b.top, x1 - rad, b.top);
    corner(x1 - rad, b.top + rad, -math.pi / 2, 0);
    side(x1, b.top + rad, x1, y1 - rad);
    corner(x1 - rad, y1 - rad, 0, math.pi / 2);
    side(x1 - rad, y1, b.left + rad, y1);
    corner(b.left + rad, y1 - rad, math.pi / 2, math.pi);
    side(b.left, y1 - rad, b.left, b.top + rad);
    corner(b.left + rad, b.top + rad, math.pi, math.pi * 1.5);
    side(b.left + rad, b.top, b.left + b.width / 2, b.top);
    return pts;
  }

  String _edgeOf(Rect b, double x, double y) {
    if (y <= b.top + 6) return 'T';
    if (y >= b.bottom - 6) return 'B';
    if (x <= b.left + 6) return 'L';
    if (x >= b.right - 6) return 'R';
    return 'C';
  }

  // ── buildClusters: racimos estocásticos con huecos (v18.5 ESPEJO) ──
  List<_Cluster> _buildClusters(Rect b, List<Offset> pts, Mulberry32 rnd) {
    final out = <_Cluster>[];
    const golden = 2.39996;
    final n = pts.length;
    int i = 2, voids = 0;
    while (i < n - 2) {
      final p = pts[i];
      final e = _edgeOf(b, p.dx, p.dy);
      double nx = p.dx - (b.left + b.width / 2), ny = p.dy - (b.top + b.height / 2);
      final m = math.max(1, math.sqrt(nx * nx + ny * ny));
      nx /= m;
      ny /= m;
      final nb = .5 + .5 * math.sin(i * .052) * math.sin(i * .021 + 1.7);
      if (voids > 0 || (nb < .4 && rnd.next() < .9)) {
        voids = math.max(voids - 1, nb < .2 ? 2 : 1);
        i += 2;
        continue;
      }
      double hBase;
      double upTilt = 0;
      if (e == 'T' || e == 'B') {
        hBase = 8 + rnd.next() * 5;
      } else if (e == 'L' || e == 'R') {
        hBase = 8 + rnd.next() * 5;
        upTilt = .62 + rnd.next() * .5;
      } else {
        hBase = 9 + rnd.next() * 4;
      }
      final nF = (e == 'B' || e == 'T') ? 2 : (nb > .6 ? 3 + (rnd.next() * 1.8).floor() : 2 + (rnd.next() * 1.2).floor());
      final fils = <_Fil>[];
      for (int k = 0; k < nF; k++) {
        final h = hBase * (.5 + rnd.next() * .55);
        final side = e == 'L' || e == 'R';
        final fx = -ny, fy = nx;
        double dx, dy;
        if (e == 'T' || e == 'B') {
          final along = rnd.next() < .74 ? 1.0 : -1.0;
          final mix = .3 + rnd.next() * .38;
          dx = fx * along + nx * mix;
          dy = fy * along + ny * mix;
        } else if (side) {
          dx = nx * (.16 + rnd.next() * .2);
          dy = -1 + (rnd.next() - .5) * .34;
        } else {
          dx = nx + fx * .5;
          dy = ny + fy * .5;
        }
        final ang = math.atan2(dy, dx);
        fils.add(_Fil(
          p.dx + (rnd.next() - .5) * 2.8,
          p.dy + (rnd.next() - .5) * 2.8,
          ang + (rnd.next() - .5) * .2,
          (rnd.next() - .5) * .55 + (e == 'T' || e == 'B' ? -.12 : 0),
          h,
          1.7 + rnd.next() * 1.1,
          (1.1 + rnd.next() * 2.2) * (side ? 1.75 : 1),
          (i * golden + k * .9) % 6.283,
          .8 + rnd.next() * .8,
          .7 + rnd.next() * .4,
        ));
      }
      out.add(_Cluster(p.dx, p.dy, nx, ny, e, hBase, i, fils, (i * golden) % 6.283, .8 + rnd.next() * .5));
      i += 1 + (rnd.next() * 1.6).floor();
    }
    return out;
  }

  Color _col(C c, [double? mul]) => Color.fromRGBO(
      c.r.round(), c.g.round(), c.b.round(), clampN(c.a * (mul ?? 1), 0, 1));

  // ── v14.39 · EL ALMACÉN DE LUCES ──────────────────────────────
  // Cada _radial creaba un gradiente NUEVO por llamada — hasta 200+
  // creaciones de shader POR FRAME: el colapsador de la Liga («hace
  // que todo vaya lento», denuncia del Director). Hoy cada COLOR
  // tiene su SPRITE (un radial 96×96 horneado UNA sola vez, mismas
  // paradas [1, .6, .2, 0] en [0, .22, .55, 1]) y pintar luz es un
  // drawImageRect: textura de GPU, costo casi cero. MISMA LUZ, mismo
  // degradado, misma vista — el primer latido pinta con el camino
  // de siempre mientras el sprite se hornea (transición invisible).
  static final Map<int, ui.Image> _sprites = {};
  static final Set<int> _horneando = {};

  static int _claveDe(C col) =>
      (col.r.round() << 16) | (col.g.round() << 8) | col.b.round();

  /// v14.51 · hornear por fuera (precalentarBordePodio): la textura
  /// nace ANTES del primer latido — el trono arde por camino rápido
  /// desde el fotograma uno.
  static void hornear(C col) => _spriteDe(col);

  static ui.Image? _spriteDe(C col) {
    final key = _claveDe(col);
    final listo = _sprites[key];
    if (listo != null) return listo;
    if (_horneando.contains(key)) return null; // ya está en el horno
    _horneando.add(key);
    try {
      final pic = ui.PictureRecorder();
      const s = 96.0;
      final cv = Canvas(pic);
      final base =
          Color.fromRGBO(col.r.round(), col.g.round(), col.b.round(), 1);
      cv.drawRect(
        const Rect.fromLTWH(0, 0, s, s),
        Paint()
          ..shader = ui.Gradient.radial(
              const Offset(s / 2, s / 2), s / 2, [
            base.withAlpha(255),
            base.withAlpha(153),
            base.withAlpha(51),
            base.withAlpha(0),
          ], const [0, .22, .55, 1], TileMode.clamp),
      );
      pic.endRecording().toImage(96, 96).then((img) {
        _sprites[key] = img;
      }).catchError((Object _) {
        _horneando.remove(key); // reintento en el próximo latido
      });
    } catch (_) {
      _horneando.remove(key);
    }
    return null;
  }

  void _radial(Canvas c, C col, Offset center, double r, double alpha) {
    if (r <= 0 || alpha <= .01) return;
    // v14.39 · EL CAMINO RÁPIDO — sprite horneado + drawImageRect.
    final im = _spriteDe(col);
    if (im != null) {
      c.drawImageRect(
        im,
        Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
        Rect.fromCircle(center: center, radius: r),
        Paint()
          ..color = const Color.fromRGBO(255, 255, 255, 1)
              .withAlpha((alpha * 255).round())
          ..blendMode = BlendMode.plus
          ..filterQuality = FilterQuality.low,
      );
      return;
    }
    // El primer latido (sprite en el horno): el camino de siempre.
    final base = Color.fromRGBO(col.r.round(), col.g.round(), col.b.round(), 1);
    c.drawRect(
      Rect.fromCircle(center: center, radius: r),
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(center, r, [
          base.withAlpha((alpha * 255).round()),
          base.withAlpha((alpha * .6 * 255).round()),
          base.withAlpha((alpha * .2 * 255).round()),
          base.withAlpha(0),
        ], [0, .22, .55, 1], TileMode.clamp),
    );
  }

  void _strokePts(Canvas c, List<Offset> pts, Color style, double w, double a) {
    if (a <= .012 || pts.length < 2) return;
    final p = Paint()
      ..color = style.withAlpha((a * 255).round())
      ..strokeWidth = w
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.miter
      ..blendMode = BlendMode.plus;
    final path = ui.Path()..moveTo(pts[0].dx, pts[0].dy);
    for (int s = 1; s < pts.length; s++) {
      path.lineTo(pts[s].dx, pts[s].dy);
    }
    c.drawPath(path, p);
  }

  // v14.53 · LAS TABLAS DEL CAMPO — u, u^1.2 y las fases de vaivén
  // de las 8 muestras del filamento: constantes, calculadas UNA vez.
  static final List<double> _U = List<double>.generate(8, (s) => s / 7);
  static final List<double> _POW12 =
      List<double>.generate(8, (s) => math.pow(s / 7, 1.2).toDouble());
  static final List<double> _U46 = List<double>.generate(8, (s) => s / 7 * 4.6);
  static final List<double> _U97 = List<double>.generate(8, (s) => s / 7 * 9.7);

  void _strokeSmooth(Canvas c, List<List<double>> pts, int i0, int i1, Color style, double w, double a) {
    if (a <= .012 || i1 <= i0 || pts.length < 2) return;
    // v14.40 · EL PAINT DE LOS FILAMENTOS VIVE — cada filamento eran
    // 4 Paint nuevos por frame (el GC comía la Liga): uno solo,
    // mutado. La PATH sigue siendo del frame (su curva es la vida).
    d.smoothPaint
      ..color = style.withAlpha((clampN(a, 0, 1) * 255).round())
      ..strokeWidth = math.max(.5, w);
    final path = ui.Path()..moveTo(pts[i0][0], pts[i0][1]);
    for (int i = i0 + 1; i < i1; i++) {
      final mx = (pts[i][0] + pts[i + 1][0]) / 2, my = (pts[i][1] + pts[i + 1][1]) / 2;
      path.quadraticBezierTo(pts[i][0], pts[i][1], mx, my);
    }
    path.lineTo(pts[i1][0], pts[i1][1]);
    c.drawPath(path, d.smoothPaint);
  }

  /// v4.6 · EL REPARTO DEL CANON (15649): llama o eléctrico — y el
  /// rescoldo + sus chispas SIEMPRE, para ambos estilos.
  void _draw(Canvas ctx, double tAbs, double dt) {
    if (w.style == 'electric') {
      _drawElectric(ctx, tAbs, dt);
    } else {
      _drawFlame(ctx, tAbs, dt);
    }
    // EL RESCOLDO + LAS CHISPAS del lecho (drawBed + drawEmbers)
    _drawBed(ctx, tAbs, dt);
    _drawBedEmbers(ctx, tAbs, dt);
  }

  // ═══ v4.6 · ESTILO ELÉCTRICO — canon drawBorder (15032-15168) ═══
  void _drawElectric(Canvas ctx, double tAbs, double dt) {
    final b = w.card1;
    final pal = _pal;
    final rr = d.rr!;
    final n = rr.length;
    final cx = b.left + b.width / 2, cy = b.top + b.height / 2;
    Offset norm(int i) {
      final p = rr[i];
      double nx = p.dx - cx, ny = p.dy - cy;
      final m = math.max(1, math.sqrt(nx * nx + ny * ny));
      return Offset(nx / m, ny / m);
    }

    // 0 · EL BAÑO — la llama del campeón baña SU patio (v17.7: jamás
    // lava la cara de los vecinos), clip al cajón +16/-12/+20.
    // v14.47 · algo más presente (.17): el patio del campeón se lee
    // vivo incluso entre descargas.
    final fl = .75 + .25 * math.sin(tAbs * .009) * math.sin(tAbs * .0031 + 1.7);
    ctx.save();
    ctx.clipRect(Rect.fromLTRB(b.left - 8, b.top - 12, b.right + 8, b.bottom + 20));
    _radial(ctx, pal.glow, Offset(cx, cy - b.height * .08), b.width * .85, .17 * fl);
    ctx.restore();

    // 1 · EL RASTRO RESIDUAL — brasas aisladas: entre descargas el
    // filo queda OSCURO (un rastro continuo se lee como neón — la
    // lección del artista). v14.47 · al doble de brillo (.07+.12):
    // tenue como el canon pide, pero PRESENTE.
    for (int i = 0; i < n; i += 5) {
      final ph = i * .71;
      final br = math.max(0, math.sin(tAbs * .0016 + ph) * math.sin(tAbs * .0043 + ph * 2.3));
      if (br < .45) continue;
      final p = rr[i], q = rr[(i + 1) % n];
      final g = Paint()
        ..color = _col(pal.outer, .07 + .12 * br)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round
        ..blendMode = BlendMode.plus;
      ctx.drawLine(p, q, g);
    }

    // 2 · LAS DESCARGAS: cada 110-280ms nace un arco (máx 5 vivos) —
    // la célula vive DESCARGANDO, no respirando un tubo constante.
    // v14.47 · cadencia más viva (era .16-.42): el filo descarga el
    // doble de a menudo y hasta 5 arcos viven a la vez — la célula
    // se VE trabajar desde el primer vistazo.
    d.accArc += dt;
    if (d.accArc >= d.nextArc && d.arcs.length < 5) {
      d.accArc = 0;
      d.nextArc = .11 + d.rng.next() * .17;
      d.arcsBorn++;
      final long = d.rng.next() < .4; // 40%: arcos largos que dominan el filo
      final len = math.max(4, (n * (long ? .24 + d.rng.next() * .2 : .08 + d.rng.next() * .12)).floor());
      // COBERTURA: el cursor camina el perímetro — reparte por todos
      // los lados (nada de acumularse).
      d.arcCursor = ((d.arcCursor + n * (0.18 + d.rng.next() * 0.3)) % n).toInt();
      final i0 = ((d.arcCursor + (d.rng.next() - .5) * n * .1 + n) % n).floor();
      final dir = d.rng.next() < .5 ? 1 : -1;
      // camino jagged: camina el perímetro saltando hacia fuera/dentro
      final pts = <Offset>[];
      double off = 0;
      for (int s2 = 0; s2 <= len; s2++) {
        final idx = ((i0 + dir * s2) % n + n) % n;
        final p = rr[idx];
        off = d.rng.next() < .3 ? (d.rng.next() - .5) * 8.5 : off * .55 + (d.rng.next() - .5) * 3.6;
        final nn = norm(idx);
        pts.add(Offset(p.dx + nn.dx * off, p.dy + nn.dy * off));
      }
      // HORQUILLAS: 1-2 ramas que abandonan el arco hacia fuera
      final forks = <List<Offset>>[];
      final nf = 2 + (d.rng.next() * 2).floor();
      for (int f = 0; f < nf && pts.length > 7; f++) {
        final at = 2 + ((d.rng.next() * (pts.length - 4)).floor());
        final nn = norm(((i0 + dir * at) % n + n) % n);
        final rot = (0.5 + d.rng.next() * .75) * (d.rng.next() < .5 ? 1 : -1);
        final fp = <Offset>[pts[at]];
        double ang = math.atan2(nn.dy, nn.dx) + rot;
        final steps = 2 + (d.rng.next() * 2).floor(); // alcance acotado
        for (int s2 = 1; s2 <= steps; s2++) {
          ang += (d.rng.next() - .5) * .7;
          final st = 2.2 + d.rng.next() * 2.4;
          fp.add(Offset(fp[s2 - 1].dx + math.cos(ang) * st, fp[s2 - 1].dy + math.sin(ang) * st));
        }
        forks.add(fp);
      }
      d.arcs.add(_Arc(pts, forks, 0, .18 + d.rng.next() * .27, d.rng.next() * 10));
      // FLASH de ignición: luz blanca puntual en el punto de impacto
      d.flashes.add(_Flash(pts.first, 0, .09 + d.rng.next() * .05));
      // chisporroteo en el punto de impacto (vuela hacia fuera)
      final nn0 = norm(i0);
      for (int s2 = 0; s2 < 3 + (d.rng.next() * 3).floor() && d.fbe.length < 16; s2++) {
        d.fbe.add(_Ember(
          pts.first.dx,
          pts.first.dy,
          nn0.dx * (14 + d.rng.next() * 22) + (d.rng.next() - .5) * 14,
          nn0.dy * (14 + d.rng.next() * 22) - 10 - d.rng.next() * 22,
          .8 + d.rng.next() * .8,
          .7 + d.rng.next() * .8,
          d.rng.next() * 6.28,
          d.rng.next(),
          false,
        ));
      }
    }

    // 3 · cada arco VIVE: parpadeo de descarga + micro-apagones
    final palStops = _rampStopsStatic([pal.core, pal.innerHot, pal.mid, pal.outer], 7);
    for (int i = d.arcs.length - 1; i >= 0; i--) {
      final a = d.arcs[i];
      a.age += dt;
      final k = a.age / a.max;
      if (k >= 1) {
        d.arcs.removeAt(i);
        continue;
      }
      final env = k < .18 ? k / .18 : 1 - (k - .18) / .82;
      double stro = .55 + .45 * math.sin(tAbs * .042 + a.seed * 7).abs();
      if (((tAbs + a.seed * 977).floor()) % 7 == 0) stro *= .12; // micro-apagón: jamás neón
      final fl2 = clampN(env * stro, 0, 1);
      // halo ancho — la célula brilla ALREDEDOR del arco (jagged, no tubo)
      _strokePts(ctx, a.pts, _col(pal.mid), 5.2, .13 * fl2);
      // el cuerpo del arco
      _strokePts(ctx, a.pts, _col(pal.innerHot), 1.7, .85 * fl2);
      // núcleo CASI BLANCO en sub-tramos al azar (asimetría eléctrica)
      final hotCol = C.lerp(pal.innerHot, pal.core, .75);
      for (int s2 = 0; s2 < a.pts.length - 1; s2++) {
        if (((s2 * 7 + ((a.seed * 10).floor())) % 5) >= 2) continue;
        _strokePts(ctx, [a.pts[s2], a.pts[s2 + 1]], _col(hotCol), .95, fl2 * (.5 + .5 * math.sin(tAbs * .05 + s2).abs()));
      }
      for (final fp in a.forks) {
        _strokePts(ctx, fp, _col(pal.mid), 4.5, .10 * fl2);
        _strokePts(ctx, fp, _col(pal.innerHot), 1.1, .6 * fl2);
      }
    }
    // 4 · FLASHES de ignición: luz blanca puntual que muere rápido
    for (int i = d.flashes.length - 1; i >= 0; i--) {
      final fps = d.flashes[i];
      fps.age += dt;
      final k = fps.age / fps.max;
      if (k >= 1) {
        d.flashes.removeAt(i);
        continue;
      }
      final rr2 = 4 + 9 * k;
      _radial(ctx, C.lerp(pal.core, C(255, 255, 255), .45), fps.at, rr2, (1 - k) * .9);
    }
    // 5 · el chisporroteo del impacto vuela y se enfría — JAMÁS invade
    // al #2 ni al #3: muere al salir del patio del campeón.
    for (int i = d.fbe.length - 1; i >= 0; i--) {
      final p = d.fbe[i];
      p.age += dt;
      final k = p.age / p.max;
      if (k >= 1 || p.x < b.left - 12 || p.x > b.right + 12 || p.y < b.top - 30 || p.y > b.bottom + 12) {
        d.fbe.removeAt(i);
        continue;
      }
      p.vy += 26 * dt;
      p.vy *= (1 - .15 * dt);
      p.vx *= (1 - .07 * dt);
      p.vx += math.sin(p.ph + p.age * 2.5) * 13 * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      _drawEmberP(ctx, x: p.x, y: p.y, vx: p.vx, vy: p.vy, r: p.r, age: p.age, max: p.max, ph: p.ph, tf: p.tf, stops: palStops, soft: false, kind: 1, tAbs: tAbs);
    }
  }

  void _drawFlame(Canvas ctx, double tAbs, double dt) {
    final b = w.card1;
    final pal = _pal;
    final rr = d.rr!;
    final clusters = d.clusters!;
    final cx = b.left + b.width / 2, cy = b.top + b.height / 2;
    final hotWhite = C.lerp(pal.core, C(255, 255, 255), .35);

    // 0 · EL BAÑO
    final fl = .8 + .2 * math.sin(tAbs * .009) * math.sin(tAbs * .0031 + 1.7);
    _radial(ctx, pal.glow, Offset(cx, cy - b.height * .08), b.width * .85, .3 * fl);
    // la luz lame el canto interior del #2 y #3
    _edgeLick(ctx, pal.glow, w.card2, true, fl);
    _edgeLick(ctx, pal.glow, w.card3, false, fl);
    // 0b · EL ALIENTO
    _breath(ctx, pal.glow, b, fl);

    // 1 · EL CABLE — el lazo de 5 capas de siempre (v14.49: vuelve
    // VIVO y crisp como el zip — la madre horneada a resolución
    // lógica ablandaba el filo y el resplandor no era «el mismo que
    // el original». Cinco strokes del path cacheado: nada).
    final cable = d.cablePath;
    if (cable != null) {
      _strokePath(ctx, cable, _col(pal.glow), 17, .05 * fl);
      _strokePath(ctx, cable, _col(pal.outer), 6.5, .06 * fl);
      _strokePath(ctx, cable, _col(pal.mid), 3.6, .14 * fl);
      _strokePath(ctx, cable, _col(C.lerp(pal.innerHot, pal.core, .45)), 2.3, .4 * fl);
      _strokePath(ctx, cable, _col(hotWhite), 1.55, .9 * fl);
    } else {
      final loop = [...rr, rr[0]];
      _strokePts(ctx, loop, _col(pal.glow), 17, .05 * fl);
      _strokePts(ctx, loop, _col(pal.outer), 6.5, .06 * fl);
      _strokePts(ctx, loop, _col(pal.mid), 3.6, .14 * fl);
      _strokePts(ctx, loop, _col(C.lerp(pal.innerHot, pal.core, .45)), 2.3, .4 * fl);
      _strokePts(ctx, loop, _col(hotWhite), 1.55, .9 * fl);
    }
    // 4 esquinas acumulan luz
    final corners = [
      (b.left + 12, b.top + 12, 1.0, 1.0),
      (b.right - 12, b.top + 12, -1.0, 1.0),
      (b.left + 12, b.bottom - 12, 1.0, -1.0),
      (b.right - 12, b.bottom - 12, -1.0, -1.0),
    ];
    for (final qc in corners) {
      final qk = .7 + .3 * math.sin(tAbs * .0021 + qc.$1 * .13 + qc.$2 * .07);
      _radial(ctx, pal.mid, Offset(qc.$1 + qc.$3 * 9, qc.$2 + qc.$4 * 9), 16, .13 * qk * fl);
    }

    // 18 tramos que respiran — v14.40 · SUS PATHS horneados de
    // siempre (d.segPaths) y su Paint VIVE (d.segPaint): el frame
    // sólo muta el alfa que respira. Cero Paint nuevos, cero GC.
    final nP = rr.length;
    final segs = d.segPaths;
    if (segs != null) {
      for (int sg = 0; sg < segs.length; sg++) {
        final breathe = .5 + .5 * math.sin(tAbs * .0011 * (1 + sg * .17) + sg * 2.399).abs();
        if (breathe < .34) continue;
        // v14.53 · el color base de los tramos vive con la paleta
        // (antes: lerp + Color.fromRGBO × 18 por frame).
        d.segPaint.color =
            d.colSegBase.withAlpha((.26 * breathe * fl * 255).round());
        ctx.drawPath(segs[sg], d.segPaint);
      }
    }
    // 6 nodos de ignición que caminan
    for (int k = 0; k < 6; k++) {
      double uu = (k / 6 + tAbs * .0000105 * (1 + k * .3) * (k % 2 == 1 ? 1 : -1)) % 1;
      if (uu < 0) uu += 1;
      final p = rr[(uu * nP).floor()];
      final fk = .6 + .4 * math.sin(tAbs * .013 + k * 1.9);
      _radial(ctx, hotWhite, p, 5.5, .34 * fk);
    }

    // EL PULSO
    final su = (tAbs * .0003846) % 1, siF = su * nP, siI = siF.floor();
    final surgePt = rr[siI];

    // 2 · EL CAMPO
    final gust = 1 + .3 * math.sin(tAbs * .00047) * math.sin(tAbs * .00013 + 1.3);
    for (final cl in clusters) {
      final clBreath = .84 + .16 * math.sin(tAbs * .0014 * cl.sp + cl.ph);
      if (cl.lick > 0) cl.lick = math.max(0, cl.lick - dt * 2.4);
      final dS = (cl.ci - siF).abs(), dC = math.min(dS, nP - dS);
      final sboost = math.exp(-(dC * dC) / 200);
      if (sboost > .62 && !cl.k2) {
        cl.k2 = true;
        cl.lick = 1;
        if (d.fbe.length < 14 && cl.e != 'B') {
          d.fbe.add(_Ember(
            cl.x, cl.y,
            -cl.ny * (46 + d.rng.next() * 44) + cl.nx * 16 * (d.rng.next() - .5),
            cl.nx * (46 + d.rng.next() * 44) - 14,
            .9 + d.rng.next() * .8, .7 + d.rng.next() * .7,
            d.rng.next() * 6.28, d.rng.next(), d.rng.next() < .55,
          ));
        }
      }
      if (sboost < .25) cl.k2 = false;
      final sbA = 1 + .55 * sboost;
      final hx = cl.x + cl.nx * cl.h * .55, hy = cl.y + cl.ny * cl.h * .55;
      _radial(ctx, pal.mid, Offset(hx, hy), cl.h * .78, .14 * clBreath * fl * sbA);
      _radial(ctx, hotWhite, Offset(cl.x, cl.y), 4.5, .4 * clBreath * (1 + .5 * sboost));
      // v14.53 · EL GOBERNADOR VISTE EL CAMPO — LOD 2: las lenguas
      // descansan (el cable, los tramos, el pulso y el lecho siguen:
      // el trono ARDE, sólo sin lengua); LOD 1: muere sólo el halo
      // exterior (.085 de alfa: casi invisible, caro de verdad).
      if (d.lod < 2) {
        for (final f in cl.fils) {
          final breath = .8 + .2 * math.sin(tAbs * .0019 * f.sp + f.ph);
          final flick = .6 + .4 * math.sin(tAbs * .031 * f.sp + f.ph * 2.1) * math.sin(tAbs * .011 + f.ph);
          final h = f.h * breath * (1 + cl.lick * .5) * (1 + .5 * sboost);
          if (h < 4) continue;
          final ph = tAbs * .0017 * f.sp + f.ph;
          final pts = <List<double>>[];
          // v14.53 · EL FRAME BARATO — cos/sin del ángulo (CONSTANTES
          // del filamento, cacheadas al nacer) + las tablas de u: la
          // MISMA curva de siempre con un tercio de la cuenta.
          final curveG = f.curve * gust;
          for (int s = 0; s <= 7; s++) {
            final u = _U[s];
            final dist = u * h;
            final sway = (math.sin(ph + _U46[s]) * _POW12[s] +
                    math.sin(ph * 2.3 + _U97[s]) * .38 * u) *
                curveG;
            pts.add([
              f.bx + f.cosA[s] * dist - f.sinA[s] * sway,
              f.by + f.sinA[s] * dist + f.cosA[s] * sway,
              u
            ]);
          }
          final bA = .34 * f.dim * (.8 + .2 * flick) * sbA;
          if (h > 9 && d.lod == 0) {
            _strokeSmooth(ctx, pts, 0, 7, d.colOuter, f.w * 1.8, .085 * f.dim * flick * sbA);
          }
          _strokeSmooth(ctx, pts, 0, 4, d.colMid, f.w * 1.3, bA);
          _strokeSmooth(ctx, pts, 3, 7, d.colMid, f.w * .7, bA * .68);
          _strokeSmooth(ctx, pts, 0, 4, d.colHot, f.w * .6, .85 * f.dim * (.75 + .25 * flick) * sbA);
        }
      }
    }

    // 3c · LA CABEZA DEL PULSO — v14.39 · SU PATH CACHEADO por
    // índice de ventana (surgeIdx): 19 puntos que viajan con el
    // cometa; sólo se re-hornea cuando la ventana se mueve de
    // casilla (el surge cruza un punto nuevo cada ~90 ms).
    {
      final sk = .68 + .32 * math.sin(tAbs * .021);
      final path2 = _pathVentana(siI, nP);
      _strokePath(ctx, path2, _col(pal.glow), 11, .16 * sk);
      _strokePath(ctx, path2, _col(pal.mid), 4.6, .45 * sk);
      _strokePath(ctx, path2, _col(hotWhite), 2, .95 * sk);
      _radial(ctx, hotWhite, surgePt, 10, .55 * sk);
    }
    // chispas del pulso
    d.accSg += dt;
    if (d.accSg > .1 && d.fbe.length < 14 && surgePt.dy < b.top + b.height * .55) {
      d.accSg = 0;
      double fx2 = -(surgePt.dy - cy), fy2 = (surgePt.dx - cx);
      final m2 = math.max(1, math.sqrt(fx2 * fx2 + fy2 * fy2));
      d.fbe.add(_Ember(
        surgePt.dx, surgePt.dy,
        fx2 / m2 * (60 + d.rng.next() * 55), fy2 / m2 * (60 + d.rng.next() * 55) - 12,
        .7 + d.rng.next() * .7, .55 + d.rng.next() * .6,
        d.rng.next() * 6.28, d.rng.next(), d.rng.next() < .6,
      ));
    }
    // 4 · LAS BRASAS del campo (solo racimos superiores)
    d.accFl += dt;
    if (d.accFl >= d.nextFl && clusters.isNotEmpty && d.fbe.length < 14) {
      d.accFl = 0;
      d.nextFl = .5 + d.rng.next() * .6;
      final cand = clusters.where((c) => c.e == 'T').toList();
      if (cand.isNotEmpty) {
        final cl = cand[(d.rng.next() * cand.length).floor()];
        if (cl.fils.isNotEmpty) {
          final f = cl.fils[(d.rng.next() * cl.fils.length).floor()];
          cl.lick = 1;
          d.fbe.add(_Ember(
            f.bx + math.cos(f.ang) * f.h * .85,
            f.by + math.sin(f.ang) * f.h * .85,
            (d.rng.next() - .5) * 14, -(18 + d.rng.next() * 26),
            .8 + d.rng.next() * .7, .9 + d.rng.next() * .9,
            d.rng.next() * 6.28, d.rng.next(), d.rng.next() < .5,
          ));
        }
      }
    }
    // física de brasas + pintado
    final stops = [pal.core, pal.innerHot, pal.mid, pal.outer];
    for (int i = d.fbe.length - 1; i >= 0; i--) {
      final p = d.fbe[i];
      p.age += dt;
      final k = p.age / p.max;
      if (k >= 1 || p.x < b.left - 4 || p.x > b.right + 4 || p.y < b.top - 34 || p.y > b.bottom + 10) {
        d.fbe.removeAt(i);
        continue;
      }
      p.vy += 20 * dt;
      p.vy *= (1 - .12 * dt);
      p.vx *= (1 - .06 * dt);
      p.vx += math.sin(p.ph + p.age * 2.2) * 9 * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      // v4.6 · canon 15630: drawEmberP — 50% chispas ORO (warm), el
      // resto con la paleta de la llama del campeón.
      _drawEmberP(ctx,
          x: p.x, y: p.y, vx: p.vx, vy: p.vy, r: p.r, age: p.age, max: p.max,
          ph: p.ph, tf: p.tf, stops: p.warm ? _embStops : stops,
          soft: false, kind: 1, tAbs: tAbs);
    }

  }

  static final _bedPal = palAt(.68);
  static final _embStops = _rampStops(
      [C(255, 244, 214), C(255, 225, 130), C(255, 209, 102), C(255, 140, 40), C(212, 72, 22)], 7);

  static List<C> _rampStops(List<C> r, int n) {
    final out = <C>[];
    for (int i = 0; i < n; i++) {
      final c = (i / (n - 1)) * (r.length - 1);
      final j = math.min(c.floor(), r.length - 2);
      out.add(C.lerp(r[j], r[j + 1], c - j));
    }
    return out;
  }

  void _drawBed(Canvas ctx, double tAbs, double dt) {
    final grid = Rect.fromLTWH(0, 0, w.card1.right + w.card3.width + 10, w.card1.bottom);
    final baseY = grid.bottom;
    // piles: esquinas de los pies de cada tarjeta + flancos del podio
    final piles = <double>[
      w.card2.left + 2.2, w.card2.right - 2.2,
      w.card1.left + 2.2, w.card1.right - 2.2,
      w.card3.left + 2.2, w.card3.right - 2.2,
      4, grid.right - 4,
    ];
    // canales vivos: flancos + huecos entre tarjetas
    final chs = <(double, double)>[
      (-1.5, -1.0), (grid.right + 1.5, 1.0),
      ((w.card2.right + w.card1.left) / 2, 0.0),
      ((w.card1.right + w.card3.left) / 2, 0.0),
    ];
    final fl = .8 + .2 * math.sin(tAbs * .011) * math.sin(tAbs * .0037);
    // 1 · aliento del suelo
    for (final px in piles) {
      _radial(ctx, _bedPal.glow, Offset(px, baseY + 2), 13, .20 * fl);
    }
    // 2 · hilo de suelo
    d.bedLinePaint.color = _col(_bedPal.outer, .08 + .04 * fl);
    ctx.drawLine(Offset(6, baseY + 1.5), Offset(grid.right - 6, baseY + 1.5), d.bedLinePaint);
    // 3 · los montones — racimos asentados de 9-11 brasas
    d.bedChannelsAlive.clear();
    for (int ci = 0; ci < chs.length; ci++) {
      final phC = ci * 2.399 + .7;
      final alive = math.max(0, math.sin(tAbs * .0021 + phC) * math.sin(tAbs * .0057 + phC * 1.7));
      if (alive > .22) d.bedChannelsAlive.add(chs[ci].$1);
    }
    for (int pi = 0; pi < piles.length; pi++) {
      final px = piles[pi];
      final phC = pi * 2.399 + .7;
      final n = 9 + (pi % 2) * 2;
      final outer = pi % 2 == 0;
      for (int j = 0; j < n; j++) {
        final ph = phC + j * 1.7;
        final br = .62 + .38 * (math.sin(tAbs * .0031 + ph) * math.sin(tAbs * .0071 + ph * 1.7)).abs();
        final x = px + (j - (n - 1) / 2) * 1.55 + (((j * 7 + pi * 3) % 5) - 2) * .24;
        final y = baseY - .4 - ((j * 5 + pi) % 4) * .85;
        final gorda = j == 0 && outer;
        final r = gorda ? 2.55 : .95 + ((j * 3 + pi) % 5) * .38;
        _drawBrasa(ctx, x, y, r, br * .95, .12 + ((j * 2 + pi) % 4) * .21);
      }
    }
  }

  void _drawBrasa(Canvas ctx, double x, double y, double r, double a, double k, [List<C>? ramp]) {
    if (a <= .02 || r < .25) return;
    final stops = ramp ?? _embStops;
    final col = stops[(clampN(k, 0, 1) * (stops.length - 1)).round()];
    _radial(ctx, col, Offset(x, y), r * 3.1, a * .34);
    // v14.53 · pintores eternos — el lecho son ~40 brasas: eran 80
    // Paint por frame. Dos, mutados. MISMA brasa.
    d.brasaPaint.color = _col(col, a * .80);
    ctx.drawCircle(Offset(x, y), r, d.brasaPaint);
    d.brasaCorePaint.color = _col(stops[0], a * .95);
    ctx.drawCircle(Offset(x, y), math.max(.4, r * .58), d.brasaCorePaint);
  }

  /// v4.6 · drawEmberP del canon (14888-14935): la chispa SIEMPRE es
  /// LUZ — halo sprite + ESTELA (la velocidad ES la estela) + LA BRASA
  /// (halo 3.1 + cuerpo + núcleo) + la CRUZ de hairlines de las rápidas.
  /// 'soft' (kind 0): solo halo y puntito — el plano lejano. Fin de los
  /// círculos duros sueltos (las chispas «cuadradas» de la denuncia).
  void _drawEmberP(Canvas ctx,
      {required double x,
      required double y,
      required double vx,
      required double vy,
      required double r,
      required double age,
      required double max,
      required double ph,
      required double tf,
      required List<C> stops,
      required bool soft,
      required int kind,
      required double tAbs}) {
    final k = clampN(age / max, 0, 1);
    final fade = k < .10 ? k / .10 : 1 - (k - .10) / .90;
    final tw = .62 + .38 * math.sin(ph + tAbs * .006 * (1 + tf));
    final a = clampN(fade * tw, 0, 1) * (soft ? .6 : 1);
    final col = stops[(k * (stops.length - 1)).round()];
    final rr = r * (1 - k * .26);
    // el halo de la chispa: luz propia VISIBLE
    _radial(ctx, col, Offset(x, y), rr * 2.7, a * .30);
    if (soft) {
      // brasa de FONDO: solo halo y puntito
      ctx.drawCircle(Offset(x, y), math.max(.3, rr * .5),
          Paint()..color = _col(stops[1], a * .8)..blendMode = BlendMode.plus);
      return;
    }
    // la ESTELA: un trazo corto y fino — la velocidad ES la estela
    final sp = math.max(.001, math.sqrt(vx * vx + vy * vy));
    final tl = clampN(sp * .085, 1, 5.5);
    d.estelaPaint
      ..color = _col(col, a * .5)
      ..strokeWidth = math.max(.8, rr * .9);
    ctx.drawLine(Offset(x - vx / sp * tl, y - vy / sp * tl), Offset(x, y), d.estelaPaint);
    // EL ROMBO/BRASA: el astillo nítido con su núcleo
    _drawBrasa(ctx, x, y, rr, a, k, stops);
    // BRILLO (solo las rápidas): una cruz de hairlines
    if (kind == 2 && a > .55) {
      d.cruzPaint.color = _col(stops[0], a * .45);
      ctx.drawLine(Offset(x - rr * 2.2, y), Offset(x + rr * 2.2, y), d.cruzPaint);
      ctx.drawLine(Offset(x, y - rr * 2.2), Offset(x, y + rr * 2.2), d.cruzPaint);
    }
  }

  static List<C> _rampStopsStatic(List<C> r, int n) {
    final out = <C>[];
    for (int i = 0; i < n; i++) {
      final c = (i / (n - 1)) * (r.length - 1);
      final j = math.min(c.floor(), r.length - 2);
      out.add(C.lerp(r[j], r[j + 1], c - j));
    }
    return out;
  }

  _BedEmber _newBedEmber(double x, double y, int kind, double bias) {
    final r = d.bedRng;
    if (kind == 0) {
      return _BedEmber(x, y, 0, (r.next() - .5) * 6, -(16 + r.next() * 22), .6 + r.next() * .5,
          2.2 + r.next() * 1.4, r.next() * 6.28, r.next());
    }
    final fast = kind == 2;
    return _BedEmber(
        x, y, kind,
        (r.next() - .5) * (fast ? 19 : 9) + bias * 5,
        -(fast ? 82 + r.next() * 54 : 36 + r.next() * 46),
        fast ? .95 + r.next() * .55 : 1.15 + r.next() * .75,
        fast ? .6 + r.next() * .45 : 1.4 + r.next() * 1.1,
        r.next() * 6.28, r.next() * 1.2);
  }

  void _drawBedEmbers(Canvas ctx, double tAbs, double dt) {
    final grid = Rect.fromLTWH(0, 0, w.card1.right + w.card3.width + 10, w.card1.bottom);
    final baseY = grid.bottom;
    final x0 = 6.0, x1 = grid.right - 6;
    final wind = math.sin(tAbs * .0006) * 4;
    double sx = x0 + d.bedRng.next() * (x1 - x0);
    double bias = 0;
    if (d.bedChannelsAlive.isNotEmpty) {
      final pick = d.bedChannelsAlive[(d.bedRng.next() * d.bedChannelsAlive.length).floor()];
      sx = pick;
      bias = pick < 0 ? -1 : (pick > grid.right ? 1 : 0);
    }
    d.accE += dt * 6.0;
    while (d.accE >= 1) {
      d.accE -= 1;
      if (d.bedEmbers.length < 56) {
        d.bedEmbers.add(_newBedEmber(sx + (d.bedRng.next() - .5) * 6, baseY, d.bedRng.next() < .34 ? 0 : 1, bias));
      }
    }
    d.nextBurst -= dt;
    if (d.nextBurst <= 0) {
      d.nextBurst = 2.6 + d.bedRng.next() * 2;
      final n = 5 + (d.bedRng.next() * 3).floor();
      for (int i = 0; i < n && d.bedEmbers.length < 64; i++) {
        d.bedEmbers.add(_newBedEmber(sx + (d.bedRng.next() - .5) * 9, baseY - 2, 2, bias));
      }
    }
    final dieY = grid.top + 30;
    final cardBoxes = [w.card1, w.card2, w.card3];
    for (int i = d.bedEmbers.length - 1; i >= 0; i--) {
      final p = d.bedEmbers[i];
      p.age += dt;
      final k = p.age / p.max;
      if (k >= 1 || p.y < dieY) {
        d.bedEmbers.removeAt(i);
        continue;
      }
      if (cardBoxes.any((c) => p.x > c.left + 2 && p.x < c.right - 2 && p.y > c.top + 2 && p.y < c.bottom - 2)) {
        d.bedEmbers.removeAt(i);
        continue;
      }
      final buoy = p.kind == 0 ? 16.0 : (p.kind == 2 ? 34.0 : 24.0);
      p.vy += buoy * dt;
      p.vy *= (1 - (p.kind == 0 ? .20 : .16) * dt);
      p.vx *= (1 - .07 * dt);
      p.vx += (math.sin(p.ph + p.age * 2.7) * (p.kind == 0 ? 9.0 : 16.0) + wind * 2) * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      if (p.kind == 1 && !p.popped && p.age > p.max * .45 && d.bedRng.next() < dt * .5 && d.bedEmbers.length < 52) {
        p.popped = true;
        for (int s2 = 0; s2 < 2; s2++) {
          final mp = _newBedEmber(p.x, p.y, 2, 0);
          mp.vx = p.vx * .4 + (d.bedRng.next() - .5) * 30;
          mp.vy = p.vy * .5 - 14;
          d.bedEmbers.add(mp);
        }
      }
      // v4.6 · canon 14979: drawEmberP(p, embStops, kind===0) —
      // estela + brasa + cruz en las rápidas; puntito en las de fondo.
      _drawEmberP(ctx,
          x: p.x, y: p.y, vx: p.vx, vy: p.vy, r: p.r, age: p.age, max: p.max,
          ph: p.ph, tf: p.tf, stops: _embStops,
          soft: p.kind == 0, kind: p.kind, tAbs: tAbs);
    }
  }

  void _edgeLick(Canvas ctx, C glow, Rect card, bool rightSide, double fl) {
    if (card.isEmpty) return;
    final x0 = rightSide ? card.right - 1 : card.left + 1;
    final x1 = rightSide ? card.right - 15 : card.left + 15;
    final g = Paint()
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.linear(Offset(x0, 0), Offset(x1, 0), [
        _col(glow, .08 * fl),
        _col(glow, 0),
      ]);
    ctx.drawRect(Rect.fromLTRB(math.min(x0, x1), w.card1.top + 6, math.max(x0, x1), w.card1.bottom - 12), g);
  }

  void _breath(Canvas ctx, C glow, Rect b, double fl) {
    const reach = 30.0;
    void lg(Offset a, Offset b2, Rect rect, double alpha) {
      ctx.drawRect(
          rect,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = ui.Gradient.linear(a, b2, [_col(glow, alpha), _col(glow, 0)]));
    }

    final al = .19 * fl;
    lg(Offset(0, b.top), Offset(0, b.top - reach), Rect.fromLTRB(b.left - 6, b.top - reach, b.right + 12, b.top), al);
    lg(Offset(0, b.bottom), Offset(0, b.bottom + reach * .7), Rect.fromLTRB(b.left - 6, b.bottom, b.right + 12, b.bottom + reach * .7), al * .75);
    lg(Offset(b.left, 0), Offset(b.left - reach, 0), Rect.fromLTRB(b.left - reach, b.top - 6, b.left, b.bottom + 12), al);
    lg(Offset(b.right, 0), Offset(b.right + reach, 0), Rect.fromLTRB(b.right, b.top - 6, b.right + reach, b.bottom + 12), al);
  }

  @override
  bool shouldRepaint(_FirePainter old) =>
      old.d != d || old.w.card1 != w.card1 || old.w.p1Today != w.p1Today;
}
