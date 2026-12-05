// ═══════════════════════════════════════════════════════════════════════════════
//  RUTERO MDE — CONSTANTS & GLOBALS
//  Extraído de main.dart (segmentación 4-dic-2026)
//
//  Contiene (sin dependencias circulares con main.dart):
//    • Feature flags (kSeccion*)
//    • RuteroAnalytics, TipsService, AudioManager, SesionManager, NotificationManager
//    • Constantes de ciudad (_CiudadRegistrada, kCiudadesRegistradas, detectarCiudadActual)
//    • Modo demo (kModoDemo, kModoDemoNotifier, cargarModoDemo, toggleModoDemo)
//    • Internacionalización (langNotifier, t(), tExplorar, etc.)
//    • Moneda (esTurista, precioMostrado, etc.)
//    • Helpers (parseSitiosDetalle, hashtagsPorContexto, limpiarPrecioSitio, tDificultad, mesNombre)
//    • Colores (kGold, kDark, kGreen, etc.)
//    • Módulo Feria (constantes, helpers, agenda)
//    • Constantes de rutas (kCiudadZonaOverride, kZonaPorRuta, kImagenPorRuta, kInsigniaPorRuta)
//    • Wompi (kWompiPublicKey, etc.)
//
//  PENDIENTE (fase 2+):
//    • DeepLinkManager → referencia RouteDetailScreen, PasaportesService, MainShell
//    • LogroPublicoScreen, PerfilPublicoScreen → widgets con deps de main.dart
//    • filtrarRutasPorCiudad → referencia RutasService
// ═══════════════════════════════════════════════════════════════════════════════
// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as cf;
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';

//  Cambiar a false para ocultar, a true para mostrar.
// ─────────────────────────────────────────────────────────────────────────────
const bool kSeccionPasaporte    = true;   // Chips y sección Pasaportes
const bool kSeccionAlrededores  = true;   // Chip y sección Alrededores
const bool kSeccionGastronomia  = false;  // Chip Gastronomía — activar cuando contenido EN esté completo
const bool kSeccionServicios    = false;  // Chip Servicios — activar cuando filtro categorías esté validado en producción
// kSeccionBogota eliminado — Bogotá activa directamente en kCiudadesRegistradas
const bool kSeccionRankings     = true;   // Sección Rankings / Insignias visible

const String kWhatsappAlianza = '573148057983';  // Alianza Local Tours

// ─── GOOGLE PLACES PHOTO — eliminado 21/05/2026 ────────────────
// Las fotos de referencia de sitios fueron removidas intencionalmente.
// El turista descubre la fachada por sí mismo (parte de la experiencia).
// Eliminado también el costo de Google Places API.
// ─────────────────────────────────────────────────────────────


// ─────────────────────────────────────────────────────────────────────────────
//  RUTERO ANALYTICS — Wrapper centralizado de Firebase Analytics
//
//  Todos los eventos de la app pasan por aquí.
//  Si en algún momento se migra de Analytics a otro sistema, solo cambia
//  este archivo — no hay que buscar `logEvent` por todo el código.
//
//  Uso: RuteroAnalytics.circuitoIniciado(circuitoId: ..., nombre: ...);
//
//  REQUIERE en pubspec.yaml:
//    firebase_analytics: ^10.x.x   (mismo SDK que firebase_core ya instalado)
// ─────────────────────────────────────────────────────────────────────────────
class RuteroAnalytics {
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  // ── Circuitos ──────────────────────────────────────────────────────────────

  /// Usuario abre la lista de paradas de un circuito por primera vez.
  static Future<void> circuitoIniciado({
    required String circuitoId,
    required String nombre,
    required String tipo, // 'musico', 'gastronomico', 'cultural', etc.
  }) => _log('circuito_iniciado', {
    'circuito_id': circuitoId,
    'nombre': nombre,
    'tipo': tipo,
  });

  /// Usuario completa todas las paradas de un circuito.
  static Future<void> circuitoCompletado({
    required String circuitoId,
    required String nombre,
    required int paradasTotal,
    required int diasTranscurridos,
  }) => _log('circuito_completado', {
    'circuito_id': circuitoId,
    'nombre': nombre,
    'paradas_total': paradasTotal,
    'dias_transcurridos': diasTranscurridos,
  });

  // ── Check-in ───────────────────────────────────────────────────────────────

  /// Check-in registrado correctamente.
  static Future<void> checkinExitoso({
    required String circuitoId,
    required String paradaId,
    required String metodo, // 'gps', 'gps_qr', 'gps_keyword', 'fallback_codigo', 'demo'
    required int paradaNumero, // posición en el circuito (1-based)
  }) => _log('checkin_exitoso', {
    'circuito_id': circuitoId,
    'parada_id': paradaId,
    'metodo': metodo,
    'parada_numero': paradaNumero,
  });

  /// Intento de check-in fallido (GPS lejos, código incorrecto, error técnico).
  static Future<void> checkinFallido({
    required String circuitoId,
    required String paradaId,
    required String motivo, // 'distancia', 'permiso_denegado', 'gps_error', 'codigo_incorrecto', 'servicio_inactivo'
  }) => _log('checkin_fallido', {
    'circuito_id': circuitoId,
    'parada_id': paradaId,
    'motivo': motivo,
  });

  // ── Planner IA ─────────────────────────────────────────────────────────────

  /// Itinerario IA generado exitosamente.
  static Future<void> plannerGenerado({
    required String duracion,   // '2h', 'día completo', etc.
    required String zona,       // zona de Medellín elegida
    required bool tieneContexto, // true si se pasó historial de rutas del usuario
    required int rutasSugeridas,
  }) => _log('planner_generado', {
    'duracion': duracion,
    'zona': zona,
    'tiene_contexto': tieneContexto ? 1 : 0,
    'rutas_sugeridas': rutasSugeridas,
  });

  // ── Navegación ─────────────────────────────────────────────────────────────

  /// Pantalla clave visitada. Usar en initState de cada pantalla principal.
  static Future<void> pantallaVista(String nombre) =>
    _analytics.logScreenView(screenName: nombre);

  // ── Interno ────────────────────────────────────────────────────────────────

  static Future<void> _log(String event, Map<String, Object> params) async {
    try {
      await _analytics.logEvent(name: event, parameters: params);
    } catch (e) {
      // Analytics nunca debe romper el flujo principal
      debugPrint('📊 Analytics error ($event): $e');
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  TIPS SERVICE — reemplaza kTipsPorSitio y kTipsPorSitioEN
//  Tips cargados desde Firestore (colección: tips_por_sitio) con caché en memoria
// ─────────────────────────────────────────────────────────────────────────────
class TipsService {
  static final TipsService _instance = TipsService._internal();
  factory TipsService() => _instance;
  TipsService._internal();

  final Map<String, Map<String, String>> _cache = {};
  bool _cargado = false;

  Future<void> precargar() async {
    if (_cargado) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('tips_por_sitio')
          .get(GetOptions(source: cf.Source.serverAndCache));
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final nombre = data['nombre']?.toString() ?? doc.id;
        _cache[nombre] = {
          'es': data['es']?.toString() ?? '',
          'en': data['en']?.toString() ?? '',
        };
      }
      _cargado = true;
      debugPrint('✅ TipsService: \${_cache.length} tips cargados');
    } catch (e) {
      debugPrint('⚠️ TipsService: error cargando tips — \$e');
    }
  }

  String getTip(String sitioNombre) {
    final entry = _cache[sitioNombre];
    if (entry == null) return '';
    if (kLang == 'en') {
      return entry['en']?.isNotEmpty == true ? entry['en']! : (entry['es'] ?? '');
    }
    return entry['es']?.isNotEmpty == true ? entry['es']! : (entry['en'] ?? '');
  }

  bool containsKey(String sitioNombre) => _cache.containsKey(sitioNombre);
}

final tipsService = TipsService();

// ─────────────────────────────────────────
//  AUDIO MANAGER — Música épica
// ─────────────────────────────────────────
class AudioManager {
  static final AudioManager _instance = AudioManager._internal();
  factory AudioManager() => _instance;
  AudioManager._internal();

  final AudioPlayer _playerMusica = AudioPlayer();
  final AudioPlayer _playerCelebracion = AudioPlayer();

  bool _musicaIniciada = false;
  bool _silenciado = false;
  double _volumenMusica = 0.4;
  double _volumenEfectos = 0.5;

  bool get silenciado => _silenciado;
  double get volumenMusica => _volumenMusica;
  double get volumenEfectos => _volumenEfectos;

  /// Carga las preferencias de audio guardadas (silenciado, volúmenes).
  /// Se llama al iniciar la app para mantener la configuración del usuario
  /// incluso después de cerrar y reabrir la app.
  Future<void> cargarPreferencias() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _silenciado = prefs.getBool('audio_silenciado') ?? false;
      _volumenMusica = prefs.getDouble('audio_volumen_musica') ?? 0.4;
      _volumenEfectos = prefs.getDouble('audio_volumen_efectos') ?? 0.5;
    } catch (e) {
      debugPrint('⚠️ Error cargando preferencias audio: $e');
    }
  }

  /// Guarda las preferencias actuales en SharedPreferences
  Future<void> _guardarPreferencias() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('audio_silenciado', _silenciado);
      await prefs.setDouble('audio_volumen_musica', _volumenMusica);
      await prefs.setDouble('audio_volumen_efectos', _volumenEfectos);
    } catch (e) {
      debugPrint('⚠️ Error guardando preferencias audio: $e');
    }
  }

  Future<void> iniciarMusicaPrincipal() async {
    if (_musicaIniciada) return;
    _musicaIniciada = true;
    try {
      await _playerMusica.setReleaseMode(ReleaseMode.loop);
      await _playerMusica.setVolume(_silenciado ? 0 : _volumenMusica);
      await _playerMusica.play(AssetSource('audio/musica_principal.mp3'));
    } catch (e) {
      debugPrint('🔴 Error música: $e');
      _musicaIniciada = false;
    }
  }

  Future<void> setVolumenMusica(double volumen) async {
    _volumenMusica = volumen.clamp(0.0, 1.0);
    if (!_silenciado) {
      await _playerMusica.setVolume(_volumenMusica);
    }
    await _guardarPreferencias();
  }

  Future<void> setVolumenEfectos(double volumen) async {
    _volumenEfectos = volumen.clamp(0.0, 1.0);
    await _guardarPreferencias();
  }

  Future<void> toggleSilencio() async {
    _silenciado = !_silenciado;
    await _playerMusica.setVolume(_silenciado ? 0 : _volumenMusica);
    await _guardarPreferencias();
  }

  Future<void> pausarMusica() async {
    try { await _playerMusica.pause(); } catch (_) {}
  }

  Future<void> reanudarMusica() async {
    try { await _playerMusica.resume(); } catch (_) {}
  }

  Future<void> sonarCelebracion() async {
    if (_silenciado) return;
    try {
      await _playerCelebracion.setVolume(_volumenEfectos);
      await _playerCelebracion.play(AssetSource('audio/celebracion.mp3'));
    } catch (e) {
      debugPrint('🔴 Error celebración: $e');
    }
  }

  void dispose() {
    _musicaIniciada = false;
    _playerMusica.dispose();
    _playerCelebracion.dispose();
  }
}

// ═══════════════════════════════════════════════════════════════
//  SESIÓN MANAGER — Persiste el contexto del usuario entre sesiones
// ═══════════════════════════════════════════════════════════════
//  Resuelve el problema: cuando el usuario cierra la app
//  por seguridad y la vuelve a abrir, debe encontrar:
//   - La misma ruta que estaba haciendo
//   - El último sitio que validó
//   - Sus configuraciones (sonido, idioma, modo demo si es admin)
//
//  Almacenamiento: SharedPreferences (local, sobrevive a app cerrada)
// ═══════════════════════════════════════════════════════════════

class SesionManager {
  static final SesionManager _instance = SesionManager._internal();
  factory SesionManager() => _instance;
  SesionManager._internal();

  String? _rutaActivaNombre;
  int? _ultimoSitioIndex;

  String? get rutaActivaNombre => _rutaActivaNombre;
  int? get ultimoSitioIndex => _ultimoSitioIndex;

  /// Carga la ruta activa guardada (llamar al iniciar la app)
  Future<void> cargarRutaActiva() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _rutaActivaNombre = prefs.getString('sesion_ruta_activa');
      _ultimoSitioIndex = prefs.getInt('sesion_ultimo_sitio');
    } catch (e) {
      debugPrint('⚠️ Error cargando ruta activa: $e');
    }
  }

  /// Guarda la ruta que el usuario está realizando ahora.
  /// Llamar cuando el usuario abre/entra a una RouteDetailScreen.
  Future<void> setRutaActiva(String nombreRuta) async {
    _rutaActivaNombre = nombreRuta;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('sesion_ruta_activa', nombreRuta);
    } catch (e) {
      debugPrint('⚠️ Error guardando ruta activa: $e');
    }
  }

  /// Guarda el último sitio visto/validado (para retomar)
  Future<void> setUltimoSitio(int index) async {
    _ultimoSitioIndex = index;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('sesion_ultimo_sitio', index);
    } catch (e) {
      debugPrint('⚠️ Error guardando último sitio: $e');
    }
  }

  /// Limpia la ruta activa (cuando el usuario completa la ruta o la abandona)
  Future<void> limpiarRutaActiva() async {
    _rutaActivaNombre = null;
    _ultimoSitioIndex = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('sesion_ruta_activa');
      await prefs.remove('sesion_ultimo_sitio');
    } catch (e) {
      debugPrint('⚠️ Error limpiando ruta activa: $e');
    }
  }
}

// ═══════════════════════════════════════════════════════════════
//  NOTIFICATION MANAGER — Notificaciones locales
// ═══════════════════════════════════════════════════════════════
class NotificationManager {
  static final NotificationManager _instance = NotificationManager._internal();
  factory NotificationManager() => _instance;
  NotificationManager._internal();
  bool _inicializado = false;

  // Notificaciones deshabilitadas — flutter_local_notifications causa SIGABRT en iOS
  // Se rehabilitarán cuando se resuelva la compatibilidad con iOS
  Future<void> inicializar() async { _inicializado = true; }
  Future<void> programarFeria() async {}
  Future<void> mostrarNotificacion(String titulo, String cuerpo, {String? payload}) async {}
  Future<void> cancelarTodas() async {}
  Future<void> bienvenidaDeVuelta() async {}
  Future<void> sitioValidado(String sitio, int numero, int total) async {}
}


// ═══════════════════════════════════════════════════════════════
//  DEEP LINK MANAGER — PENDIENTE (fase 2)
//  Permanece en main.dart hasta que sus dependencias estén separadas.
// ═══════════════════════════════════════════════════════════════


// ─── MODO DEMO ───────────────────────────
// Sistema dual: por defecto FALSE (GPS real para usuarios)
// Solo el admin (paulflopezp@gmail.com) puede activarlo desde Ajustes
// Esto permite alternar entre GPS real (campo) y simulado (oficina)
// sin necesidad de recompilar la app.
//
// El estado se persiste en SharedPreferences.
// ─────────────────────────────────────────
const String kAdminEmail = 'paulflopezp@gmail.com';

// ─────────────────────────────────────────────────────────────────────────
//  SISTEMA DE DETECCIÓN DE CIUDAD POR GPS — 23/05/2026
//  Escalable: agregar ciudad nueva = agregar una línea a kCiudadesRegistradas
//  Compatible con cualquier ciudad y país del mundo
// ─────────────────────────────────────────────────────────────────────────

/// Ciudad registrada con identidad de marca propia
class CiudadRegistrada {
  final String ciudad;
  final String pais;
  final double lat;
  final double lng;
  final double radioKm;
  final String codigo;      // Código de marca: MDE, BTA, CTG, etc.
  final String emoji;       // Emoji representativo de la ciudad
  final String taglineES;   // Tagline en español
  final String taglineEN;   // Tagline en inglés
  final String nombreApp;   // Nombre de la app en esa ciudad
  const CiudadRegistrada({
    required this.ciudad, required this.pais,
    required this.lat, required this.lng,
    this.radioKm = 35,
    required this.codigo,
    required this.emoji,
    required this.taglineES,
    required this.taglineEN,
    required this.nombreApp,
  });
}

const List<CiudadRegistrada> kCiudadesRegistradas = [
  CiudadRegistrada(
    ciudad: 'Medellín', pais: 'Colombia',
    lat: 6.2442, lng: -75.5812, radioKm: 35,
    codigo: 'MDE', emoji: '🌸',
    nombreApp: 'RUTERO MDE',
    taglineES: 'La ciudad más hermosa del mundo 🌸',
    taglineEN: 'The most beautiful city in the world 🌸',
  ),

  // ── Descomentar cuando haya rutas de Cartagena ──────────────
  // CiudadRegistrada(
  //   ciudad: 'Cartagena', pais: 'Colombia',
  //   lat: 10.3910, lng: -75.4794, radioKm: 25,
  //   codigo: 'CTG', emoji: '🌊',
  //   nombreApp: 'RUTERO CTG',
  //   taglineES: 'Historia y magia en cada calle amurallada 🌊',
  //   taglineEN: 'History and magic in every cobblestone street 🌊',
  // ),


  // ── Arquitectura multi-ciudad: cada ciudad activa aquí se detecta por GPS ──
  // Al activar una ciudad, sus rutas se filtran automáticamente por ciudad/depto/país.
  // Categorías por ciudad: Urbana · Alrededores · Temporada (Feria, festivales).

  // ── Bogotá ──────────────────────────────────────────────────
  CiudadRegistrada(
    ciudad: 'Bogotá', pais: 'Colombia',
    lat: 4.7110, lng: -74.0721, radioKm: 35,
    codigo: 'BTA', emoji: '🏔️',
    nombreApp: 'RUTERO BTA',
    taglineES: 'La ciudad que nunca deja de sorprender 🏔️',
    taglineEN: 'The city that never stops surprising 🏔️',
  ),

  // ── Popayán — activar cuando haya rutas ─────────────────────
  // CiudadRegistrada(
  //   ciudad: 'Popayán', pais: 'Colombia',
  //   lat: 2.4448, lng: -76.6147, radioKm: 20,
  //   codigo: 'PPN', emoji: '🏛️',
  //   nombreApp: 'RUTERO PPN',
  //   taglineES: 'La ciudad blanca de Colombia 🏛️',
  //   taglineEN: 'Colombia\'s white city 🏛️',
  // ),

  // ── Otras ciudades futuras ───────────────────────────────────
  // CiudadRegistrada(ciudad: 'Cali',  pais: 'Colombia', lat: 3.4516,   lng: -76.5320, radioKm: 30, codigo: 'CLO', emoji: '💃', nombreApp: 'RUTERO CLO', taglineES: 'La capital mundial de la salsa 💃', taglineEN: 'The world capital of salsa 💃'),
  // CiudadRegistrada(ciudad: 'Lima',  pais: 'Perú',     lat: -12.0464, lng: -77.0428, radioKm: 45, codigo: 'LIM', emoji: '🦙', nombreApp: 'RUTERO LIM', taglineES: 'La ciudad del sabor y la historia 🦙', taglineEN: 'The city of flavor and history 🦙'),

];

Future<CiudadRegistrada?> detectarCiudadActual() async {
  try {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) return null;
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;
    final pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.low,
      timeLimit: const Duration(seconds: 12));
    for (final ciudad in kCiudadesRegistradas) {
      final distKm = Geolocator.distanceBetween(
        pos.latitude, pos.longitude, ciudad.lat, ciudad.lng) / 1000;
      if (distKm <= ciudad.radioKm) return ciudad;
    }
    return null;
  } catch (_) { return null; }
}

/// Helper global: parsea sitiosDetalle de una ruta sin importar si viene
/// como List<dynamic> (Firestore normal) o String (JSON serializado).
/// Nunca lanza excepción — devuelve [] en caso de error.
List<dynamic> parseSitiosDetalle(dynamic raw) {
  if (raw == null) return [];
  if (raw is List) return raw;
  if (raw is String) {
    try {
      final parsed = jsonDecode(raw);
      if (parsed is List) return parsed;
      if (parsed is Map) return [parsed];
    } catch (_) {}
  }
  if (raw is Map) return [raw];
  return [];
}

