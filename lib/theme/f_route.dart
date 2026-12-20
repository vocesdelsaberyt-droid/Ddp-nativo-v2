// lib/theme/f_route.dart
// ═════════════════════════════════════════════════════════════════════
// v6.4.0 «LA PIEL» — LA NAVEGACIÓN CON UNA SOLA VOZ.
//
// La auditoría contó 30 MaterialPageRoute (zoom de plataforma) y
// UNA sola ruta custom (el fade del bautismo): la app cambiaba de
// idioma de movimiento al salir del onboarding — zoom brusco en
// Ajustes, disolución suave en el bautismo. El Director ya había
// dictado el vocabulario: «una transición suave, no un corte
// brusco». Esta archivo promueve esa decisión a LEY GLOBAL.
//
//   FadeRoute     — la transición de la casa: la pantalla nueva se
//                   DISUELVE desde negro con un ascenso sutil (el
//                   mismo lenguaje de los reveals internos).
//   CeremonyRoute — la llegada ceremonial: fade + aliento de escala
//                   (0.985 → 1.0), para coronaciones y cartas.
//   fRoute()      — azúcar para Navigator.of(context).push.
//
// Ninguna pantalla de FUEGO vuelve a deslizarse desde la derecha.
// ═════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import 'fuego_tokens.dart';

/// La transición canónica de FUEGO: disolución + ascenso sutil.
/// Sustituye a MaterialPageRoute en TODA la app.
class FadeRoute<T> extends PageRouteBuilder<T> {
  FadeRoute({
    required WidgetBuilder builder,
    RouteSettings? settings,
    bool maintainState = true,
    Duration? vuelo,
    bool opaque = true,
  }) : super(
          settings: settings,
          maintainState: maintainState,
          opaque: opaque,
          transitionDuration: vuelo ?? FM.settle,
          reverseTransitionDuration: FM.settleBack,
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved =
                CurvedAnimation(parent: animation, curve: FM.arrive);
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.008),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}

/// v14.63 · LA PUERTA DE LA LIGA — la ruta de la pantalla que sale
/// con el dedo. La entrada es el idioma de siempre (fade + deriva
/// sutil, 170 ms — como entraba desde la casa); la SALIDA sigue al
/// gesto: la Liga se va HACIA LA DERECHA (de donde vino) con su
/// fade, 170 ms — prácticamente instantánea, sin saltos: continúa
/// el viaje que la PuertaCasa empezó bajo el dedo.
class PuertaRoute<T> extends PageRouteBuilder<T> {
  PuertaRoute({
    required WidgetBuilder builder,
    RouteSettings? settings,
    bool maintainState = true,
  }) : super(
          settings: settings,
          maintainState: maintainState,
          opaque: true,
          transitionDuration: const Duration(milliseconds: 170),
          reverseTransitionDuration: const Duration(milliseconds: 170),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: FM.arrive,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: Tween(begin: 0.0, end: 1.0).animate(curved),
              child: SlideTransition(
                // ENTRA desde la derecha (el swipe ← de la casa la
                // trae); SALE hacia la derecha (el swipe → la lleva).
                position: Tween(
                  begin: const Offset(0.18, 0),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}

/// La llegada ceremonial: fade + un aliento de escala. Para las
/// pantallas que son carta (coronación, semana, guardia, redención):
/// llegan como llega algo que importa — sin prisa, sin estruendo.
class CeremonyRoute<T> extends PageRouteBuilder<T> {
  CeremonyRoute({
    required WidgetBuilder builder,
    RouteSettings? settings,
    bool maintainState = true,
  }) : super(
          settings: settings,
          maintainState: maintainState,
          opaque: true,
          barrierDismissible: false,
          transitionDuration: FM.scene,
          reverseTransitionDuration: const Duration(milliseconds: 320),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved =
                CurvedAnimation(parent: animation, curve: FM.arrive);
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween(
                  begin: 0.985,
                  end: 1.0,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}

/// Azúcar: navegar en el idioma de la casa.
Future<T?> fRoute<T>(BuildContext context, WidgetBuilder builder) {
  return Navigator.of(context).push<T>(FadeRoute<T>(builder: builder));
}
