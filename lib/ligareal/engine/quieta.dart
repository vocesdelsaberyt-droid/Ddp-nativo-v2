// lib/ligareal/engine/quieta.dart
// ════════════════════════════════════════════════════════════════════
// FUEGO v14.49 · LA LIGA QUIETA — el freno de los pintores caros.
//
// Orden del Director: «economices y optimices… a veces va súper
// tosco el swipe y no va fluido, va súper pero pocos FPS». La
// causa: mientras el pager viajaba bajo el dedo, TODOS los pintores
// de la liga seguían latiendo (el borde del trono, las llamas mini
// de las filas, el podio) — cada uno robando tramos del fotograma.
//
// HOY: mientras el dedo viaja (swipe entre tabs · puerta a casa),
// EL MOTOR ENTERO CALLA — un frame congelado en cada capa
// (RepaintBoundary: la última pintada vive) y el 100 % del
// presupuesto es del gesto. Al soltar, la vida retoma SU reloj real:
// ni un salto (el «now» de la simulación es el tiempo de verdad).
// ════════════════════════════════════════════════════════════════════

/// El freno global — lo pisa el pager (swipe) y lo suelta al asentarse.
class LigaQuieta {
  /// true = los pintores de la liga NO laten (frame congelado).
  static bool frenada = false;

  /// El dedo viaja: toda la casa de la liga contiene la respiración.
  static void frenar() => frenada = true;

  /// El gesto murió y la página se asentó: la vida vuelve.
  static void soltar() => frenada = false;
}