/// Helper: extrae sitiosList desde una ruta (soporta sitiosList y sitiosDetalle como List o String JSON)
List<String> parseSitiosList(Map<String, dynamic> ruta) {
  // 1. Intentar sitiosList primero
  final rawList = ruta['sitiosList'];
  if (rawList != null) {
    final lista = parseSitiosDetalle(rawList);
    if (lista.isNotEmpty) {
      return lista.map((e) {
        if (e is String) return e;
        if (e is Map) return e['nombre']?.toString() ?? '';
        return e.toString();
      }).where((n) => n.isNotEmpty).toList();
    }
  }
  // 2. Fallback a sitiosDetalle
  return parseSitiosDetalle(ruta['sitiosDetalle'])
      .map((d) {
        if (d is Map) return (d as Map)['nombre']?.toString() ?? '';
        if (d is String) return d;
        return '';
      })
      .where((n) => n.isNotEmpty)
      .toList();
}

/// Normaliza texto para comparación: minúsculas + sin tildes básicas.
/// 'Medellín' → 'medellin', 'Bogotá' → 'bogota'. Evita falsos negativos por codificación.
String normCiudad(String s) => s
    .toLowerCase()
    .replaceAll('á', 'a').replaceAll('é', 'e').replaceAll('í', 'i')
    .replaceAll('ó', 'o').replaceAll('ú', 'u').replaceAll('ü', 'u')
    .replaceAll('ñ', 'n').trim();


// ═══════════════════════════════════════════════════════════════
//  filtrarRutasPorCiudad — PENDIENTE (fase 2)
//  Referencia RutasService() que está en main.dart.
//  Mover aquí cuando RutasService esté en su propio archivo.
//  Código original en main.dart líneas 921-981.
// ═══════════════════════════════════════════════════════════════

// ─────────────────────────────────────────────────────────────────────────

// ─────────────────────────────────────────
//  WOMPI — Configuración de pagos
//  SANDBOX: usar pub_test / prv_test
//  PRODUCCIÓN: reemplazar por pub_prod / prv_prod (post-SAS)
// ─────────────────────────────────────────
const String kWompiPublicKey    = 'pub_test_UnyOl6w87wzskFp8bCBzfkzoA1LBzSj9';
const String kWompiPrivateKey   = 'prv_test_SPZ5nxVxkZNvdsRy3SA7ofNwmlp4JGrQ';
const String kWompiEventsKey    = 'test_events_KhivCjIs9YxKyz4mXJuypWLCqR8EGPfC';
const String kWompiIntegrityKey = 'test_integrity_Vn4Ks0g9rAEWi5MXga5BUTtBut16gX5Z';
const String kWompiRedirectUrl = 'https://rutero-mde.web.app/pago-exitoso';
const bool   kWompiSandbox     = true; // ← cambiar a false en producción

// ─────────────────────────────────────────────────────────────────────────
//  🚀 MODO LANZAMIENTO — Período de prueba gratuita BETA
//  true  → TODAS las rutas gratis para todos los usuarios
//  false → Comportamiento normal de pagos
//  Activado: 30 de mayo de 2026 — Programa Créame
// ─────────────────────────────────────────────────────────────────────────
const bool kModoLanzamiento = true;

// 🚫 WOMPI DESHABILITADO — Versión beta gratuita
// Reactivar cuando se active el modelo de pagos
const bool kWompiActivo = false;

final ValueNotifier<bool> kModoDemoNotifier = ValueNotifier<bool>(false);
bool get kModoDemo => kModoDemoNotifier.value;

/// Detecta si el usuario actual es admin (puede alternar modo demo)
bool get esAdmin {
  final user = FirebaseAuth.instance.currentUser;
  return user?.email?.toLowerCase() == kAdminEmail;
}

/// Carga el estado del modo demo desde SharedPreferences (persistente)
Future<void> cargarModoDemo() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    // Cargar estado real del modo demo
    final demo = prefs.getBool('modo_demo_admin') ?? false;
    kModoDemoNotifier.value = demo;
  } catch (e) {
    debugPrint('⚠️ Error cargando modo demo: $e');
  }
}

/// Alterna el modo demo y lo guarda en SharedPreferences
Future<void> toggleModoDemo() async {
  try {
    kModoDemoNotifier.value = !kModoDemoNotifier.value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('modo_demo_admin', kModoDemoNotifier.value);
  } catch (e) {
    debugPrint('⚠️ Error guardando modo demo: $e');
  }
}
// ─────────────────────────────────────────

// ═══════════════════════════════════════════════════════════════
//  INTERNACIONALIZACIÓN — ES / EN
// ═══════════════════════════════════════════════════════════════

// Idioma global — ValueNotifier para que los widgets se reconstruyan
final ValueNotifier<String> langNotifier = ValueNotifier<String>('es');
final ValueNotifier<int> tabNotifier = ValueNotifier<int>(0); // Navegación global — 0 = Mapa como tab inicial

Future<void> cargarIdiomaGuardado() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString('app_lang') ?? 'es';
    langNotifier.value = lang;
  } catch (e) {
    debugPrint('⚠️ Error cargando idioma: \$e');
  }
}
String get kLang => langNotifier.value;
void setLang(String lang) {
  langNotifier.value = lang;
  SharedPreferences.getInstance().then((prefs) => prefs.setString('app_lang', lang));
}
String t(String es, String en) => kLang == 'en' ? en : es;

/// Hashtags por circuito / ruta — para los textos de compartir en redes sociales.
/// Los hashtags NO van en la imagen (marca de agua), solo en el texto compartido.
/// [contexto] puede ser nombre del circuito, ruta o sitio — se hace lowercase para match.
String hashtagsPorContexto(String contexto, {String restaurante = '', String barrio = ''}) {
  final ctx = contexto.toLowerCase();

  // ── Batalla de Sushi MDE ────────────────────────────────────────────────────
  if (ctx.contains('sushi') || ctx.contains('batalla')) {
    final tags = ['#SushiMDE', '#BatallaDeSushiMDE', '#RuteroMDE', '#GastronomíaMDE'];
    if (barrio.isNotEmpty) tags.add('#${barrio.replaceAll(' ', '')}');
    if (restaurante.isNotEmpty) tags.add('#${restaurante.replaceAll(' ', '').replaceAll('\'', '')}');
    return tags.join(' ');
  }

  // ── Go Rock Nea ─────────────────────────────────────────────────────────────
  if (ctx.contains('rock') || ctx.contains('nea') || ctx.contains('epicentro')) {
    return '#GoRockNea #CircuitoRockMDE #RuteroMDE #RockMedellín #MúsicaMDE';
  }

  // ── Circuito de la Pola / cerveza ───────────────────────────────────────────
  if (ctx.contains('pola') || ctx.contains('cerveza') || ctx.contains('craft') || ctx.contains('birra')) {
    return '#CircuitoPola #CervezaMDE #CraftBeerMedellín #RuteroMDE #PolaConAmigos';
  }

  // ── Feria de las Flores ─────────────────────────────────────────────────────
  if (ctx.contains('flores') || ctx.contains('feria') || ctx.contains('silletero')) {
    return '#FeriaDeFlores #FeriaFlores2026 #Medellín #RuteroMDE #Silleteros';
  }

  // ── Rutas del patrimonio / cultura / historia ────────────────────────────────
  if (ctx.contains('patrimonio') || ctx.contains('historia') || ctx.contains('cultura') || ctx.contains('memoria')) {
    return '#PatrimonioMedellín #CulturaMDE #RuteroMDE #TurismoMedellín #Medellín';
  }

  // ── Rutas de naturaleza / ecoturismo ────────────────────────────────────────
  if (ctx.contains('natur') || ctx.contains('eco') || ctx.contains('parque') || ctx.contains('cerro')) {
    return '#EcoturismoMDE #NaturalezaMedellín #RuteroMDE #Medellín #TurismoSostenible';
  }

  // ── Rutas de arte / grafiti / cultura urbana ─────────────────────────────────
  if (ctx.contains('arte') || ctx.contains('grafiti') || ctx.contains('urban') || ctx.contains('street')) {
    return '#ArteMedellín #GrafitiMDE #CulturaUrbana #RuteroMDE #Medellín';
  }

  // ── Rutas gastronómicas genéricas ────────────────────────────────────────────
  if (ctx.contains('gastro') || ctx.contains('comida') || ctx.contains('sabor') || ctx.contains('culinari')) {
    return '#GastronomíaMDE #ComidaMedellín #RuteroMDE #SaborMDE #Medellín';
  }

  // ── Default genérico Rutero MDE ─────────────────────────────────────────────
  return '#RuteroMDE #Medellín #TurismoMedellín #DescubreMedellín';
}

/// Elimina precios individuales de descripciones de sitios
/// Ej: "Desayuno paisa · $60.000" → "Desayuno paisa"
/// Aplica a descripciones de sitiosDetalle para no asustar al turista con precios
String limpiarPrecioSitio(String texto) {
  // Eliminar patrones de precio: $60.000, $60,000, COP 60000, 60.000 COP, etc.
  return texto
      .replaceAll(RegExp(r'\s*·?\s*\\\$[\d\.,]+'), '')
      .replaceAll(RegExp(r'\s*·?\s*\$[\d\.,]+\s*(COP|pesos)?'), '')
      .replaceAll(RegExp(r'\s*·?\s*COP\s*[\d\.,]+'), '')
      .replaceAll(RegExp(r'\s*·?\s*[\d]{2,3}[\.,][\d]{3}\s*(COP|pesos)?'), '')
      .trim();
}

// _textoConWhoosh eliminado — definida en main.dart

// ─────────────────────────────────────────
//  MONEDA — COP para Colombia, USD para el resto
// ─────────────────────────────────────────
// Detección automática por locale del dispositivo.
// Se puede sobreescribir manualmente desde el perfil.
// null = auto-detectar, 'COP' = forzar pesos, 'USD' = forzar dólares
final ValueNotifier<String?> monedaOverride = ValueNotifier<String?>(null);

// Tasa de conversión (se puede actualizar en Firestore sin re-compilar)
const double kTasaCopUsd = 4000.0; // 1 USD = 4.000 COP aprox
const double kMultiplicadorTurista = 1.8; // precio turista = precio local × 1.8

bool get esTurista {
  if (monedaOverride.value == 'COP') return false;
  if (monedaOverride.value == 'USD') return true;
  // Auto-detección: si el país del celular NO es CO → turista
  final country = WidgetsBinding.instance.platformDispatcher.locale.countryCode;
  return country != 'CO';
}

String get monedaActiva => esTurista ? 'USD' : 'COP';

// Convierte un precio string tipo "$19.900" al formato correcto según moneda
String precioMostrado(dynamic precioOriginal) {
  if (precioOriginal == null) return '';
  final String s = precioOriginal.toString();
  // Extrae el número del string (ej: "$19.900" → 19900)
  final cleaned = s.replaceAll(RegExp(r'[^0-9]'), '');
  if (cleaned.isEmpty) return s;
  final int copValue = int.tryParse(cleaned) ?? 0;
  if (copValue == 0) return s;

  if (!esTurista) {
    // Local → mostrar tal cual con formato COP
    return '\$${_formatCop(copValue)}';
  }
  // Turista → aplicar multiplicador y convertir a USD
  final double usdValue = (copValue * kMultiplicadorTurista) / kTasaCopUsd;
  return '\$${_formatUsd(usdValue)} USD';
}

String _formatCop(int value) {
  // 19900 → "19.900"
  final s = value.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}

String _formatUsd(double value) {
  // Redondea a .99 para marketing
  final int entero = value.floor();
  return '$entero.99';
}

// Navigator key global para resetear el stack al cambiar idioma
final GlobalKey<NavigatorState> kNavKey = GlobalKey<NavigatorState>();

// ── UI General ──
String get tExplorar        => t('Explorar', 'Explore');
String get tMapa            => t('Mapa', 'Map');
String get tLogros          => t('Logros', 'Achievements');
String get tPerfil          => t('Perfil', 'Profile');
String get tCerrarSesion    => t('Cerrar sesión', 'Sign out');
String get tIngresar        => t('INGRESAR', 'SIGN IN');
String get tRegistrarse     => t('REGISTRARSE', 'SIGN UP');
String get tContinuarGoogle => t('Continuar con Google', 'Continue with Google');
String get tCorreo          => t('Correo electrónico', 'Email');
String get tContrasena      => t('Contraseña', 'Password');
String get tNombre          => t('Nombre', 'Name');
String get tYaTienesCuenta  => t('¿Ya tienes cuenta?', 'Already have an account?');
String get tNoTienesCuenta  => t(t('¿No tienes cuenta?',"Don't have an account?"), "Don't have an account?");

// ── Home ──
String get tRutasDisponibles => t('Rutas disponibles', 'Available routes');
String get tTodasLasRutas    => t('Todas', 'All');
String get tCiudad           => t('Ciudad', 'City');
String get tAlrededores      => t('Alrededores', 'Surroundings');
String get tTemporada        => t('Temporada', 'Season');
String get tComidaUrbana     => t('Comida Urbana', 'Street Food');
String get tSitios           => t('sitios', 'spots');
String get tComprar          => t('COMPRAR', 'BUY');
String get tComenzar         => t('COMENZAR', 'START');
String get tFacil            => t('FÁCIL', 'EASY');
String get tMedio            => t('MEDIO', 'MEDIUM');
String get tDificil          => t('DIFÍCIL', 'HARD');
String get tContinuar        => t('Continuar', 'Continue');

// ── Mapa ──
String get tMapaRutero       => t('MAPA RUTERO', 'RUTERO MAP');
String get tMedellin         => t('Medellín', 'Medellín');
String get tSitiosTotales    => t('Sitios totales', 'Total spots');
String get tVisitados        => t('Visitados', 'Visited');
String get tRutas            => t('Rutas', 'Routes');

// ── Detalle ruta ──
String get tSitioN           => t('Sitio', 'Spot');
String get tDe               => t('de', 'of');
String get tVisitado         => t(t('✅ Visitado','✅ Visited'), '✅ Visited');
String get tPendiente        => t(t('📍 Siguiente destino','📍 Next stop'), '📍 Next stop');
String get tBloqueado        => t('Bloqueado', 'Locked');
String get tIrA              => t('📍  IR A:', '📍  GO TO:');
String get tCompletoMensaje  => t('¡Ruta completada!', 'Route completed!');
String get tComoLlegar       => t(t('CÓMO LLEGAR','HOW TO GET THERE'), 'HOW TO GET THERE');
String get tTransporte       => t(t('Transporte sugerido','Suggested transport'), 'Suggested transport');
String get tValidarVisita    => t('VALIDAR MI VISITA 📸', 'VALIDATE MY VISIT 📸');
String get tDentroDelRango   => t('✅ Estás en el lugar', "✅ You're at the spot");
String get tFueraDelRango    => t('📍 Dirígete al sitio', '📍 Head to the spot');

// ── Compra ──
String get tCompraRuta       => t('COMPRAR RUTA', 'BUY ROUTE');
String get tMetodoPago       => t('Elige tu método de pago', 'Choose payment method');
String get tConfirmar        => t('CONFIRMAR COMPRA', 'CONFIRM PURCHASE');
String get tComprando        => t('Procesando...', 'Processing...');
String get tCompraExitosa    => t('¡Compra exitosa!', 'Purchase successful!');

// ── Premio ──
String get tPremio           => t('¡PREMIO DESBLOQUEADO!', 'REWARD UNLOCKED!');
String get tCanjear          => t('CANJEAR PREMIO', 'REDEEM REWARD');
String get tMisPremios       => t('Mis Insignias', 'My Badges');
String get tPremioUsado      => t('Ya canjeado', 'Already redeemed');
String get tPremioActivo     => t('Activo', 'Active');

// ── Perfil ──
String get tMiPerfil         => t('Mi Perfil', 'My Profile');
String get tRutasCompletadas => t('Rutas completadas', 'Routes completed');
String get tPuntosTotal      => t('Puntos totales', 'Total points');
String get tInsignias        => t('Insignias', 'Badges');
String get tIdioma           => t('Idioma', 'Language');
String get tEspanol          => t('Español', 'Spanish');
String get tIngles           => t('English', 'English');

// ── Logros ──
String get tMisLogros        => t('Mis Logros', 'My Achievements');
String get tInsigniasTitle   => t('INSIGNIAS GANADAS', 'EARNED BADGES');
String get tPorDesbloquear   => t('Por desbloquear', 'To unlock');

// ── Cámara ──
String get tTomarFoto        => t('TOMAR FOTO', 'TAKE PHOTO');
String get tRetomar          => t('Retomar', 'Retake');
String get tEnviar           => t('ENVIAR', 'SUBMIT');
String get tSubiendoFoto     => t('Validando visita...', 'Validating visit...');
String get tFotoValidada     => t('¡Foto validada!', 'Photo validated!');

// ── Splash / Welcome ──
String get tTaglineSplash       => t('La ciudad más hermosa del mundo 🌸', 'The most beautiful city in the world 🌸');
String get tExplorarMDE         => t('EXPLORA\nMEDELLÍN', 'EXPLORE\nMEDELLÍN');
String tExplorarCiudad(String ciudad) => t('EXPLORA\n${ciudad.toUpperCase()}', 'EXPLORE\n${ciudad.toUpperCase()}');
String get tSubtituloWelcome    => t(tSubtituloWelcome, 'Gamified routes through the\nmost beautiful city in Colombia ☁️');
String get tExplorarSinReg      => t('Explorar sin registro →', 'Explore without signing up →');
String get tTaglineHome         => t('La ciudad de la eterna primavera', 'The city of eternal spring');

// ── Login / Registro ──
String get tExplorarSinCuenta   => t('Explorar sin cuenta →', 'Explore without account →');
String get tCrearCuenta         => t('Crear cuenta', 'Create account');
String get tUneteRuteros        => t('Únete a la comunidad de ruteros', 'Join the rutero community');
String get tTaglineLogin        => t('Explora Medellín y colecciona insignias', 'Explore Medellín and collect badges');
String get tContinuarGoogleUp   => t('CONTINUAR CON GOOGLE', 'CONTINUE WITH GOOGLE');

// ── Compra ──
String get tComprarRutaTitle    => t('COMPRAR RUTA', 'BUY ROUTE');
String get tPrecioRuta          => t('PRECIO DE LA RUTA', 'ROUTE PRICE');
String get tAccesoCompleto      => t('Acceso completo · Sin fecha de vencimiento', 'Full access · No expiry date');
String get tMetodoPagoTitle     => t('MÉTODO DE PAGO', 'PAYMENT METHOD');
String get tModoDemo            => t('MODO DEMO — Pago simulado. Wompi/PayU en producción.', 'DEMO MODE — Simulated payment. Wompi/PayU in production.');
String get tCompraExitosaTitle  => t('¡COMPRA EXITOSA!', 'PURCHASE SUCCESSFUL!');
String get tHacerDespues        => t('Hacer después', 'Do it later');
String get tPremioAlCompletar   => t('Insignia al completar', 'Badge on completion');
String get tPagoSeguro          => t('🔒 Pago 100% seguro · Encriptado SSL', '🔒 100% secure payment · SSL encrypted');

// ── Premios ──
String get tMisPremiosTitle     => t('MIS INSIGNIAS', 'MY BADGES');
String get tCodigosGanados      => t('Códigos ganados al completar rutas', 'Codes earned by completing routes');
String get tIniciarSesionPremios => t('Inicia sesión para ver tus premios', 'Sign in to see your rewards');
String get tSinPremios          => t('Aún no tienes insignias', 'No badges yet');
String get tCompletaRutaPremio  => t('Completa una ruta para ganar tu primera insignia', 'Complete a route to earn your first badge');

