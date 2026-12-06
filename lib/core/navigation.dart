// lib/core/navigation.dart
// Navegación compartida de Rutero MDE
// Extraído de main.dart — Fase 6

import 'package:flutter/material.dart';

/// Navegación centralizada con animaciones del design system Rutero.
class RuteroNav {
  static Future<T?> push<T>(BuildContext context, Widget screen) {
    return Navigator.of(context, rootNavigator: false).push<T>(PageRouteBuilder(
      pageBuilder: (_, __, ___) => screen,
      transitionDuration: const Duration(milliseconds: 400),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      transitionsBuilder: (_, animation, __, child) {
        final tween = Tween(begin: const Offset(0, 0.08), end: Offset.zero)
          .chain(CurveTween(curve: Curves.easeOutCubic));
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: SlideTransition(position: animation.drive(tween), child: child));
      }));
  }
}
