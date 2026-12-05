// lib/core/deep_link_manager.dart
// DeepLinkManager — manejo de deep links y navegación por URI
// Extraído de main.dart (Fase 4 · 4-dic-2026)
// ════════════════════════════════════════════════════════════════════════════
//
// Las pantallas destino (RouteDetailScreen, HotelBienvenidaScreen, etc.)
// se inyectan desde main.dart vía registrarHandlers() para evitar
// dependencia circular — el manager no importa main.dart.
// ════════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import '../features/shared/public_screens.dart' show LogroPublicoScreen, PerfilPublicoScreen;
import '../services/pasaportes_service.dart' show PasaportesService;
import '../models/circuito.dart' show CircuitoFestival;
import 'constants.dart' show kNavKey;

// ─── Tipos de handler inyectados desde main.dart ─────────────────────────────
typedef AbrirRutaHandler   = void Function(BuildContext ctx, String rutaNombre);
typedef ActivarHotelHandler = Future<void> Function(BuildContext ctx, String codigo);
typedef AbrirCircuitoHandler = void Function(BuildContext ctx, CircuitoFestival circuito);

class DeepLinkManager {
  static final DeepLinkManager _instance = DeepLinkManager._internal();
  factory DeepLinkManager() => _instance;
  DeepLinkManager._internal();

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _sub;

  // Handlers inyectados desde main.dart al arrancar
  AbrirRutaHandler?    _onAbrirRuta;
  ActivarHotelHandler? _onActivarHotel;
  AbrirCircuitoHandler? _onAbrirCircuito;

  /// Registra los handlers de navegación. Llamar desde main() antes de
  /// inicializar(), o al menos antes del primer deep link.
  void registrarHandlers({
    required AbrirRutaHandler    onAbrirRuta,
    required ActivarHotelHandler  onActivarHotel,
    required AbrirCircuitoHandler onAbrirCircuito,
  }) {
    _onAbrirRuta    = onAbrirRuta;
    _onActivarHotel = onActivarHotel;
    _onAbrirCircuito = onAbrirCircuito;
  }

  Future<void> inicializar() async {
    try {
      // 1) Capturar link que abrió la app
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        Future.delayed(const Duration(milliseconds: 1500), () {
          procesarLink(initialUri.toString());
        });
      }
      // 2) Escuchar links mientras la app está abierta
      _sub = _appLinks.uriLinkStream.listen((uri) {
        procesarLink(uri.toString());
      });
    } catch (e) {
      debugPrint('🔴 Error inicializando deep links: $e');
    }
  }

  void procesarLink(String link) {
    try {
      final uri = Uri.parse(link);
      final segments = uri.pathSegments;
      // Detectar host o primer segmento como tipo
      final tipo = uri.host.isNotEmpty ? uri.host : (segments.isNotEmpty ? segments[0] : '');

      final ctx = kNavKey.currentContext;
      if (ctx == null) return;

      if (tipo == 'ruta' && segments.isNotEmpty) {
        final rutaNombre = Uri.decodeComponent(segments.last);
        _abrirRuta(ctx, rutaNombre);
      } else if (tipo == 'logro' && segments.length >= 2) {
        final usuario = Uri.decodeComponent(segments[segments.length - 2]);
        final insignia = Uri.decodeComponent(segments.last);
        _mostrarLogro(ctx, usuario, insignia);
      } else if (tipo == 'perfil' && segments.isNotEmpty) {
        final usuario = Uri.decodeComponent(segments.last);
        _abrirPerfilPublico(ctx, usuario);
      } else if (tipo == 'hotel' && segments.isNotEmpty) {
        final codigo = Uri.decodeComponent(segments.last).toUpperCase();
        _activarHotel(ctx, codigo);
      } else if (tipo == 'circuito' && segments.isNotEmpty) {
        final circuitoId = Uri.decodeComponent(segments.last);
        _abrirCircuito(ctx, circuitoId);
      }
    } catch (e) {
      debugPrint('🔴 Error procesando deep link: $e');
    }
  }

  void _abrirRuta(BuildContext ctx, String rutaNombre) {
    if (_onAbrirRuta != null) {
      _onAbrirRuta!(ctx, rutaNombre);
    } else {
      debugPrint('⚠️ DeepLinkManager: handler _onAbrirRuta no registrado');
    }
  }

  void _mostrarLogro(BuildContext ctx, String usuario, String insignia) {
    Navigator.of(ctx, rootNavigator: true).push(MaterialPageRoute(
      builder: (_) => LogroPublicoScreen(usuario: usuario, insignia: insignia)));
  }

  void _abrirPerfilPublico(BuildContext ctx, String usuario) {
    Navigator.of(ctx, rootNavigator: true).push(MaterialPageRoute(
      builder: (_) => PerfilPublicoScreen(usuario: usuario)));
  }

  void _activarHotel(BuildContext ctx, String codigo) async {
    if (_onActivarHotel != null) {
      await _onActivarHotel!(ctx, codigo);
    } else {
      debugPrint('⚠️ DeepLinkManager: handler _onActivarHotel no registrado');
    }
  }

  void _abrirCircuito(BuildContext ctx, String circuitoId) async {
    try {
      final circuitos = await PasaportesService.obtenerPorCiudad('Medellín');
      final circuito = circuitos.firstWhere(
        (c) => c.id == circuitoId,
        orElse: () => circuitos.firstWhere(
          (c) => c.id.toLowerCase() == circuitoId.toLowerCase(),
          orElse: () => circuitos.first,
        ),
      );
      if (!ctx.mounted) return;
      if (_onAbrirCircuito != null) {
        _onAbrirCircuito!(ctx, circuito);
      } else {
        debugPrint('⚠️ DeepLinkManager: handler _onAbrirCircuito no registrado');
      }
    } catch (e) {
      debugPrint('🔴 Error abriendo circuito $circuitoId: $e');
    }
  }

  /// Genera un link/QR de activación para un hotel partner
  static String linkHotel(String codigo) {
    return 'https://rutero-mde.web.app/hotel/${codigo.toUpperCase()}';
  }

  /// Genera un link compartible para una ruta
  static String linkRuta(String rutaNombre) {
    final slug = rutaNombre.replaceAll(' ', '_').toUpperCase();
    return 'https://rutero-mde.web.app/ruta/$slug';
  }

  /// Genera un link compartible para un logro
  static String linkLogro(String usuario, String insignia) {
    final u = Uri.encodeComponent(usuario);
    final i = Uri.encodeComponent(insignia);
    return 'https://rutero-mde.web.app/logro/$u/$i';
  }

  /// Genera un link compartible para un perfil público
  static String linkPerfil(String usuario) {
    // 🚧 Beta: dominio rutero.app pendiente — usar landing actual
    return 'https://rutero-mde.web.app';
  }

  /// Genera un link compartible para un circuito/pasaporte
  static String linkCircuito(String circuitoId) {
    return 'https://rutero-mde.web.app/circuito/${Uri.encodeComponent(circuitoId)}';
  }

  void dispose() {
    _sub?.cancel();
  }
}