// ── Detalle ruta / Sitio ──
String get tSitiosDeRuta        => t('SITIOS DE LA RUTA', 'ROUTE SPOTS');
String get tVerMapa             => t('Ver mapa', 'View map');
String get tSinResultados       => t('Sin resultados', 'No results');
String get tProbarOtroNombre    => t('Prueba con otro nombre de ruta o sitio', 'Try a different route or spot name');
String get tDirigeteA           => t('Dirígete al sitio. Una vez estés en el lugar, toma la foto para validar.', "Head to the spot. Once you're there, take a photo to validate.");
String get tVerificandoUbic     => t('Verificando tu ubicación...', 'Verifying your location...');
String get tSitioValidado       => t('¡SITIO VALIDADO!', 'SPOT VALIDATED!');
String get tPremioAlCompletarRuta => t('Insignia al completar la ruta', 'Badge for completing the route');

// ── Cámara avanzada ──
String get tFotoGuardada        => t('¡Foto guardada como recuerdo!', 'Photo saved as a souvenir!');
String get tFotoVertical        => t(tFotoVertical, 'For best results take the photo in portrait mode');
String get tRepetir             => t('REPETIR', 'RETRY');
String get tUsarEstaFoto        => t('USAR ESTA FOTO', 'USE THIS PHOTO');
String get tTomaLaFoto          => t('¡Toma la foto! 📸', 'Take the photo! 📸');

// ── Perfil / Config ──
String get tConfigAudio         => t('Configuración de Audio', 'Audio Settings');
String get tSilenciarTodo       => t('Silenciar todo', 'Mute all');
String get tApagaMusicaEfectos  => t('Apaga música y efectos', 'Turns off music and effects');
String get tVolumenMusica       => t('Volumen Música', 'Music Volume');
String get tVolumenCelebracion  => t('Volumen Celebración', 'Celebration Volume');
String get tProbarSonido        => t('PROBAR SONIDO', 'TEST SOUND');
String get tNecesitasAyuda      => t('¿Necesitas más ayuda?', 'Need more help?');
String get tMisPremiosPerfil    => t('Mis insignias', 'My badges');
String get tCodigosQR           => t('Códigos QR de rutas completadas', 'QR codes from completed routes');
String get tProgresoNivel       => t('PROGRESO DE NIVEL', 'LEVEL PROGRESS');
String get tInsigniasRecientes  => t('INSIGNIAS RECIENTES', 'RECENT BADGES');
String get tVerTodas            => t('Ver todas →', 'View all →');
String get tConfiguracion       => t('CONFIGURACIÓN', 'SETTINGS');
String get tNoEditable          => t('No editable', 'Not editable');

// ── Logros ──
String get tMisLogrosTitle      => t('MIS LOGROS', 'MY ACHIEVEMENTS');
String get tDesbloqueados       => t('DESBLOQUEADOS', 'UNLOCKED');
String get tPorDesbloquearTab   => t('POR DESBLOQUEAR', 'TO UNLOCK');

// ── Mapa ──
String get tRutaBloqueadaMsg    => t('Esta ruta está bloqueada. Compra el acceso para ver todos los sitios y ganar tu insignia.', 'This route is locked. Buy access to see all spots and earn your badge.');
String get tVerRutaYComprar     => t('VER RUTA Y COMPRAR', 'VIEW ROUTE & BUY');
String get tRutasLabel          => t('RUTAS', 'ROUTES');

// ── Fotos ──
String get tMisFotos            => t('MIS FOTOS', 'MY PHOTOS');
String get tRecuerdosRutas      => t('Recuerdos de tus rutas', 'Memories from your routes');
String get tIniciarSesionFotos  => t('Inicia sesión para ver tus fotos', 'Sign in to see your photos');

// ── Helpers para nombre/subtítulo de rutas según idioma ──
String rNombre(Map<String, dynamic> r)   => (kLang == 'en' ? r['nombreEN'] : null) ?? r['nombre'] ?? '';
String rSubtitulo(Map<String, dynamic> r) => (kLang == 'en' ? r['subtituloEN'] : null) ?? r['subtitulo'] ?? '';

// ── Traducir dificultad ──
String tDificultad(String d) {
  if (d == 'FÁCIL')  return t('FÁCIL', 'EASY');
  if (d == 'MEDIO')  return t('MEDIO', 'MEDIUM');
  if (d == 'DIFÍCIL') return t('DIFÍCIL', 'HARD');
  return d;
}

// ── Etiquetas del filtro del mapa según idioma ──
String _filtroLabel(String f) {
  const Map<String, List<String>> labels = {
    'Todas':                                    ['Todas',                          'All'],
    // ── Medellín ──
    'RUTA TRANSFORMACIÓN URBANA':               ['Transformación Urbana',          'Urban Transformation'],
    'VIVE MANRIQUE':                            ['Vive Manrique',                   'Experience Manrique'],
    'MANRIQUE CULTURA Y VIDA':                  ['Manrique Cultura y Vida',          'Manrique Culture & Life'],
    // [eliminado] VIVE EL CENTRO — sitios redistribuidos en otras rutas
    'FINCAS SILLETERAS':                        ['Fincas Silleteras',               'Silletera Farms'],
    'FINCAS AGROTURÍSTICAS':                    ['Fincas Agroturísticas',           'Agrotourism Farms'],
    'TURISMO CREATIVO':                         ['Turismo Creativo',                'Creative Tourism'],
    'TRANSFORMACIÓN MEMORIA E HISTORIA':        ['Transformación, Memoria e Historia', 'Transformation, Memory & History'],
    'DISEÑO MODA Y COMPRAS':                    ['Diseño, Moda y Compras',          'Design, Fashion & Shopping'],
  // [eliminado] 'RUTA PATRIMONIAL DEL CENTRO':              ['Patrimonial del Centro',         '
  // [eliminado] 'RUTA CENTRO REPUBLICANO':                  ['Centro Republicano',             '
    'RUTA VERDE DEL NORTE':                     ['Verde del Norte',                'Green North'],
    'RUTA DEL METROCABLE & ARVÍ':              ['Metrocable & Arví',              'Metrocable & Arví'],
    'RUTA DE LOS MIRADORES':                    ['Ruta de los Miradores',          'Viewpoints Route'],
  // [eliminado] 'RUTA CULTURAL NOCTURNA':                   ['Cultural Nocturna',              '
    'RUTA MEMORIA Y REFLEXIÓN':                ['Memoria y Reflexión',            'Memory & Reflection'],
    'RUTA GUATAPÉ & LA PIEDRA':               ['Guatapé & La Piedra',            'Guatapé & The Rock'],
    'VIVE EL POBLADO':                         ['Vive El Poblado',                'Live El Poblado'],
    // ── Feria de las Flores 2026 ────────────────────────────────────────────
    'FERIA CLÁSICA':                           ['Feria Clásica',                  'Classic Festival'],
  // [eliminado] 'TABLADOS Y RUMBA':                        ['Tablados y Rumba',               'S
  // [eliminado] 'RUTA SILLETERA':                          ['Ruta Silletera',                 'S
  };
  final entry = labels[f];
  if (entry == null) return f;
  return kLang == 'en' ? entry[1] : entry[0];
}

// ── Meses en ambos idiomas ──
String mesNombre(int m) {
  const es = ['','Enero','Febrero','Marzo','Abril','Mayo','Junio',
    'Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'];
  const en = ['','January','February','March','April','May','June',
    'July','August','September','October','November','December'];
  return kLang == 'en' ? en[m] : es[m];
}

// ── Avatar tips EN ──

const Map<String, String> kTipsPorRutaEN = {
  'RUTA MEMORIA Y REFLEXIÓN': 'This is not a typical tourist route — it is a space to understand. Please walk it with respect, without judgment, without idealizing. Medellin went through something very difficult, but also showed a capacity for transformation that today is studied around the world. 🕊️',
  'RUTA TRANSFORMACIÓN URBANA': "Welcome to the most famous route in Medellín! Comuna 13 went from the world's most dangerous neighborhood to a global symbol of social transformation. Get ready to be moved! 🎨",
  // [eliminado] 'RUTA PATRIMONIAL DEL CENTRO': "Medellín's historic center holds over 200 years 
  'RUTA VERDE DEL NORTE': "The greenest route in the city! You're about to walk through gardens, science, and culture in less than 1 km. 🌿",
  'RUTA DEL METROCABLE & ARVÍ': "Adventure guaranteed! You'll rise over 1,800 meters above sea level by cable car. The views are unmatched. Bring a light jacket. 🚡",
  'RUTA DE LOS MIRADORES': "You're about to see Medellín from above! Have your camera ready — the views from Cerro Nutibara at sunset are spectacular. 📸",
  // [eliminado] 'RUTA CULTURAL NOCTURNA': "Medellín's night life awaits! This city comes alive a
  'DEL ORIGEN PAISA A LA MEDELLÍN MODERNA': 'From roots to modernity! This route descends from Cerro Nutibara to the institutional heart of Medellín. 🏘️',
  'TRANVÍA CULTURAL': 'Hop on the tram and discover authentic Medellín! This route takes you through neighborhoods, markets, and streets that tourist circuits miss. 🚃',
  'RUTA GUATAPÉ & LA PIEDRA': 'One of the most spectacular day trips from Medellín! Climb the famous rock and explore the colorful town of Guatapé. Pure magic. 🏔️',
  'FERIA DE LAS FLORES': '🌹 The most iconic festival in Colombia! "Medellín loves you and blooms for you" — the 69th Silleteros Parade, 120+ free events, 21 stages across all 16 communes, and for the first time: neurodiverse silleteros. July 31 to August 9, 2026. Everything is better with a Rutero route. 🌺',
  'VIVE EL POBLADO': "Discover the other side of El Poblado — beyond the bars and restaurants, this community route reveals the neighborhood's soul: public libraries on the hilltops, local farmers' markets, and streets with 400 years of history. 🌿",
};

// ─────────────────────────────────────────
//  COLORES — PALETA PAISA (extendida)
//  Los colores base (kGold, kDark, kText, etc.) vienen de design_system_rutero.dart
// ─────────────────────────────────────────

// ═══════════════════════════════════════════════════════════════════════════════
//  MÓDULO FERIA DE LAS FLORES 2026 — DATOS GLOBALES
// ═══════════════════════════════════════════════════════════════════════════════

/// Verifica si un sitio de la Feria se puede validar hoy según su fecha
/// Retorna null si puede validar, o un mensaje explicativo si no puede
String? verificarFechaEvento({
  required String rutaNombre,
  required String sitioNombre,
  required Map<String, dynamic> ruta,
}) {
  // Solo aplica a rutas de la Feria
  if (rutaNombre != 'FERIA DE LAS FLORES') return null;

  final fechas = ruta['fechasEvento'] as Map?;
  if (fechas == null) return null;

  final fechaSitio = fechas[sitioNombre];
  if (fechaSitio == null) return null; // sin restricción de día

  final List<int> fecha = List<int>.from(fechaSitio);
  final now = DateTime.now();

  if (now.month == fecha[0] && now.day == fecha[1]) {
    return null; // ✅ es el día correcto
  }

  // Calcular días restantes
  final eventoDt = DateTime(kFeriaAno, fecha[0], fecha[1]);
  final diasRestantes = eventoDt.difference(now).inDays;

  if (diasRestantes < 0) {
    return 'Este evento ya pasó · Fue el ${fecha[1]}/${fecha[0]} 🌹';
  } else if (diasRestantes == 0) {
    return null; // mismo día aunque diferente hora → permitir
  } else {
    final nombres = {
      [8, 9]: 'Desfile de Silleteros · 9 ago · 2 pm',
      [8, 8]: 'Súper Concierto + Héroes de la Patria · 8 ago',
      [8, 7]: 'Desfile Autos Clásicos y Chivas · 7 ago',
      [8, 6]: 'Final Festival de la Trova · 6 ago · 6 pm',
      [8, 3]: 'Caminata Canina · 3 ago · 10 am',
      [8, 2]: 'Desfile Avenida Primavera · 2 ago · 2 pm',
      [8, 1]: 'Feria a Ritmo de Bicicleta + Chivas · 1 ago · 10 am',
      [7, 31]: 'Concierto Inaugural · 31 jul · Noche',
    };
    final nombre = nombres.entries.firstWhere(
      (e) => e.key[0] == fecha[0] && e.key[1] == fecha[1],
      orElse: () => MapEntry(fecha, '${fecha[1]}/${fecha[0]}')).value;
    return 'Este evento es el $nombre\nVuelve ese día para validar y ganar tu insignia 🌹';
  }
}

/// Colores temáticos de la Feria
/// Fecha base Feria 2026
const kFeriaAno     = 2026;
const kFeriaLema    = 'Medellín te quiere y florece para ti';  // Lema oficial Feria 2026 ✅ Alcaldía
const kFeriaLemaEN  = 'Medellín loves you and blooms for you';
const kFeriaInicio  = [7, 31];   // 31 julio
const kFeriaFin     = [8, 9];    // 9 agosto
const kFeriaDesfile = [8, 9];    // Desfile Silleteros — domingo
const kFeriaConcierto = [8, 8];  // Súper Concierto — sábado
const kFeriaTrova   = [8, 6];    // Final Trova — jueves ✅ (era 7, corregido a 6)
const kFeriaAutos   = [8, 7];    // Autos Clásicos — viernes ✅ (era 6, corregido a 7)
const kFeriaChivas  = [8, 1];    // Desfile Chivas y Flores — sábado ✅
const kFeriaBicis   = [8, 1];    // Feria a ritmo de bicicleta — sábado ✅
const kFeriaHeroes  = [8, 8];    // Héroes de la Patria — sábado ✅ (nuevo 2026)
const kFeriaPrimavera = [8, 2];  // Desfile Avenida Primavera — domingo ✅ (3era edición)
const kFeriaCanina  = [8, 3];    // Caminata Canina — lunes ✅ (era 2, corregido a 3)

/// Verifica si hoy está dentro de la Feria
/// Pre-feria arranca 19 julio — módulo activo desde entonces
const kFeriaPreInicio = [7, 19]; // 19 julio · inicio pre-feria

/// Módulo visible: desde 19 jul (pre-feria) hasta 9 ago (cierre)
/// El admin (paulflopezp@gmail.com) siempre lo puede ver para desarrollo
bool get feriaModuloActivo {
  // Feria 2026 terminó (9 ago 2026) — módulo desactivado hasta Feria 2027
  // Los datos se cargarán desde Admin/Firestore para la próxima edición
  // Para reactivar: cambiar kFeriaAno a 2027 y cargar agenda desde Admin
  return false;
}

/// Feria oficial activa: 31 jul – 9 ago
bool get feriaActiva {
  final now = DateTime.now();
  final inicio = DateTime(kFeriaAno, kFeriaInicio[0], kFeriaInicio[1]);
  final fin = DateTime(kFeriaAno, kFeriaFin[0], kFeriaFin[1], 23, 59);
  return now.isAfter(inicio.subtract(const Duration(hours: 1))) && now.isBefore(fin);
}

/// Pre-feria activa: 19 jul – 30 jul
bool get preFeriaActiva {
  final now = DateTime.now();
  final preInicio = DateTime(kFeriaAno, kFeriaPreInicio[0], kFeriaPreInicio[1]);
  final feriaInicio = DateTime(kFeriaAno, kFeriaInicio[0], kFeriaInicio[1]);
  return now.isAfter(preInicio.subtract(const Duration(days: 1))) && now.isBefore(feriaInicio);
}

/// Días para el inicio de la Feria (negativo = ya empezó)
/// Días para el PRÓXIMO hito de la feria:
/// - Si no ha empezado pre-feria → días para 19 jul
/// - Si está en pre-feria → días para apertura 31 jul
/// - Si está en feria → días para el Desfile (9 ago)
int get diasParaFeria {
  final now = DateTime.now();
  if (feriaActiva) {
    // En feria: contar hacia el Desfile de Silleteros
    final desfile = DateTime(kFeriaAno, kFeriaDesfile[0], kFeriaDesfile[1]);
    return desfile.difference(now).inDays;
  }
  if (preFeriaActiva) {
    // En pre-feria: contar hacia la apertura oficial
    final apertura = DateTime(kFeriaAno, kFeriaInicio[0], kFeriaInicio[1]);
    return apertura.difference(now).inDays;
  }
  // Antes de todo: contar hacia la pre-feria
  final preInicio = DateTime(kFeriaAno, kFeriaPreInicio[0], kFeriaPreInicio[1]);
  return preInicio.difference(now).inDays;
}

/// Texto del contador según el momento
String get textoContadorFeria {
  if (feriaActiva) {
    final d = diasParaFeria;
    return d == 0
      ? t('¡Hoy es el Desfile de Silleteros! 🌹', 'Today is the Silleteros Parade! 🌹')
      : t('$d días para el Desfile · ¡La Feria está activa! 🌹', '$d days to the Parade · Festival is live! 🌹');
  }
  if (preFeriaActiva) {
    final d = diasParaFeria;
    return d == 0
      ? t('¡Hoy abre la Feria!', 'The Festival opens today!')
      : t('Faltan $d días para la apertura oficial', '$d days to the official opening');
  }
  final d = diasParaFeria;
  return t('La pre-feria arranca en $d días · 19 julio', 'Pre-festival starts in $d days · July 19');
}

/// Verifica si hoy es el día de un evento específico [mes, dia]
bool esDiaEvento(List<int> fechaEvento) {
  final now = DateTime.now();
  return now.month == fechaEvento[0] && now.day == fechaEvento[1];
}

/// Días para un evento específico
int diasParaEvento(List<int> fechaEvento) {
  final now = DateTime.now();
  final evento = DateTime(kFeriaAno, fechaEvento[0], fechaEvento[1]);
  return evento.difference(now).inDays;
}

/// Agenda del día — filtra eventos de hoy
List<Map<String, dynamic>> get agendaHoy {
  final now = DateTime.now();
  return kFeriaAgenda.where((e) {
    final mes = e['mes'] as int?;
    final dia = e['dia'] as int?;
    if (mes == null || dia == null) return false;
    return now.month == mes && now.day == dia;
  }).toList();
}

/// Agenda del día siguiente
List<Map<String, dynamic>> get agendaManana {
  final manana = DateTime.now().add(const Duration(days: 1));
  return kFeriaAgenda.where((e) {
    final mes = e['mes'] as int?;
    final dia = e['dia'] as int?;
    if (mes == null || dia == null) return false;
    return manana.month == mes && manana.day == dia;
  }).toList();
}

/// Agenda completa Feria 2026
const List<Map<String, dynamic>> kFeriaAgenda = [
  // ── Datos de agenda cargados desde Firestore (Admin) para Feria 2027 ──
];
/// Tablados agrupados por zona — cargados desde Firestore para Feria 2027
const List<Map<String, dynamic>> kFeriaZonasTablero = [
  // ── Zonas de tablados cargadas desde Admin / Firestore ──
];
/// Rutas de la Feria — usadas por FeriaScreen

/// Rutas de la Feria — estructura para Feria 2027 (datos desde Admin)
const List<Map<String, dynamic>> kFeriaRutas = [
  // ── Rutas de Feria cargadas desde Firestore ──
];
/// Insignia colección completa

/// Insignia colección — actualizar desde Admin para cada año
const Map<String, dynamic> kFeriaColeccion = {
  'nombre': 'Colección Feria',
  'emoji': '🏆',
  'desc': '',
  'rutas': <String>[],
};
const kDark3      = Color(0xFF1A1E14);
const kCard       = Color(0xFF1C2018);  // Verde carbón
const kAccent     = Color(0xFFE85D26);  // Naranja barro
const kCafe       = Color(0xFF8B5E3C);  // Café paisa
const kCafeLight  = Color(0xFFD4956A);


