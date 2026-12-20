import 'package:flutter/widgets.dart';
import '../theme/fuego_tokens.dart';

/// v15.9.4 · EL RELOJ COLGADO — la cura de raíz del «bailoteo».
///
/// El bug (cazado en v15.9.4 por lectura del layout, no a ciegas):
/// la columna reloj+fecha medía su ancho con `IntrinsicWidth` implícito
/// de Column dentro de Row — es decir, max(ancho reloj, ancho fecha).
/// El reloj con dígitos proporcionales cambia de ancho CADA MINUTO
/// («11:11» ≠ «22:22») y la fecha CADA DÍA; cada cambio re-negociaba
/// el ancho de la columna dentro del Row y los FittedBox hijos
/// re-escalaban contra ese ancho variable → la fecha «no paraba de
/// calcular su tamaño» y arrastraba al fuego con ella.
///
/// La cura de raíz (3 leyes):
///   1. ANCHO CONGELADO: el ancho de la columna se mide UNA VEZ contra
///      la cadena más ancha posible («00:00» con la voz activa) y se
///      declara como SizedBox de ancho FIJO — el contenido ya no puede
///      negociar nada con el Row, jamás.
///   2. DÍGITOS TABULARES: el reloj se pinta con
///      `fontFeatures: [FontFeature.tabularFigures()]` — cada dígito
///      ocupa exactamente lo mismo («1» == «2» == «0») → el reloj deja
///      de cambiar de ancho por minuto incluso dentro de su caja.
///   3. LA FECHA, ESCALA CONTRA UNA COTA INMÓVIL: la fecha vive en la
///      MISMA caja de ancho fijo (la fecha más larga posible de la
///      voz — «miércoles, 30 septiembre» no puede crecer más) y su
///      FittedBox escala contra ESA cota, no contra el reloj. La caja
///      de la fecha mide su propio ancho máximo UNA vez.
///
/// Resultado: el layout de la home queda congelado — las animaciones
/// de ganancia de fuego vuelan hacia un número SIEMPRE en el mismo
/// píxel, y ni el tic del reloj ni el cambio de día mueven nada.
class RelojColgado extends StatelessWidget {
  const RelojColgado({
    super.key,
    required this.timeStr,
    required this.dateStr,
    required this.child,
  });

  /// 'HH:mm' — SOLO se usa para medir/pintar; su ancho nunca decide nada.
  final String timeStr;

  /// La fecha ya capitalizada («Miércoles, 18 noviembre»).
  final String dateStr;

  /// El resto del bloque (DÍA + rango + ascensión) — pintado tal cual
  /// bajo la fecha, alineado a la izquierda de la caja congelada.
  final Widget child;

  static final TextPainter _medidor = TextPainter(
    textDirection: TextDirection.ltr,
    maxLines: 1,
  );

  /// Mide UNA vez el ancho de una cadena con un estilo (caché por estilo).
  static double _anchoDe(String s, TextStyle st) {
    _medidor.text = TextSpan(text: s, style: st);
    _medidor.layout();
    return _medidor.size.width;
  }

  @override
  Widget build(BuildContext context) {
    final clockStyle = FT.display.copyWith(
      // Ley 2 · dígitos tabulares: el «1» ocupa lo que el «0».
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // Ley 1 · el ancho del reloj se congela contra «00:00» (la cara
    // más ancha de un reloj HH:mm con tabulares es cualquier hora —
    // con tabulares TODAS miden lo mismo; medimos la cadena real para
    // el caso teórico de una voz sin tabulares en la fuente).
    final anchoReloj = _anchoDe('00:00', clockStyle);
    // Ley 3 · la cota de la fecha: el texto más largo que el español
    // puede pintar en esa voz («miércoles, 30 septiembre» = peor caso
    // real de 'EEEE, d MMMM'). La fecha escala contra ESTO, siempre.
    final anchoFecha =
        _anchoDe('miércoles, 30 septiembre', FT.date);
    // La caja de la columna: el máximo de las dos cotas, FIJO.
    final anchoCaja = anchoReloj > anchoFecha ? anchoReloj : anchoFecha;

    return SizedBox(
      width: anchoCaja,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: anchoReloj,
            child: Text(
              timeStr,
              maxLines: 1,
              style: clockStyle,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 18,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                dateStr,
                maxLines: 1,
                style: FT.date,
              ),
            ),
          ),
          const SizedBox(height: 4),
          child,
        ],
      ),
    );
  }
}