// ════════════════════════════════════════════════════════════════════════════
//  CONSTANTES DE RUTAS — Mapeos de ciudad/zona/imagen/insignia
// ════════════════════════════════════════════════════════════════════════════
const Map<String, Map<String, String>> kCiudadZonaOverride = {
  // Rutas de Medellín → Alrededores
  'RUTA GUATAPÉ & LA PIEDRA':        {'ciudad': 'Medellín', 'zona': 'Alrededores'},
  'RUTA SANTA FE DE ANTIOQUIA':      {'ciudad': 'Medellín', 'zona': 'Alrededores'},
  'FINCAS AGROTURÍSTICAS':           {'ciudad': 'Medellín', 'zona': 'Alrededores'},
  'FINCA Y FONDA':                   {'ciudad': 'Medellín', 'zona': 'Alrededores'},
  'GUARDIANES DE LA SILLETA':        {'ciudad': 'Medellín', 'zona': 'Alrededores'},
  'SENDEROS EN FLOR':                {'ciudad': 'Medellín', 'zona': 'Alrededores'},
  'VEREDAS DE SANTA ELENA':          {'ciudad': 'Medellín', 'zona': 'Alrededores'},
  'FINCA Y FONDA SILLETERA':         {'ciudad': 'Medellín', 'zona': 'Alrededores'},
  // Rutas de Bogotá → Ciudad
  'LA CANDELARIA HISTÓRICA':         {'ciudad': 'Bogotá',   'zona': 'Ciudad'},
  // Rutas de Bogotá → Alrededores
  'PARQUE JAIME DUQUE — AVENTURA FAMILIAR': {'ciudad': 'Bogotá', 'zona': 'Alrededores'},
  'PARQUE JAIME DUQUE — CLÁSICA':    {'ciudad': 'Bogotá',   'zona': 'Alrededores'},
  'PARQUE JAIME DUQUE — FAMILIA':    {'ciudad': 'Bogotá',   'zona': 'Alrededores'},
  'PARQUE JAIME DUQUE — NATURALEZA': {'ciudad': 'Bogotá',   'zona': 'Alrededores'},
};

// ── Zona por ruta — fallback para rutas de Firestore sin campo 'zona' ────────
const Map<String, String> kZonaPorRuta = {
  // Ciudad
  'CORREDOR CULTURAL DE LA 45':           'Ciudad',
  'VIVE MANRIQUE':                        'Ciudad',
  'MANRIQUE CULTURA Y VIDA':              'Ciudad',
  'HUELLAS VIVAS DE EL POBLADO':          'Ciudad',
  'EL POBLADO VERDE':                     'Ciudad',
  'EL POBLADO CREATIVO':                  'Ciudad',
  'NOCHE EN EL POBLADO':                  'Ciudad',
  'VIVE LAURELES':                        'Ciudad',
  // [eliminado] VIVE EL CENTRO
  // [eliminado] 'RUTA PATRIMONIAL DEL CENTRO':          'Ciudad',
  // [eliminado] 'RUTA CENTRO REPUBLICANO':              'Ciudad',
  'TRANVÍA CULTURAL':                     'Ciudad',
  'DEL ORIGEN PAISA A LA MEDELLÍN MODERNA': 'Ciudad',
  'RUTA TRANSFORMACIÓN URBANA':           'Ciudad',
  'RUTA MEMORIA Y REFLEXIÓN':             'Ciudad',
  'RUTA VERDE DEL NORTE':                 'Ciudad',
  'RUTA DEL METROCABLE & ARVÍ':           'Ciudad',
  'RUTA DE LOS MIRADORES':                'Ciudad',
  // [eliminado] 'RUTA CULTURAL NOCTURNA':               'Ciudad',
  'TURISMO CREATIVO':                     'Ciudad',
  'CENTRO ALTERNATIVO':                   'Ciudad',
  'ENTRE JUEGOS Y PALABRAS':              'Ciudad',
  'ENTRE SABORES RISAS Y MIL COLORES':   'Comida Urbana',
  'NOCHE EN LAURELES':                    'Ciudad',
  'OTROS CAMINOS LAURELES':              'Ciudad',
  'RINCONES ESCONDIDOS DE EL POBLADO':   'Ciudad',
  'SABORES DE LA 70':                    'Comida Urbana',
  'SABORES DEL CENTRO':                  'Comida Urbana',
  'TRANSFORMACIÓN MEMORIA E HISTORIA':    'Ciudad',
  'BARRIO PRADO — CULTURA Y BOHEMIA':     'Ciudad',
  'MEMORIA Y DERECHOS HUMANOS':           'Ciudad',
  'LA BOHEMIA DEL CENTRO':               'Ciudad',
  'TEATROS Y ESCENA DEL CENTRO':         'Ciudad',
  'RUTA CENTRO REPUBLICANO':             'Ciudad',
  'RUTA PATRIMONIAL DEL CENTRO':         'Ciudad',
  'FINCAS SILLETERAS':                    'Ciudad',
  'DISEÑO MODA Y COMPRAS':               'Ciudad',
  // Comida Urbana
  'SABORES DE EL POBLADO':               'Comida Urbana',
  // Alrededores
  'FINCAS AGROTURÍSTICAS':               'Alrededores',
  'RUTA GUATAPÉ & LA PIEDRA':            'Alrededores',
  'RUTA SANTA FE DE ANTIOQUIA':          'Alrededores',
  'FINCA Y FONDA':                       'Alrededores',
  'GUARDIANES DE LA SILLETA':            'Alrededores',
  'SENDEROS EN FLOR':                    'Alrededores',
  'VEREDAS DE SANTA ELENA':              'Alrededores',
  // Temporada
  'FERIA DE LAS FLORES':                 'Temporada',
  // [eliminado] 'RUTA SILLETERA':                      'Temporada',
  // [eliminado] 'TABLADOS Y RUMBA':                    'Temporada',
  'FERIA CLÁSICA':                       'Temporada',
  // Eventos
};

/// Mapeo local: nombre de ruta → path de imagen (APK asset)
/// Usado cuando la ruta viene de Firestore sin campo imagen
const Map<String, String> kImagenPorRuta = {
  'RUTA MEMORIA Y REFLEXIÓN': 'assets/images/rutas/ruta_memoria_reflexion.jpg',
  'RUTA TRANSFORMACIÓN URBANA': 'assets/images/rutas/ruta_01_transformacion.jpg',
  // [eliminado] 'RUTA PATRIMONIAL DEL CENTRO': 'assets/images/rutas/ruta_02_patrimonial.jpg',
  // [eliminado] 'RUTA CENTRO REPUBLICANO': 'assets/images/rutas/ruta_02b_republicano.jpg',
  'RUTA VERDE DEL NORTE': 'assets/images/rutas/ruta_03_verde_norte.jpg',
  'RUTA DEL METROCABLE & ARVÍ': 'assets/images/rutas/ruta_04_metrocable.jpg',
  'RUTA DE LOS MIRADORES': 'assets/images/rutas/ruta_07_miradores.jpg',
  // [eliminado] 'RUTA CULTURAL NOCTURNA': 'assets/images/rutas/ruta_08_nocturna.jpg',
  'VIVE EL POBLADO': 'assets/images/rutas/ruta_vive_poblado.jpg',
  'DEL ORIGEN PAISA A LA MEDELLÍN MODERNA': 'assets/images/rutas/ruta_11_origen_paisa_moderno.jpg',
  'TRANVÍA CULTURAL': 'assets/images/rutas/ruta_12_tranvia_cultural.jpg',
  'RUTA GUATAPÉ & LA PIEDRA': 'assets/images/rutas/ruta_09_guatape.jpg',
  'FERIA DE LAS FLORES': 'assets/images/rutas/ruta_17_feria_flores.jpg',
  // [eliminado] 'TABLADOS Y RUMBA': 'assets/images/rutas/ruta_04_metrocable.jpg',
  // ── Rutas nuevas Vive (Firestore) — imágenes propias ──
  'LA CANDELARIA HISTÓRICA': 'assets/images/rutas/ruta_bta_01_candelaria.jpg',
  'HUELLAS VIVAS DE EL POBLADO': 'assets/images/rutas/ruta_huellas_vivas_poblado.jpg',
  'EL POBLADO VERDE': 'assets/images/rutas/ruta_poblado_verde.jpg',
  'EL POBLADO CREATIVO': 'assets/images/rutas/ruta_poblado_creativo.jpg',
  'SABORES DE EL POBLADO': 'assets/images/rutas/ruta_gastronomia_poblado.jpg',
  'NOCHE EN EL POBLADO': 'assets/images/rutas/ruta_noche_poblado.jpg',
  'VIVE LAURELES': 'assets/images/rutas/ruta_06_laureles.jpg',
  // ── Feria — imágenes propias ──
  'FERIA CLÁSICA': 'assets/images/rutas/ruta_feria_clasica.jpg',
  // [eliminado] 'RUTA SILLETERA': 'assets/images/rutas/ruta_silletera.jpg',
  'VIVE MANRIQUE': 'assets/images/rutas/ruta_vive_manrique.jpg',
  'MANRIQUE CULTURA Y VIDA': 'assets/images/rutas/ruta_manrique_cultura.jpg',
  // ── Rutas Secretaría de Turismo (Firestore) — imágenes reutilizadas ──
  // [eliminado] VIVE EL CENTRO
  'FINCAS SILLETERAS':               'assets/images/rutas/ruta_silletera.jpg',
  'TURISMO CREATIVO':                'assets/images/rutas/ruta_turismo_creativo.jpg',
  // ── Rutas Centro nuevas (29 jul) ──
  'BARRIO PRADO — CULTURA Y BOHEMIA':       'assets/images/rutas/ruta_barrio_prado.jpg',
  'MEMORIA Y DERECHOS HUMANOS':             'assets/images/rutas/ruta_memoria_derechos_humanos.jpg',
  'LA BOHEMIA DEL CENTRO': 'assets/images/rutas/ruta_cafes_cantinas_centro.jpg',
  'TEATROS Y ESCENA DEL CENTRO':             'assets/images/rutas/ruta_teatro_escena_centro.jpg',
  'DISEÑO MODA Y COMPRAS':           'assets/images/rutas/ruta_diseno_moda_compras.jpg',
  // ── Rutas Fincas Silleteras temáticas (28 jul) — claves migradas al bloque sep 2026 ──
  // ── Rutas Laureles nuevas (28 jul) — imágenes diferenciadas ──
  'ENTRE JUEGOS Y PALABRAS':              'assets/images/rutas/ruta_entre_juegos_palabras.jpg',
  'ENTRE SABORES RISAS Y MIL COLORES':   'assets/images/rutas/ruta_entre_sabores_risas.jpg',
  'OTROS CAMINOS LAURELES':              'assets/images/rutas/ruta_otros_caminos_laureles.jpg',
  'NOCHE EN LAURELES':                   'assets/images/rutas/ruta_noche_laureles.jpg',
  // ── Rutas Centro nuevas (12 sep 2026) ──
  'RUTA CENTRO REPUBLICANO':             'assets/images/rutas/ruta_02b_republicano.jpg',
  'RUTA PATRIMONIAL DEL CENTRO':         'assets/images/rutas/ruta_02b_patrimonio.jpg',
  // ── Rutas El Poblado adicionales ──
  'CENTRO ALTERNATIVO':                  'assets/images/rutas/ruta_centro_alternativo.jpg',
  'RINCONES ESCONDIDOS DE EL POBLADO':   'assets/images/rutas/ruta_rincones_poblado.jpg',
  // ── Rutas gastronómicas ──
  'SABORES DE LA 70':                    'assets/images/rutas/ruta_gastronomia_laureles.jpg',
  'SABORES DEL CENTRO':                  'assets/images/rutas/ruta_gastronomia_centro.jpg',
  // ── Rutas Santa Elena y alrededores (sep 2026) ──
  'RUTA SANTA FE DE ANTIOQUIA':          'assets/images/rutas/ruta_13_santa_fe.jpg',
  'FINCA Y FONDA':                       'assets/images/rutas/ruta_finca_fonda.jpg',
  'GUARDIANES DE LA SILLETA':            'assets/images/rutas/ruta_guardanes_silleta.jpg',
  'SENDEROS EN FLOR':                    'assets/images/rutas/ruta_senderos_flor.jpg',
  'VEREDAS DE SANTA ELENA':              'assets/images/rutas/ruta_veredas_santa_elena.jpg',
  'FINCAS AGROTURÍSTICAS':               'assets/images/rutas/ruta_fincas_agroturisticas.jpg',
  'TRANSFORMACIÓN MEMORIA E HISTORIA':   'assets/images/rutas/ruta_memoria_historia.jpg',
};

const Map<String, String> kInsigniaPorRuta = {
  // ── Rutas Ciudad Medellín (hardcoded) ──
  'RUTA MEMORIA Y REFLEXIÓN':                    'assets/images/insignias/insignia_memoria_viva.png',
  'RUTA TRANSFORMACIÓN URBANA':                  'assets/images/insignias/insignia_01_explorador_13.png',
  // [eliminado] 'RUTA PATRIMONIAL DEL CENTRO':                 'assets/images/insignias/insignia
  // [eliminado] 'RUTA CENTRO REPUBLICANO':                     'assets/images/insignias/insignia
  'RUTA VERDE DEL NORTE':                        'assets/images/insignias/insignia_03_guardabosque.png',
  'RUTA DEL METROCABLE & ARVÍ':                  'assets/images/insignias/insignia_04_viajero_alturas.png',
  'RUTA DE LOS MIRADORES':                       'assets/images/insignias/insignia_07_condor_andes.png',
  // [eliminado] 'RUTA CULTURAL NOCTURNA':                      'assets/images/insignias/insignia
  'VIVE EL POBLADO':                             'assets/images/insignias/insignia_vive_poblado.png',
  'DEL ORIGEN PAISA A LA MEDELLÍN MODERNA':      'assets/images/insignias/insignia_11_embajador_paisa_moderno.png',
  'TRANVÍA CULTURAL':                            'assets/images/insignias/insignia_12_viajero_tranvia.png',
  'RUTA GUATAPÉ & LA PIEDRA':                    'assets/images/insignias/insignia_conquistador_piedra.png',
  // ── Rutas Firestore (nuevas Vive) ──
  'HUELLAS VIVAS DE EL POBLADO':                 'assets/images/insignias/insignia_huellas_vivas.png',
  'EL POBLADO VERDE':                            'assets/images/insignias/insignia_poblado_verde.png',
  'EL POBLADO CREATIVO':                         'assets/images/insignias/insignia_espiritu_creativo.png',
  'SABORES DE EL POBLADO':                       'assets/images/insignias/insignia_paladar_paisa.png',
  'NOCHE EN EL POBLADO':                         'assets/images/insignias/insignia_noctambulo_paisa.png',
  'VIVE LAURELES':                               'assets/images/insignias/insignia_vecino_laureles.png',
  // ── Feria de las Flores ──
  'FERIA DE LAS FLORES':                         'assets/images/insignias/insignia_feria_silletero_oro.png',
  'FERIA CLÁSICA':                               'assets/images/insignias/insignia_feria_clasica.png',
  // [eliminado] 'RUTA SILLETERA':                              'assets/images/insignias/insignia
  // [eliminado] 'TABLADOS Y RUMBA':                            'assets/images/insignias/insignia
  // ── Temporada ──
  // ── Otras ciudades ──
  'VIVE MANRIQUE':                               'assets/images/insignias/insignia_explorador_45.png',
  'MANRIQUE CULTURA Y VIDA':                     'assets/images/insignias/insignia_explorador_45.png',
  // ── Rutas Secretaría de Turismo (Firestore) ──
  // [eliminado] VIVE EL CENTRO
  'FINCAS SILLETERAS':                           'assets/images/insignias/insignia_guardian_silletero.png',
  'TURISMO CREATIVO':                            'assets/images/insignias/insignia_espiritu_creativo.png',
  'DISEÑO MODA Y COMPRAS':                       'assets/images/insignias/insignia_explorador_45.png',
  // ── Rutas Centro nuevas (12 sep 2026) ──
  'RUTA CENTRO REPUBLICANO':                     'assets/images/insignias/insignia_guardian_patrimonio.png',
  'RUTA PATRIMONIAL DEL CENTRO':                 'assets/images/insignias/insignia_guardian_patrimonio.png',
  // ── Rutas Centro (29 jul) ──
  'BARRIO PRADO — CULTURA Y BOHEMIA':            'assets/images/insignias/insignia_bohemia_centro.png',
  'MEMORIA Y DERECHOS HUMANOS':                  'assets/images/insignias/insignia_memoria_viva.png',
  'LA BOHEMIA DEL CENTRO':      'assets/images/insignias/insignia_guardian_patrimonio.png',
  'TEATROS Y ESCENA DEL CENTRO':                 'assets/images/insignias/insignia_guardian_patrimonio.png',
  // ── Rutas Laureles y Poblado adicionales ──
  'ENTRE JUEGOS Y PALABRAS':                     'assets/images/insignias/insignia_vecino_laureles.png',
  'ENTRE SABORES RISAS Y MIL COLORES':           'assets/images/insignias/insignia_paladar_paisa.png',
  'OTROS CAMINOS LAURELES':                      'assets/images/insignias/insignia_vecino_laureles.png',
  'NOCHE EN LAURELES':                           'assets/images/insignias/insignia_noctambulo_paisa.png',
  'CENTRO ALTERNATIVO':                          'assets/images/insignias/insignia_explorador_oculto.png',
  'RINCONES ESCONDIDOS DE EL POBLADO':           'assets/images/insignias/insignia_explorador_oculto.png',
  'SABORES DE LA 70':                            'assets/images/insignias/insignia_paladar_70.png',
  'SABORES DEL CENTRO':                          'assets/images/insignias/insignia_paladar_paisa.png',
  // ── Rutas Santa Elena y alrededores (sep 2026) ──
  'RUTA SANTA FE DE ANTIOQUIA':                  'assets/images/insignias/insignia_viajero_colonial.png',
  'FINCA Y FONDA':                               'assets/images/insignias/insignia_silletero_mayor.png',
  'GUARDIANES DE LA SILLETA':                    'assets/images/insignias/insignia_guardian_silletero.png',
  'SENDEROS EN FLOR':                            'assets/images/insignias/insignia_silletero_mayor.png',
  'VEREDAS DE SANTA ELENA':                      'assets/images/insignias/insignia_guardian_silletero.png',
  'FINCAS AGROTURÍSTICAS':                       'assets/images/insignias/insignia_silletero_mayor.png',
  'TRANSFORMACIÓN MEMORIA E HISTORIA':           'assets/images/insignias/insignia_guardian_memoria.png',
  // ── Circuitos y Festivales ──
  'rock_mde_2026':                               'assets/images/insignias/insignia_leyenda_rock_mde.png',
};

// ── Estilo de mapa oscuro verde-selva para Google Maps ───────────────────────
const String kRuteroMapStyle = '''[
    {"elementType":"geometry","stylers":[{"color":"#0f1a0a"}]},
    {"elementType":"labels.text.fill","stylers":[{"color":"#8a9278"}]},
    {"elementType":"labels.text.stroke","stylers":[{"color":"#1a2b16"}]},
    {"featureType":"administrative","elementType":"geometry","stylers":[{"color":"#2d4a24"}]},
    {"featureType":"administrative.country","elementType":"labels.text.fill","stylers":[{"color":"#9e9e9e"}]},
    {"featureType":"administrative.locality","elementType":"labels.text.fill","stylers":[{"color":"#bdbdbd"}]},
    {"featureType":"poi","elementType":"labels.text.fill","stylers":[{"color":"#757575"}]},
    {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#1a2b16"}]},
    {"featureType":"poi.park","elementType":"labels.text.fill","stylers":[{"color":"#4a6741"}]},
    {"featureType":"road","elementType":"geometry.fill","stylers":[{"color":"#1c2918"}]},
    {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#2c3d20"}]},
    {"featureType":"road","elementType":"labels.text.fill","stylers":[{"color":"#8a9278"}]},
    {"featureType":"road.arterial","elementType":"geometry","stylers":[{"color":"#243521"}]},
    {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#2f4a25"}]},
    {"featureType":"road.highway.controlled_access","elementType":"geometry","stylers":[{"color":"#3d5e31"}]},
    {"featureType":"transit","elementType":"geometry","stylers":[{"color":"#2f3948"}]},
    {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0a1a2e"}]},
    {"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#515c6d"}]}
  ]''';


// ─────────────────────────────────────────────────────────────────────────────
//  kTipsPorRuta — tips por ruta (ES)
// ─────────────────────────────────────────────────────────────────────────────
const Map<String, String> kTipsPorRuta = {
  'RUTA MEMORIA Y REFLEXIÓN': 'Esta no es una ruta turística común — es un espacio para entender. Te pido que la vivas con respeto, sin juzgar, sin idealizar. Medellín vivió algo muy difícil, pero también demostró una capacidad de transformación que hoy estudia el mundo entero. 🕊️',
  'RUTA TRANSFORMACIÓN URBANA': '¡Esta es la ruta más famosa de Medellín! La Comuna 13 pasó de ser la más peligrosa del mundo a un referente mundial de transformación social. ¡Prepárate para emocionarte! 🎨',
  // [eliminado] 'RUTA PATRIMONIAL DEL CENTRO': 'El centro histórico de Medellín tiene más de 200
  // [eliminado] 'RUTA CENTRO REPUBLICANO': 'La segunda cara del centro histórico — arquitectura 
  'RUTA VERDE DEL NORTE': '¡La ruta más verde de la ciudad! Llevas zapatos cómodos, ¿verdad? Vas a caminar entre jardines, ciencia y cultura en menos de 1 km. 🌿',
  'RUTA DEL METROCABLE & ARVÍ': '¡Aventura asegurada! Vas a subir más de 1.800 metros sobre el nivel del mar en cable. Las vistas son incomparables. Lleva algo de abrigo. 🚡',
  'RUTA DE LOS MIRADORES': '¡Vas a ver Medellín desde las alturas! Lleva la cámara lista — las fotos desde el Cerro Nutibara al atardecer son espectaculares. 📸',
  // [eliminado] 'RUTA CULTURAL NOCTURNA': '¡La noche de Medellín te espera! Esta ciudad cobra vi
  'DEL ORIGEN PAISA A LA MEDELLÍN MODERNA': '¡Desde las raíces hasta la modernidad! Esta ruta desciende desde el Cerro Nutibara hasta el corazón institucional de Medellín. Calzado cómodo y ganas de descubrir cómo la ciudad evoluciona sin olvidar su esencia. 🏘️',
  'TRANVÍA CULTURAL': '¡Súbete al tranvía y descubre el Medellín auténtico! Esta ruta te lleva por barrios, mercados y calles que los circuitos turísticos no muestran. Lleva efectivo para la Placita de Flórez y ganas de explorar. 🚃',

  // Alrededores
  'RUTA GUATAPÉ & LA PIEDRA': '¡Una de las excursiones más épicas de Colombia! 740 escalones te separan de la vista más impresionante de Antioquia. Lleva zapatos cómodos y mucha agua. ⛰️',

  // Temporada
  'FERIA DE LAS FLORES': '¡El festival más colorido de Colombia! Los silleteros cargan hasta 80 kilos de flores en sus espaldas. ¡Una tradición única en el mundo! 🌹',

  // ── Rutas nuevas — Pueblos antioqueños ──
  'VIVE EL POBLADO': 'Descubre el otro lado del Poblado — más allá de los bares y restaurantes, esta ruta comunitaria te revela el alma del barrio: bibliotecas públicas en las lomas, mercados campesinos y calles con más de 400 años de historia. Nace de la colaboración oficial con la Secretaría de Turismo de Medellín. 🌿',
};

// ─────────────────────────────────────────────────────────────────────────────
//  kRutaColor — helper de color de ruta (hex String o Color object)
// ─────────────────────────────────────────────────────────────────────────────
/// Convierte un color de ruta que puede venir como Color (hardcode) o String hex (Firestore)
Color kRutaColor(dynamic val, Color fallback) {
  if (val == null) return fallback;
  if (val is Color) return val;
  if (val is String) {
    final hex = val.replaceAll('#', '').trim();
    if (hex.length == 6) {
      return Color(int.parse('FF$hex', radix: 16));
    }
  }
  return fallback;
}

// ════════════════════════════════════════════════════════════════════════════
//  GAMIFICATION CONSTANTS
//  Movidas desde main.dart — Fase 8 (5-dic-2026)
// ════════════════════════════════════════════════════════════════════════════
const Map<String, Map<String, String>> kCuriosidadesPorSitio = {
  // ── RUTA TRANSFORMACIÓN URBANA ──
  'Estación San Javier (Metro)': {
    'es': 'En 2011 esta estación era considerada una de las más peligrosas de Medellín. Hoy es el punto de entrada al laboratorio urbano más estudiado del mundo.',
    'en': 'In 2011 this station was considered one of the most dangerous in Medellín. Today it is the entry point to the most studied urban laboratory in the world.',
  },

  'Biblioteca de San Javier': {
    'es': 'Esta biblioteca tiene más de 80.000 visitantes al año y presta más libros que muchas bibliotecas universitarias del país.',
    'en': 'This library has over 80,000 visitors a year and lends more books than many Colombian university libraries.',
  },
  'Ciudadela de la 4° Revolución': {
    'es': 'El concepto de "urbanismo social" nació aquí — le dio a Medellín el premio a ciudad más innovadora del mundo en 2013, compitiendo contra Nueva York y Tel Aviv.',
    'en': 'The concept of "social urbanism" was born here — it earned Medellín the award for most innovative city in the world in 2013, beating New York and Tel Aviv.',
  },
  'Parque de la paz': {
    'es': 'Este parque se construyó sobre un sitio histórico de conflicto. Hoy los niños juegan fútbol donde antes había tensión — el cambio más simbólico del barrio.',
    'en': 'This park was built on a historic site of conflict. Today children play football where there used to be tension — the most symbolic change in the neighborhood.',
  },
  'Murales Hip Hop': {
    'es': 'Hay más de 200 murales activos en Comuna 13 y cada mes aparecen nuevos. Los artistas son de la misma comunidad — es arte hecho por y para la gente de aquí.',
    'en': 'There are over 200 active murals in Comuna 13 and new ones appear monthly. The artists are from the community itself — art made by and for local people.',
  },
  'Escaleras electricas': {
    'es': 'Son las primeras escaleras eléctricas al aire libre del mundo usadas como transporte público. Suben 384 metros de desnivel en 6 tramos — equivale a 28 pisos.',
    'en': 'These are the first outdoor escalators in the world used as public transit. They climb 384 meters across 6 sections — equivalent to 28 floors.',
  },
  'Tienda de artesanos locales (Aliado)': {
    'es': 'Cada producto vendido aquí sostiene a una familia del barrio. El 100% de las artesanías son hechas a mano por vecinos de Comuna 13.',
    'en': 'Every product sold here supports a local family. 100% of the crafts are handmade by Comuna 13 neighbors.',
  },
  // ── RUTA MEMORIA Y REFLEXIÓN ──
  'Parque Memorial Inflexión': {
    'es': 'El diseño del parque incluye 46 árboles que simbolizan la resiliencia. Cada uno fue sembrado con participación comunitaria.',
    'en': 'The park design includes 46 trees symbolizing resilience. Each was planted with community participation.',
  },
  'La Catedral (Envigado)': {
    'es': 'La estructura original tenía cancha de fútbol, jacuzzi y vista panorámica del valle. Fue demolida en 1992 y hoy el terreno pertenece a una comunidad religiosa.',
    'en': 'The original structure had a football field, jacuzzi and panoramic valley view. It was demolished in 1992 and today the land belongs to a religious community.',
  },
  'Cementerio Jardines Montesacro': {
    'es': 'Es uno de los cementerios-jardín más grandes de Colombia. Su diseño paisajístico busca transmitir paz y contemplación.',
    'en': 'It is one of the largest garden cemeteries in Colombia. Its landscape design aims to convey peace and contemplation.',
  },
  'Aeropuerto Olaya Herrera': {
    'es': 'Este aeropuerto lleva el nombre del expresidente Enrique Olaya Herrera y opera desde 1932 — es uno de los aeropuertos urbanos más antiguos de América.',
    'en': 'This airport bears the name of former president Enrique Olaya Herrera and has been operating since 1932 — one of the oldest urban airports in the Americas.',
  },
  // ── RUTA PATRIMONIAL DEL CENTRO ──
  'Parque Berrío': {
    'es': 'Hasta 1995 este parque era el punto de encuentro de la "silla de los poetas" donde Gonzalo Arango y otros nadaístas debatían.',
    'en': 'Until 1995 this park was home to the "poets bench" where Gonzalo Arango and other nadaístas used to debate.',
  },
  'Iglesia de La Candelaria': {
    'es': 'Fue Catedral de Medellín hasta 1931. Las columnas de su fachada son de mármol de Carrara traído desde Italia en mula.',
    'en': 'It was the Cathedral of Medellín until 1931. The columns of its facade are Carrara marble brought from Italy by mule.',
  },
  'Edificio Coltejer': {
    'es': 'Con 175 metros de altura es el edificio más alto de Colombia sin ascensor doble — su torre simula una aguja textil en honor a su dueña, Coltejer.',
    'en': 'At 175 meters tall, it is Colombia tallest building without a double elevator — its tower mimics a textile needle honoring its owner, Coltejer.',
  },
  'Pasaje Junín': {
    'es': 'El verbo paisa "juniniar" nació aquí — significa caminar por este pasaje viendo gente. Es Patrimonio Cultural de la Nación.',
    'en': 'The paisa verb "juniniar" was born here — it means strolling this passage while people-watching. It is a National Cultural Heritage site.',
  },
  'Parque Bolívar': {
    'es': 'La estatua ecuestre de Bolívar fue fundida en Múnich en 1923 con el bronce de cañones usados en la Guerra de los Mil Días.',
    'en': 'The equestrian statue of Bolívar was cast in Munich in 1923 using bronze from cannons of the Thousand Days War.',
  },
  'Catedral Basílica Metropolitana': {
    'es': 'Es el templo de ladrillo más grande del mundo — 1.250.000 ladrillos cocidos a mano. Tardó 56 años en construirse (1875-1931).',
    'en': 'It is the largest brick temple in the world — 1,250,000 hand-fired bricks. It took 56 years to build (1875-1931).',
  },
  'Hotel Nutibara': {
    'es': 'Inaugurado en 1945, fue el primer hotel moderno de Medellín. Aquí se hospedaron Carlos Gardel, Miguel Aceves Mejía y Gabriel García Márquez.',
    'en': 'Opened in 1945, it was Medellín first modern hotel. Carlos Gardel, Miguel Aceves Mejía and Gabriel García Márquez all stayed here.',
  },
  'Plaza Botero': {
    'es': 'Las 23 esculturas fueron donadas por Fernando Botero en 2002 — juntas tienen un valor de más de 15 millones de dólares.',
    'en': 'The 23 sculptures were donated by Fernando Botero in 2002 — together they are valued at over 15 million dollars.',
  },
  'Museo de Antioquia': {
    'es': 'Fue el segundo museo público fundado en Colombia (1881). Alberga la colección más grande de obras de Botero del mundo.',
    'en': 'It was the second public museum founded in Colombia (1881). It holds the largest collection of Botero artworks in the world.',
  },
  'Palacio de la Cultura Rafael Uribe Uribe': {
    'es': 'Su arquitectura neogótica única en Colombia tomó 43 años en terminarse. Hoy es sede del Archivo Histórico de Antioquia.',
    'en': 'Its neogothic architecture, unique in Colombia, took 43 years to complete. Today it houses the Antioquia Historical Archive.',
  },
  // ── RUTA CENTRO REPUBLICANO ──
  'Iglesia de La Veracruz': {
    'es': 'Es una de las iglesias más antiguas de Medellín (1682). Se conoce como "la iglesia de los forasteros" porque acogía a quienes llegaban a la ciudad.',
    'en': 'One of the oldest churches in Medellín (1682). Known as "the foreigners church" because it welcomed newcomers to the city.',
  },
  'Palacio Nacional': {
    'es': 'Construido en 1925 como sede de la Gobernación, hoy es un centro comercial con más de 300 locales de ropa y accesorios.',
    'en': 'Built in 1925 as the Government House, today it is a shopping center with over 300 clothing and accessories stores.',
  },
  'Edificio Carré': {
    'es': 'Fue el primer edificio de cuatro pisos de Medellín (1891) y marcó el inicio de la arquitectura moderna en la ciudad.',
    'en': 'It was Medellín first four-story building (1891) and marked the beginning of modern architecture in the city.',
  },
  'Edificio Vásquez': {
    'es': 'Junto con el Carré, son gemelos arquitectónicos de 1895. Sobrevivieron el gran incendio de 1932 que consumió todo el centro.',
    'en': 'Together with the Carré, they are architectural twins from 1895. They survived the great fire of 1932 that consumed the entire downtown.',
  },
  'Parque de las Luces': {
    'es': 'Las 300 columnas de luz y 2.100 luminarias forman uno de los diseños de iluminación pública más innovadores de Latinoamérica.',
    'en': 'The 300 light columns and 2,100 lamps form one of the most innovative public lighting designs in Latin America.',
  },
  'Centro Administrativo La Alpujarra': {
    'es': 'Es la sede del gobierno departamental y municipal. La plaza central tiene 5 esculturas monumentales de Rodrigo Arenas Betancourt.',
    'en': 'It is the seat of the departmental and municipal government. The central plaza holds 5 monumental sculptures by Rodrigo Arenas Betancourt.',
  },
  'Estación Ferrocarril de Antioquia': {
    'es': 'El ferrocarril de Antioquia tardó 55 años en construirse (1874-1929). Esta estación fue diseñada por el ingeniero belga Charles Hermann.',
    'en': 'The Antioquia railway took 55 years to build (1874-1929). This station was designed by Belgian engineer Charles Hermann.',
  },
  'Parque San Antonio': {
    'es': 'En este parque está la escultura "Pájaro de Paz" de Botero — una obra intacta y otra destruida por un atentado en 1995, como memoria viva.',
    'en': 'In this park stands Botero "Bird of Peace" — one intact and one destroyed by a 1995 bombing, kept as living memory.',
  },
  'Iglesia de San Ignacio': {
    'es': 'Fue construida en 1803 por los jesuitas. Su fachada es de estilo neoclásico pero su interior conserva el barroco original.',
    'en': 'Built in 1803 by the Jesuits. Its facade is neoclassical but its interior preserves the original baroque style.',
  },
  'Teatro Pablo Tobón Uribe (Centro)': {
    'es': 'Inaugurado en 1967, su sala principal tiene capacidad para 800 personas y una acústica considerada entre las mejores de Colombia.',
    'en': 'Opened in 1967, its main hall seats 800 and its acoustics are considered among the best in Colombia.',
  },
  'Museo Casa de la Memoria': {
    'es': 'Recibe más de 200.000 visitantes al año. Su muro de memoria lleva los nombres de miles de víctimas del conflicto armado.',
    'en': 'It receives over 200,000 visitors per year. Its memory wall holds the names of thousands of armed conflict victims.',
  },
  // ── RUTA VERDE DEL NORTE ──
  'Jardín Botánico Joaquín Antonio Uribe': {
    'es': 'Alberga más de 4.500 especies de plantas y fue sede de la COP16 de Biodiversidad en 2024.',
    'en': 'It hosts over 4,500 plant species and was the seat of COP16 on Biodiversity in 2024.',
  },
  'Orquideorama': {
    'es': 'Su diseño imita un patrón de orquídeas vistas desde arriba. Ganó el Premio Lápiz de Acero en 2006.',
    'en': 'Its design mimics orchid patterns seen from above. It won the Steel Pencil Award in 2006.',
  },
  'Parque Norte': {
    'es': 'Abrió en 1981 y es el primer parque de diversiones de Colombia. Sigue siendo el favorito de las familias paisas.',
    'en': 'It opened in 1981 as Colombia first amusement park. Still the favorite of paisa families today.',
  },
  'Parque Explora': {
    'es': 'Su acuario de agua dulce es uno de los 3 más grandes de Suramérica, con más de 400 especies del Amazonas.',
    'en': 'Its freshwater aquarium is among the 3 largest in South America, with over 400 Amazon species.',
  },
  'Planetario de Medellín': {
    'es': 'Su domo digital de 17 metros es el más grande de Colombia. Puede proyectar 20 millones de estrellas simultáneamente.',
    'en': 'Its 17-meter digital dome is the largest in Colombia. It can project 20 million stars simultaneously.',
  },
  'Universidad de Antioquia (fachada)': {
    'es': 'Fundada en 1803, es la universidad más antigua del departamento. Sus murales del campus están catalogados como patrimonio cultural.',
    'en': 'Founded in 1803, it is the oldest university in the department. Its campus murals are catalogued as cultural heritage.',
  },
  'Parque de los Deseos': {
    'es': 'Tiene un reloj solar gigante y una plaza de agua interactiva. Los viernes en la noche hay cine al aire libre gratis.',
    'en': 'It has a giant sundial and an interactive water plaza. On Friday nights there is free open-air cinema.',
  },
  // ── RUTA METROCABLE & ARVÍ ──
  'Estación Acevedo (Metro)': {
    'es': 'Es el primer punto del mundo donde un cable aéreo se conectó directamente con un metro urbano (2004).',
    'en': 'The first place in the world where an aerial cable car connected directly with an urban metro (2004).',
  },
  'Metrocable Línea K': {
    'es': 'Fue el primer sistema de metrocable urbano del mundo. Hoy transporta 30.000 personas al día y ha sido replicado en 15 ciudades.',
    'en': 'It was the world first urban metrocable system. Today it carries 30,000 people per day and has been replicated in 15 cities.',
  },
  'Biblioteca España (Santo Domingo)': {
    'es': 'Diseñada por Giancarlo Mazzanti, ganó el Premio Iberoamericano de Arquitectura en 2008. Sus 3 volúmenes simulan rocas.',
    'en': 'Designed by Giancarlo Mazzanti, it won the Ibero-American Architecture Award in 2008. Its 3 volumes mimic rocks.',
  },
  'Mirador Santo Domingo': {
    'es': 'Desde aquí se ven los barrios Popular, Santa Cruz y Manrique — tres de las comunidades más transformadas de la ciudad.',
    'en': 'From here you see the Popular, Santa Cruz and Manrique neighborhoods — three of the city most transformed communities.',
  },
  'Metrocable Línea L': {
    'es': 'Sube 400 metros sobre el bosque de Arví. Es el único cable del mundo que conecta una ciudad con un parque ecológico de 1.700 hectáreas.',
    'en': 'It climbs 400 meters over the Arví forest. The only cable in the world connecting a city with a 1,700-hectare ecological park.',
  },
  'Parque Arví (entrada)': {
    'es': 'Sus 1.761 hectáreas están a 2.400 metros de altura y albergan bosque nublado con más de 500 especies de flora.',
    'en': 'Its 1,761 hectares sit at 2,400 meters altitude and host cloud forest with over 500 flora species.',
  },
  'Mercado campesino de Arví': {
    'es': 'Funciona todos los fines de semana desde 2011. Reúne a 40 campesinos de Santa Elena que venden productos orgánicos.',
    'en': 'Running every weekend since 2011. It brings together 40 farmers from Santa Elena selling organic produce.',
  },
  // ── Sitios compartidos (Poblado / Laureles) ──
  'Parque Lleras': {
    'es': 'Era un parque tranquilo hasta los años 2000. Hoy tiene más de 50 bares y restaurantes y vida nocturna reconocida mundialmente.',
    'en': 'It was a quiet park until the 2000s. Today it has over 50 bars and restaurants with globally recognized nightlife.',
  },
  'Provenza': {
    'es': 'Esta calle peatonal fue remodelada en 2018 y hoy concentra más de 80 restaurantes gourmet en 4 cuadras.',
    'en': 'This pedestrian street was renovated in 2018 and today hosts over 80 gourmet restaurants in 4 blocks.',
  },
  'Estadio Atanasio Girardot': {
    'es': 'Inaugurado en 1953, ha albergado 3 Copas América y 2 partidos del Mundial Sub-20. Su capacidad actual es de 45.943 personas.',
    'en': 'Opened in 1953, it has hosted 3 Copa América tournaments and 2 U-20 World Cup matches. Current capacity is 45,943.',
  },
  'Avenida Carrera la 70 (Laureles)': {
    'es': 'Esta avenida concentra más de 200 restaurantes en 2 km. Es conocida como "el bulevar gastronómico" de Medellín.',
    'en': 'This avenue gathers over 200 restaurants in 2 km. Known as Medellín "gastronomic boulevard".',
  },
  'U.P.B Porteria': {
    'es': 'La Universidad Pontificia Bolivariana fue fundada en 1936 — es una de las 10 universidades más prestigiosas de Colombia.',
    'en': 'Universidad Pontificia Bolivariana was founded in 1936 — one of the top 10 universities in Colombia.',
  },
  'Primer Parque de Laureles': {
    'es': 'El barrio Laureles fue diseñado en 1948 por Pedro Nel Gómez inspirado en ciudades jardín europeas.',
    'en': 'The Laureles neighborhood was designed in 1948 by Pedro Nel Gómez, inspired by European garden cities.',
  },
  'Segundo Parque de Laureles': {
    'es': 'Laureles recibió en 2023 el premio Time Magazine como uno de los 50 mejores barrios del mundo para vivir.',
    'en': 'In 2023 Laureles was named by Time Magazine as one of the 50 best neighborhoods in the world to live in.',
  },
  'Restaurante local (Aliado)': {
    'es': 'Los restaurantes familiares de Laureles llevan recetas de hasta 3 generaciones paisas — tradición viva en cada plato.',
    'en': 'Family restaurants in Laureles carry recipes from up to 3 paisa generations — living tradition on every plate.',
  },
  // ── RUTA MIRADORES ──
  'Cerro Nutibara': {
    'es': 'Tiene 80 hectáreas y alberga el Pueblito Paisa, esculturas al aire libre y un teatro al aire libre con 2.400 asientos.',
    'en': 'It has 80 hectares and hosts Pueblito Paisa, outdoor sculptures and an open-air theater with 2,400 seats.',
  },
  'Mirador Avenida Las Palmas': {
    'es': 'Esta vía fue construida en 1929 para conectar Medellín con el oriente. Hoy es la ruta de los ciclistas profesionales.',
    'en': 'This road was built in 1929 to connect Medellín with the east. Today it is the route for professional cyclists.',
  },
  'Cerro El Picacho (fachada)': {
    'es': 'Con 2.981 metros es el punto más alto del perímetro urbano. En días despejados se ven los nevados del Ruiz y Tolima.',
    'en': 'At 2,981 meters it is the highest point of the urban perimeter. On clear days you can see the Ruiz and Tolima snow peaks.',
  },
  'Cerro de las Tres Cruces': {
    'es': 'Cada Semana Santa más de 50.000 personas suben al Viacrucis. Las tres cruces fueron colocadas en 1913.',
    'en': 'Every Holy Week over 50,000 people climb the Way of the Cross. The three crosses were placed in 1913.',
  },
  'Mirador de Belén': {
    'es': 'Belén es el barrio más grande de Medellín por población (330.000 habitantes). Su mirador tiene la mejor vista del sur.',
    'en': 'Belén is Medellín largest neighborhood by population (330,000 people). Its viewpoint has the best south-facing view.',
  },
  // ── RUTA CULTURAL NOCTURNA ──
  'Teatro Pablo Tobón Uribe': {
    'es': 'Es el primer teatro privado sin ánimo de lucro de Colombia. Estrena más de 60 obras al año.',
    'en': 'The first non-profit private theater in Colombia. It premieres over 60 plays per year.',
  },
  'Zona Rosa El Poblado': {
    'es': 'Se estima que concentra más de 400 bares, restaurantes y discotecas en menos de 1 km².',
    'en': 'It is estimated to host over 400 bars, restaurants and clubs in less than 1 km².',
  },
  'Parque El Poblado (inicio)': {
    'es': 'Aquí se fundó Medellín el 2 de marzo de 1616 como "San Lorenzo de Aburrá". Este parque es el corazón histórico del sur.',
    'en': 'Medellín was founded here on March 2, 1616 as "San Lorenzo de Aburrá". This park is the historic heart of the south.',
  },
  'Parque Lineal La Presidenta': {
    'es': 'Este parque sigue el curso de la quebrada La Presidenta por 2 km. Es hábitat de más de 30 especies de aves urbanas.',
    'en': 'This park follows La Presidenta stream for 2 km. Home to over 30 urban bird species.',
  },
  'Quebrada La Presidenta (sendero)': {
    'es': 'La quebrada fue recuperada en 2008 tras décadas de contaminación. Hoy es un proyecto modelo de urbanismo verde.',
    'en': 'The stream was restored in 2008 after decades of pollution. Today it is a model green urbanism project.',
  },
  'El Castillo Museo y Jardines': {
    'es': 'Construido en 1930 por el empresario Diego Echavarría Misas imitando un castillo gótico francés. Tiene 7.000 m² de jardines.',
    'en': 'Built in 1930 by businessman Diego Echavarría Misas imitating a French gothic castle. 7,000 m² of gardens.',
  },
  'Parque de Telemedellín': {
    'es': 'Es el canal público municipal más antiguo de Colombia (1996). Transmite 24/7 programación cultural y comunitaria.',
    'en': 'The oldest municipal public channel in Colombia (1996). Broadcasts 24/7 cultural and community programming.',
  },
  'Museo de Arte Moderno de Medellín (MAMM)': {
    'es': 'Funciona en una antigua fábrica siderúrgica de 1937. Alberga la colección más importante de arte moderno de Colombia.',
    'en': 'Housed in a former 1937 steel factory. Holds the most important modern art collection in Colombia.',
  },
  'Mercado del Río': {
    'es': 'Abrió en 2017 y reúne 45 restaurantes de diferentes cocinas del mundo bajo un mismo techo. Inspirado en mercados de Barcelona.',
    'en': 'Opened in 2017 with 45 restaurants of different world cuisines under one roof. Inspired by Barcelona markets.',
  },
  'Estación Industriales (Metro)': {
    'es': 'Es la estación con más transbordos del sistema — conecta la línea A con la línea B y más de 100.000 pasajeros diarios.',
    'en': 'The busiest transfer station in the system — connects lines A and B with over 100,000 daily passengers.',
  },
  'Parque de la Conservación': {
    'es': 'Antes era el zoológico Santa Fe. Alberga 1.200 animales y enfoca su misión en conservación e investigación.',
    'en': 'Formerly the Santa Fe Zoo. It hosts 1,200 animals with a mission focused on conservation and research.',
  },
  // ── RUTA DEL ORIGEN PAISA A LA MODERNA ──
  'Pueblito Paisa (inicio ruta)': {
    'es': 'Es una réplica exacta de un pueblo antioqueño del siglo XIX. Fue construido en 1978 en honor al aniversario 303 de Medellín.',
    'en': 'An exact replica of a 19th-century Antioquian village. Built in 1978 to honor Medellín 303rd anniversary.',
  },
  'Parques del Río Medellín': {
    'es': 'Es el proyecto urbano más grande de Latinoamérica (2016) — recuperó 20 km del río Medellín como espacio público.',
    'en': 'The largest urban project in Latin America (2016) — recovered 20 km of the Medellín river as public space.',
  },
  'Parque de los Pies Descalzos': {
    'es': 'Su nombre viene del diseño que invita a los visitantes a quitarse los zapatos y caminar sobre arena, agua y guadua.',
    'en': 'Its name comes from the design inviting visitors to remove shoes and walk on sand, water and guadua bamboo.',
  },
  'Museo del Agua EPM': {
    'es': 'EPM es la empresa pública más importante de Colombia. Este museo explica 65 años de gestión del agua en Antioquia.',
    'en': 'EPM is Colombia most important public utility. This museum explains 65 years of water management in Antioquia.',
  },
  'Plaza Mayor Medellín': {
    'es': 'Es el centro de convenciones más grande de Colombia — alberga más de 500 eventos al año y 1.5 millones de visitantes.',
    'en': 'Colombia largest convention center — it hosts over 500 events per year and 1.5 million visitors.',
  },
  'Gobernación de Antioquia': {
    'es': 'Edificio construido en 1987 con diseño de Laureano Forero. Es la sede del gobierno del departamento más poblado de Colombia.',
    'en': 'Building constructed in 1987 by designer Laureano Forero. It houses the government of Colombia most populated department.',
  },
  // ── RUTA TRANVÍA CULTURAL ──
  'Tranvía de Ayacucho (recorrido)': {
    'es': 'El tranvía moderno abrió en 2015 recuperando la ruta del tranvía original que funcionó entre 1921 y 1951.',
    'en': 'The modern tram opened in 2015, recovering the route of the original tram that ran from 1921 to 1951.',
  },
  'Estación Bicentenario': {
    'es': 'Lleva este nombre porque se inauguró en 2019 conmemorando los 200 años de la Batalla de Boyacá.',
    'en': 'Named this way because it opened in 2019 commemorating 200 years of the Boyacá Battle.',
  },
  'Barrio Buenos Aires': {
    'es': 'Este barrio alberga una de las comunidades de tango más activas de Medellín — legado del paso de Gardel por la ciudad.',
    'en': 'This neighborhood hosts one of Medellín most active tango communities — a legacy of Gardel visit to the city.',
  },
  'Calle 49 Ayacucho (comercio)': {
    'es': 'Es una de las calles comerciales más antiguas de Medellín. Funcionó como ruta principal de carga desde el siglo XIX.',
    'en': 'One of the oldest commercial streets in Medellín. It served as the main cargo route since the 19th century.',
  },
  'Placita de Flórez': {
    'es': 'Fundada en 1891, es el mercado tradicional más antiguo de Medellín. Los mismos puestos han pasado de abuelos a nietos.',
    'en': 'Founded in 1891, it is Medellín oldest traditional market. The same stalls have passed from grandparents to grandchildren.',
  },
  // ── RUTA GUATAPÉ & LA PIEDRA ──
  'Mirador El Alto del Chocho': {
    'es': 'Desde este mirador se puede ver el contraste entre las montañas del valle de Aburrá y el paisaje acuático del embalse de Guatapé que está a pocos kilómetros.',
    'en': 'From this viewpoint you can see the contrast between the mountains of Aburrá Valley and the water landscape of the Guatapé reservoir just a few kilometers away.',
  },
  'Peñol (pueblo)': {
    'es': 'Este es el "nuevo Peñol". El original fue sumergido en 1978 bajo las aguas del embalse para construir la hidroeléctrica. 5.000 habitantes tuvieron que reubicarse.',
    'en': 'This is the "new Peñol". The original was submerged in 1978 under the reservoir waters to build the hydroelectric plant. 5,000 inhabitants had to relocate.',
  },
  'Réplica Viejo Peñol': {
    'es': 'Es una maqueta a escala real parcial del pueblo que quedó bajo el agua. Los ancianos vienen aquí a recordar dónde vivieron antes de ser reubicados.',
    'en': 'It is a partial full-scale model of the town that lies underwater. The elders come here to remember where they lived before being relocated.',
  },
  'La Casa al Revés': {
    'es': 'Construida en 2018, es una de las atracciones turísticas más visitadas de Antioquia. Todo el interior está literalmente al revés — muebles colgando del techo.',
    'en': 'Built in 2018, it is one of the most visited tourist attractions in Antioquia. The whole interior is literally upside down — furniture hanging from the ceiling.',
  },
  'Piedra del Peñol (740 escalones)': {
    'es': 'Es un monolito de 220 metros de altura formado hace 70 millones de años. Su nombre indígena es "Mojarrá". Las escaleras se construyeron en 1954 por los hermanos Luis y Pedro Villegas.',
    'en': 'A 220-meter monolith formed 70 million years ago. Its indigenous name is "Mojarrá". The stairs were built in 1954 by brothers Luis and Pedro Villegas.',
  },
  'Parque Principal de Guatapé': {
    'es': 'Guatapé fue fundado en 1811 por Francisco Giraldo. Su iglesia de Nuestra Señora del Carmen es del siglo XIX y conserva su arquitectura original.',
    'en': 'Guatapé was founded in 1811 by Francisco Giraldo. Its Church of Nuestra Señora del Carmen dates from the 19th century and preserves its original architecture.',
  },
  'Plazoleta de los Zócalos': {
    'es': 'Los zócalos son una tradición única en el mundo. Cada zócalo cuenta la historia o profesión de la familia que vivía allí. Es patrimonio cultural antioqueño.',
    'en': 'The zócalos are a tradition unique in the world. Each zócalo tells the story or profession of the family that lived there. It is Antioquian cultural heritage.',
  },
  'Calle del Recuerdo': {
    'es': 'Se llama así porque en sus paredes hay pinturas y zócalos que recrean escenas del antiguo Peñol antes de ser sumergido. Una cápsula del tiempo pintada.',
    'en': 'Called this way because its walls feature paintings and zócalos recreating scenes of the old Peñol before being submerged. A painted time capsule.',
  },
  'Malecón de Guatapé': {
    'es': 'El embalse cubre 64 km² y tiene más de 2.200 islas. Es el principal productor de hidroelectricidad de Colombia — abastece al 30% del país.',
    'en': 'The reservoir covers 64 km² with over 2,200 islands. It is Colombia main hydroelectric producer — supplying 30% of the country.',
  },
  // ── VIVE EL POBLADO ──
  'El Garabato': {
    'es': 'El Poblado fue el primer asentamiento español en el Valle de Aburrá, fundado en 1616 — más de 400 años antes de que se convirtiera en la zona más exclusiva de Medellín.',
    'en': 'El Poblado was the first Spanish settlement in the Aburrá Valley, founded in 1616 — over 400 years before it became Medellín\'s most exclusive area.',
  },
  'UVA Ilusión Verde': {
    'es': 'Las UVA (Unidades de Vida Articulada) fueron construidas por EPM sobre antiguas infraestructuras de agua. Son bibliotecas, centros culturales y espacios de encuentro comunitario — todo en uno.',
    'en': 'The UVAs (Articulated Life Units) were built by EPM on former water infrastructure. They are libraries, cultural centers and community meeting spaces — all in one.',
  },
  'Mercados Campesinos Parque Lineal La Presidenta': {
    'es': 'Los Mercados Campesinos son una política pública de Medellín que conecta al campesino directamente con el consumidor — sin intermediarios. Hay más de 20 puntos en toda la ciudad.',
    'en': 'The Farmers\' Markets are a Medellín public policy that connects farmers directly with consumers — no middlemen. There are over 20 locations across the city.',
  },
  'Manila y Casa de los Vasco': {
    'es': 'Manila fue uno de los primeros barrios residenciales del Poblado. Hoy alberga el Distrito Creativo Perpetuo Socorro, un ecosistema de artistas, diseñadores y emprendedores creativos.',
    'en': 'Manila was one of El Poblado\'s first residential neighborhoods. Today it hosts the Perpetuo Socorro Creative District, an ecosystem of artists, designers and creative entrepreneurs.',
  },
  'Parque La Bailarina': {
    'es': 'El barrio vecino Provenza fue inmortalizado por Karol G en una de sus canciones. El Parque La Bailarina toma su nombre de la escultura que lo adorna — un ícono del Poblado.',
    'en': 'The neighboring barrio Provenza was immortalized by Karol G in one of her songs. Parque La Bailarina takes its name from the sculpture that adorns it — an icon of El Poblado.',
  },
};

/// Mini-retos por sitio — acción simple (+10 pts)
const Map<String, Map<String, dynamic>> kRetosPorSitio = {
  'Estación San Javier (Metro)': {
    'emoji': '📸',
    'reto_es': 'Toma una foto del mapa del metro — vas a necesitar ubicarte hoy',
    'reto_en': 'Take a photo of the metro map — you will need to locate yourself today',
    'puntos': 10,
  },
  'Biblioteca de San Javier': {
    'emoji': '📚',
    'reto_es': 'Encuentra y toma foto del libro más antiguo que veas en la exposición',
    'reto_en': 'Find and photograph the oldest book you can spot in the display',
    'puntos': 10,
  },
  'Ciudadela de la 4° Revolución': {
    'emoji': '🎨',
    'reto_es': 'Cuenta cuántos colores distintos tiene el mural principal — anota el número',
    'reto_en': 'Count how many different colors are in the main mural — write it down',
    'puntos': 10,
  },
  'Parque de la paz': {
    'emoji': '🕊️',
    'reto_es': 'Encuentra la paloma de la paz en el arte del parque — foto obligatoria',
    'reto_en': 'Find the peace dove in the park art — photo required',
    'puntos': 10,
  },
  'Murales Hip Hop': {
    'emoji': '🎭',
    'reto_es': 'Pregunta a un artista local el nombre de su mural favorito — apréndelo',
    'reto_en': 'Ask a local artist the name of their favorite mural — learn it',
    'puntos': 15,
  },
  'Escaleras electricas': {
    'emoji': '⚡',
    'reto_es': 'Haz un video panorámico de 10 segundos subiendo las escaleras',
    'reto_en': 'Record a 10-second panoramic video going up the escalators',
    'puntos': 15,
  },
  'Tienda de artesanos locales (Aliado)': {
    'emoji': '🤝',
    'reto_es': 'Pregunta al artesano la historia de la pieza que más te llame la atención',
    'reto_en': 'Ask the craftsperson the story behind the piece that catches your eye',
    'puntos': 10,
  },
  // ── RUTA MEMORIA Y REFLEXIÓN ──
  'Parque Memorial Inflexión': {
    'emoji': '🌱',
    'reto_es': 'Cuenta los árboles del memorial — cada uno es un símbolo',
    'reto_en': 'Count the memorial trees — each one is a symbol',
    'puntos': 10,
  },
  'Cementerio Jardines Montesacro': {
    'emoji': '🌿',
    'reto_es': 'Guarda 30 segundos de silencio en algún rincón del cementerio',
    'reto_en': 'Observe 30 seconds of silence in a corner of the cemetery',
    'puntos': 15,
  },
  // ── RUTA PATRIMONIAL DEL CENTRO ──
  'Parque Berrío': {
    'emoji': '🔵',
    'reto_es': 'Encuentra la placa que marca la fundación de Medellín — foto obligatoria',
    'reto_en': 'Find the plaque marking the founding of Medellín — photo required',
    'puntos': 10,
  },
  'Edificio Coltejer': {
    'emoji': '🟡',
    'reto_es': 'Cuenta los pisos del edificio desde afuera — ¿llegas al correcto?',
    'reto_en': 'Count the floors of the building from outside — do you get the right number?',
    'puntos': 10,
  },
  'Catedral Basílica Metropolitana': {
    'emoji': '⛪',
    'reto_es': 'Encuentra una columna y toma una foto de su detalle — cada ladrillo cuenta',
    'reto_en': 'Find a column and photograph its detail — every brick counts',
    'puntos': 10,
  },
  'Plaza Botero': {
    'emoji': '🎨',
    'reto_es': 'Cuenta cuántas esculturas de Botero hay en la plaza — ¿cuántas encuentras?',
    'reto_en': 'Count how many Botero sculptures are in the plaza — how many do you find?',
    'puntos': 15,
  },
  'Museo de Antioquia': {
    'emoji': '🖼️',
    'reto_es': 'Identifica tu obra favorita del museo y compártela en tu foto final',
    'reto_en': 'Identify your favorite artwork in the museum and share it in your final photo',
    'puntos': 10,
  },
  // ── RUTA CENTRO REPUBLICANO ──
  'Parque de las Luces': {
    'emoji': '💡',
    'reto_es': 'Toma una foto donde aparezcan al menos 10 columnas de luz',
    'reto_en': 'Take a photo showing at least 10 light columns',
    'puntos': 10,
  },
  'Parque San Antonio': {
    'emoji': '🕊️',
    'reto_es': 'Encuentra las dos esculturas de Botero — una intacta y una dañada',
    'reto_en': 'Find the two Botero sculptures — one intact and one damaged',
    'puntos': 15,
  },
  'Museo Casa de la Memoria': {
    'emoji': '🕊️',
    'reto_es': 'Lee al menos 3 testimonios en las salas de exhibición',
    'reto_en': 'Read at least 3 testimonies in the exhibition halls',
    'puntos': 15,
  },
  // ── RUTA VERDE DEL NORTE ──
  'Jardín Botánico Joaquín Antonio Uribe': {
    'emoji': '🌺',
    'reto_es': 'Identifica 3 especies diferentes de plantas y fotografíalas',
    'reto_en': 'Identify 3 different plant species and photograph them',
    'puntos': 10,
  },
  'Orquideorama': {
    'emoji': '🌸',
    'reto_es': 'Encuentra una orquídea de color inusual y foto con ella',
    'reto_en': 'Find an unusually colored orchid and photograph it',
    'puntos': 10,
  },
  'Parque Explora': {
    'emoji': '🔬',
    'reto_es': 'Toca un objeto interactivo y anota qué aprendiste',
    'reto_en': 'Touch an interactive exhibit and note what you learned',
    'puntos': 10,
  },
  'Planetario de Medellín': {
    'emoji': '🪐',
    'reto_es': 'Anota la constelación que veas en la función y búscala esa noche',
    'reto_en': 'Note the constellation you see in the show and find it that night',
    'puntos': 15,
  },
  // ── RUTA METROCABLE & ARVÍ ──
  'Metrocable Línea K': {
    'emoji': '🚡',
    'reto_es': 'Toma video de 15 segundos al subir — graba desde la ventana',
    'reto_en': 'Record 15-second video going up — film from the window',
    'puntos': 10,
  },
  'Biblioteca España (Santo Domingo)': {
    'emoji': '📚',
    'reto_es': 'Saca una foto de la biblioteca desde el mirador — ángulo épico',
    'reto_en': 'Photograph the library from the viewpoint — epic angle',
    'puntos': 10,
  },
  'Parque Arví (entrada)': {
    'emoji': '🌲',
    'reto_es': 'Camina al menos 500 metros por algún sendero — respira profundo',
    'reto_en': 'Walk at least 500 meters on a trail — breathe deeply',
    'puntos': 15,
  },
  'Mercado campesino de Arví': {
    'emoji': '🛒',
    'reto_es': 'Compra un producto orgánico a un campesino y pregúntale por su finca',
    'reto_en': 'Buy an organic product from a farmer and ask about their farm',
    'puntos': 15,
  },
  // ── Sitios compartidos (Poblado / Laureles) ──
  'Parque Lleras': {
    'emoji': '🍸',
    'reto_es': 'Elige un bar distinto al que irías normalmente y entra',
    'reto_en': 'Pick a bar you would not normally choose and go in',
    'puntos': 10,
  },
  'Provenza': {
    'emoji': '🍷',
    'reto_es': 'Prueba un plato paisa reinventado en algún restaurante de autor',
    'reto_en': 'Try a reinvented paisa dish at an author restaurant',
    'puntos': 15,
  },
  'Estadio Atanasio Girardot': {
    'emoji': '⚽',
    'reto_es': 'Foto con la fachada del estadio — imposible no verla',
    'reto_en': 'Photo with the stadium facade — impossible to miss',
    'puntos': 10,
  },
  'Avenida Carrera la 70 (Laureles)': {
    'emoji': '🌮',
    'reto_es': 'Elige uno de los 5 restaurantes más populares de la avenida',
    'reto_en': 'Pick one of the 5 most popular restaurants on the avenue',
    'puntos': 10,
  },
  'Primer Parque de Laureles': {
    'emoji': '🌳',
    'reto_es': 'Siéntate en una banca y observa a la gente 5 minutos — pura vida paisa',
    'reto_en': 'Sit on a bench and watch people for 5 minutes — pure paisa life',
    'puntos': 10,
  },
  'Segundo Parque de Laureles': {
    'emoji': '🌳',
    'reto_es': 'Pide un sancocho en algún restaurante de la cuadra — receta antioqueña',
    'reto_en': 'Order a sancocho at a restaurant on the block — Antioquian recipe',
    'puntos': 15,
  },
  // ── RUTA MIRADORES ──
  'Cerro Nutibara': {
    'emoji': '⛰️',
    'reto_es': 'Toma foto panorámica 360° desde la cima',
    'reto_en': 'Take a 360° panoramic photo from the top',
    'puntos': 10,
  },
  'Mirador Avenida Las Palmas': {
    'emoji': '🌃',
    'reto_es': 'Llega al atardecer y toma foto con la luz dorada',
    'reto_en': 'Arrive at sunset and take a photo with golden light',
    'puntos': 15,
  },
  'Cerro El Picacho (fachada)': {
    'emoji': '🦅',
    'reto_es': 'Identifica 3 cerros o puntos visibles desde aquí',
    'reto_en': 'Identify 3 hills or landmarks visible from here',
    'puntos': 10,
  },
  'Cerro de las Tres Cruces': {
    'emoji': '✝️',
    'reto_es': 'Súbelo caminando — cronometra tu tiempo y compáralo después',
    'reto_en': 'Climb it on foot — time yourself and compare later',
    'puntos': 15,
  },
  'Mirador de Belén': {
    'emoji': '🌅',
    'reto_es': 'Habla con un local y pídele su recomendación favorita del barrio',
    'reto_en': 'Talk to a local and ask for their favorite neighborhood tip',
    'puntos': 15,
  },
  // ── RUTA CULTURAL NOCTURNA ──
  'Teatro Pablo Tobón Uribe': {
    'emoji': '🎭',
    'reto_es': 'Revisa la cartelera de la semana y elige una obra para volver',
    'reto_en': 'Check the weekly schedule and pick a play to come back to',
    'puntos': 10,
  },
  'Zona Rosa El Poblado': {
    'emoji': '🌃',
    'reto_es': 'Encuentra un bar con música en vivo y quédate al menos 30 minutos',
    'reto_en': 'Find a bar with live music and stay at least 30 minutes',
    'puntos': 15,
  },
  'Parque Lineal La Presidenta': {
    'emoji': '💧',
    'reto_es': 'Identifica 3 aves distintas y fotografíalas',
    'reto_en': 'Identify 3 different birds and photograph them',
    'puntos': 10,
  },
  'El Castillo Museo y Jardines': {
    'emoji': '🏰',
    'reto_es': 'Camina por los jardines y cuenta cuántas estatuas hay',
    'reto_en': 'Walk the gardens and count the statues',
    'puntos': 10,
  },
  'Museo de Arte Moderno de Medellín (MAMM)': {
    'emoji': '🖼️',
    'reto_es': 'Elige tu obra favorita de la exposición temporal y tómale foto',
    'reto_en': 'Pick your favorite piece from the temporary exhibit and photograph it',
    'puntos': 10,
  },
  'Mercado del Río': {
    'emoji': '🍽️',
    'reto_es': 'Prueba comida de 2 países distintos en el mismo recorrido',
    'reto_en': 'Try food from 2 different countries in the same visit',
    'puntos': 15,
  },
  'Parque de la Conservación': {
    'emoji': '🌿',
    'reto_es': 'Encuentra un animal en peligro de extinción y aprende su nombre',
    'reto_en': 'Find an endangered animal and learn its name',
    'puntos': 10,
  },
  // ── RUTA DEL ORIGEN PAISA A LA MODERNA ──
  'Pueblito Paisa (inicio ruta)': {
    'emoji': '🏘️',
    'reto_es': 'Toma una foto de la iglesia réplica desde el mejor ángulo',
    'reto_en': 'Photograph the replica church from the best angle',
    'puntos': 10,
  },
  'Parques del Río Medellín': {
    'emoji': '🌊',
    'reto_es': 'Camina al menos 1 km por el parque lineal',
    'reto_en': 'Walk at least 1 km along the linear park',
    'puntos': 15,
  },
  'Parque de los Pies Descalzos': {
    'emoji': '🦶',
    'reto_es': 'Quítate los zapatos y camina por la arena o el agua',
    'reto_en': 'Take off your shoes and walk on the sand or water',
    'puntos': 15,
  },
  'Museo del Agua EPM': {
    'emoji': '💧',
    'reto_es': 'Aprende un dato curioso del agua que no supieras antes',
    'reto_en': 'Learn a water fact you did not know before',
    'puntos': 10,
  },
  // ── RUTA TRANVÍA CULTURAL ──
  'Tranvía de Ayacucho (recorrido)': {
    'emoji': '🚃',
    'reto_es': 'Viaja el recorrido completo y cuenta las paradas',
    'reto_en': 'Ride the complete route and count the stops',
    'puntos': 10,
  },
  'Barrio Buenos Aires': {
    'emoji': '🎷',
    'reto_es': 'Busca un bar de tango en el barrio y escucha al menos una canción',
    'reto_en': 'Find a tango bar in the neighborhood and listen to at least one song',
    'puntos': 15,
  },
  'Placita de Flórez': {
    'emoji': '🌸',
    'reto_es': 'Prueba una fruta exótica colombiana que no conozcas',
    'reto_en': 'Try an exotic Colombian fruit you have never tasted',
    'puntos': 15,
  },
  // ── RUTA GUATAPÉ & LA PIEDRA ──
  'Mirador El Alto del Chocho': {
    'emoji': '🌄',
    'reto_es': 'Toma una panorámica horizontal capturando el contraste entre valle y embalse',
    'reto_en': 'Take a horizontal panoramic photo capturing the contrast between valley and reservoir',
    'puntos': 10,
  },
  'Peñol (pueblo)': {
    'emoji': '🏘️',
    'reto_es': 'Habla con un local mayor y pregúntale si vivió el traslado del viejo Peñol',
    'reto_en': 'Talk to an older local and ask if they lived through the old Peñol relocation',
    'puntos': 15,
  },
  'Réplica Viejo Peñol': {
    'emoji': '🏛️',
    'reto_es': 'Camina la réplica completa e identifica 3 lugares clave (iglesia, plaza, calle principal)',
    'reto_en': 'Walk the complete replica and identify 3 key places (church, plaza, main street)',
    'puntos': 10,
  },
  'La Casa al Revés': {
    'emoji': '🏠',
    'reto_es': 'Tómate una foto "caminando en el techo" dentro de la casa',
    'reto_en': 'Take a photo "walking on the ceiling" inside the house',
    'puntos': 15,
  },
  'Piedra del Peñol (740 escalones)': {
    'emoji': '⛰️',
    'reto_es': 'Sube los 740 escalones hasta la cima — sin parar más de 3 veces',
    'reto_en': 'Climb all 740 steps to the top — without stopping more than 3 times',
    'puntos': 15,
  },
  'Parque Principal de Guatapé': {
    'emoji': '🎨',
    'reto_es': 'Cuenta cuántos colores diferentes ves en las casas alrededor del parque',
    'reto_en': 'Count how many different colors you see on the houses around the park',
    'puntos': 10,
  },
  'Plazoleta de los Zócalos': {
    'emoji': '🖼️',
    'reto_es': 'Fotografía 5 zócalos distintos — cada uno con un diseño único',
    'reto_en': 'Photograph 5 different zócalos — each with a unique design',
    'puntos': 15,
  },
  'Calle del Recuerdo': {
    'emoji': '🌸',
    'reto_es': 'Encuentra el zócalo que representa el antiguo Peñol y fotografíalo',
    'reto_en': 'Find the zócalo representing the old Peñol and photograph it',
    'puntos': 10,
  },
  'Malecón de Guatapé': {
    'emoji': '🚤',
    'reto_es': 'Toma un paseo corto en lancha (10-15 min) o prueba una trucha al malecón',
    'reto_en': 'Take a short boat ride (10-15 min) or try a trout at the waterfront',
    'puntos': 15,
  },
  // ── VIVE EL POBLADO ──
  'El Garabato': {
    'emoji': '📸',
    'reto_es': 'Toma una foto panorámica desde la ladera de El Garabato hacia el valle',
    'reto_en': 'Take a panoramic photo from the El Garabato hillside toward the valley',
    'puntos': 10,
  },
  'UVA Ilusión Verde': {
    'emoji': '📚',
    'reto_es': 'Entra a la UVA y pregunta qué taller o evento tienen esta semana',
    'reto_en': 'Enter the UVA and ask what workshop or event they have this week',
    'puntos': 10,
  },
  'Mercados Campesinos Parque Lineal La Presidenta': {
    'emoji': '🍊',
    'reto_es': 'Compra una fruta exótica que no conozcas y pruébala en el mercado',
    'reto_en': 'Buy an exotic fruit you don\'t recognize and try it at the market',
    'puntos': 10,
  },
  'Manila y Casa de los Vasco': {
    'emoji': '🎨',
    'reto_es': 'Encuentra un taller del Distrito Creativo Perpetuo Socorro y habla con un artista local',
    'reto_en': 'Find a Perpetuo Socorro Creative District workshop and talk to a local artist',
    'puntos': 15,
  },
  'Parque La Bailarina': {
    'emoji': '💃',
    'reto_es': 'Encuentra la escultura de La Bailarina y tómate una foto imitando la pose',
    'reto_en': 'Find La Bailarina sculpture and take a photo imitating the pose',
    'puntos': 10,
  },
};

/// Trivia por sitio — pregunta con 3 opciones (+10 pts si acierta)
const Map<String, Map<String, dynamic>> kTriviasPorSitio = {
  'Biblioteca de San Javier': {
    'pregunta_es': '¿En qué año se inauguró la biblioteca España (Santo Domingo), parte del mismo proyecto de parques biblioteca?',
    'pregunta_en': 'What year was Biblioteca España inaugurated (Santo Domingo), part of the same park-library project?',
    'opciones_es': ['2005', '2007', '2010'],
    'opciones_en': ['2005', '2007', '2010'],
    'correcta': 1, // índice 0-2
    'puntos': 10,
  },
  'Ciudadela de la 4° Revolución': {
    'pregunta_es': '¿Qué premio internacional ganó Medellín en 2013 que reconoció la transformación de Comuna 13?',
    'pregunta_en': 'What international award did Medellín win in 2013 recognizing the Comuna 13 transformation?',
    'opciones_es': ['Ciudad más ecológica', 'Ciudad más innovadora del mundo', 'Mejor destino turístico'],
    'opciones_en': ['Most eco-friendly city', 'Most innovative city in the world', 'Best tourist destination'],
    'correcta': 1,
    'puntos': 10,
  },
  'Escaleras electricas': {
    'pregunta_es': '¿Cuántos metros de desnivel suben las escaleras eléctricas en total?',
    'pregunta_en': 'How many meters of elevation do the escalators climb in total?',
    'opciones_es': ['150 metros', '384 metros', '520 metros'],
    'opciones_en': ['150 meters', '384 meters', '520 meters'],
    'correcta': 1,
    'puntos': 10,
  },
  // ── RUTA MEMORIA Y REFLEXIÓN ──
  'La Catedral (Envigado)': {
    'pregunta_es': '¿En qué año fue demolida la estructura original de La Catedral?',
    'pregunta_en': 'In what year was the original La Catedral structure demolished?',
    'opciones_es': ['1989', '1992', '1995'],
    'opciones_en': ['1989', '1992', '1995'],
    'correcta': 1,
    'puntos': 10,
  },
  // ── RUTA PATRIMONIAL DEL CENTRO ──
  'Edificio Coltejer': {
    'pregunta_es': '¿Cuánto mide de altura el edificio Coltejer?',
    'pregunta_en': 'How tall is the Coltejer building?',
    'opciones_es': ['150 metros', '175 metros', '210 metros'],
    'opciones_en': ['150 meters', '175 meters', '210 meters'],
    'correcta': 1,
    'puntos': 10,
  },
  'Catedral Basílica Metropolitana': {
    'pregunta_es': '¿Cuántos ladrillos se usaron para construir la Catedral Metropolitana?',
    'pregunta_en': 'How many bricks were used to build the Metropolitan Cathedral?',
    'opciones_es': ['500.000', '1.250.000', '2.000.000'],
    'opciones_en': ['500,000', '1,250,000', '2,000,000'],
    'correcta': 1,
    'puntos': 15,
  },
  'Plaza Botero': {
    'pregunta_es': '¿Cuántas esculturas donó Fernando Botero a Plaza Botero?',
    'pregunta_en': 'How many sculptures did Fernando Botero donate to Plaza Botero?',
    'opciones_es': ['15', '23', '31'],
    'opciones_en': ['15', '23', '31'],
    'correcta': 1,
    'puntos': 10,
  },
  // ── RUTA CENTRO REPUBLICANO ──
  'Parque de las Luces': {
    'pregunta_es': '¿Cuántas columnas de luz tiene el Parque de las Luces?',
    'pregunta_en': 'How many light columns does Parque de las Luces have?',
    'opciones_es': ['200', '300', '500'],
    'opciones_en': ['200', '300', '500'],
    'correcta': 1,
    'puntos': 10,
  },
  'Museo Casa de la Memoria': {
    'pregunta_es': '¿En qué año fue inaugurado el Museo Casa de la Memoria?',
    'pregunta_en': 'In what year was Museo Casa de la Memoria inaugurated?',
    'opciones_es': ['2008', '2012', '2016'],
    'opciones_en': ['2008', '2012', '2016'],
    'correcta': 1,
    'puntos': 10,
  },
  // ── RUTA VERDE DEL NORTE ──
  'Jardín Botánico Joaquín Antonio Uribe': {
    'pregunta_es': '¿Cuántas especies de plantas alberga el Jardín Botánico?',
    'pregunta_en': 'How many plant species does the Botanical Garden host?',
    'opciones_es': ['2.000+', '4.500+', '7.000+'],
    'opciones_en': ['2,000+', '4,500+', '7,000+'],
    'correcta': 1,
    'puntos': 10,
  },
  'Planetario de Medellín': {
    'pregunta_es': '¿Cuántos metros de diámetro tiene el domo del Planetario?',
    'pregunta_en': 'What is the diameter of the Planetarium dome?',
    'opciones_es': ['12 metros', '17 metros', '25 metros'],
    'opciones_en': ['12 meters', '17 meters', '25 meters'],
    'correcta': 1,
    'puntos': 10,
  },
  // ── RUTA METROCABLE & ARVÍ ──
  'Metrocable Línea K': {
    'pregunta_es': '¿Cuántas personas transporta el metrocable al día?',
    'pregunta_en': 'How many people does the metrocable carry per day?',
    'opciones_es': ['10.000', '30.000', '60.000'],
    'opciones_en': ['10,000', '30,000', '60,000'],
    'correcta': 1,
    'puntos': 10,
  },
  'Parque Arví (entrada)': {
    'pregunta_es': '¿A qué altura sobre el nivel del mar está Parque Arví?',
    'pregunta_en': 'What is the altitude of Parque Arví above sea level?',
    'opciones_es': ['1.800 m', '2.400 m', '3.100 m'],
    'opciones_en': ['1,800 m', '2,400 m', '3,100 m'],
    'correcta': 1,
    'puntos': 10,
  },
  'Estadio Atanasio Girardot': {
    'pregunta_es': '¿Cuál es la capacidad actual del estadio Atanasio Girardot?',
    'pregunta_en': 'What is the current capacity of the Atanasio Girardot stadium?',
    'opciones_es': ['35.000', '45.943', '60.000'],
    'opciones_en': ['35,000', '45,943', '60,000'],
    'correcta': 1,
    'puntos': 10,
  },
  // ── RUTA MIRADORES ──
  'Cerro El Picacho (fachada)': {
    'pregunta_es': '¿Cuánto mide el Cerro El Picacho sobre el nivel del mar?',
    'pregunta_en': 'How tall is Cerro El Picacho above sea level?',
    'opciones_es': ['2.500 m', '2.981 m', '3.500 m'],
    'opciones_en': ['2,500 m', '2,981 m', '3,500 m'],
    'correcta': 1,
    'puntos': 10,
  },
  // ── RUTA DEL ORIGEN PAISA A LA MODERNA ──
  'Parques del Río Medellín': {
    'pregunta_es': '¿Cuántos kilómetros del río Medellín fueron recuperados en Parques del Río?',
    'pregunta_en': 'How many kilometers of the Medellín river were recovered in Parques del Río?',
    'opciones_es': ['10 km', '20 km', '35 km'],
    'opciones_en': ['10 km', '20 km', '35 km'],
    'correcta': 1,
    'puntos': 10,
  },
  // ── RUTA TRANVÍA CULTURAL ──
  'Tranvía de Ayacucho (recorrido)': {
    'pregunta_es': '¿En qué año se inauguró el tranvía moderno de Ayacucho?',
    'pregunta_en': 'What year did the modern Ayacucho tram open?',
    'opciones_es': ['2010', '2015', '2018'],
    'opciones_en': ['2010', '2015', '2018'],
    'correcta': 1,
    'puntos': 10,
  },
  // ── RUTA GUATAPÉ & LA PIEDRA ──
  'Peñol (pueblo)': {
    'pregunta_es': '¿En qué año se sumergió el pueblo original de El Peñol?',
    'pregunta_en': 'In what year was the original El Peñol town submerged?',
    'opciones_es': ['1965', '1978', '1985'],
    'opciones_en': ['1965', '1978', '1985'],
    'correcta': 1,
    'puntos': 10,
  },
  'Piedra del Peñol (740 escalones)': {
    'pregunta_es': '¿Cuántos escalones hay que subir para llegar a la cima de La Piedra?',
    'pregunta_en': 'How many steps must you climb to reach the top of La Piedra?',
    'opciones_es': ['540', '740', '900'],
    'opciones_en': ['540', '740', '900'],
    'correcta': 1,
    'puntos': 10,
  },
  'Malecón de Guatapé': {
    'pregunta_es': '¿Aproximadamente cuántas islas tiene el embalse de Guatapé?',
    'pregunta_en': 'Approximately how many islands does the Guatapé reservoir have?',
    'opciones_es': ['500', '1.200', '2.200+'],
    'opciones_en': ['500', '1,200', '2,200+'],
    'correcta': 2,
    'puntos': 15,
  },
};

/// Tips sensoriales por sitio — invitación a vivir el lugar
const Map<String, Map<String, String>> kTipsSensorialesPorSitio = {
  'Estación San Javier (Metro)': {
    'emoji': '👂',
    'es': 'Detente un momento al salir de la estación. Escucha los vendedores, las motos, el hip-hop de fondo — ese es el sonido de Comuna 13.',
    'en': 'Pause as you exit the station. Listen to the vendors, motorcycles, the background hip-hop — that is the sound of Comuna 13.',
  },
  'Parque de la paz': {
    'emoji': '🌬️',
    'es': 'Siéntate 2 minutos en una banca. Observa a los niños jugando. Este silencio también cuenta la historia.',
    'en': 'Sit for 2 minutes on a bench. Watch the kids play. This silence also tells the story.',
  },
  'Murales Hip Hop': {
    'emoji': '🎵',
    'es': 'Si escuchas música, quédate. En Comuna 13 siempre hay un freestyle improvisado — es parte de la experiencia.',
    'en': 'If you hear music, stay. In Comuna 13 there is always an improvised freestyle — it is part of the experience.',
  },
  'Escaleras electricas': {
    'emoji': '🌄',
    'es': 'Sube el último tramo despacio y mira hacia abajo. La ciudad aparece entera. Respira ese momento.',
    'en': 'Climb the last section slowly and look down. The whole city appears. Breathe that moment in.',
  },
  // ── RUTA MEMORIA Y REFLEXIÓN ──
  'Parque Memorial Inflexión': {
    'emoji': '🕊️',
    'es': 'Detente frente al muro y respira 3 veces. Este silencio es parte del monumento.',
    'en': 'Stop in front of the wall and breathe 3 times. This silence is part of the monument.',
  },
  'Cementerio Jardines Montesacro': {
    'emoji': '🌿',
    'es': 'Observa cómo la luz cambia entre los árboles. Muchos vienen aquí solo a caminar en paz.',
    'en': 'Watch how the light shifts between the trees. Many come here just to walk in peace.',
  },
  // ── RUTA PATRIMONIAL DEL CENTRO ──
  'Parque Berrío': {
    'emoji': '👂',
    'es': 'Siéntate 2 minutos. Escucha el murmullo del centro — vendedores, pájaros, conversaciones. Así suena Medellín.',
    'en': 'Sit for 2 minutes. Listen to the downtown murmur — vendors, birds, conversations. This is how Medellín sounds.',
  },
  'Pasaje Junín': {
    'emoji': '🚶',
    'es': 'Camina despacio. Observa a la gente sentada en los cafés — están "juniniando", el deporte nacional paisa.',
    'en': 'Walk slowly. Watch people sitting at cafés — they are "juniniando", the paisa national sport.',
  },
  'Plaza Botero': {
    'emoji': '🎨',
    'es': 'Toca una escultura. Sí — está permitido. Sentir el bronce caliente es parte de la experiencia.',
    'en': 'Touch a sculpture. Yes — it is allowed. Feeling the warm bronze is part of the experience.',
  },
  // ── RUTA CENTRO REPUBLICANO ──
  'Parque de las Luces': {
    'emoji': '💡',
    'es': 'Ven al mediodía o después de las 6pm — las columnas de luz cambian la atmósfera completamente.',
    'en': 'Come at noon or after 6pm — the light columns completely change the atmosphere.',
  },
  'Parque San Antonio': {
    'emoji': '🕊️',
    'es': 'Observa ambas esculturas de Botero — la intacta y la dañada. Están así a propósito, como memoria.',
    'en': 'Observe both Botero sculptures — intact and damaged. They are this way on purpose, as memory.',
  },
  // ── RUTA VERDE DEL NORTE ──
  'Jardín Botánico Joaquín Antonio Uribe': {
    'emoji': '🌬️',
    'es': 'Huele el aire bajo los árboles. Es uno de los pocos lugares de la ciudad donde respiras solo naturaleza.',
    'en': 'Smell the air under the trees. One of the few places in the city where you breathe pure nature.',
  },
  'Orquideorama': {
    'emoji': '👁️',
    'es': 'Mira hacia arriba. El techo de guadua con orquídeas colgantes es una obra arquitectónica única.',
    'en': 'Look up. The guadua bamboo ceiling with hanging orchids is a unique architectural piece.',
  },
  // ── RUTA METROCABLE & ARVÍ ──
  'Metrocable Línea K': {
    'emoji': '🌆',
    'es': 'Mira por la ventana sin tomar foto. Los barrios populares se despliegan como una alfombra de tejas rojas.',
    'en': 'Look out the window without taking a photo. The popular neighborhoods unfold like a red-tile carpet.',
  },
  'Parque Arví (entrada)': {
    'emoji': '🌲',
    'es': 'Detente en el primer sendero. El aire cambia — es bosque nublado a 2.400 metros.',
    'en': 'Stop at the first trail. The air changes — this is cloud forest at 2,400 meters.',
  },
  // ── Sitios compartidos (Poblado / Laureles) ──
  'Parque Lleras': {
    'emoji': '🌆',
    'es': 'Siéntate en una banca y observa el contraste — el parque tranquilo de día, eléctrico de noche.',
    'en': 'Sit on a bench and feel the contrast — calm park by day, electric by night.',
  },
  'Primer Parque de Laureles': {
    'emoji': '☕',
    'es': 'Pide un tinto en un kiosco del parque y siéntate. Observa a los abuelos jugando dominó.',
    'en': 'Order a tinto at a park kiosk and sit. Watch the grandfathers playing dominoes.',
  },
  'Segundo Parque de Laureles': {
    'emoji': '🌇',
    'es': 'Ven al atardecer — la luz entre los árboles y la gente caminando es el alma de Laureles.',
    'en': 'Come at sunset — the light through the trees and people walking is the soul of Laureles.',
  },
  // ── RUTA MIRADORES ──
  'Cerro Nutibara': {
    'emoji': '👁️',
    'es': 'Gira 360° despacio desde la cima. Cada lado cuenta una historia diferente de la ciudad.',
    'en': 'Spin 360° slowly from the top. Each side tells a different story of the city.',
  },
  'Cerro de las Tres Cruces': {
    'emoji': '💨',
    'es': 'Cuando llegues arriba, siéntate 5 minutos sin móvil. La ciudad se ve distinta en silencio.',
    'en': 'When you reach the top, sit 5 minutes without your phone. The city looks different in silence.',
  },
  // ── RUTA CULTURAL NOCTURNA ──
  'Teatro Pablo Tobón Uribe': {
    'emoji': '🎭',
    'es': 'Si puedes, entra aunque no haya función. El silencio del teatro vacío tiene su propia magia.',
    'en': 'If you can, enter even without a show. The silence of an empty theater has its own magic.',
  },
  'Quebrada La Presidenta (sendero)': {
    'emoji': '💧',
    'es': 'Detente y escucha. El agua de la quebrada es el único sonido natural del centro de El Poblado.',
    'en': 'Stop and listen. The stream water is the only natural sound in central El Poblado.',
  },
  'El Castillo Museo y Jardines': {
    'emoji': '🌹',
    'es': 'Camina los jardines antes de entrar al museo. Cada rincón fue diseñado para contemplar.',
    'en': 'Walk the gardens before entering the museum. Every corner was designed for contemplation.',
  },
  'Museo de Arte Moderno de Medellín (MAMM)': {
    'emoji': '🏭',
    'es': 'Observa las vigas de metal originales de la fábrica — son parte de la obra arquitectónica.',
    'en': 'Look at the original metal beams from the factory — they are part of the architectural piece.',
  },
  'Mercado del Río': {
    'emoji': '👃',
    'es': 'Camina primero sin pedir nada. Los aromas te van a guiar a tu elección final.',
    'en': 'Walk first without ordering. The aromas will guide you to your final choice.',
  },
  // ── RUTA DEL ORIGEN PAISA A LA MODERNA ──
  'Pueblito Paisa (inicio ruta)': {
    'emoji': '📻',
    'es': 'Si escuchas música paisa de fondo, detente. Es parte de la ambientación y vale la pena grabarla.',
    'en': 'If you hear paisa music in the background, stop. It is part of the atmosphere and worth recording.',
  },
  'Parque de los Pies Descalzos': {
    'emoji': '🦶',
    'es': 'Quítate los zapatos. El diseño del parque solo tiene sentido si lo sientes con los pies.',
    'en': 'Take off your shoes. The park design only makes sense if you feel it with your feet.',
  },
  // ── RUTA TRANVÍA CULTURAL ──
  'Tranvía de Ayacucho (recorrido)': {
    'emoji': '👂',
    'es': 'Escucha el sonido del tranvía sobre los rieles. Es un sonido que Medellín había perdido por 60 años.',
    'en': 'Listen to the tram over the rails. A sound that Medellín had lost for 60 years.',
  },
  'Placita de Flórez': {
    'emoji': '👃',
    'es': 'Huele las flores y las frutas. El mercado es una explosión sensorial que cuenta la cultura paisa.',
    'en': 'Smell the flowers and fruits. The market is a sensory explosion that tells paisa culture.',
  },
  // ── RUTA GUATAPÉ & LA PIEDRA ──
  'Mirador El Alto del Chocho': {
    'emoji': '🌬️',
    'es': 'Respira profundo — el aire cambia al bajar del valle. Aquí empieza tu conexión con el paisaje del oriente antioqueño.',
    'en': 'Breathe deeply — the air changes as you leave the valley. This is where your connection with eastern Antioquia landscape begins.',
  },
  'Peñol (pueblo)': {
    'emoji': '👂',
    'es': 'Detente un momento en la plaza. Escucha a los ancianos que aún hablan del "viejo Peñol" — guardan una memoria colectiva única.',
    'en': 'Pause for a moment in the square. Listen to the elders who still speak of the "old Peñol" — they hold a unique collective memory.',
  },
  'Réplica Viejo Peñol': {
    'emoji': '💭',
    'es': 'Camina despacio. Imagina cómo era vivir en un pueblo que sabía que iba a desaparecer. Cada detalle de la réplica fue recreado con amor.',
    'en': 'Walk slowly. Imagine what it was like to live in a town that knew it would disappear. Every detail of the replica was recreated with love.',
  },
  'Piedra del Peñol (740 escalones)': {
    'emoji': '👁️',
    'es': 'En la cima, tómate 3 minutos en silencio. Gira 360°. Esta es una de las mejores vistas de Colombia — ningún video le hace justicia.',
    'en': 'At the top, take 3 minutes in silence. Spin 360°. This is one of the best views in Colombia — no video does it justice.',
  },
  'Parque Principal de Guatapé': {
    'emoji': '☕',
    'es': 'Pide un tinto en alguno de los cafés del parque y siéntate 10 minutos. Ver pasar la vida paisa-turística es parte del viaje.',
    'en': 'Order a tinto at one of the park cafés and sit for 10 minutes. Watching paisa-tourist life go by is part of the journey.',
  },
  'Plazoleta de los Zócalos': {
    'emoji': '🎨',
    'es': 'Acércate a un zócalo y tócalo — la pintura tiene relieve. Observa de cerca los detalles: cada figura fue hecha a mano.',
    'en': 'Approach a zócalo and touch it — the paint has texture. Look closely at the details: every figure was made by hand.',
  },
  'Malecón de Guatapé': {
    'emoji': '🌅',
    'es': 'Si llegas al atardecer, quédate. El sol se pone detrás de las montañas y el reflejo en el embalse es un espectáculo inolvidable.',
    'en': 'If you arrive at sunset, stay. The sun sets behind the mountains and the reflection on the reservoir is an unforgettable sight.',
  },
};

/// Misiones épicas por ruta — multi-sitio (+15 pts al completar)
const Map<String, Map<String, dynamic>> kMisionesPorRuta = {
  'RUTA TRANSFORMACIÓN URBANA': {
    'nombre_es': 'Cazador de Murales',
    'nombre_en': 'Mural Hunter',
    'emoji': '🎨',
    'descripcion_es': 'Fotografía 5 murales distintos a lo largo de la ruta. No cuenten dos veces el mismo mural.',
    'descripcion_en': 'Photograph 5 different murals along the route. Do not count the same mural twice.',
    'objetivo': 5,
    'puntos': 15,
    'recompensa_es': 'Insignia especial "Cazador de Murales"',
    'recompensa_en': 'Special badge "Mural Hunter"',
  },
  'RUTA MEMORIA Y REFLEXIÓN': {
    'nombre_es': 'Testigo del Cambio',
    'nombre_en': 'Witness of Change',
    'emoji': '🕊️',
    'descripcion_es': 'Completa la ruta en un mismo día y toma al menos 3 fotos que muestren el contraste entre pasado y presente.',
    'descripcion_en': 'Complete the route in a single day and take at least 3 photos showing contrast between past and present.',
    'objetivo': 3,
    'puntos': 15,
    'recompensa_es': 'Insignia "Testigo del Cambio"',
    'recompensa_en': 'Badge "Witness of Change"',
  },
  // [eliminado] 'RUTA PATRIMONIAL DEL CENTRO': {
  // [eliminado] 'RUTA CENTRO REPUBLICANO': {
  'RUTA VERDE DEL NORTE': {
    'nombre_es': 'Guardabosque Urbano',
    'nombre_en': 'Urban Forester',
    'emoji': '🌺',
    'descripcion_es': 'Identifica y fotografía 5 especies diferentes de flora a lo largo de la ruta.',
    'descripcion_en': 'Identify and photograph 5 different flora species along the route.',
    'objetivo': 5,
    'puntos': 15,
    'recompensa_es': 'Insignia "Guardabosque Urbano"',
    'recompensa_en': 'Badge "Urban Forester"',
  },
  'RUTA DEL METROCABLE & ARVÍ': {
    'nombre_es': 'Viajero de las Alturas',
    'nombre_en': 'Heights Traveler',
    'emoji': '🚡',
    'descripcion_es': 'Recorre los 2 metrocables (K y L) y toma una foto panorámica desde cada uno.',
    'descripcion_en': 'Ride both metrocables (K and L) and take a panoramic photo from each.',
    'objetivo': 2,
    'puntos': 15,
    'recompensa_es': 'Insignia "Viajero de las Alturas"',
    'recompensa_en': 'Badge "Heights Traveler"',
  },
  'RUTA DE LOS MIRADORES': {
    'nombre_es': 'Cóndor de los Andes',
    'nombre_en': 'Andean Condor',
    'emoji': '🦅',
    'descripcion_es': 'Toma una foto panorámica desde cada uno de los 5 miradores de la ruta.',
    'descripcion_en': 'Take a panoramic photo from each of the 5 viewpoints on the route.',
    'objetivo': 5,
    'puntos': 15,
    'recompensa_es': 'Insignia "Cóndor de los Andes"',
    'recompensa_en': 'Badge "Andean Condor"',
  },
  // [eliminado] 'RUTA CULTURAL NOCTURNA': {
  'DEL ORIGEN PAISA A LA MEDELLÍN MODERNA': {
    'nombre_es': 'Embajador Paisa Moderno',
    'nombre_en': 'Modern Paisa Ambassador',
    'emoji': '🗺️',
    'descripcion_es': 'Toma foto en los 6 sitios mostrando la evolución de lo tradicional a lo moderno.',
    'descripcion_en': 'Photo at all 6 sites showing the evolution from traditional to modern.',
    'objetivo': 6,
    'puntos': 15,
    'recompensa_es': 'Insignia "Embajador Paisa Moderno"',
    'recompensa_en': 'Badge "Modern Paisa Ambassador"',
  },
  'TRANVÍA CULTURAL': {
    'nombre_es': 'Viajero del Tranvía',
    'nombre_en': 'Tram Traveler',
    'emoji': '🚃',
    'descripcion_es': 'Viaja en el tranvía de ida y vuelta y conversa con al menos 1 pasajero local.',
    'descripcion_en': 'Ride the tram both ways and converse with at least 1 local passenger.',
    'objetivo': 1,
    'puntos': 15,
    'recompensa_es': 'Insignia "Viajero del Tranvía"',
    'recompensa_en': 'Badge "Tram Traveler"',
  },
  'RUTA GUATAPÉ & LA PIEDRA': {
    'nombre_es': 'Conquistador del Peñol',
    'nombre_en': 'Peñol Conqueror',
    'emoji': '⛰️',
    'descripcion_es': 'Sube los 740 escalones hasta la cima de La Piedra y toma una panorámica del embalse desde arriba.',
    'descripcion_en': 'Climb all 740 steps to the top of La Piedra and take a panoramic shot of the reservoir from above.',
    'objetivo': 1,
    'puntos': 15,
    'recompensa_es': 'Insignia "Conquistador del Peñol"',
    'recompensa_en': 'Badge "Peñol Conqueror"',
  },
  'PARQUE JAIME DUQUE — CLÁSICA': {
    'nombre_es': 'El Guardián de la Memoria',
    'nombre_en': 'The Guardian of Memory',
    'emoji': '🏛️',
    'descripcion_es': 'Fotografía una réplica de monumento mundial, un animal nativo colombiano y una embarcación del Puerto Caribe — tres Colombia en una visita.',
    'descripcion_en': 'Photograph a world monument replica, a native Colombian animal, and a boat at Caribbean Port — three Colombias in one visit.',
    'objetivo': 3,
    'puntos': 360,
    'recompensa_es': 'Insignia Explorador del Parque Jaime Duque',
    'recompensa_en': 'Jaime Duque Park Explorer Badge',
  },
  'PARQUE JAIME DUQUE — FAMILIA': {
    'nombre_es': 'Wakatá el Jaguar',
    'nombre_en': 'Wakatá the Jaguar',
    'emoji': '🦁',
    'descripcion_es': 'Toca la tierra del Ecoparque, moja la mano en Puerto Caribe y ruge frente al jaguar del Bioparque — tres Colombia con el cuerpo.',
    'descripcion_en': 'Touch the Ecopark soil, dip your hand in Caribbean Port, and roar at the jaguar — three Colombias with your body.',
    'objetivo': 3,
    'puntos': 300,
    'recompensa_es': 'Insignia Explorador Pequeño Wakatá',
    'recompensa_en': 'Little Wakatá Explorer Badge',
  },
  'PARQUE JAIME DUQUE — AVENTURA FAMILIAR': {
    'nombre_es': 'El Aviador Jaime',
    'nombre_en': 'The Aviator Jaime',
    'emoji': '🎯',
    'descripcion_es': 'Completa las 12 estaciones antes del cierre — cada miembro de la familia debe liderar al menos una parada y contar un dato nuevo al resto del grupo.',
    'descripcion_en': 'Complete all 12 stations before closing — each family member must lead at least one stop and share a new fact with the group.',
    'objetivo': 12,
    'puntos': 500,
    'recompensa_es': 'Insignia Campeón Jaime Duque',
    'recompensa_en': 'Jaime Duque Champion Badge',
  },
};
