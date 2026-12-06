// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  RUTERO MDE â€” CONSTANTS & GLOBALS
//  ExtraÃ­do de main.dart (segmentaciÃ³n 4-dic-2026)
//
//  Contiene (sin dependencias circulares con main.dart):
//    â€¢ Feature flags (kSeccion*)
//    â€¢ RuteroAnalytics, TipsService, AudioManager, SesionManager, NotificationManager
//    â€¢ Constantes de ciudad (_CiudadRegistrada, kCiudadesRegistradas, detectarCiudadActual)
//    â€¢ Modo demo (kModoDemo, kModoDemoNotifier, cargarModoDemo, toggleModoDemo)
//    â€¢ InternacionalizaciÃ³n (langNotifier, t(), tExplorar, etc.)
//    â€¢ Moneda (esTurista, precioMostrado, etc.)
//    â€¢ Helpers (parseSitiosDetalle, hashtagsPorContexto, limpiarPrecioSitio, tDificultad, mesNombre)
//    â€¢ Colores (kGold, kDark, kGreen, etc.)
//    â€¢ MÃ³dulo Feria (constantes, helpers, agenda)
//    â€¢ Constantes de rutas (kCiudadZonaOverride, kZonaPorRuta, kImagenPorRuta, kInsigniaPorRuta)
//    â€¢ Wompi (kWompiPublicKey, etc.)
//
//  PENDIENTE (fase 2+):
//    â€¢ DeepLinkManager â†’ referencia RouteDetailScreen, PasaportesService, MainShell
//    â€¢ LogroPublicoScreen, PerfilPublicoScreen â†’ widgets con deps de main.dart
//    â€¢ filtrarRutasPorCiudad â†’ referencia RutasService
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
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
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const bool kSeccionPasaporte    = true;   // Chips y secciÃ³n Pasaportes
const bool kSeccionAlrededores  = true;   // Chip y secciÃ³n Alrededores
const bool kSeccionGastronomia  = false;  // Chip GastronomÃ­a â€” activar cuando contenido EN estÃ© completo
const bool kSeccionServicios    = false;  // Chip Servicios â€” activar cuando filtro categorÃ­as estÃ© validado en producciÃ³n
// kSeccionBogota eliminado â€” BogotÃ¡ activa directamente en kCiudadesRegistradas
const bool kSeccionRankings     = true;   // SecciÃ³n Rankings / Insignias visible

const String kWhatsappAlianza = '573148057983';  // Alianza Local Tours

// â”€â”€â”€ GOOGLE PLACES PHOTO â€” eliminado 21/05/2026 â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// Las fotos de referencia de sitios fueron removidas intencionalmente.
// El turista descubre la fachada por sÃ­ mismo (parte de la experiencia).
// Eliminado tambiÃ©n el costo de Google Places API.
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€


// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  RUTERO ANALYTICS â€” Wrapper centralizado de Firebase Analytics
//
//  Todos los eventos de la app pasan por aquÃ­.
//  Si en algÃºn momento se migra de Analytics a otro sistema, solo cambia
//  este archivo â€” no hay que buscar `logEvent` por todo el cÃ³digo.
//
//  Uso: RuteroAnalytics.circuitoIniciado(circuitoId: ..., nombre: ...);
//
//  REQUIERE en pubspec.yaml:
//    firebase_analytics: ^10.x.x   (mismo SDK que firebase_core ya instalado)
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class RuteroAnalytics {
  static FirebaseAnalytics get _analytics => FirebaseAnalytics.instance;

  // â”€â”€ Circuitos â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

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

  // â”€â”€ Check-in â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Check-in registrado correctamente.
  static Future<void> checkinExitoso({
    required String circuitoId,
    required String paradaId,
    required String metodo, // 'gps', 'gps_qr', 'gps_keyword', 'fallback_codigo', 'demo'
    required int paradaNumero, // posiciÃ³n en el circuito (1-based)
  }) => _log('checkin_exitoso', {
    'circuito_id': circuitoId,
    'parada_id': paradaId,
    'metodo': metodo,
    'parada_numero': paradaNumero,
  });

  /// Intento de check-in fallido (GPS lejos, cÃ³digo incorrecto, error tÃ©cnico).
  static Future<void> checkinFallido({
    required String circuitoId,
    required String paradaId,
    required String motivo, // 'distancia', 'permiso_denegado', 'gps_error', 'codigo_incorrecto', 'servicio_inactivo'
  }) => _log('checkin_fallido', {
    'circuito_id': circuitoId,
    'parada_id': paradaId,
    'motivo': motivo,
  });

  // â”€â”€ Planner IA â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Itinerario IA generado exitosamente.
  static Future<void> plannerGenerado({
    required String duracion,   // '2h', 'dÃ­a completo', etc.
    required String zona,       // zona de MedellÃ­n elegida
    required bool tieneContexto, // true si se pasÃ³ historial de rutas del usuario
    required int rutasSugeridas,
  }) => _log('planner_generado', {
    'duracion': duracion,
    'zona': zona,
    'tiene_contexto': tieneContexto ? 1 : 0,
    'rutas_sugeridas': rutasSugeridas,
  });

  // â”€â”€ NavegaciÃ³n â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Pantalla clave visitada. Usar en initState de cada pantalla principal.
  static Future<void> pantallaVista(String nombre) =>
    _analytics.logScreenView(screenName: nombre);

  // â”€â”€ Interno â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  static Future<void> _log(String event, Map<String, Object> params) async {
    try {
      await _analytics.logEvent(name: event, parameters: params);
    } catch (e) {
      // Analytics nunca debe romper el flujo principal
      debugPrint('ðŸ“Š Analytics error ($event): $e');
    }
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  TIPS SERVICE â€” reemplaza kTipsPorSitio y kTipsPorSitioEN
//  Tips cargados desde Firestore (colecciÃ³n: tips_por_sitio) con cachÃ© en memoria
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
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
      debugPrint('âœ… TipsService: \${_cache.length} tips cargados');
    } catch (e) {
      debugPrint('âš ï¸ TipsService: error cargando tips â€” \$e');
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

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  AUDIO MANAGER â€” MÃºsica Ã©pica
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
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

  /// Carga las preferencias de audio guardadas (silenciado, volÃºmenes).
  /// Se llama al iniciar la app para mantener la configuraciÃ³n del usuario
  /// incluso despuÃ©s de cerrar y reabrir la app.
  Future<void> cargarPreferencias() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _silenciado = prefs.getBool('audio_silenciado') ?? false;
      _volumenMusica = prefs.getDouble('audio_volumen_musica') ?? 0.4;
      _volumenEfectos = prefs.getDouble('audio_volumen_efectos') ?? 0.5;
    } catch (e) {
      debugPrint('âš ï¸ Error cargando preferencias audio: $e');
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
      debugPrint('âš ï¸ Error guardando preferencias audio: $e');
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
      debugPrint('ðŸ”´ Error mÃºsica: $e');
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
      debugPrint('ðŸ”´ Error celebraciÃ³n: $e');
    }
  }

  void dispose() {
    _musicaIniciada = false;
    _playerMusica.dispose();
    _playerCelebracion.dispose();
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  SESIÃ“N MANAGER â€” Persiste el contexto del usuario entre sesiones
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  Resuelve el problema: cuando el usuario cierra la app
//  por seguridad y la vuelve a abrir, debe encontrar:
//   - La misma ruta que estaba haciendo
//   - El Ãºltimo sitio que validÃ³
//   - Sus configuraciones (sonido, idioma, modo demo si es admin)
//
//  Almacenamiento: SharedPreferences (local, sobrevive a app cerrada)
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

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
      debugPrint('âš ï¸ Error cargando ruta activa: $e');
    }
  }

  /// Guarda la ruta que el usuario estÃ¡ realizando ahora.
  /// Llamar cuando el usuario abre/entra a una RouteDetailScreen.
  Future<void> setRutaActiva(String nombreRuta) async {
    _rutaActivaNombre = nombreRuta;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('sesion_ruta_activa', nombreRuta);
    } catch (e) {
      debugPrint('âš ï¸ Error guardando ruta activa: $e');
    }
  }

  /// Guarda el Ãºltimo sitio visto/validado (para retomar)
  Future<void> setUltimoSitio(int index) async {
    _ultimoSitioIndex = index;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('sesion_ultimo_sitio', index);
    } catch (e) {
      debugPrint('âš ï¸ Error guardando Ãºltimo sitio: $e');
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
      debugPrint('âš ï¸ Error limpiando ruta activa: $e');
    }
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  NOTIFICATION MANAGER â€” Notificaciones locales
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class NotificationManager {
  static final NotificationManager _instance = NotificationManager._internal();
  factory NotificationManager() => _instance;
  NotificationManager._internal();
  bool _inicializado = false;

  // Notificaciones deshabilitadas â€” flutter_local_notifications causa SIGABRT en iOS
  // Se rehabilitarÃ¡n cuando se resuelva la compatibilidad con iOS
  Future<void> inicializar() async { _inicializado = true; }
  Future<void> programarFeria() async {}
  Future<void> mostrarNotificacion(String titulo, String cuerpo, {String? payload}) async {}
  Future<void> cancelarTodas() async {}
  Future<void> bienvenidaDeVuelta() async {}
  Future<void> sitioValidado(String sitio, int numero, int total) async {}
}


// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  DEEP LINK MANAGER â€” PENDIENTE (fase 2)
//  Permanece en main.dart hasta que sus dependencias estÃ©n separadas.
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•


// â”€â”€â”€ MODO DEMO â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// Sistema dual: por defecto FALSE (GPS real para usuarios)
// Solo el admin (paulflopezp@gmail.com) puede activarlo desde Ajustes
// Esto permite alternar entre GPS real (campo) y simulado (oficina)
// sin necesidad de recompilar la app.
//
// El estado se persiste en SharedPreferences.
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const String kAdminEmail = 'paulflopezp@gmail.com';

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  SISTEMA DE DETECCIÃ“N DE CIUDAD POR GPS â€” 23/05/2026
//  Escalable: agregar ciudad nueva = agregar una lÃ­nea a kCiudadesRegistradas
//  Compatible con cualquier ciudad y paÃ­s del mundo
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

/// Ciudad registrada con identidad de marca propia
class CiudadRegistrada {
  final String ciudad;
  final String pais;
  final double lat;
  final double lng;
  final double radioKm;
  final String codigo;      // CÃ³digo de marca: MDE, BTA, CTG, etc.
  final String emoji;       // Emoji representativo de la ciudad
  final String taglineES;   // Tagline en espaÃ±ol
  final String taglineEN;   // Tagline en inglÃ©s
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
    ciudad: 'MedellÃ­n', pais: 'Colombia',
    lat: 6.2442, lng: -75.5812, radioKm: 35,
    codigo: 'MDE', emoji: 'ðŸŒ¸',
    nombreApp: 'RUTERO MDE',
    taglineES: 'La ciudad mÃ¡s hermosa del mundo ðŸŒ¸',
    taglineEN: 'The most beautiful city in the world ðŸŒ¸',
  ),

  // â”€â”€ Descomentar cuando haya rutas de Cartagena â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  // CiudadRegistrada(
  //   ciudad: 'Cartagena', pais: 'Colombia',
  //   lat: 10.3910, lng: -75.4794, radioKm: 25,
  //   codigo: 'CTG', emoji: 'ðŸŒŠ',
  //   nombreApp: 'RUTERO CTG',
  //   taglineES: 'Historia y magia en cada calle amurallada ðŸŒŠ',
  //   taglineEN: 'History and magic in every cobblestone street ðŸŒŠ',
  // ),


  // â”€â”€ Arquitectura multi-ciudad: cada ciudad activa aquÃ­ se detecta por GPS â”€â”€
  // Al activar una ciudad, sus rutas se filtran automÃ¡ticamente por ciudad/depto/paÃ­s.
  // CategorÃ­as por ciudad: Urbana Â· Alrededores Â· Temporada (Feria, festivales).

  // â”€â”€ BogotÃ¡ â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  CiudadRegistrada(
    ciudad: 'BogotÃ¡', pais: 'Colombia',
    lat: 4.7110, lng: -74.0721, radioKm: 35,
    codigo: 'BTA', emoji: 'ðŸ”ï¸',
    nombreApp: 'RUTERO BTA',
    taglineES: 'La ciudad que nunca deja de sorprender ðŸ”ï¸',
    taglineEN: 'The city that never stops surprising ðŸ”ï¸',
  ),

  // â”€â”€ PopayÃ¡n â€” activar cuando haya rutas â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  // CiudadRegistrada(
  //   ciudad: 'PopayÃ¡n', pais: 'Colombia',
  //   lat: 2.4448, lng: -76.6147, radioKm: 20,
  //   codigo: 'PPN', emoji: 'ðŸ›ï¸',
  //   nombreApp: 'RUTERO PPN',
  //   taglineES: 'La ciudad blanca de Colombia ðŸ›ï¸',
  //   taglineEN: 'Colombia\'s white city ðŸ›ï¸',
  // ),

  // â”€â”€ Otras ciudades futuras â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  // CiudadRegistrada(ciudad: 'Cali',  pais: 'Colombia', lat: 3.4516,   lng: -76.5320, radioKm: 30, codigo: 'CLO', emoji: 'ðŸ’ƒ', nombreApp: 'RUTERO CLO', taglineES: 'La capital mundial de la salsa ðŸ’ƒ', taglineEN: 'The world capital of salsa ðŸ’ƒ'),
  // CiudadRegistrada(ciudad: 'Lima',  pais: 'PerÃº',     lat: -12.0464, lng: -77.0428, radioKm: 45, codigo: 'LIM', emoji: 'ðŸ¦™', nombreApp: 'RUTERO LIM', taglineES: 'La ciudad del sabor y la historia ðŸ¦™', taglineEN: 'The city of flavor and history ðŸ¦™'),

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
/// Nunca lanza excepciÃ³n â€” devuelve [] en caso de error.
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

/// Normaliza texto para comparaciÃ³n: minÃºsculas + sin tildes bÃ¡sicas.
/// 'MedellÃ­n' â†’ 'medellin', 'BogotÃ¡' â†’ 'bogota'. Evita falsos negativos por codificaciÃ³n.
String normCiudad(String s) => s
    .toLowerCase()
    .replaceAll('Ã¡', 'a').replaceAll('Ã©', 'e').replaceAll('Ã­', 'i')
    .replaceAll('Ã³', 'o').replaceAll('Ãº', 'u').replaceAll('Ã¼', 'u')
    .replaceAll('Ã±', 'n').trim();


// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  filtrarRutasPorCiudad â€” PENDIENTE (fase 2)
//  Referencia RutasService() que estÃ¡ en main.dart.
//  Mover aquÃ­ cuando RutasService estÃ© en su propio archivo.
//  CÃ³digo original en main.dart lÃ­neas 921-981.
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  WOMPI â€” ConfiguraciÃ³n de pagos
//  SANDBOX: usar pub_test / prv_test
//  PRODUCCIÃ“N: reemplazar por pub_prod / prv_prod (post-SAS)
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const String kWompiPublicKey    = 'pub_test_UnyOl6w87wzskFp8bCBzfkzoA1LBzSj9';
const String kWompiPrivateKey   = 'prv_test_SPZ5nxVxkZNvdsRy3SA7ofNwmlp4JGrQ';
const String kWompiEventsKey    = 'test_events_KhivCjIs9YxKyz4mXJuypWLCqR8EGPfC';
const String kWompiIntegrityKey = 'test_integrity_Vn4Ks0g9rAEWi5MXga5BUTtBut16gX5Z';
const String kWompiRedirectUrl = 'https://rutero-mde.web.app/pago-exitoso';
const bool   kWompiSandbox     = true; // â† cambiar a false en producciÃ³n

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  ðŸš€ MODO LANZAMIENTO â€” PerÃ­odo de prueba gratuita BETA
//  true  â†’ TODAS las rutas gratis para todos los usuarios
//  false â†’ Comportamiento normal de pagos
//  Activado: 30 de mayo de 2026 â€” Programa CrÃ©ame
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const bool kModoLanzamiento = true;

// ðŸš« WOMPI DESHABILITADO â€” VersiÃ³n beta gratuita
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
    debugPrint('âš ï¸ Error cargando modo demo: $e');
  }
}

/// Alterna el modo demo y lo guarda en SharedPreferences
Future<void> toggleModoDemo() async {
  try {
    kModoDemoNotifier.value = !kModoDemoNotifier.value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('modo_demo_admin', kModoDemoNotifier.value);
  } catch (e) {
    debugPrint('âš ï¸ Error guardando modo demo: $e');
  }
}
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  INTERNACIONALIZACIÃ“N â€” ES / EN
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

// Idioma global â€” ValueNotifier para que los widgets se reconstruyan
final ValueNotifier<String> langNotifier = ValueNotifier<String>('es');
final ValueNotifier<int> tabNotifier = ValueNotifier<int>(0); // NavegaciÃ³n global â€” 0 = Mapa como tab inicial

Future<void> cargarIdiomaGuardado() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString('app_lang') ?? 'es';
    langNotifier.value = lang;
  } catch (e) {
    debugPrint('âš ï¸ Error cargando idioma: \$e');
  }
}
String get kLang => langNotifier.value;
void setLang(String lang) {
  langNotifier.value = lang;
  SharedPreferences.getInstance().then((prefs) => prefs.setString('app_lang', lang));
}
String t(String es, String en) => kLang == 'en' ? en : es;

/// Hashtags por circuito / ruta â€” para los textos de compartir en redes sociales.
/// Los hashtags NO van en la imagen (marca de agua), solo en el texto compartido.
/// [contexto] puede ser nombre del circuito, ruta o sitio â€” se hace lowercase para match.
String hashtagsPorContexto(String contexto, {String restaurante = '', String barrio = ''}) {
  final ctx = contexto.toLowerCase();

  // â”€â”€ Batalla de Sushi MDE â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  if (ctx.contains('sushi') || ctx.contains('batalla')) {
    final tags = ['#SushiMDE', '#BatallaDeSushiMDE', '#RuteroMDE', '#GastronomÃ­aMDE'];
    if (barrio.isNotEmpty) tags.add('#${barrio.replaceAll(' ', '')}');
    if (restaurante.isNotEmpty) tags.add('#${restaurante.replaceAll(' ', '').replaceAll('\'', '')}');
    return tags.join(' ');
  }

  // â”€â”€ Go Rock Nea â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  if (ctx.contains('rock') || ctx.contains('nea') || ctx.contains('epicentro')) {
    return '#GoRockNea #CircuitoRockMDE #RuteroMDE #RockMedellÃ­n #MÃºsicaMDE';
  }

  // â”€â”€ Circuito de la Pola / cerveza â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  if (ctx.contains('pola') || ctx.contains('cerveza') || ctx.contains('craft') || ctx.contains('birra')) {
    return '#CircuitoPola #CervezaMDE #CraftBeerMedellÃ­n #RuteroMDE #PolaConAmigos';
  }

  // â”€â”€ Feria de las Flores â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  if (ctx.contains('flores') || ctx.contains('feria') || ctx.contains('silletero')) {
    return '#FeriaDeFlores #FeriaFlores2026 #MedellÃ­n #RuteroMDE #Silleteros';
  }

  // â”€â”€ Rutas del patrimonio / cultura / historia â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  if (ctx.contains('patrimonio') || ctx.contains('historia') || ctx.contains('cultura') || ctx.contains('memoria')) {
    return '#PatrimonioMedellÃ­n #CulturaMDE #RuteroMDE #TurismoMedellÃ­n #MedellÃ­n';
  }

  // â”€â”€ Rutas de naturaleza / ecoturismo â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  if (ctx.contains('natur') || ctx.contains('eco') || ctx.contains('parque') || ctx.contains('cerro')) {
    return '#EcoturismoMDE #NaturalezaMedellÃ­n #RuteroMDE #MedellÃ­n #TurismoSostenible';
  }

  // â”€â”€ Rutas de arte / grafiti / cultura urbana â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  if (ctx.contains('arte') || ctx.contains('grafiti') || ctx.contains('urban') || ctx.contains('street')) {
    return '#ArteMedellÃ­n #GrafitiMDE #CulturaUrbana #RuteroMDE #MedellÃ­n';
  }

  // â”€â”€ Rutas gastronÃ³micas genÃ©ricas â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  if (ctx.contains('gastro') || ctx.contains('comida') || ctx.contains('sabor') || ctx.contains('culinari')) {
    return '#GastronomÃ­aMDE #ComidaMedellÃ­n #RuteroMDE #SaborMDE #MedellÃ­n';
  }

  // â”€â”€ Default genÃ©rico Rutero MDE â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  return '#RuteroMDE #MedellÃ­n #TurismoMedellÃ­n #DescubreMedellÃ­n';
}

/// Elimina precios individuales de descripciones de sitios
/// Ej: "Desayuno paisa Â· $60.000" â†’ "Desayuno paisa"
/// Aplica a descripciones de sitiosDetalle para no asustar al turista con precios
String limpiarPrecioSitio(String texto) {
  // Eliminar patrones de precio: $60.000, $60,000, COP 60000, 60.000 COP, etc.
  return texto
      .replaceAll(RegExp(r'\s*Â·?\s*\\\$[\d\.,]+'), '')
      .replaceAll(RegExp(r'\s*Â·?\s*\$[\d\.,]+\s*(COP|pesos)?'), '')
      .replaceAll(RegExp(r'\s*Â·?\s*COP\s*[\d\.,]+'), '')
      .replaceAll(RegExp(r'\s*Â·?\s*[\d]{2,3}[\.,][\d]{3}\s*(COP|pesos)?'), '')
      .trim();
}

// _textoConWhoosh eliminado â€” definida en main.dart

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  MONEDA â€” COP para Colombia, USD para el resto
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// DetecciÃ³n automÃ¡tica por locale del dispositivo.
// Se puede sobreescribir manualmente desde el perfil.
// null = auto-detectar, 'COP' = forzar pesos, 'USD' = forzar dÃ³lares
final ValueNotifier<String?> monedaOverride = ValueNotifier<String?>(null);

// Tasa de conversiÃ³n (se puede actualizar en Firestore sin re-compilar)
const double kTasaCopUsd = 4000.0; // 1 USD = 4.000 COP aprox
const double kMultiplicadorTurista = 1.8; // precio turista = precio local Ã— 1.8

bool get esTurista {
  if (monedaOverride.value == 'COP') return false;
  if (monedaOverride.value == 'USD') return true;
  // Auto-detecciÃ³n: si el paÃ­s del celular NO es CO â†’ turista
  final country = WidgetsBinding.instance.platformDispatcher.locale.countryCode;
  return country != 'CO';
}

String get monedaActiva => esTurista ? 'USD' : 'COP';

// Convierte un precio string tipo "$19.900" al formato correcto segÃºn moneda
String precioMostrado(dynamic precioOriginal) {
  if (precioOriginal == null) return '';
  final String s = precioOriginal.toString();
  // Extrae el nÃºmero del string (ej: "$19.900" â†’ 19900)
  final cleaned = s.replaceAll(RegExp(r'[^0-9]'), '');
  if (cleaned.isEmpty) return s;
  final int copValue = int.tryParse(cleaned) ?? 0;
  if (copValue == 0) return s;

  if (!esTurista) {
    // Local â†’ mostrar tal cual con formato COP
    return '\$${_formatCop(copValue)}';
  }
  // Turista â†’ aplicar multiplicador y convertir a USD
  final double usdValue = (copValue * kMultiplicadorTurista) / kTasaCopUsd;
  return '\$${_formatUsd(usdValue)} USD';
}

String _formatCop(int value) {
  // 19900 â†’ "19.900"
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

// â”€â”€ UI General â”€â”€
String get tExplorar        => t('Explorar', 'Explore');
String get tMapa            => t('Mapa', 'Map');
String get tLogros          => t('Logros', 'Achievements');
String get tPerfil          => t('Perfil', 'Profile');
String get tCerrarSesion    => t('Cerrar sesiÃ³n', 'Sign out');
String get tIngresar        => t('INGRESAR', 'SIGN IN');
String get tRegistrarse     => t('REGISTRARSE', 'SIGN UP');
String get tContinuarGoogle => t('Continuar con Google', 'Continue with Google');
String get tCorreo          => t('Correo electrÃ³nico', 'Email');
String get tContrasena      => t('ContraseÃ±a', 'Password');
String get tNombre          => t('Nombre', 'Name');
String get tYaTienesCuenta  => t('Â¿Ya tienes cuenta?', 'Already have an account?');
String get tNoTienesCuenta  => t(t('Â¿No tienes cuenta?',"Don't have an account?"), "Don't have an account?");

// â”€â”€ Home â”€â”€
String get tRutasDisponibles => t('Rutas disponibles', 'Available routes');
String get tTodasLasRutas    => t('Todas', 'All');
String get tCiudad           => t('Ciudad', 'City');
String get tAlrededores      => t('Alrededores', 'Surroundings');
String get tTemporada        => t('Temporada', 'Season');
String get tComidaUrbana     => t('Comida Urbana', 'Street Food');
String get tSitios           => t('sitios', 'spots');
String get tComprar          => t('COMPRAR', 'BUY');
String get tComenzar         => t('COMENZAR', 'START');
String get tFacil            => t('FÃCIL', 'EASY');
String get tMedio            => t('MEDIO', 'MEDIUM');
String get tDificil          => t('DIFÃCIL', 'HARD');
String get tContinuar        => t('Continuar', 'Continue');

// â”€â”€ Mapa â”€â”€
String get tMapaRutero       => t('MAPA RUTERO', 'RUTERO MAP');
String get tMedellin         => t('MedellÃ­n', 'MedellÃ­n');
String get tSitiosTotales    => t('Sitios totales', 'Total spots');
String get tVisitados        => t('Visitados', 'Visited');
String get tRutas            => t('Rutas', 'Routes');

// â”€â”€ Detalle ruta â”€â”€
String get tSitioN           => t('Sitio', 'Spot');
String get tDe               => t('de', 'of');
String get tVisitado         => t(t('âœ… Visitado','âœ… Visited'), 'âœ… Visited');
String get tPendiente        => t(t('ðŸ“ Siguiente destino','ðŸ“ Next stop'), 'ðŸ“ Next stop');
String get tBloqueado        => t('Bloqueado', 'Locked');
String get tIrA              => t('ðŸ“  IR A:', 'ðŸ“  GO TO:');
String get tCompletoMensaje  => t('Â¡Ruta completada!', 'Route completed!');
String get tComoLlegar       => t(t('CÃ“MO LLEGAR','HOW TO GET THERE'), 'HOW TO GET THERE');
String get tTransporte       => t(t('Transporte sugerido','Suggested transport'), 'Suggested transport');
String get tValidarVisita    => t('VALIDAR MI VISITA ðŸ“¸', 'VALIDATE MY VISIT ðŸ“¸');
String get tDentroDelRango   => t('âœ… EstÃ¡s en el lugar', "âœ… You're at the spot");
String get tFueraDelRango    => t('ðŸ“ DirÃ­gete al sitio', 'ðŸ“ Head to the spot');

// â”€â”€ Compra â”€â”€
String get tCompraRuta       => t('COMPRAR RUTA', 'BUY ROUTE');
String get tMetodoPago       => t('Elige tu mÃ©todo de pago', 'Choose payment method');
String get tConfirmar        => t('CONFIRMAR COMPRA', 'CONFIRM PURCHASE');
String get tComprando        => t('Procesando...', 'Processing...');
String get tCompraExitosa    => t('Â¡Compra exitosa!', 'Purchase successful!');

// â”€â”€ Premio â”€â”€
String get tPremio           => t('Â¡PREMIO DESBLOQUEADO!', 'REWARD UNLOCKED!');
String get tCanjear          => t('CANJEAR PREMIO', 'REDEEM REWARD');
String get tMisPremios       => t('Mis Insignias', 'My Badges');
String get tPremioUsado      => t('Ya canjeado', 'Already redeemed');
String get tPremioActivo     => t('Activo', 'Active');

// â”€â”€ Perfil â”€â”€
String get tMiPerfil         => t('Mi Perfil', 'My Profile');
String get tRutasCompletadas => t('Rutas completadas', 'Routes completed');
String get tPuntosTotal      => t('Puntos totales', 'Total points');
String get tInsignias        => t('Insignias', 'Badges');
String get tIdioma           => t('Idioma', 'Language');
String get tEspanol          => t('EspaÃ±ol', 'Spanish');
String get tIngles           => t('English', 'English');

// â”€â”€ Logros â”€â”€
String get tMisLogros        => t('Mis Logros', 'My Achievements');
String get tInsigniasTitle   => t('INSIGNIAS GANADAS', 'EARNED BADGES');
String get tPorDesbloquear   => t('Por desbloquear', 'To unlock');

// â”€â”€ CÃ¡mara â”€â”€
String get tTomarFoto        => t('TOMAR FOTO', 'TAKE PHOTO');
String get tRetomar          => t('Retomar', 'Retake');
String get tEnviar           => t('ENVIAR', 'SUBMIT');
String get tSubiendoFoto     => t('Validando visita...', 'Validating visit...');
String get tFotoValidada     => t('Â¡Foto validada!', 'Photo validated!');

// â”€â”€ Splash / Welcome â”€â”€
String get tTaglineSplash       => t('La ciudad mÃ¡s hermosa del mundo ðŸŒ¸', 'The most beautiful city in the world ðŸŒ¸');
String get tExplorarMDE         => t('EXPLORA\nMEDELLÃN', 'EXPLORE\nMEDELLÃN');
String tExplorarCiudad(String ciudad) => t('EXPLORA\n${ciudad.toUpperCase()}', 'EXPLORE\n${ciudad.toUpperCase()}');
String get tSubtituloWelcome    => t(tSubtituloWelcome, 'Gamified routes through the\nmost beautiful city in Colombia â˜ï¸');
String get tExplorarSinReg      => t('Explorar sin registro â†’', 'Explore without signing up â†’');
String get tTaglineHome         => t('La ciudad de la eterna primavera', 'The city of eternal spring');

// â”€â”€ Login / Registro â”€â”€
String get tExplorarSinCuenta   => t('Explorar sin cuenta â†’', 'Explore without account â†’');
String get tCrearCuenta         => t('Crear cuenta', 'Create account');
String get tUneteRuteros        => t('Ãšnete a la comunidad de ruteros', 'Join the rutero community');
String get tTaglineLogin        => t('Explora MedellÃ­n y colecciona insignias', 'Explore MedellÃ­n and collect badges');
String get tContinuarGoogleUp   => t('CONTINUAR CON GOOGLE', 'CONTINUE WITH GOOGLE');

// â”€â”€ Compra â”€â”€
String get tComprarRutaTitle    => t('COMPRAR RUTA', 'BUY ROUTE');
String get tPrecioRuta          => t('PRECIO DE LA RUTA', 'ROUTE PRICE');
String get tAccesoCompleto      => t('Acceso completo Â· Sin fecha de vencimiento', 'Full access Â· No expiry date');
String get tMetodoPagoTitle     => t('MÃ‰TODO DE PAGO', 'PAYMENT METHOD');
String get tModoDemo            => t('MODO DEMO â€” Pago simulado. Wompi/PayU en producciÃ³n.', 'DEMO MODE â€” Simulated payment. Wompi/PayU in production.');
String get tCompraExitosaTitle  => t('Â¡COMPRA EXITOSA!', 'PURCHASE SUCCESSFUL!');
String get tHacerDespues        => t('Hacer despuÃ©s', 'Do it later');
String get tPremioAlCompletar   => t('Insignia al completar', 'Badge on completion');
String get tPagoSeguro          => t('ðŸ”’ Pago 100% seguro Â· Encriptado SSL', 'ðŸ”’ 100% secure payment Â· SSL encrypted');

// â”€â”€ Premios â”€â”€
String get tMisPremiosTitle     => t('MIS INSIGNIAS', 'MY BADGES');
String get tCodigosGanados      => t('CÃ³digos ganados al completar rutas', 'Codes earned by completing routes');
String get tIniciarSesionPremios => t('Inicia sesiÃ³n para ver tus premios', 'Sign in to see your rewards');
String get tSinPremios          => t('AÃºn no tienes insignias', 'No badges yet');
String get tCompletaRutaPremio  => t('Completa una ruta para ganar tu primera insignia', 'Complete a route to earn your first badge');

// â”€â”€ Detalle ruta / Sitio â”€â”€
String get tSitiosDeRuta        => t('SITIOS DE LA RUTA', 'ROUTE SPOTS');
String get tVerMapa             => t('Ver mapa', 'View map');
String get tSinResultados       => t('Sin resultados', 'No results');
String get tProbarOtroNombre    => t('Prueba con otro nombre de ruta o sitio', 'Try a different route or spot name');
String get tDirigeteA           => t('DirÃ­gete al sitio. Una vez estÃ©s en el lugar, toma la foto para validar.', "Head to the spot. Once you're there, take a photo to validate.");
String get tVerificandoUbic     => t('Verificando tu ubicaciÃ³n...', 'Verifying your location...');
String get tSitioValidado       => t('Â¡SITIO VALIDADO!', 'SPOT VALIDATED!');
String get tPremioAlCompletarRuta => t('Insignia al completar la ruta', 'Badge for completing the route');

// â”€â”€ CÃ¡mara avanzada â”€â”€
String get tFotoGuardada        => t('Â¡Foto guardada como recuerdo!', 'Photo saved as a souvenir!');
String get tFotoVertical        => t(tFotoVertical, 'For best results take the photo in portrait mode');
String get tRepetir             => t('REPETIR', 'RETRY');
String get tUsarEstaFoto        => t('USAR ESTA FOTO', 'USE THIS PHOTO');
String get tTomaLaFoto          => t('Â¡Toma la foto! ðŸ“¸', 'Take the photo! ðŸ“¸');

// â”€â”€ Perfil / Config â”€â”€
String get tConfigAudio         => t('ConfiguraciÃ³n de Audio', 'Audio Settings');
String get tSilenciarTodo       => t('Silenciar todo', 'Mute all');
String get tApagaMusicaEfectos  => t('Apaga mÃºsica y efectos', 'Turns off music and effects');
String get tVolumenMusica       => t('Volumen MÃºsica', 'Music Volume');
String get tVolumenCelebracion  => t('Volumen CelebraciÃ³n', 'Celebration Volume');
String get tProbarSonido        => t('PROBAR SONIDO', 'TEST SOUND');
String get tNecesitasAyuda      => t('Â¿Necesitas mÃ¡s ayuda?', 'Need more help?');
String get tMisPremiosPerfil    => t('Mis insignias', 'My badges');
String get tCodigosQR           => t('CÃ³digos QR de rutas completadas', 'QR codes from completed routes');
String get tProgresoNivel       => t('PROGRESO DE NIVEL', 'LEVEL PROGRESS');
String get tInsigniasRecientes  => t('INSIGNIAS RECIENTES', 'RECENT BADGES');
String get tVerTodas            => t('Ver todas â†’', 'View all â†’');
String get tConfiguracion       => t('CONFIGURACIÃ“N', 'SETTINGS');
String get tNoEditable          => t('No editable', 'Not editable');

// â”€â”€ Logros â”€â”€
String get tMisLogrosTitle      => t('MIS LOGROS', 'MY ACHIEVEMENTS');
String get tDesbloqueados       => t('DESBLOQUEADOS', 'UNLOCKED');
String get tPorDesbloquearTab   => t('POR DESBLOQUEAR', 'TO UNLOCK');

// â”€â”€ Mapa â”€â”€
String get tRutaBloqueadaMsg    => t('Esta ruta estÃ¡ bloqueada. Compra el acceso para ver todos los sitios y ganar tu insignia.', 'This route is locked. Buy access to see all spots and earn your badge.');
String get tVerRutaYComprar     => t('VER RUTA Y COMPRAR', 'VIEW ROUTE & BUY');
String get tRutasLabel          => t('RUTAS', 'ROUTES');

// â”€â”€ Fotos â”€â”€
String get tMisFotos            => t('MIS FOTOS', 'MY PHOTOS');
String get tRecuerdosRutas      => t('Recuerdos de tus rutas', 'Memories from your routes');
String get tIniciarSesionFotos  => t('Inicia sesiÃ³n para ver tus fotos', 'Sign in to see your photos');

// â”€â”€ Helpers para nombre/subtÃ­tulo de rutas segÃºn idioma â”€â”€
String rNombre(Map<String, dynamic> r)   => (kLang == 'en' ? r['nombreEN'] : null) ?? r['nombre'] ?? '';
String rSubtitulo(Map<String, dynamic> r) => (kLang == 'en' ? r['subtituloEN'] : null) ?? r['subtitulo'] ?? '';

// â”€â”€ Traducir dificultad â”€â”€
String tDificultad(String d) {
  if (d == 'FÃCIL')  return t('FÃCIL', 'EASY');
  if (d == 'MEDIO')  return t('MEDIO', 'MEDIUM');
  if (d == 'DIFÃCIL') return t('DIFÃCIL', 'HARD');
  return d;
}

// â”€â”€ Etiquetas del filtro del mapa segÃºn idioma â”€â”€
String _filtroLabel(String f) {
  const Map<String, List<String>> labels = {
    'Todas':                                    ['Todas',                          'All'],
    // â”€â”€ MedellÃ­n â”€â”€
    'RUTA TRANSFORMACIÃ“N URBANA':               ['TransformaciÃ³n Urbana',          'Urban Transformation'],
    'VIVE MANRIQUE':                            ['Vive Manrique',                   'Experience Manrique'],
    'MANRIQUE CULTURA Y VIDA':                  ['Manrique Cultura y Vida',          'Manrique Culture & Life'],
    // [eliminado] VIVE EL CENTRO â€” sitios redistribuidos en otras rutas
    'FINCAS SILLETERAS':                        ['Fincas Silleteras',               'Silletera Farms'],
    'FINCAS AGROTURÃSTICAS':                    ['Fincas AgroturÃ­sticas',           'Agrotourism Farms'],
    'TURISMO CREATIVO':                         ['Turismo Creativo',                'Creative Tourism'],
    'TRANSFORMACIÃ“N MEMORIA E HISTORIA':        ['TransformaciÃ³n, Memoria e Historia', 'Transformation, Memory & History'],
    'DISEÃ‘O MODA Y COMPRAS':                    ['DiseÃ±o, Moda y Compras',          'Design, Fashion & Shopping'],
  // [eliminado] 'RUTA PATRIMONIAL DEL CENTRO':              ['Patrimonial del Centro',         '
  // [eliminado] 'RUTA CENTRO REPUBLICANO':                  ['Centro Republicano',             '
    'RUTA VERDE DEL NORTE':                     ['Verde del Norte',                'Green North'],
    'RUTA DEL METROCABLE & ARVÃ':              ['Metrocable & ArvÃ­',              'Metrocable & ArvÃ­'],
    'RUTA DE LOS MIRADORES':                    ['Ruta de los Miradores',          'Viewpoints Route'],
  // [eliminado] 'RUTA CULTURAL NOCTURNA':                   ['Cultural Nocturna',              '
    'RUTA MEMORIA Y REFLEXIÃ“N':                ['Memoria y ReflexiÃ³n',            'Memory & Reflection'],
    'RUTA GUATAPÃ‰ & LA PIEDRA':               ['GuatapÃ© & La Piedra',            'GuatapÃ© & The Rock'],
    'VIVE EL POBLADO':                         ['Vive El Poblado',                'Live El Poblado'],
    // â”€â”€ Feria de las Flores 2026 â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    'FERIA CLÃSICA':                           ['Feria ClÃ¡sica',                  'Classic Festival'],
  // [eliminado] 'TABLADOS Y RUMBA':                        ['Tablados y Rumba',               'S
  // [eliminado] 'RUTA SILLETERA':                          ['Ruta Silletera',                 'S
  };
  final entry = labels[f];
  if (entry == null) return f;
  return kLang == 'en' ? entry[1] : entry[0];
}

// â”€â”€ Meses en ambos idiomas â”€â”€
String mesNombre(int m) {
  const es = ['','Enero','Febrero','Marzo','Abril','Mayo','Junio',
    'Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'];
  const en = ['','January','February','March','April','May','June',
    'July','August','September','October','November','December'];
  return kLang == 'en' ? en[m] : es[m];
}

// â”€â”€ Avatar tips EN â”€â”€

const Map<String, String> kTipsPorRutaEN = {
  'RUTA MEMORIA Y REFLEXIÃ“N': 'This is not a typical tourist route â€” it is a space to understand. Please walk it with respect, without judgment, without idealizing. Medellin went through something very difficult, but also showed a capacity for transformation that today is studied around the world. ðŸ•Šï¸',
  'RUTA TRANSFORMACIÃ“N URBANA': "Welcome to the most famous route in MedellÃ­n! Comuna 13 went from the world's most dangerous neighborhood to a global symbol of social transformation. Get ready to be moved! ðŸŽ¨",
  // [eliminado] 'RUTA PATRIMONIAL DEL CENTRO': "MedellÃ­n's historic center holds over 200 years 
  'RUTA VERDE DEL NORTE': "The greenest route in the city! You're about to walk through gardens, science, and culture in less than 1 km. ðŸŒ¿",
  'RUTA DEL METROCABLE & ARVÃ': "Adventure guaranteed! You'll rise over 1,800 meters above sea level by cable car. The views are unmatched. Bring a light jacket. ðŸš¡",
  'RUTA DE LOS MIRADORES': "You're about to see MedellÃ­n from above! Have your camera ready â€” the views from Cerro Nutibara at sunset are spectacular. ðŸ“¸",
  // [eliminado] 'RUTA CULTURAL NOCTURNA': "MedellÃ­n's night life awaits! This city comes alive a
  'DEL ORIGEN PAISA A LA MEDELLÃN MODERNA': 'From roots to modernity! This route descends from Cerro Nutibara to the institutional heart of MedellÃ­n. ðŸ˜ï¸',
  'TRANVÃA CULTURAL': 'Hop on the tram and discover authentic MedellÃ­n! This route takes you through neighborhoods, markets, and streets that tourist circuits miss. ðŸšƒ',
  'RUTA GUATAPÃ‰ & LA PIEDRA': 'One of the most spectacular day trips from MedellÃ­n! Climb the famous rock and explore the colorful town of GuatapÃ©. Pure magic. ðŸ”ï¸',
  'FERIA DE LAS FLORES': 'ðŸŒ¹ The most iconic festival in Colombia! "MedellÃ­n loves you and blooms for you" â€” the 69th Silleteros Parade, 120+ free events, 21 stages across all 16 communes, and for the first time: neurodiverse silleteros. July 31 to August 9, 2026. Everything is better with a Rutero route. ðŸŒº',
  'VIVE EL POBLADO': "Discover the other side of El Poblado â€” beyond the bars and restaurants, this community route reveals the neighborhood's soul: public libraries on the hilltops, local farmers' markets, and streets with 400 years of history. ðŸŒ¿",
};

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  COLORES â€” PALETA PAISA (extendida)
//  Los colores base (kGold, kDark, kText, etc.) vienen de design_system_rutero.dart
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  MÃ“DULO FERIA DE LAS FLORES 2026 â€” DATOS GLOBALES
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

/// Verifica si un sitio de la Feria se puede validar hoy segÃºn su fecha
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
  if (fechaSitio == null) return null; // sin restricciÃ³n de dÃ­a

  final List<int> fecha = List<int>.from(fechaSitio);
  final now = DateTime.now();

  if (now.month == fecha[0] && now.day == fecha[1]) {
    return null; // âœ… es el dÃ­a correcto
  }

  // Calcular dÃ­as restantes
  final eventoDt = DateTime(kFeriaAno, fecha[0], fecha[1]);
  final diasRestantes = eventoDt.difference(now).inDays;

  if (diasRestantes < 0) {
    return 'Este evento ya pasÃ³ Â· Fue el ${fecha[1]}/${fecha[0]} ðŸŒ¹';
  } else if (diasRestantes == 0) {
    return null; // mismo dÃ­a aunque diferente hora â†’ permitir
  } else {
    final nombres = {
      [8, 9]: 'Desfile de Silleteros Â· 9 ago Â· 2 pm',
      [8, 8]: 'SÃºper Concierto + HÃ©roes de la Patria Â· 8 ago',
      [8, 7]: 'Desfile Autos ClÃ¡sicos y Chivas Â· 7 ago',
      [8, 6]: 'Final Festival de la Trova Â· 6 ago Â· 6 pm',
      [8, 3]: 'Caminata Canina Â· 3 ago Â· 10 am',
      [8, 2]: 'Desfile Avenida Primavera Â· 2 ago Â· 2 pm',
      [8, 1]: 'Feria a Ritmo de Bicicleta + Chivas Â· 1 ago Â· 10 am',
      [7, 31]: 'Concierto Inaugural Â· 31 jul Â· Noche',
    };
    final nombre = nombres.entries.firstWhere(
      (e) => e.key[0] == fecha[0] && e.key[1] == fecha[1],
      orElse: () => MapEntry(fecha, '${fecha[1]}/${fecha[0]}')).value;
    return 'Este evento es el $nombre\nVuelve ese dÃ­a para validar y ganar tu insignia ðŸŒ¹';
  }
}

/// Colores temÃ¡ticos de la Feria
/// Fecha base Feria 2026
const kFeriaAno     = 2026;
const kFeriaLema    = 'MedellÃ­n te quiere y florece para ti';  // Lema oficial Feria 2026 âœ… AlcaldÃ­a
const kFeriaLemaEN  = 'MedellÃ­n loves you and blooms for you';
const kFeriaInicio  = [7, 31];   // 31 julio
const kFeriaFin     = [8, 9];    // 9 agosto
const kFeriaDesfile = [8, 9];    // Desfile Silleteros â€” domingo
const kFeriaConcierto = [8, 8];  // SÃºper Concierto â€” sÃ¡bado
const kFeriaTrova   = [8, 6];    // Final Trova â€” jueves âœ… (era 7, corregido a 6)
const kFeriaAutos   = [8, 7];    // Autos ClÃ¡sicos â€” viernes âœ… (era 6, corregido a 7)
const kFeriaChivas  = [8, 1];    // Desfile Chivas y Flores â€” sÃ¡bado âœ…
const kFeriaBicis   = [8, 1];    // Feria a ritmo de bicicleta â€” sÃ¡bado âœ…
const kFeriaHeroes  = [8, 8];    // HÃ©roes de la Patria â€” sÃ¡bado âœ… (nuevo 2026)
const kFeriaPrimavera = [8, 2];  // Desfile Avenida Primavera â€” domingo âœ… (3era ediciÃ³n)
const kFeriaCanina  = [8, 3];    // Caminata Canina â€” lunes âœ… (era 2, corregido a 3)

/// Verifica si hoy estÃ¡ dentro de la Feria
/// Pre-feria arranca 19 julio â€” mÃ³dulo activo desde entonces
const kFeriaPreInicio = [7, 19]; // 19 julio Â· inicio pre-feria

/// MÃ³dulo visible: desde 19 jul (pre-feria) hasta 9 ago (cierre)
/// El admin (paulflopezp@gmail.com) siempre lo puede ver para desarrollo
bool get feriaModuloActivo {
  // Feria 2026 terminÃ³ (9 ago 2026) â€” mÃ³dulo desactivado hasta Feria 2027
  // Los datos se cargarÃ¡n desde Admin/Firestore para la prÃ³xima ediciÃ³n
  // Para reactivar: cambiar kFeriaAno a 2027 y cargar agenda desde Admin
  return false;
}

/// Feria oficial activa: 31 jul â€“ 9 ago
bool get feriaActiva {
  final now = DateTime.now();
  final inicio = DateTime(kFeriaAno, kFeriaInicio[0], kFeriaInicio[1]);
  final fin = DateTime(kFeriaAno, kFeriaFin[0], kFeriaFin[1], 23, 59);
  return now.isAfter(inicio.subtract(const Duration(hours: 1))) && now.isBefore(fin);
}

/// Pre-feria activa: 19 jul â€“ 30 jul
bool get preFeriaActiva {
  final now = DateTime.now();
  final preInicio = DateTime(kFeriaAno, kFeriaPreInicio[0], kFeriaPreInicio[1]);
  final feriaInicio = DateTime(kFeriaAno, kFeriaInicio[0], kFeriaInicio[1]);
  return now.isAfter(preInicio.subtract(const Duration(days: 1))) && now.isBefore(feriaInicio);
}

/// DÃ­as para el inicio de la Feria (negativo = ya empezÃ³)
/// DÃ­as para el PRÃ“XIMO hito de la feria:
/// - Si no ha empezado pre-feria â†’ dÃ­as para 19 jul
/// - Si estÃ¡ en pre-feria â†’ dÃ­as para apertura 31 jul
/// - Si estÃ¡ en feria â†’ dÃ­as para el Desfile (9 ago)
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

/// Texto del contador segÃºn el momento
String get textoContadorFeria {
  if (feriaActiva) {
    final d = diasParaFeria;
    return d == 0
      ? t('Â¡Hoy es el Desfile de Silleteros! ðŸŒ¹', 'Today is the Silleteros Parade! ðŸŒ¹')
      : t('$d dÃ­as para el Desfile Â· Â¡La Feria estÃ¡ activa! ðŸŒ¹', '$d days to the Parade Â· Festival is live! ðŸŒ¹');
  }
  if (preFeriaActiva) {
    final d = diasParaFeria;
    return d == 0
      ? t('Â¡Hoy abre la Feria!', 'The Festival opens today!')
      : t('Faltan $d dÃ­as para la apertura oficial', '$d days to the official opening');
  }
  final d = diasParaFeria;
  return t('La pre-feria arranca en $d dÃ­as Â· 19 julio', 'Pre-festival starts in $d days Â· July 19');
}

/// Verifica si hoy es el dÃ­a de un evento especÃ­fico [mes, dia]
bool esDiaEvento(List<int> fechaEvento) {
  final now = DateTime.now();
  return now.month == fechaEvento[0] && now.day == fechaEvento[1];
}

/// DÃ­as para un evento especÃ­fico
int diasParaEvento(List<int> fechaEvento) {
  final now = DateTime.now();
  final evento = DateTime(kFeriaAno, fechaEvento[0], fechaEvento[1]);
  return evento.difference(now).inDays;
}

/// Agenda del dÃ­a â€” filtra eventos de hoy
List<Map<String, dynamic>> get agendaHoy {
  final now = DateTime.now();
  return kFeriaAgenda.where((e) {
    final mes = e['mes'] as int?;
    final dia = e['dia'] as int?;
    if (mes == null || dia == null) return false;
    return now.month == mes && now.day == dia;
  }).toList();
}

/// Agenda del dÃ­a siguiente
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
  // â”€â”€ Datos de agenda cargados desde Firestore (Admin) para Feria 2027 â”€â”€
];
/// Tablados agrupados por zona â€” cargados desde Firestore para Feria 2027
const List<Map<String, dynamic>> kFeriaZonasTablero = [
  // â”€â”€ Zonas de tablados cargadas desde Admin / Firestore â”€â”€
];
/// Rutas de la Feria â€” usadas por FeriaScreen

/// Rutas de la Feria â€” estructura para Feria 2027 (datos desde Admin)
const List<Map<String, dynamic>> kFeriaRutas = [
  // â”€â”€ Rutas de Feria cargadas desde Firestore â”€â”€
];
/// Insignia colecciÃ³n completa

/// Insignia colecciÃ³n â€” actualizar desde Admin para cada aÃ±o
const Map<String, dynamic> kFeriaColeccion = {
  'nombre': 'ColecciÃ³n Feria',
  'emoji': 'ðŸ†',
  'desc': '',
  'rutas': <String>[],
};
const kDark3      = Color(0xFF1A1E14);
const kCard       = Color(0xFF1C2018);  // Verde carbÃ³n
const kAccent     = Color(0xFFE85D26);  // Naranja barro
const kCafe       = Color(0xFF8B5E3C);  // CafÃ© paisa
const kCafeLight  = Color(0xFFD4956A);


// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  CONSTANTES DE RUTAS â€” Mapeos de ciudad/zona/imagen/insignia
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
const Map<String, Map<String, String>> kCiudadZonaOverride = {
  // Rutas de MedellÃ­n â†’ Alrededores
  'RUTA GUATAPÃ‰ & LA PIEDRA':        {'ciudad': 'MedellÃ­n', 'zona': 'Alrededores'},
  'RUTA SANTA FE DE ANTIOQUIA':      {'ciudad': 'MedellÃ­n', 'zona': 'Alrededores'},
  'FINCAS AGROTURÃSTICAS':           {'ciudad': 'MedellÃ­n', 'zona': 'Alrededores'},
  'FINCA Y FONDA':                   {'ciudad': 'MedellÃ­n', 'zona': 'Alrededores'},
  'GUARDIANES DE LA SILLETA':        {'ciudad': 'MedellÃ­n', 'zona': 'Alrededores'},
  'SENDEROS EN FLOR':                {'ciudad': 'MedellÃ­n', 'zona': 'Alrededores'},
  'VEREDAS DE SANTA ELENA':          {'ciudad': 'MedellÃ­n', 'zona': 'Alrededores'},
  'FINCA Y FONDA SILLETERA':         {'ciudad': 'MedellÃ­n', 'zona': 'Alrededores'},
  // Rutas de BogotÃ¡ â†’ Ciudad
  'LA CANDELARIA HISTÃ“RICA':         {'ciudad': 'BogotÃ¡',   'zona': 'Ciudad'},
  // Rutas de BogotÃ¡ â†’ Alrededores
  'PARQUE JAIME DUQUE â€” AVENTURA FAMILIAR': {'ciudad': 'BogotÃ¡', 'zona': 'Alrededores'},
  'PARQUE JAIME DUQUE â€” CLÃSICA':    {'ciudad': 'BogotÃ¡',   'zona': 'Alrededores'},
  'PARQUE JAIME DUQUE â€” FAMILIA':    {'ciudad': 'BogotÃ¡',   'zona': 'Alrededores'},
  'PARQUE JAIME DUQUE â€” NATURALEZA': {'ciudad': 'BogotÃ¡',   'zona': 'Alrededores'},
};

// â”€â”€ Zona por ruta â€” fallback para rutas de Firestore sin campo 'zona' â”€â”€â”€â”€â”€â”€â”€â”€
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
  'TRANVÃA CULTURAL':                     'Ciudad',
  'DEL ORIGEN PAISA A LA MEDELLÃN MODERNA': 'Ciudad',
  'RUTA TRANSFORMACIÃ“N URBANA':           'Ciudad',
  'RUTA MEMORIA Y REFLEXIÃ“N':             'Ciudad',
  'RUTA VERDE DEL NORTE':                 'Ciudad',
  'RUTA DEL METROCABLE & ARVÃ':           'Ciudad',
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
  'TRANSFORMACIÃ“N MEMORIA E HISTORIA':    'Ciudad',
  'BARRIO PRADO â€” CULTURA Y BOHEMIA':     'Ciudad',
  'MEMORIA Y DERECHOS HUMANOS':           'Ciudad',
  'LA BOHEMIA DEL CENTRO':               'Ciudad',
  'TEATROS Y ESCENA DEL CENTRO':         'Ciudad',
  'RUTA CENTRO REPUBLICANO':             'Ciudad',
  'RUTA PATRIMONIAL DEL CENTRO':         'Ciudad',
  'FINCAS SILLETERAS':                    'Ciudad',
  'DISEÃ‘O MODA Y COMPRAS':               'Ciudad',
  // Comida Urbana
  'SABORES DE EL POBLADO':               'Comida Urbana',
  // Alrededores
  'FINCAS AGROTURÃSTICAS':               'Alrededores',
  'RUTA GUATAPÃ‰ & LA PIEDRA':            'Alrededores',
  'RUTA SANTA FE DE ANTIOQUIA':          'Alrededores',
  'FINCA Y FONDA':                       'Alrededores',
  'GUARDIANES DE LA SILLETA':            'Alrededores',
  'SENDEROS EN FLOR':                    'Alrededores',
  'VEREDAS DE SANTA ELENA':              'Alrededores',
  // Temporada
  'FERIA DE LAS FLORES':                 'Temporada',
  // [eliminado] 'RUTA SILLETERA':                      'Temporada',
  // [eliminado] 'TABLADOS Y RUMBA':                    'Temporada',
  'FERIA CLÃSICA':                       'Temporada',
  // Eventos
};

/// Mapeo local: nombre de ruta â†’ path de imagen (APK asset)
/// Usado cuando la ruta viene de Firestore sin campo imagen
const Map<String, String> kImagenPorRuta = {
  'RUTA MEMORIA Y REFLEXIÃ“N': 'assets/images/rutas/ruta_memoria_reflexion.jpg',
  'RUTA TRANSFORMACIÃ“N URBANA': 'assets/images/rutas/ruta_01_transformacion.jpg',
  // [eliminado] 'RUTA PATRIMONIAL DEL CENTRO': 'assets/images/rutas/ruta_02_patrimonial.jpg',
  // [eliminado] 'RUTA CENTRO REPUBLICANO': 'assets/images/rutas/ruta_02b_republicano.jpg',
  'RUTA VERDE DEL NORTE': 'assets/images/rutas/ruta_03_verde_norte.jpg',
  'RUTA DEL METROCABLE & ARVÃ': 'assets/images/rutas/ruta_04_metrocable.jpg',
  'RUTA DE LOS MIRADORES': 'assets/images/rutas/ruta_07_miradores.jpg',
  // [eliminado] 'RUTA CULTURAL NOCTURNA': 'assets/images/rutas/ruta_08_nocturna.jpg',
  'VIVE EL POBLADO': 'assets/images/rutas/ruta_vive_poblado.jpg',
  'DEL ORIGEN PAISA A LA MEDELLÃN MODERNA': 'assets/images/rutas/ruta_11_origen_paisa_moderno.jpg',
  'TRANVÃA CULTURAL': 'assets/images/rutas/ruta_12_tranvia_cultural.jpg',
  'RUTA GUATAPÃ‰ & LA PIEDRA': 'assets/images/rutas/ruta_09_guatape.jpg',
  'FERIA DE LAS FLORES': 'assets/images/rutas/ruta_17_feria_flores.jpg',
  // [eliminado] 'TABLADOS Y RUMBA': 'assets/images/rutas/ruta_04_metrocable.jpg',
  // â”€â”€ Rutas nuevas Vive (Firestore) â€” imÃ¡genes propias â”€â”€
  'LA CANDELARIA HISTÃ“RICA': 'assets/images/rutas/ruta_bta_01_candelaria.jpg',
  'HUELLAS VIVAS DE EL POBLADO': 'assets/images/rutas/ruta_huellas_vivas_poblado.jpg',
  'EL POBLADO VERDE': 'assets/images/rutas/ruta_poblado_verde.jpg',
  'EL POBLADO CREATIVO': 'assets/images/rutas/ruta_poblado_creativo.jpg',
  'SABORES DE EL POBLADO': 'assets/images/rutas/ruta_gastronomia_poblado.jpg',
  'NOCHE EN EL POBLADO': 'assets/images/rutas/ruta_noche_poblado.jpg',
  'VIVE LAURELES': 'assets/images/rutas/ruta_06_laureles.jpg',
  // â”€â”€ Feria â€” imÃ¡genes propias â”€â”€
  'FERIA CLÃSICA': 'assets/images/rutas/ruta_feria_clasica.jpg',
  // [eliminado] 'RUTA SILLETERA': 'assets/images/rutas/ruta_silletera.jpg',
  'VIVE MANRIQUE': 'assets/images/rutas/ruta_vive_manrique.jpg',
  'MANRIQUE CULTURA Y VIDA': 'assets/images/rutas/ruta_manrique_cultura.jpg',
  // â”€â”€ Rutas SecretarÃ­a de Turismo (Firestore) â€” imÃ¡genes reutilizadas â”€â”€
  // [eliminado] VIVE EL CENTRO
  'FINCAS SILLETERAS':               'assets/images/rutas/ruta_silletera.jpg',
  'TURISMO CREATIVO':                'assets/images/rutas/ruta_turismo_creativo.jpg',
  // â”€â”€ Rutas Centro nuevas (29 jul) â”€â”€
  'BARRIO PRADO â€” CULTURA Y BOHEMIA':       'assets/images/rutas/ruta_barrio_prado.jpg',
  'MEMORIA Y DERECHOS HUMANOS':             'assets/images/rutas/ruta_memoria_derechos_humanos.jpg',
  'LA BOHEMIA DEL CENTRO': 'assets/images/rutas/ruta_cafes_cantinas_centro.jpg',
  'TEATROS Y ESCENA DEL CENTRO':             'assets/images/rutas/ruta_teatro_escena_centro.jpg',
  'DISEÃ‘O MODA Y COMPRAS':           'assets/images/rutas/ruta_diseno_moda_compras.jpg',
  // â”€â”€ Rutas Fincas Silleteras temÃ¡ticas (28 jul) â€” claves migradas al bloque sep 2026 â”€â”€
  // â”€â”€ Rutas Laureles nuevas (28 jul) â€” imÃ¡genes diferenciadas â”€â”€
  'ENTRE JUEGOS Y PALABRAS':              'assets/images/rutas/ruta_entre_juegos_palabras.jpg',
  'ENTRE SABORES RISAS Y MIL COLORES':   'assets/images/rutas/ruta_entre_sabores_risas.jpg',
  'OTROS CAMINOS LAURELES':              'assets/images/rutas/ruta_otros_caminos_laureles.jpg',
  'NOCHE EN LAURELES':                   'assets/images/rutas/ruta_noche_laureles.jpg',
  // â”€â”€ Rutas Centro nuevas (12 sep 2026) â”€â”€
  'RUTA CENTRO REPUBLICANO':             'assets/images/rutas/ruta_02b_republicano.jpg',
  'RUTA PATRIMONIAL DEL CENTRO':         'assets/images/rutas/ruta_02b_patrimonio.jpg',
  // â”€â”€ Rutas El Poblado adicionales â”€â”€
  'CENTRO ALTERNATIVO':                  'assets/images/rutas/ruta_centro_alternativo.jpg',
  'RINCONES ESCONDIDOS DE EL POBLADO':   'assets/images/rutas/ruta_rincones_poblado.jpg',
  // â”€â”€ Rutas gastronÃ³micas â”€â”€
  'SABORES DE LA 70':                    'assets/images/rutas/ruta_gastronomia_laureles.jpg',
  'SABORES DEL CENTRO':                  'assets/images/rutas/ruta_gastronomia_centro.jpg',
  // â”€â”€ Rutas Santa Elena y alrededores (sep 2026) â”€â”€
  'RUTA SANTA FE DE ANTIOQUIA':          'assets/images/rutas/ruta_13_santa_fe.jpg',
  'FINCA Y FONDA':                       'assets/images/rutas/ruta_finca_fonda.jpg',
  'GUARDIANES DE LA SILLETA':            'assets/images/rutas/ruta_guardanes_silleta.jpg',
  'SENDEROS EN FLOR':                    'assets/images/rutas/ruta_senderos_flor.jpg',
  'VEREDAS DE SANTA ELENA':              'assets/images/rutas/ruta_veredas_santa_elena.jpg',
  'FINCAS AGROTURÃSTICAS':               'assets/images/rutas/ruta_fincas_agroturisticas.jpg',
  'TRANSFORMACIÃ“N MEMORIA E HISTORIA':   'assets/images/rutas/ruta_memoria_historia.jpg',
};

const Map<String, String> kInsigniaPorRuta = {
  // â”€â”€ Rutas Ciudad MedellÃ­n (hardcoded) â”€â”€
  'RUTA MEMORIA Y REFLEXIÃ“N':                    'assets/images/insignias/insignia_memoria_viva.png',
  'RUTA TRANSFORMACIÃ“N URBANA':                  'assets/images/insignias/insignia_01_explorador_13.png',
  // [eliminado] 'RUTA PATRIMONIAL DEL CENTRO':                 'assets/images/insignias/insignia
  // [eliminado] 'RUTA CENTRO REPUBLICANO':                     'assets/images/insignias/insignia
  'RUTA VERDE DEL NORTE':                        'assets/images/insignias/insignia_03_guardabosque.png',
  'RUTA DEL METROCABLE & ARVÃ':                  'assets/images/insignias/insignia_04_viajero_alturas.png',
  'RUTA DE LOS MIRADORES':                       'assets/images/insignias/insignia_07_condor_andes.png',
  // [eliminado] 'RUTA CULTURAL NOCTURNA':                      'assets/images/insignias/insignia
  'VIVE EL POBLADO':                             'assets/images/insignias/insignia_vive_poblado.png',
  'DEL ORIGEN PAISA A LA MEDELLÃN MODERNA':      'assets/images/insignias/insignia_11_embajador_paisa_moderno.png',
  'TRANVÃA CULTURAL':                            'assets/images/insignias/insignia_12_viajero_tranvia.png',
  'RUTA GUATAPÃ‰ & LA PIEDRA':                    'assets/images/insignias/insignia_conquistador_piedra.png',
  // â”€â”€ Rutas Firestore (nuevas Vive) â”€â”€
  'HUELLAS VIVAS DE EL POBLADO':                 'assets/images/insignias/insignia_huellas_vivas.png',
  'EL POBLADO VERDE':                            'assets/images/insignias/insignia_poblado_verde.png',
  'EL POBLADO CREATIVO':                         'assets/images/insignias/insignia_espiritu_creativo.png',
  'SABORES DE EL POBLADO':                       'assets/images/insignias/insignia_paladar_paisa.png',
  'NOCHE EN EL POBLADO':                         'assets/images/insignias/insignia_noctambulo_paisa.png',
  'VIVE LAURELES':                               'assets/images/insignias/insignia_vecino_laureles.png',
  // â”€â”€ Feria de las Flores â”€â”€
  'FERIA DE LAS FLORES':                         'assets/images/insignias/insignia_feria_silletero_oro.png',
  'FERIA CLÃSICA':                               'assets/images/insignias/insignia_feria_clasica.png',
  // [eliminado] 'RUTA SILLETERA':                              'assets/images/insignias/insignia
  // [eliminado] 'TABLADOS Y RUMBA':                            'assets/images/insignias/insignia
  // â”€â”€ Temporada â”€â”€
  // â”€â”€ Otras ciudades â”€â”€
  'VIVE MANRIQUE':                               'assets/images/insignias/insignia_explorador_45.png',
  'MANRIQUE CULTURA Y VIDA':                     'assets/images/insignias/insignia_explorador_45.png',
  // â”€â”€ Rutas SecretarÃ­a de Turismo (Firestore) â”€â”€
  // [eliminado] VIVE EL CENTRO
  'FINCAS SILLETERAS':                           'assets/images/insignias/insignia_guardian_silletero.png',
  'TURISMO CREATIVO':                            'assets/images/insignias/insignia_espiritu_creativo.png',
  'DISEÃ‘O MODA Y COMPRAS':                       'assets/images/insignias/insignia_explorador_45.png',
  // â”€â”€ Rutas Centro nuevas (12 sep 2026) â”€â”€
  'RUTA CENTRO REPUBLICANO':                     'assets/images/insignias/insignia_guardian_patrimonio.png',
  'RUTA PATRIMONIAL DEL CENTRO':                 'assets/images/insignias/insignia_guardian_patrimonio.png',
  // â”€â”€ Rutas Centro (29 jul) â”€â”€
  'BARRIO PRADO â€” CULTURA Y BOHEMIA':            'assets/images/insignias/insignia_bohemia_centro.png',
  'MEMORIA Y DERECHOS HUMANOS':                  'assets/images/insignias/insignia_memoria_viva.png',
  'LA BOHEMIA DEL CENTRO':      'assets/images/insignias/insignia_guardian_patrimonio.png',
  'TEATROS Y ESCENA DEL CENTRO':                 'assets/images/insignias/insignia_guardian_patrimonio.png',
  // â”€â”€ Rutas Laureles y Poblado adicionales â”€â”€
  'ENTRE JUEGOS Y PALABRAS':                     'assets/images/insignias/insignia_vecino_laureles.png',
  'ENTRE SABORES RISAS Y MIL COLORES':           'assets/images/insignias/insignia_paladar_paisa.png',
  'OTROS CAMINOS LAURELES':                      'assets/images/insignias/insignia_vecino_laureles.png',
  'NOCHE EN LAURELES':                           'assets/images/insignias/insignia_noctambulo_paisa.png',
  'CENTRO ALTERNATIVO':                          'assets/images/insignias/insignia_explorador_oculto.png',
  'RINCONES ESCONDIDOS DE EL POBLADO':           'assets/images/insignias/insignia_explorador_oculto.png',
  'SABORES DE LA 70':                            'assets/images/insignias/insignia_paladar_70.png',
  'SABORES DEL CENTRO':                          'assets/images/insignias/insignia_paladar_paisa.png',
  // â”€â”€ Rutas Santa Elena y alrededores (sep 2026) â”€â”€
  'RUTA SANTA FE DE ANTIOQUIA':                  'assets/images/insignias/insignia_viajero_colonial.png',
  'FINCA Y FONDA':                               'assets/images/insignias/insignia_silletero_mayor.png',
  'GUARDIANES DE LA SILLETA':                    'assets/images/insignias/insignia_guardian_silletero.png',
  'SENDEROS EN FLOR':                            'assets/images/insignias/insignia_silletero_mayor.png',
  'VEREDAS DE SANTA ELENA':                      'assets/images/insignias/insignia_guardian_silletero.png',
  'FINCAS AGROTURÃSTICAS':                       'assets/images/insignias/insignia_silletero_mayor.png',
  'TRANSFORMACIÃ“N MEMORIA E HISTORIA':           'assets/images/insignias/insignia_guardian_memoria.png',
  // â”€â”€ Circuitos y Festivales â”€â”€
  'rock_mde_2026':                               'assets/images/insignias/insignia_leyenda_rock_mde.png',
};

// â”€â”€ Estilo de mapa oscuro verde-selva para Google Maps â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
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


// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  kTipsPorRuta â€” tips por ruta (ES)
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const Map<String, String> kTipsPorRuta = {
  'RUTA MEMORIA Y REFLEXIÃ“N': 'Esta no es una ruta turÃ­stica comÃºn â€” es un espacio para entender. Te pido que la vivas con respeto, sin juzgar, sin idealizar. MedellÃ­n viviÃ³ algo muy difÃ­cil, pero tambiÃ©n demostrÃ³ una capacidad de transformaciÃ³n que hoy estudia el mundo entero. ðŸ•Šï¸',
  'RUTA TRANSFORMACIÃ“N URBANA': 'Â¡Esta es la ruta mÃ¡s famosa de MedellÃ­n! La Comuna 13 pasÃ³ de ser la mÃ¡s peligrosa del mundo a un referente mundial de transformaciÃ³n social. Â¡PrepÃ¡rate para emocionarte! ðŸŽ¨',
  // [eliminado] 'RUTA PATRIMONIAL DEL CENTRO': 'El centro histÃ³rico de MedellÃ­n tiene mÃ¡s de 200
  // [eliminado] 'RUTA CENTRO REPUBLICANO': 'La segunda cara del centro histÃ³rico â€” arquitectura 
  'RUTA VERDE DEL NORTE': 'Â¡La ruta mÃ¡s verde de la ciudad! Llevas zapatos cÃ³modos, Â¿verdad? Vas a caminar entre jardines, ciencia y cultura en menos de 1 km. ðŸŒ¿',
  'RUTA DEL METROCABLE & ARVÃ': 'Â¡Aventura asegurada! Vas a subir mÃ¡s de 1.800 metros sobre el nivel del mar en cable. Las vistas son incomparables. Lleva algo de abrigo. ðŸš¡',
  'RUTA DE LOS MIRADORES': 'Â¡Vas a ver MedellÃ­n desde las alturas! Lleva la cÃ¡mara lista â€” las fotos desde el Cerro Nutibara al atardecer son espectaculares. ðŸ“¸',
  // [eliminado] 'RUTA CULTURAL NOCTURNA': 'Â¡La noche de MedellÃ­n te espera! Esta ciudad cobra vi
  'DEL ORIGEN PAISA A LA MEDELLÃN MODERNA': 'Â¡Desde las raÃ­ces hasta la modernidad! Esta ruta desciende desde el Cerro Nutibara hasta el corazÃ³n institucional de MedellÃ­n. Calzado cÃ³modo y ganas de descubrir cÃ³mo la ciudad evoluciona sin olvidar su esencia. ðŸ˜ï¸',
  'TRANVÃA CULTURAL': 'Â¡SÃºbete al tranvÃ­a y descubre el MedellÃ­n autÃ©ntico! Esta ruta te lleva por barrios, mercados y calles que los circuitos turÃ­sticos no muestran. Lleva efectivo para la Placita de FlÃ³rez y ganas de explorar. ðŸšƒ',

  // Alrededores
  'RUTA GUATAPÃ‰ & LA PIEDRA': 'Â¡Una de las excursiones mÃ¡s Ã©picas de Colombia! 740 escalones te separan de la vista mÃ¡s impresionante de Antioquia. Lleva zapatos cÃ³modos y mucha agua. â›°ï¸',

  // Temporada
  'FERIA DE LAS FLORES': 'Â¡El festival mÃ¡s colorido de Colombia! Los silleteros cargan hasta 80 kilos de flores en sus espaldas. Â¡Una tradiciÃ³n Ãºnica en el mundo! ðŸŒ¹',

  // â”€â”€ Rutas nuevas â€” Pueblos antioqueÃ±os â”€â”€
  'VIVE EL POBLADO': 'Descubre el otro lado del Poblado â€” mÃ¡s allÃ¡ de los bares y restaurantes, esta ruta comunitaria te revela el alma del barrio: bibliotecas pÃºblicas en las lomas, mercados campesinos y calles con mÃ¡s de 400 aÃ±os de historia. Nace de la colaboraciÃ³n oficial con la SecretarÃ­a de Turismo de MedellÃ­n. ðŸŒ¿',
};

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  kRutaColor â€” helper de color de ruta (hex String o Color object)
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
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

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  GAMIFICATION CONSTANTS
//  Movidas desde main.dart â€” Fase 8 (5-dic-2026)
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
const Map<String, Map<String, String>> kCuriosidadesPorSitio = {
  // â”€â”€ RUTA TRANSFORMACIÃ“N URBANA â”€â”€
  'EstaciÃ³n San Javier (Metro)': {
    'es': 'En 2011 esta estaciÃ³n era considerada una de las mÃ¡s peligrosas de MedellÃ­n. Hoy es el punto de entrada al laboratorio urbano mÃ¡s estudiado del mundo.',
    'en': 'In 2011 this station was considered one of the most dangerous in MedellÃ­n. Today it is the entry point to the most studied urban laboratory in the world.',
  },

  'Biblioteca de San Javier': {
    'es': 'Esta biblioteca tiene mÃ¡s de 80.000 visitantes al aÃ±o y presta mÃ¡s libros que muchas bibliotecas universitarias del paÃ­s.',
    'en': 'This library has over 80,000 visitors a year and lends more books than many Colombian university libraries.',
  },
  'Ciudadela de la 4Â° RevoluciÃ³n': {
    'es': 'El concepto de "urbanismo social" naciÃ³ aquÃ­ â€” le dio a MedellÃ­n el premio a ciudad mÃ¡s innovadora del mundo en 2013, compitiendo contra Nueva York y Tel Aviv.',
    'en': 'The concept of "social urbanism" was born here â€” it earned MedellÃ­n the award for most innovative city in the world in 2013, beating New York and Tel Aviv.',
  },
  'Parque de la paz': {
    'es': 'Este parque se construyÃ³ sobre un sitio histÃ³rico de conflicto. Hoy los niÃ±os juegan fÃºtbol donde antes habÃ­a tensiÃ³n â€” el cambio mÃ¡s simbÃ³lico del barrio.',
    'en': 'This park was built on a historic site of conflict. Today children play football where there used to be tension â€” the most symbolic change in the neighborhood.',
  },
  'Murales Hip Hop': {
    'es': 'Hay mÃ¡s de 200 murales activos en Comuna 13 y cada mes aparecen nuevos. Los artistas son de la misma comunidad â€” es arte hecho por y para la gente de aquÃ­.',
    'en': 'There are over 200 active murals in Comuna 13 and new ones appear monthly. The artists are from the community itself â€” art made by and for local people.',
  },
  'Escaleras electricas': {
    'es': 'Son las primeras escaleras elÃ©ctricas al aire libre del mundo usadas como transporte pÃºblico. Suben 384 metros de desnivel en 6 tramos â€” equivale a 28 pisos.',
    'en': 'These are the first outdoor escalators in the world used as public transit. They climb 384 meters across 6 sections â€” equivalent to 28 floors.',
  },
  'Tienda de artesanos locales (Aliado)': {
    'es': 'Cada producto vendido aquÃ­ sostiene a una familia del barrio. El 100% de las artesanÃ­as son hechas a mano por vecinos de Comuna 13.',
    'en': 'Every product sold here supports a local family. 100% of the crafts are handmade by Comuna 13 neighbors.',
  },
  // â”€â”€ RUTA MEMORIA Y REFLEXIÃ“N â”€â”€
  'Parque Memorial InflexiÃ³n': {
    'es': 'El diseÃ±o del parque incluye 46 Ã¡rboles que simbolizan la resiliencia. Cada uno fue sembrado con participaciÃ³n comunitaria.',
    'en': 'The park design includes 46 trees symbolizing resilience. Each was planted with community participation.',
  },
  'La Catedral (Envigado)': {
    'es': 'La estructura original tenÃ­a cancha de fÃºtbol, jacuzzi y vista panorÃ¡mica del valle. Fue demolida en 1992 y hoy el terreno pertenece a una comunidad religiosa.',
    'en': 'The original structure had a football field, jacuzzi and panoramic valley view. It was demolished in 1992 and today the land belongs to a religious community.',
  },
  'Cementerio Jardines Montesacro': {
    'es': 'Es uno de los cementerios-jardÃ­n mÃ¡s grandes de Colombia. Su diseÃ±o paisajÃ­stico busca transmitir paz y contemplaciÃ³n.',
    'en': 'It is one of the largest garden cemeteries in Colombia. Its landscape design aims to convey peace and contemplation.',
  },
  'Aeropuerto Olaya Herrera': {
    'es': 'Este aeropuerto lleva el nombre del expresidente Enrique Olaya Herrera y opera desde 1932 â€” es uno de los aeropuertos urbanos mÃ¡s antiguos de AmÃ©rica.',
    'en': 'This airport bears the name of former president Enrique Olaya Herrera and has been operating since 1932 â€” one of the oldest urban airports in the Americas.',
  },
  // â”€â”€ RUTA PATRIMONIAL DEL CENTRO â”€â”€
  'Parque BerrÃ­o': {
    'es': 'Hasta 1995 este parque era el punto de encuentro de la "silla de los poetas" donde Gonzalo Arango y otros nadaÃ­stas debatÃ­an.',
    'en': 'Until 1995 this park was home to the "poets bench" where Gonzalo Arango and other nadaÃ­stas used to debate.',
  },
  'Iglesia de La Candelaria': {
    'es': 'Fue Catedral de MedellÃ­n hasta 1931. Las columnas de su fachada son de mÃ¡rmol de Carrara traÃ­do desde Italia en mula.',
    'en': 'It was the Cathedral of MedellÃ­n until 1931. The columns of its facade are Carrara marble brought from Italy by mule.',
  },
  'Edificio Coltejer': {
    'es': 'Con 175 metros de altura es el edificio mÃ¡s alto de Colombia sin ascensor doble â€” su torre simula una aguja textil en honor a su dueÃ±a, Coltejer.',
    'en': 'At 175 meters tall, it is Colombia tallest building without a double elevator â€” its tower mimics a textile needle honoring its owner, Coltejer.',
  },
  'Pasaje JunÃ­n': {
    'es': 'El verbo paisa "juniniar" naciÃ³ aquÃ­ â€” significa caminar por este pasaje viendo gente. Es Patrimonio Cultural de la NaciÃ³n.',
    'en': 'The paisa verb "juniniar" was born here â€” it means strolling this passage while people-watching. It is a National Cultural Heritage site.',
  },
  'Parque BolÃ­var': {
    'es': 'La estatua ecuestre de BolÃ­var fue fundida en MÃºnich en 1923 con el bronce de caÃ±ones usados en la Guerra de los Mil DÃ­as.',
    'en': 'The equestrian statue of BolÃ­var was cast in Munich in 1923 using bronze from cannons of the Thousand Days War.',
  },
  'Catedral BasÃ­lica Metropolitana': {
    'es': 'Es el templo de ladrillo mÃ¡s grande del mundo â€” 1.250.000 ladrillos cocidos a mano. TardÃ³ 56 aÃ±os en construirse (1875-1931).',
    'en': 'It is the largest brick temple in the world â€” 1,250,000 hand-fired bricks. It took 56 years to build (1875-1931).',
  },
  'Hotel Nutibara': {
    'es': 'Inaugurado en 1945, fue el primer hotel moderno de MedellÃ­n. AquÃ­ se hospedaron Carlos Gardel, Miguel Aceves MejÃ­a y Gabriel GarcÃ­a MÃ¡rquez.',
    'en': 'Opened in 1945, it was MedellÃ­n first modern hotel. Carlos Gardel, Miguel Aceves MejÃ­a and Gabriel GarcÃ­a MÃ¡rquez all stayed here.',
  },
  'Plaza Botero': {
    'es': 'Las 23 esculturas fueron donadas por Fernando Botero en 2002 â€” juntas tienen un valor de mÃ¡s de 15 millones de dÃ³lares.',
    'en': 'The 23 sculptures were donated by Fernando Botero in 2002 â€” together they are valued at over 15 million dollars.',
  },
  'Museo de Antioquia': {
    'es': 'Fue el segundo museo pÃºblico fundado en Colombia (1881). Alberga la colecciÃ³n mÃ¡s grande de obras de Botero del mundo.',
    'en': 'It was the second public museum founded in Colombia (1881). It holds the largest collection of Botero artworks in the world.',
  },
  'Palacio de la Cultura Rafael Uribe Uribe': {
    'es': 'Su arquitectura neogÃ³tica Ãºnica en Colombia tomÃ³ 43 aÃ±os en terminarse. Hoy es sede del Archivo HistÃ³rico de Antioquia.',
    'en': 'Its neogothic architecture, unique in Colombia, took 43 years to complete. Today it houses the Antioquia Historical Archive.',
  },
  // â”€â”€ RUTA CENTRO REPUBLICANO â”€â”€
  'Iglesia de La Veracruz': {
    'es': 'Es una de las iglesias mÃ¡s antiguas de MedellÃ­n (1682). Se conoce como "la iglesia de los forasteros" porque acogÃ­a a quienes llegaban a la ciudad.',
    'en': 'One of the oldest churches in MedellÃ­n (1682). Known as "the foreigners church" because it welcomed newcomers to the city.',
  },
  'Palacio Nacional': {
    'es': 'Construido en 1925 como sede de la GobernaciÃ³n, hoy es un centro comercial con mÃ¡s de 300 locales de ropa y accesorios.',
    'en': 'Built in 1925 as the Government House, today it is a shopping center with over 300 clothing and accessories stores.',
  },
  'Edificio CarrÃ©': {
    'es': 'Fue el primer edificio de cuatro pisos de MedellÃ­n (1891) y marcÃ³ el inicio de la arquitectura moderna en la ciudad.',
    'en': 'It was MedellÃ­n first four-story building (1891) and marked the beginning of modern architecture in the city.',
  },
  'Edificio VÃ¡squez': {
    'es': 'Junto con el CarrÃ©, son gemelos arquitectÃ³nicos de 1895. Sobrevivieron el gran incendio de 1932 que consumiÃ³ todo el centro.',
    'en': 'Together with the CarrÃ©, they are architectural twins from 1895. They survived the great fire of 1932 that consumed the entire downtown.',
  },
  'Parque de las Luces': {
    'es': 'Las 300 columnas de luz y 2.100 luminarias forman uno de los diseÃ±os de iluminaciÃ³n pÃºblica mÃ¡s innovadores de LatinoamÃ©rica.',
    'en': 'The 300 light columns and 2,100 lamps form one of the most innovative public lighting designs in Latin America.',
  },
  'Centro Administrativo La Alpujarra': {
    'es': 'Es la sede del gobierno departamental y municipal. La plaza central tiene 5 esculturas monumentales de Rodrigo Arenas Betancourt.',
    'en': 'It is the seat of the departmental and municipal government. The central plaza holds 5 monumental sculptures by Rodrigo Arenas Betancourt.',
  },
  'EstaciÃ³n Ferrocarril de Antioquia': {
    'es': 'El ferrocarril de Antioquia tardÃ³ 55 aÃ±os en construirse (1874-1929). Esta estaciÃ³n fue diseÃ±ada por el ingeniero belga Charles Hermann.',
    'en': 'The Antioquia railway took 55 years to build (1874-1929). This station was designed by Belgian engineer Charles Hermann.',
  },
  'Parque San Antonio': {
    'es': 'En este parque estÃ¡ la escultura "PÃ¡jaro de Paz" de Botero â€” una obra intacta y otra destruida por un atentado en 1995, como memoria viva.',
    'en': 'In this park stands Botero "Bird of Peace" â€” one intact and one destroyed by a 1995 bombing, kept as living memory.',
  },
  'Iglesia de San Ignacio': {
    'es': 'Fue construida en 1803 por los jesuitas. Su fachada es de estilo neoclÃ¡sico pero su interior conserva el barroco original.',
    'en': 'Built in 1803 by the Jesuits. Its facade is neoclassical but its interior preserves the original baroque style.',
  },
  'Teatro Pablo TobÃ³n Uribe (Centro)': {
    'es': 'Inaugurado en 1967, su sala principal tiene capacidad para 800 personas y una acÃºstica considerada entre las mejores de Colombia.',
    'en': 'Opened in 1967, its main hall seats 800 and its acoustics are considered among the best in Colombia.',
  },
  'Museo Casa de la Memoria': {
    'es': 'Recibe mÃ¡s de 200.000 visitantes al aÃ±o. Su muro de memoria lleva los nombres de miles de vÃ­ctimas del conflicto armado.',
    'en': 'It receives over 200,000 visitors per year. Its memory wall holds the names of thousands of armed conflict victims.',
  },
  // â”€â”€ RUTA VERDE DEL NORTE â”€â”€
  'JardÃ­n BotÃ¡nico JoaquÃ­n Antonio Uribe': {
    'es': 'Alberga mÃ¡s de 4.500 especies de plantas y fue sede de la COP16 de Biodiversidad en 2024.',
    'en': 'It hosts over 4,500 plant species and was the seat of COP16 on Biodiversity in 2024.',
  },
  'Orquideorama': {
    'es': 'Su diseÃ±o imita un patrÃ³n de orquÃ­deas vistas desde arriba. GanÃ³ el Premio LÃ¡piz de Acero en 2006.',
    'en': 'Its design mimics orchid patterns seen from above. It won the Steel Pencil Award in 2006.',
  },
  'Parque Norte': {
    'es': 'AbriÃ³ en 1981 y es el primer parque de diversiones de Colombia. Sigue siendo el favorito de las familias paisas.',
    'en': 'It opened in 1981 as Colombia first amusement park. Still the favorite of paisa families today.',
  },
  'Parque Explora': {
    'es': 'Su acuario de agua dulce es uno de los 3 mÃ¡s grandes de SuramÃ©rica, con mÃ¡s de 400 especies del Amazonas.',
    'en': 'Its freshwater aquarium is among the 3 largest in South America, with over 400 Amazon species.',
  },
  'Planetario de MedellÃ­n': {
    'es': 'Su domo digital de 17 metros es el mÃ¡s grande de Colombia. Puede proyectar 20 millones de estrellas simultÃ¡neamente.',
    'en': 'Its 17-meter digital dome is the largest in Colombia. It can project 20 million stars simultaneously.',
  },
  'Universidad de Antioquia (fachada)': {
    'es': 'Fundada en 1803, es la universidad mÃ¡s antigua del departamento. Sus murales del campus estÃ¡n catalogados como patrimonio cultural.',
    'en': 'Founded in 1803, it is the oldest university in the department. Its campus murals are catalogued as cultural heritage.',
  },
  'Parque de los Deseos': {
    'es': 'Tiene un reloj solar gigante y una plaza de agua interactiva. Los viernes en la noche hay cine al aire libre gratis.',
    'en': 'It has a giant sundial and an interactive water plaza. On Friday nights there is free open-air cinema.',
  },
  // â”€â”€ RUTA METROCABLE & ARVÃ â”€â”€
  'EstaciÃ³n Acevedo (Metro)': {
    'es': 'Es el primer punto del mundo donde un cable aÃ©reo se conectÃ³ directamente con un metro urbano (2004).',
    'en': 'The first place in the world where an aerial cable car connected directly with an urban metro (2004).',
  },
  'Metrocable LÃ­nea K': {
    'es': 'Fue el primer sistema de metrocable urbano del mundo. Hoy transporta 30.000 personas al dÃ­a y ha sido replicado en 15 ciudades.',
    'en': 'It was the world first urban metrocable system. Today it carries 30,000 people per day and has been replicated in 15 cities.',
  },
  'Biblioteca EspaÃ±a (Santo Domingo)': {
    'es': 'DiseÃ±ada por Giancarlo Mazzanti, ganÃ³ el Premio Iberoamericano de Arquitectura en 2008. Sus 3 volÃºmenes simulan rocas.',
    'en': 'Designed by Giancarlo Mazzanti, it won the Ibero-American Architecture Award in 2008. Its 3 volumes mimic rocks.',
  },
  'Mirador Santo Domingo': {
    'es': 'Desde aquÃ­ se ven los barrios Popular, Santa Cruz y Manrique â€” tres de las comunidades mÃ¡s transformadas de la ciudad.',
    'en': 'From here you see the Popular, Santa Cruz and Manrique neighborhoods â€” three of the city most transformed communities.',
  },
  'Metrocable LÃ­nea L': {
    'es': 'Sube 400 metros sobre el bosque de ArvÃ­. Es el Ãºnico cable del mundo que conecta una ciudad con un parque ecolÃ³gico de 1.700 hectÃ¡reas.',
    'en': 'It climbs 400 meters over the ArvÃ­ forest. The only cable in the world connecting a city with a 1,700-hectare ecological park.',
  },
  'Parque ArvÃ­ (entrada)': {
    'es': 'Sus 1.761 hectÃ¡reas estÃ¡n a 2.400 metros de altura y albergan bosque nublado con mÃ¡s de 500 especies de flora.',
    'en': 'Its 1,761 hectares sit at 2,400 meters altitude and host cloud forest with over 500 flora species.',
  },
  'Mercado campesino de ArvÃ­': {
    'es': 'Funciona todos los fines de semana desde 2011. ReÃºne a 40 campesinos de Santa Elena que venden productos orgÃ¡nicos.',
    'en': 'Running every weekend since 2011. It brings together 40 farmers from Santa Elena selling organic produce.',
  },
  // â”€â”€ Sitios compartidos (Poblado / Laureles) â”€â”€
  'Parque Lleras': {
    'es': 'Era un parque tranquilo hasta los aÃ±os 2000. Hoy tiene mÃ¡s de 50 bares y restaurantes y vida nocturna reconocida mundialmente.',
    'en': 'It was a quiet park until the 2000s. Today it has over 50 bars and restaurants with globally recognized nightlife.',
  },
  'Provenza': {
    'es': 'Esta calle peatonal fue remodelada en 2018 y hoy concentra mÃ¡s de 80 restaurantes gourmet en 4 cuadras.',
    'en': 'This pedestrian street was renovated in 2018 and today hosts over 80 gourmet restaurants in 4 blocks.',
  },
  'Estadio Atanasio Girardot': {
    'es': 'Inaugurado en 1953, ha albergado 3 Copas AmÃ©rica y 2 partidos del Mundial Sub-20. Su capacidad actual es de 45.943 personas.',
    'en': 'Opened in 1953, it has hosted 3 Copa AmÃ©rica tournaments and 2 U-20 World Cup matches. Current capacity is 45,943.',
  },
  'Avenida Carrera la 70 (Laureles)': {
    'es': 'Esta avenida concentra mÃ¡s de 200 restaurantes en 2 km. Es conocida como "el bulevar gastronÃ³mico" de MedellÃ­n.',
    'en': 'This avenue gathers over 200 restaurants in 2 km. Known as MedellÃ­n "gastronomic boulevard".',
  },
  'U.P.B Porteria': {
    'es': 'La Universidad Pontificia Bolivariana fue fundada en 1936 â€” es una de las 10 universidades mÃ¡s prestigiosas de Colombia.',
    'en': 'Universidad Pontificia Bolivariana was founded in 1936 â€” one of the top 10 universities in Colombia.',
  },
  'Primer Parque de Laureles': {
    'es': 'El barrio Laureles fue diseÃ±ado en 1948 por Pedro Nel GÃ³mez inspirado en ciudades jardÃ­n europeas.',
    'en': 'The Laureles neighborhood was designed in 1948 by Pedro Nel GÃ³mez, inspired by European garden cities.',
  },
  'Segundo Parque de Laureles': {
    'es': 'Laureles recibiÃ³ en 2023 el premio Time Magazine como uno de los 50 mejores barrios del mundo para vivir.',
    'en': 'In 2023 Laureles was named by Time Magazine as one of the 50 best neighborhoods in the world to live in.',
  },
  'Restaurante local (Aliado)': {
    'es': 'Los restaurantes familiares de Laureles llevan recetas de hasta 3 generaciones paisas â€” tradiciÃ³n viva en cada plato.',
    'en': 'Family restaurants in Laureles carry recipes from up to 3 paisa generations â€” living tradition on every plate.',
  },
  // â”€â”€ RUTA MIRADORES â”€â”€
  'Cerro Nutibara': {
    'es': 'Tiene 80 hectÃ¡reas y alberga el Pueblito Paisa, esculturas al aire libre y un teatro al aire libre con 2.400 asientos.',
    'en': 'It has 80 hectares and hosts Pueblito Paisa, outdoor sculptures and an open-air theater with 2,400 seats.',
  },
  'Mirador Avenida Las Palmas': {
    'es': 'Esta vÃ­a fue construida en 1929 para conectar MedellÃ­n con el oriente. Hoy es la ruta de los ciclistas profesionales.',
    'en': 'This road was built in 1929 to connect MedellÃ­n with the east. Today it is the route for professional cyclists.',
  },
  'Cerro El Picacho (fachada)': {
    'es': 'Con 2.981 metros es el punto mÃ¡s alto del perÃ­metro urbano. En dÃ­as despejados se ven los nevados del Ruiz y Tolima.',
    'en': 'At 2,981 meters it is the highest point of the urban perimeter. On clear days you can see the Ruiz and Tolima snow peaks.',
  },
  'Cerro de las Tres Cruces': {
    'es': 'Cada Semana Santa mÃ¡s de 50.000 personas suben al Viacrucis. Las tres cruces fueron colocadas en 1913.',
    'en': 'Every Holy Week over 50,000 people climb the Way of the Cross. The three crosses were placed in 1913.',
  },
  'Mirador de BelÃ©n': {
    'es': 'BelÃ©n es el barrio mÃ¡s grande de MedellÃ­n por poblaciÃ³n (330.000 habitantes). Su mirador tiene la mejor vista del sur.',
    'en': 'BelÃ©n is MedellÃ­n largest neighborhood by population (330,000 people). Its viewpoint has the best south-facing view.',
  },
  // â”€â”€ RUTA CULTURAL NOCTURNA â”€â”€
  'Teatro Pablo TobÃ³n Uribe': {
    'es': 'Es el primer teatro privado sin Ã¡nimo de lucro de Colombia. Estrena mÃ¡s de 60 obras al aÃ±o.',
    'en': 'The first non-profit private theater in Colombia. It premieres over 60 plays per year.',
  },
  'Zona Rosa El Poblado': {
    'es': 'Se estima que concentra mÃ¡s de 400 bares, restaurantes y discotecas en menos de 1 kmÂ².',
    'en': 'It is estimated to host over 400 bars, restaurants and clubs in less than 1 kmÂ².',
  },
  'Parque El Poblado (inicio)': {
    'es': 'AquÃ­ se fundÃ³ MedellÃ­n el 2 de marzo de 1616 como "San Lorenzo de AburrÃ¡". Este parque es el corazÃ³n histÃ³rico del sur.',
    'en': 'MedellÃ­n was founded here on March 2, 1616 as "San Lorenzo de AburrÃ¡". This park is the historic heart of the south.',
  },
  'Parque Lineal La Presidenta': {
    'es': 'Este parque sigue el curso de la quebrada La Presidenta por 2 km. Es hÃ¡bitat de mÃ¡s de 30 especies de aves urbanas.',
    'en': 'This park follows La Presidenta stream for 2 km. Home to over 30 urban bird species.',
  },
  'Quebrada La Presidenta (sendero)': {
    'es': 'La quebrada fue recuperada en 2008 tras dÃ©cadas de contaminaciÃ³n. Hoy es un proyecto modelo de urbanismo verde.',
    'en': 'The stream was restored in 2008 after decades of pollution. Today it is a model green urbanism project.',
  },
  'El Castillo Museo y Jardines': {
    'es': 'Construido en 1930 por el empresario Diego EchavarrÃ­a Misas imitando un castillo gÃ³tico francÃ©s. Tiene 7.000 mÂ² de jardines.',
    'en': 'Built in 1930 by businessman Diego EchavarrÃ­a Misas imitating a French gothic castle. 7,000 mÂ² of gardens.',
  },
  'Parque de TelemedellÃ­n': {
    'es': 'Es el canal pÃºblico municipal mÃ¡s antiguo de Colombia (1996). Transmite 24/7 programaciÃ³n cultural y comunitaria.',
    'en': 'The oldest municipal public channel in Colombia (1996). Broadcasts 24/7 cultural and community programming.',
  },
  'Museo de Arte Moderno de MedellÃ­n (MAMM)': {
    'es': 'Funciona en una antigua fÃ¡brica siderÃºrgica de 1937. Alberga la colecciÃ³n mÃ¡s importante de arte moderno de Colombia.',
    'en': 'Housed in a former 1937 steel factory. Holds the most important modern art collection in Colombia.',
  },
  'Mercado del RÃ­o': {
    'es': 'AbriÃ³ en 2017 y reÃºne 45 restaurantes de diferentes cocinas del mundo bajo un mismo techo. Inspirado en mercados de Barcelona.',
    'en': 'Opened in 2017 with 45 restaurants of different world cuisines under one roof. Inspired by Barcelona markets.',
  },
  'EstaciÃ³n Industriales (Metro)': {
    'es': 'Es la estaciÃ³n con mÃ¡s transbordos del sistema â€” conecta la lÃ­nea A con la lÃ­nea B y mÃ¡s de 100.000 pasajeros diarios.',
    'en': 'The busiest transfer station in the system â€” connects lines A and B with over 100,000 daily passengers.',
  },
  'Parque de la ConservaciÃ³n': {
    'es': 'Antes era el zoolÃ³gico Santa Fe. Alberga 1.200 animales y enfoca su misiÃ³n en conservaciÃ³n e investigaciÃ³n.',
    'en': 'Formerly the Santa Fe Zoo. It hosts 1,200 animals with a mission focused on conservation and research.',
  },
  // â”€â”€ RUTA DEL ORIGEN PAISA A LA MODERNA â”€â”€
  'Pueblito Paisa (inicio ruta)': {
    'es': 'Es una rÃ©plica exacta de un pueblo antioqueÃ±o del siglo XIX. Fue construido en 1978 en honor al aniversario 303 de MedellÃ­n.',
    'en': 'An exact replica of a 19th-century Antioquian village. Built in 1978 to honor MedellÃ­n 303rd anniversary.',
  },
  'Parques del RÃ­o MedellÃ­n': {
    'es': 'Es el proyecto urbano mÃ¡s grande de LatinoamÃ©rica (2016) â€” recuperÃ³ 20 km del rÃ­o MedellÃ­n como espacio pÃºblico.',
    'en': 'The largest urban project in Latin America (2016) â€” recovered 20 km of the MedellÃ­n river as public space.',
  },
  'Parque de los Pies Descalzos': {
    'es': 'Su nombre viene del diseÃ±o que invita a los visitantes a quitarse los zapatos y caminar sobre arena, agua y guadua.',
    'en': 'Its name comes from the design inviting visitors to remove shoes and walk on sand, water and guadua bamboo.',
  },
  'Museo del Agua EPM': {
    'es': 'EPM es la empresa pÃºblica mÃ¡s importante de Colombia. Este museo explica 65 aÃ±os de gestiÃ³n del agua en Antioquia.',
    'en': 'EPM is Colombia most important public utility. This museum explains 65 years of water management in Antioquia.',
  },
  'Plaza Mayor MedellÃ­n': {
    'es': 'Es el centro de convenciones mÃ¡s grande de Colombia â€” alberga mÃ¡s de 500 eventos al aÃ±o y 1.5 millones de visitantes.',
    'en': 'Colombia largest convention center â€” it hosts over 500 events per year and 1.5 million visitors.',
  },
  'GobernaciÃ³n de Antioquia': {
    'es': 'Edificio construido en 1987 con diseÃ±o de Laureano Forero. Es la sede del gobierno del departamento mÃ¡s poblado de Colombia.',
    'en': 'Building constructed in 1987 by designer Laureano Forero. It houses the government of Colombia most populated department.',
  },
  // â”€â”€ RUTA TRANVÃA CULTURAL â”€â”€
  'TranvÃ­a de Ayacucho (recorrido)': {
    'es': 'El tranvÃ­a moderno abriÃ³ en 2015 recuperando la ruta del tranvÃ­a original que funcionÃ³ entre 1921 y 1951.',
    'en': 'The modern tram opened in 2015, recovering the route of the original tram that ran from 1921 to 1951.',
  },
  'EstaciÃ³n Bicentenario': {
    'es': 'Lleva este nombre porque se inaugurÃ³ en 2019 conmemorando los 200 aÃ±os de la Batalla de BoyacÃ¡.',
    'en': 'Named this way because it opened in 2019 commemorating 200 years of the BoyacÃ¡ Battle.',
  },
  'Barrio Buenos Aires': {
    'es': 'Este barrio alberga una de las comunidades de tango mÃ¡s activas de MedellÃ­n â€” legado del paso de Gardel por la ciudad.',
    'en': 'This neighborhood hosts one of MedellÃ­n most active tango communities â€” a legacy of Gardel visit to the city.',
  },
  'Calle 49 Ayacucho (comercio)': {
    'es': 'Es una de las calles comerciales mÃ¡s antiguas de MedellÃ­n. FuncionÃ³ como ruta principal de carga desde el siglo XIX.',
    'en': 'One of the oldest commercial streets in MedellÃ­n. It served as the main cargo route since the 19th century.',
  },
  'Placita de FlÃ³rez': {
    'es': 'Fundada en 1891, es el mercado tradicional mÃ¡s antiguo de MedellÃ­n. Los mismos puestos han pasado de abuelos a nietos.',
    'en': 'Founded in 1891, it is MedellÃ­n oldest traditional market. The same stalls have passed from grandparents to grandchildren.',
  },
  // â”€â”€ RUTA GUATAPÃ‰ & LA PIEDRA â”€â”€
  'Mirador El Alto del Chocho': {
    'es': 'Desde este mirador se puede ver el contraste entre las montaÃ±as del valle de AburrÃ¡ y el paisaje acuÃ¡tico del embalse de GuatapÃ© que estÃ¡ a pocos kilÃ³metros.',
    'en': 'From this viewpoint you can see the contrast between the mountains of AburrÃ¡ Valley and the water landscape of the GuatapÃ© reservoir just a few kilometers away.',
  },
  'PeÃ±ol (pueblo)': {
    'es': 'Este es el "nuevo PeÃ±ol". El original fue sumergido en 1978 bajo las aguas del embalse para construir la hidroelÃ©ctrica. 5.000 habitantes tuvieron que reubicarse.',
    'en': 'This is the "new PeÃ±ol". The original was submerged in 1978 under the reservoir waters to build the hydroelectric plant. 5,000 inhabitants had to relocate.',
  },
  'RÃ©plica Viejo PeÃ±ol': {
    'es': 'Es una maqueta a escala real parcial del pueblo que quedÃ³ bajo el agua. Los ancianos vienen aquÃ­ a recordar dÃ³nde vivieron antes de ser reubicados.',
    'en': 'It is a partial full-scale model of the town that lies underwater. The elders come here to remember where they lived before being relocated.',
  },
  'La Casa al RevÃ©s': {
    'es': 'Construida en 2018, es una de las atracciones turÃ­sticas mÃ¡s visitadas de Antioquia. Todo el interior estÃ¡ literalmente al revÃ©s â€” muebles colgando del techo.',
    'en': 'Built in 2018, it is one of the most visited tourist attractions in Antioquia. The whole interior is literally upside down â€” furniture hanging from the ceiling.',
  },
  'Piedra del PeÃ±ol (740 escalones)': {
    'es': 'Es un monolito de 220 metros de altura formado hace 70 millones de aÃ±os. Su nombre indÃ­gena es "MojarrÃ¡". Las escaleras se construyeron en 1954 por los hermanos Luis y Pedro Villegas.',
    'en': 'A 220-meter monolith formed 70 million years ago. Its indigenous name is "MojarrÃ¡". The stairs were built in 1954 by brothers Luis and Pedro Villegas.',
  },
  'Parque Principal de GuatapÃ©': {
    'es': 'GuatapÃ© fue fundado en 1811 por Francisco Giraldo. Su iglesia de Nuestra SeÃ±ora del Carmen es del siglo XIX y conserva su arquitectura original.',
    'en': 'GuatapÃ© was founded in 1811 by Francisco Giraldo. Its Church of Nuestra SeÃ±ora del Carmen dates from the 19th century and preserves its original architecture.',
  },
  'Plazoleta de los ZÃ³calos': {
    'es': 'Los zÃ³calos son una tradiciÃ³n Ãºnica en el mundo. Cada zÃ³calo cuenta la historia o profesiÃ³n de la familia que vivÃ­a allÃ­. Es patrimonio cultural antioqueÃ±o.',
    'en': 'The zÃ³calos are a tradition unique in the world. Each zÃ³calo tells the story or profession of the family that lived there. It is Antioquian cultural heritage.',
  },
  'Calle del Recuerdo': {
    'es': 'Se llama asÃ­ porque en sus paredes hay pinturas y zÃ³calos que recrean escenas del antiguo PeÃ±ol antes de ser sumergido. Una cÃ¡psula del tiempo pintada.',
    'en': 'Called this way because its walls feature paintings and zÃ³calos recreating scenes of the old PeÃ±ol before being submerged. A painted time capsule.',
  },
  'MalecÃ³n de GuatapÃ©': {
    'es': 'El embalse cubre 64 kmÂ² y tiene mÃ¡s de 2.200 islas. Es el principal productor de hidroelectricidad de Colombia â€” abastece al 30% del paÃ­s.',
    'en': 'The reservoir covers 64 kmÂ² with over 2,200 islands. It is Colombia main hydroelectric producer â€” supplying 30% of the country.',
  },
  // â”€â”€ VIVE EL POBLADO â”€â”€
  'El Garabato': {
    'es': 'El Poblado fue el primer asentamiento espaÃ±ol en el Valle de AburrÃ¡, fundado en 1616 â€” mÃ¡s de 400 aÃ±os antes de que se convirtiera en la zona mÃ¡s exclusiva de MedellÃ­n.',
    'en': 'El Poblado was the first Spanish settlement in the AburrÃ¡ Valley, founded in 1616 â€” over 400 years before it became MedellÃ­n\'s most exclusive area.',
  },
  'UVA IlusiÃ³n Verde': {
    'es': 'Las UVA (Unidades de Vida Articulada) fueron construidas por EPM sobre antiguas infraestructuras de agua. Son bibliotecas, centros culturales y espacios de encuentro comunitario â€” todo en uno.',
    'en': 'The UVAs (Articulated Life Units) were built by EPM on former water infrastructure. They are libraries, cultural centers and community meeting spaces â€” all in one.',
  },
  'Mercados Campesinos Parque Lineal La Presidenta': {
    'es': 'Los Mercados Campesinos son una polÃ­tica pÃºblica de MedellÃ­n que conecta al campesino directamente con el consumidor â€” sin intermediarios. Hay mÃ¡s de 20 puntos en toda la ciudad.',
    'en': 'The Farmers\' Markets are a MedellÃ­n public policy that connects farmers directly with consumers â€” no middlemen. There are over 20 locations across the city.',
  },
  'Manila y Casa de los Vasco': {
    'es': 'Manila fue uno de los primeros barrios residenciales del Poblado. Hoy alberga el Distrito Creativo Perpetuo Socorro, un ecosistema de artistas, diseÃ±adores y emprendedores creativos.',
    'en': 'Manila was one of El Poblado\'s first residential neighborhoods. Today it hosts the Perpetuo Socorro Creative District, an ecosystem of artists, designers and creative entrepreneurs.',
  },
  'Parque La Bailarina': {
    'es': 'El barrio vecino Provenza fue inmortalizado por Karol G en una de sus canciones. El Parque La Bailarina toma su nombre de la escultura que lo adorna â€” un Ã­cono del Poblado.',
    'en': 'The neighboring barrio Provenza was immortalized by Karol G in one of her songs. Parque La Bailarina takes its name from the sculpture that adorns it â€” an icon of El Poblado.',
  },
};

/// Mini-retos por sitio â€” acciÃ³n simple (+10 pts)
const Map<String, Map<String, dynamic>> kRetosPorSitio = {
  'EstaciÃ³n San Javier (Metro)': {
    'emoji': 'ðŸ“¸',
    'reto_es': 'Toma una foto del mapa del metro â€” vas a necesitar ubicarte hoy',
    'reto_en': 'Take a photo of the metro map â€” you will need to locate yourself today',
    'puntos': 10,
  },
  'Biblioteca de San Javier': {
    'emoji': 'ðŸ“š',
    'reto_es': 'Encuentra y toma foto del libro mÃ¡s antiguo que veas en la exposiciÃ³n',
    'reto_en': 'Find and photograph the oldest book you can spot in the display',
    'puntos': 10,
  },
  'Ciudadela de la 4Â° RevoluciÃ³n': {
    'emoji': 'ðŸŽ¨',
    'reto_es': 'Cuenta cuÃ¡ntos colores distintos tiene el mural principal â€” anota el nÃºmero',
    'reto_en': 'Count how many different colors are in the main mural â€” write it down',
    'puntos': 10,
  },
  'Parque de la paz': {
    'emoji': 'ðŸ•Šï¸',
    'reto_es': 'Encuentra la paloma de la paz en el arte del parque â€” foto obligatoria',
    'reto_en': 'Find the peace dove in the park art â€” photo required',
    'puntos': 10,
  },
  'Murales Hip Hop': {
    'emoji': 'ðŸŽ­',
    'reto_es': 'Pregunta a un artista local el nombre de su mural favorito â€” aprÃ©ndelo',
    'reto_en': 'Ask a local artist the name of their favorite mural â€” learn it',
    'puntos': 15,
  },
  'Escaleras electricas': {
    'emoji': 'âš¡',
    'reto_es': 'Haz un video panorÃ¡mico de 10 segundos subiendo las escaleras',
    'reto_en': 'Record a 10-second panoramic video going up the escalators',
    'puntos': 15,
  },
  'Tienda de artesanos locales (Aliado)': {
    'emoji': 'ðŸ¤',
    'reto_es': 'Pregunta al artesano la historia de la pieza que mÃ¡s te llame la atenciÃ³n',
    'reto_en': 'Ask the craftsperson the story behind the piece that catches your eye',
    'puntos': 10,
  },
  // â”€â”€ RUTA MEMORIA Y REFLEXIÃ“N â”€â”€
  'Parque Memorial InflexiÃ³n': {
    'emoji': 'ðŸŒ±',
    'reto_es': 'Cuenta los Ã¡rboles del memorial â€” cada uno es un sÃ­mbolo',
    'reto_en': 'Count the memorial trees â€” each one is a symbol',
    'puntos': 10,
  },
  'Cementerio Jardines Montesacro': {
    'emoji': 'ðŸŒ¿',
    'reto_es': 'Guarda 30 segundos de silencio en algÃºn rincÃ³n del cementerio',
    'reto_en': 'Observe 30 seconds of silence in a corner of the cemetery',
    'puntos': 15,
  },
  // â”€â”€ RUTA PATRIMONIAL DEL CENTRO â”€â”€
  'Parque BerrÃ­o': {
    'emoji': 'ðŸ”µ',
    'reto_es': 'Encuentra la placa que marca la fundaciÃ³n de MedellÃ­n â€” foto obligatoria',
    'reto_en': 'Find the plaque marking the founding of MedellÃ­n â€” photo required',
    'puntos': 10,
  },
  'Edificio Coltejer': {
    'emoji': 'ðŸŸ¡',
    'reto_es': 'Cuenta los pisos del edificio desde afuera â€” Â¿llegas al correcto?',
    'reto_en': 'Count the floors of the building from outside â€” do you get the right number?',
    'puntos': 10,
  },
  'Catedral BasÃ­lica Metropolitana': {
    'emoji': 'â›ª',
    'reto_es': 'Encuentra una columna y toma una foto de su detalle â€” cada ladrillo cuenta',
    'reto_en': 'Find a column and photograph its detail â€” every brick counts',
    'puntos': 10,
  },
  'Plaza Botero': {
    'emoji': 'ðŸŽ¨',
    'reto_es': 'Cuenta cuÃ¡ntas esculturas de Botero hay en la plaza â€” Â¿cuÃ¡ntas encuentras?',
    'reto_en': 'Count how many Botero sculptures are in the plaza â€” how many do you find?',
    'puntos': 15,
  },
  'Museo de Antioquia': {
    'emoji': 'ðŸ–¼ï¸',
    'reto_es': 'Identifica tu obra favorita del museo y compÃ¡rtela en tu foto final',
    'reto_en': 'Identify your favorite artwork in the museum and share it in your final photo',
    'puntos': 10,
  },
  // â”€â”€ RUTA CENTRO REPUBLICANO â”€â”€
  'Parque de las Luces': {
    'emoji': 'ðŸ’¡',
    'reto_es': 'Toma una foto donde aparezcan al menos 10 columnas de luz',
    'reto_en': 'Take a photo showing at least 10 light columns',
    'puntos': 10,
  },
  'Parque San Antonio': {
    'emoji': 'ðŸ•Šï¸',
    'reto_es': 'Encuentra las dos esculturas de Botero â€” una intacta y una daÃ±ada',
    'reto_en': 'Find the two Botero sculptures â€” one intact and one damaged',
    'puntos': 15,
  },
  'Museo Casa de la Memoria': {
    'emoji': 'ðŸ•Šï¸',
    'reto_es': 'Lee al menos 3 testimonios en las salas de exhibiciÃ³n',
    'reto_en': 'Read at least 3 testimonies in the exhibition halls',
    'puntos': 15,
  },
  // â”€â”€ RUTA VERDE DEL NORTE â”€â”€
  'JardÃ­n BotÃ¡nico JoaquÃ­n Antonio Uribe': {
    'emoji': 'ðŸŒº',
    'reto_es': 'Identifica 3 especies diferentes de plantas y fotografÃ­alas',
    'reto_en': 'Identify 3 different plant species and photograph them',
    'puntos': 10,
  },
  'Orquideorama': {
    'emoji': 'ðŸŒ¸',
    'reto_es': 'Encuentra una orquÃ­dea de color inusual y foto con ella',
    'reto_en': 'Find an unusually colored orchid and photograph it',
    'puntos': 10,
  },
  'Parque Explora': {
    'emoji': 'ðŸ”¬',
    'reto_es': 'Toca un objeto interactivo y anota quÃ© aprendiste',
    'reto_en': 'Touch an interactive exhibit and note what you learned',
    'puntos': 10,
  },
  'Planetario de MedellÃ­n': {
    'emoji': 'ðŸª',
    'reto_es': 'Anota la constelaciÃ³n que veas en la funciÃ³n y bÃºscala esa noche',
    'reto_en': 'Note the constellation you see in the show and find it that night',
    'puntos': 15,
  },
  // â”€â”€ RUTA METROCABLE & ARVÃ â”€â”€
  'Metrocable LÃ­nea K': {
    'emoji': 'ðŸš¡',
    'reto_es': 'Toma video de 15 segundos al subir â€” graba desde la ventana',
    'reto_en': 'Record 15-second video going up â€” film from the window',
    'puntos': 10,
  },
  'Biblioteca EspaÃ±a (Santo Domingo)': {
    'emoji': 'ðŸ“š',
    'reto_es': 'Saca una foto de la biblioteca desde el mirador â€” Ã¡ngulo Ã©pico',
    'reto_en': 'Photograph the library from the viewpoint â€” epic angle',
    'puntos': 10,
  },
  'Parque ArvÃ­ (entrada)': {
    'emoji': 'ðŸŒ²',
    'reto_es': 'Camina al menos 500 metros por algÃºn sendero â€” respira profundo',
    'reto_en': 'Walk at least 500 meters on a trail â€” breathe deeply',
    'puntos': 15,
  },
  'Mercado campesino de ArvÃ­': {
    'emoji': 'ðŸ›’',
    'reto_es': 'Compra un producto orgÃ¡nico a un campesino y pregÃºntale por su finca',
    'reto_en': 'Buy an organic product from a farmer and ask about their farm',
    'puntos': 15,
  },
  // â”€â”€ Sitios compartidos (Poblado / Laureles) â”€â”€
  'Parque Lleras': {
    'emoji': 'ðŸ¸',
    'reto_es': 'Elige un bar distinto al que irÃ­as normalmente y entra',
    'reto_en': 'Pick a bar you would not normally choose and go in',
    'puntos': 10,
  },
  'Provenza': {
    'emoji': 'ðŸ·',
    'reto_es': 'Prueba un plato paisa reinventado en algÃºn restaurante de autor',
    'reto_en': 'Try a reinvented paisa dish at an author restaurant',
    'puntos': 15,
  },
  'Estadio Atanasio Girardot': {
    'emoji': 'âš½',
    'reto_es': 'Foto con la fachada del estadio â€” imposible no verla',
    'reto_en': 'Photo with the stadium facade â€” impossible to miss',
    'puntos': 10,
  },
  'Avenida Carrera la 70 (Laureles)': {
    'emoji': 'ðŸŒ®',
    'reto_es': 'Elige uno de los 5 restaurantes mÃ¡s populares de la avenida',
    'reto_en': 'Pick one of the 5 most popular restaurants on the avenue',
    'puntos': 10,
  },
  'Primer Parque de Laureles': {
    'emoji': 'ðŸŒ³',
    'reto_es': 'SiÃ©ntate en una banca y observa a la gente 5 minutos â€” pura vida paisa',
    'reto_en': 'Sit on a bench and watch people for 5 minutes â€” pure paisa life',
    'puntos': 10,
  },
  'Segundo Parque de Laureles': {
    'emoji': 'ðŸŒ³',
    'reto_es': 'Pide un sancocho en algÃºn restaurante de la cuadra â€” receta antioqueÃ±a',
    'reto_en': 'Order a sancocho at a restaurant on the block â€” Antioquian recipe',
    'puntos': 15,
  },
  // â”€â”€ RUTA MIRADORES â”€â”€
  'Cerro Nutibara': {
    'emoji': 'â›°ï¸',
    'reto_es': 'Toma foto panorÃ¡mica 360Â° desde la cima',
    'reto_en': 'Take a 360Â° panoramic photo from the top',
    'puntos': 10,
  },
  'Mirador Avenida Las Palmas': {
    'emoji': 'ðŸŒƒ',
    'reto_es': 'Llega al atardecer y toma foto con la luz dorada',
    'reto_en': 'Arrive at sunset and take a photo with golden light',
    'puntos': 15,
  },
  'Cerro El Picacho (fachada)': {
    'emoji': 'ðŸ¦…',
    'reto_es': 'Identifica 3 cerros o puntos visibles desde aquÃ­',
    'reto_en': 'Identify 3 hills or landmarks visible from here',
    'puntos': 10,
  },
  'Cerro de las Tres Cruces': {
    'emoji': 'âœï¸',
    'reto_es': 'SÃºbelo caminando â€” cronometra tu tiempo y compÃ¡ralo despuÃ©s',
    'reto_en': 'Climb it on foot â€” time yourself and compare later',
    'puntos': 15,
  },
  'Mirador de BelÃ©n': {
    'emoji': 'ðŸŒ…',
    'reto_es': 'Habla con un local y pÃ­dele su recomendaciÃ³n favorita del barrio',
    'reto_en': 'Talk to a local and ask for their favorite neighborhood tip',
    'puntos': 15,
  },
  // â”€â”€ RUTA CULTURAL NOCTURNA â”€â”€
  'Teatro Pablo TobÃ³n Uribe': {
    'emoji': 'ðŸŽ­',
    'reto_es': 'Revisa la cartelera de la semana y elige una obra para volver',
    'reto_en': 'Check the weekly schedule and pick a play to come back to',
    'puntos': 10,
  },
  'Zona Rosa El Poblado': {
    'emoji': 'ðŸŒƒ',
    'reto_es': 'Encuentra un bar con mÃºsica en vivo y quÃ©date al menos 30 minutos',
    'reto_en': 'Find a bar with live music and stay at least 30 minutes',
    'puntos': 15,
  },
  'Parque Lineal La Presidenta': {
    'emoji': 'ðŸ’§',
    'reto_es': 'Identifica 3 aves distintas y fotografÃ­alas',
    'reto_en': 'Identify 3 different birds and photograph them',
    'puntos': 10,
  },
  'El Castillo Museo y Jardines': {
    'emoji': 'ðŸ°',
    'reto_es': 'Camina por los jardines y cuenta cuÃ¡ntas estatuas hay',
    'reto_en': 'Walk the gardens and count the statues',
    'puntos': 10,
  },
  'Museo de Arte Moderno de MedellÃ­n (MAMM)': {
    'emoji': 'ðŸ–¼ï¸',
    'reto_es': 'Elige tu obra favorita de la exposiciÃ³n temporal y tÃ³male foto',
    'reto_en': 'Pick your favorite piece from the temporary exhibit and photograph it',
    'puntos': 10,
  },
  'Mercado del RÃ­o': {
    'emoji': 'ðŸ½ï¸',
    'reto_es': 'Prueba comida de 2 paÃ­ses distintos en el mismo recorrido',
    'reto_en': 'Try food from 2 different countries in the same visit',
    'puntos': 15,
  },
  'Parque de la ConservaciÃ³n': {
    'emoji': 'ðŸŒ¿',
    'reto_es': 'Encuentra un animal en peligro de extinciÃ³n y aprende su nombre',
    'reto_en': 'Find an endangered animal and learn its name',
    'puntos': 10,
  },
  // â”€â”€ RUTA DEL ORIGEN PAISA A LA MODERNA â”€â”€
  'Pueblito Paisa (inicio ruta)': {
    'emoji': 'ðŸ˜ï¸',
    'reto_es': 'Toma una foto de la iglesia rÃ©plica desde el mejor Ã¡ngulo',
    'reto_en': 'Photograph the replica church from the best angle',
    'puntos': 10,
  },
  'Parques del RÃ­o MedellÃ­n': {
    'emoji': 'ðŸŒŠ',
    'reto_es': 'Camina al menos 1 km por el parque lineal',
    'reto_en': 'Walk at least 1 km along the linear park',
    'puntos': 15,
  },
  'Parque de los Pies Descalzos': {
    'emoji': 'ðŸ¦¶',
    'reto_es': 'QuÃ­tate los zapatos y camina por la arena o el agua',
    'reto_en': 'Take off your shoes and walk on the sand or water',
    'puntos': 15,
  },
  'Museo del Agua EPM': {
    'emoji': 'ðŸ’§',
    'reto_es': 'Aprende un dato curioso del agua que no supieras antes',
    'reto_en': 'Learn a water fact you did not know before',
    'puntos': 10,
  },
  // â”€â”€ RUTA TRANVÃA CULTURAL â”€â”€
  'TranvÃ­a de Ayacucho (recorrido)': {
    'emoji': 'ðŸšƒ',
    'reto_es': 'Viaja el recorrido completo y cuenta las paradas',
    'reto_en': 'Ride the complete route and count the stops',
    'puntos': 10,
  },
  'Barrio Buenos Aires': {
    'emoji': 'ðŸŽ·',
    'reto_es': 'Busca un bar de tango en el barrio y escucha al menos una canciÃ³n',
    'reto_en': 'Find a tango bar in the neighborhood and listen to at least one song',
    'puntos': 15,
  },
  'Placita de FlÃ³rez': {
    'emoji': 'ðŸŒ¸',
    'reto_es': 'Prueba una fruta exÃ³tica colombiana que no conozcas',
    'reto_en': 'Try an exotic Colombian fruit you have never tasted',
    'puntos': 15,
  },
  // â”€â”€ RUTA GUATAPÃ‰ & LA PIEDRA â”€â”€
  'Mirador El Alto del Chocho': {
    'emoji': 'ðŸŒ„',
    'reto_es': 'Toma una panorÃ¡mica horizontal capturando el contraste entre valle y embalse',
    'reto_en': 'Take a horizontal panoramic photo capturing the contrast between valley and reservoir',
    'puntos': 10,
  },
  'PeÃ±ol (pueblo)': {
    'emoji': 'ðŸ˜ï¸',
    'reto_es': 'Habla con un local mayor y pregÃºntale si viviÃ³ el traslado del viejo PeÃ±ol',
    'reto_en': 'Talk to an older local and ask if they lived through the old PeÃ±ol relocation',
    'puntos': 15,
  },
  'RÃ©plica Viejo PeÃ±ol': {
    'emoji': 'ðŸ›ï¸',
    'reto_es': 'Camina la rÃ©plica completa e identifica 3 lugares clave (iglesia, plaza, calle principal)',
    'reto_en': 'Walk the complete replica and identify 3 key places (church, plaza, main street)',
    'puntos': 10,
  },
  'La Casa al RevÃ©s': {
    'emoji': 'ðŸ ',
    'reto_es': 'TÃ³mate una foto "caminando en el techo" dentro de la casa',
    'reto_en': 'Take a photo "walking on the ceiling" inside the house',
    'puntos': 15,
  },
  'Piedra del PeÃ±ol (740 escalones)': {
    'emoji': 'â›°ï¸',
    'reto_es': 'Sube los 740 escalones hasta la cima â€” sin parar mÃ¡s de 3 veces',
    'reto_en': 'Climb all 740 steps to the top â€” without stopping more than 3 times',
    'puntos': 15,
  },
  'Parque Principal de GuatapÃ©': {
    'emoji': 'ðŸŽ¨',
    'reto_es': 'Cuenta cuÃ¡ntos colores diferentes ves en las casas alrededor del parque',
    'reto_en': 'Count how many different colors you see on the houses around the park',
    'puntos': 10,
  },
  'Plazoleta de los ZÃ³calos': {
    'emoji': 'ðŸ–¼ï¸',
    'reto_es': 'FotografÃ­a 5 zÃ³calos distintos â€” cada uno con un diseÃ±o Ãºnico',
    'reto_en': 'Photograph 5 different zÃ³calos â€” each with a unique design',
    'puntos': 15,
  },
  'Calle del Recuerdo': {
    'emoji': 'ðŸŒ¸',
    'reto_es': 'Encuentra el zÃ³calo que representa el antiguo PeÃ±ol y fotografÃ­alo',
    'reto_en': 'Find the zÃ³calo representing the old PeÃ±ol and photograph it',
    'puntos': 10,
  },
  'MalecÃ³n de GuatapÃ©': {
    'emoji': 'ðŸš¤',
    'reto_es': 'Toma un paseo corto en lancha (10-15 min) o prueba una trucha al malecÃ³n',
    'reto_en': 'Take a short boat ride (10-15 min) or try a trout at the waterfront',
    'puntos': 15,
  },
  // â”€â”€ VIVE EL POBLADO â”€â”€
  'El Garabato': {
    'emoji': 'ðŸ“¸',
    'reto_es': 'Toma una foto panorÃ¡mica desde la ladera de El Garabato hacia el valle',
    'reto_en': 'Take a panoramic photo from the El Garabato hillside toward the valley',
    'puntos': 10,
  },
  'UVA IlusiÃ³n Verde': {
    'emoji': 'ðŸ“š',
    'reto_es': 'Entra a la UVA y pregunta quÃ© taller o evento tienen esta semana',
    'reto_en': 'Enter the UVA and ask what workshop or event they have this week',
    'puntos': 10,
  },
  'Mercados Campesinos Parque Lineal La Presidenta': {
    'emoji': 'ðŸŠ',
    'reto_es': 'Compra una fruta exÃ³tica que no conozcas y pruÃ©bala en el mercado',
    'reto_en': 'Buy an exotic fruit you don\'t recognize and try it at the market',
    'puntos': 10,
  },
  'Manila y Casa de los Vasco': {
    'emoji': 'ðŸŽ¨',
    'reto_es': 'Encuentra un taller del Distrito Creativo Perpetuo Socorro y habla con un artista local',
    'reto_en': 'Find a Perpetuo Socorro Creative District workshop and talk to a local artist',
    'puntos': 15,
  },
  'Parque La Bailarina': {
    'emoji': 'ðŸ’ƒ',
    'reto_es': 'Encuentra la escultura de La Bailarina y tÃ³mate una foto imitando la pose',
    'reto_en': 'Find La Bailarina sculpture and take a photo imitating the pose',
    'puntos': 10,
  },
};

/// Trivia por sitio â€” pregunta con 3 opciones (+10 pts si acierta)
const Map<String, Map<String, dynamic>> kTriviasPorSitio = {
  'Biblioteca de San Javier': {
    'pregunta_es': 'Â¿En quÃ© aÃ±o se inaugurÃ³ la biblioteca EspaÃ±a (Santo Domingo), parte del mismo proyecto de parques biblioteca?',
    'pregunta_en': 'What year was Biblioteca EspaÃ±a inaugurated (Santo Domingo), part of the same park-library project?',
    'opciones_es': ['2005', '2007', '2010'],
    'opciones_en': ['2005', '2007', '2010'],
    'correcta': 1, // Ã­ndice 0-2
    'puntos': 10,
  },
  'Ciudadela de la 4Â° RevoluciÃ³n': {
    'pregunta_es': 'Â¿QuÃ© premio internacional ganÃ³ MedellÃ­n en 2013 que reconociÃ³ la transformaciÃ³n de Comuna 13?',
    'pregunta_en': 'What international award did MedellÃ­n win in 2013 recognizing the Comuna 13 transformation?',
    'opciones_es': ['Ciudad mÃ¡s ecolÃ³gica', 'Ciudad mÃ¡s innovadora del mundo', 'Mejor destino turÃ­stico'],
    'opciones_en': ['Most eco-friendly city', 'Most innovative city in the world', 'Best tourist destination'],
    'correcta': 1,
    'puntos': 10,
  },
  'Escaleras electricas': {
    'pregunta_es': 'Â¿CuÃ¡ntos metros de desnivel suben las escaleras elÃ©ctricas en total?',
    'pregunta_en': 'How many meters of elevation do the escalators climb in total?',
    'opciones_es': ['150 metros', '384 metros', '520 metros'],
    'opciones_en': ['150 meters', '384 meters', '520 meters'],
    'correcta': 1,
    'puntos': 10,
  },
  // â”€â”€ RUTA MEMORIA Y REFLEXIÃ“N â”€â”€
  'La Catedral (Envigado)': {
    'pregunta_es': 'Â¿En quÃ© aÃ±o fue demolida la estructura original de La Catedral?',
    'pregunta_en': 'In what year was the original La Catedral structure demolished?',
    'opciones_es': ['1989', '1992', '1995'],
    'opciones_en': ['1989', '1992', '1995'],
    'correcta': 1,
    'puntos': 10,
  },
  // â”€â”€ RUTA PATRIMONIAL DEL CENTRO â”€â”€
  'Edificio Coltejer': {
    'pregunta_es': 'Â¿CuÃ¡nto mide de altura el edificio Coltejer?',
    'pregunta_en': 'How tall is the Coltejer building?',
    'opciones_es': ['150 metros', '175 metros', '210 metros'],
    'opciones_en': ['150 meters', '175 meters', '210 meters'],
    'correcta': 1,
    'puntos': 10,
  },
  'Catedral BasÃ­lica Metropolitana': {
    'pregunta_es': 'Â¿CuÃ¡ntos ladrillos se usaron para construir la Catedral Metropolitana?',
    'pregunta_en': 'How many bricks were used to build the Metropolitan Cathedral?',
    'opciones_es': ['500.000', '1.250.000', '2.000.000'],
    'opciones_en': ['500,000', '1,250,000', '2,000,000'],
    'correcta': 1,
    'puntos': 15,
  },
  'Plaza Botero': {
    'pregunta_es': 'Â¿CuÃ¡ntas esculturas donÃ³ Fernando Botero a Plaza Botero?',
    'pregunta_en': 'How many sculptures did Fernando Botero donate to Plaza Botero?',
    'opciones_es': ['15', '23', '31'],
    'opciones_en': ['15', '23', '31'],
    'correcta': 1,
    'puntos': 10,
  },
  // â”€â”€ RUTA CENTRO REPUBLICANO â”€â”€
  'Parque de las Luces': {
    'pregunta_es': 'Â¿CuÃ¡ntas columnas de luz tiene el Parque de las Luces?',
    'pregunta_en': 'How many light columns does Parque de las Luces have?',
    'opciones_es': ['200', '300', '500'],
    'opciones_en': ['200', '300', '500'],
    'correcta': 1,
    'puntos': 10,
  },
  'Museo Casa de la Memoria': {
    'pregunta_es': 'Â¿En quÃ© aÃ±o fue inaugurado el Museo Casa de la Memoria?',
    'pregunta_en': 'In what year was Museo Casa de la Memoria inaugurated?',
    'opciones_es': ['2008', '2012', '2016'],
    'opciones_en': ['2008', '2012', '2016'],
    'correcta': 1,
    'puntos': 10,
  },
  // â”€â”€ RUTA VERDE DEL NORTE â”€â”€
  'JardÃ­n BotÃ¡nico JoaquÃ­n Antonio Uribe': {
    'pregunta_es': 'Â¿CuÃ¡ntas especies de plantas alberga el JardÃ­n BotÃ¡nico?',
    'pregunta_en': 'How many plant species does the Botanical Garden host?',
    'opciones_es': ['2.000+', '4.500+', '7.000+'],
    'opciones_en': ['2,000+', '4,500+', '7,000+'],
    'correcta': 1,
    'puntos': 10,
  },
  'Planetario de MedellÃ­n': {
    'pregunta_es': 'Â¿CuÃ¡ntos metros de diÃ¡metro tiene el domo del Planetario?',
    'pregunta_en': 'What is the diameter of the Planetarium dome?',
    'opciones_es': ['12 metros', '17 metros', '25 metros'],
    'opciones_en': ['12 meters', '17 meters', '25 meters'],
    'correcta': 1,
    'puntos': 10,
  },
  // â”€â”€ RUTA METROCABLE & ARVÃ â”€â”€
  'Metrocable LÃ­nea K': {
    'pregunta_es': 'Â¿CuÃ¡ntas personas transporta el metrocable al dÃ­a?',
    'pregunta_en': 'How many people does the metrocable carry per day?',
    'opciones_es': ['10.000', '30.000', '60.000'],
    'opciones_en': ['10,000', '30,000', '60,000'],
    'correcta': 1,
    'puntos': 10,
  },
  'Parque ArvÃ­ (entrada)': {
    'pregunta_es': 'Â¿A quÃ© altura sobre el nivel del mar estÃ¡ Parque ArvÃ­?',
    'pregunta_en': 'What is the altitude of Parque ArvÃ­ above sea level?',
    'opciones_es': ['1.800 m', '2.400 m', '3.100 m'],
    'opciones_en': ['1,800 m', '2,400 m', '3,100 m'],
    'correcta': 1,
    'puntos': 10,
  },
  'Estadio Atanasio Girardot': {
    'pregunta_es': 'Â¿CuÃ¡l es la capacidad actual del estadio Atanasio Girardot?',
    'pregunta_en': 'What is the current capacity of the Atanasio Girardot stadium?',
    'opciones_es': ['35.000', '45.943', '60.000'],
    'opciones_en': ['35,000', '45,943', '60,000'],
    'correcta': 1,
    'puntos': 10,
  },
  // â”€â”€ RUTA MIRADORES â”€â”€
  'Cerro El Picacho (fachada)': {
    'pregunta_es': 'Â¿CuÃ¡nto mide el Cerro El Picacho sobre el nivel del mar?',
    'pregunta_en': 'How tall is Cerro El Picacho above sea level?',
    'opciones_es': ['2.500 m', '2.981 m', '3.500 m'],
    'opciones_en': ['2,500 m', '2,981 m', '3,500 m'],
    'correcta': 1,
    'puntos': 10,
  },
  // â”€â”€ RUTA DEL ORIGEN PAISA A LA MODERNA â”€â”€
  'Parques del RÃ­o MedellÃ­n': {
    'pregunta_es': 'Â¿CuÃ¡ntos kilÃ³metros del rÃ­o MedellÃ­n fueron recuperados en Parques del RÃ­o?',
    'pregunta_en': 'How many kilometers of the MedellÃ­n river were recovered in Parques del RÃ­o?',
    'opciones_es': ['10 km', '20 km', '35 km'],
    'opciones_en': ['10 km', '20 km', '35 km'],
    'correcta': 1,
    'puntos': 10,
  },
  // â”€â”€ RUTA TRANVÃA CULTURAL â”€â”€
  'TranvÃ­a de Ayacucho (recorrido)': {
    'pregunta_es': 'Â¿En quÃ© aÃ±o se inaugurÃ³ el tranvÃ­a moderno de Ayacucho?',
    'pregunta_en': 'What year did the modern Ayacucho tram open?',
    'opciones_es': ['2010', '2015', '2018'],
    'opciones_en': ['2010', '2015', '2018'],
    'correcta': 1,
    'puntos': 10,
  },
  // â”€â”€ RUTA GUATAPÃ‰ & LA PIEDRA â”€â”€
  'PeÃ±ol (pueblo)': {
    'pregunta_es': 'Â¿En quÃ© aÃ±o se sumergiÃ³ el pueblo original de El PeÃ±ol?',
    'pregunta_en': 'In what year was the original El PeÃ±ol town submerged?',
    'opciones_es': ['1965', '1978', '1985'],
    'opciones_en': ['1965', '1978', '1985'],
    'correcta': 1,
    'puntos': 10,
  },
  'Piedra del PeÃ±ol (740 escalones)': {
    'pregunta_es': 'Â¿CuÃ¡ntos escalones hay que subir para llegar a la cima de La Piedra?',
    'pregunta_en': 'How many steps must you climb to reach the top of La Piedra?',
    'opciones_es': ['540', '740', '900'],
    'opciones_en': ['540', '740', '900'],
    'correcta': 1,
    'puntos': 10,
  },
  'MalecÃ³n de GuatapÃ©': {
    'pregunta_es': 'Â¿Aproximadamente cuÃ¡ntas islas tiene el embalse de GuatapÃ©?',
    'pregunta_en': 'Approximately how many islands does the GuatapÃ© reservoir have?',
    'opciones_es': ['500', '1.200', '2.200+'],
    'opciones_en': ['500', '1,200', '2,200+'],
    'correcta': 2,
    'puntos': 15,
  },
};

/// Tips sensoriales por sitio â€” invitaciÃ³n a vivir el lugar
const Map<String, Map<String, String>> kTipsSensorialesPorSitio = {
  'EstaciÃ³n San Javier (Metro)': {
    'emoji': 'ðŸ‘‚',
    'es': 'Detente un momento al salir de la estaciÃ³n. Escucha los vendedores, las motos, el hip-hop de fondo â€” ese es el sonido de Comuna 13.',
    'en': 'Pause as you exit the station. Listen to the vendors, motorcycles, the background hip-hop â€” that is the sound of Comuna 13.',
  },
  'Parque de la paz': {
    'emoji': 'ðŸŒ¬ï¸',
    'es': 'SiÃ©ntate 2 minutos en una banca. Observa a los niÃ±os jugando. Este silencio tambiÃ©n cuenta la historia.',
    'en': 'Sit for 2 minutes on a bench. Watch the kids play. This silence also tells the story.',
  },
  'Murales Hip Hop': {
    'emoji': 'ðŸŽµ',
    'es': 'Si escuchas mÃºsica, quÃ©date. En Comuna 13 siempre hay un freestyle improvisado â€” es parte de la experiencia.',
    'en': 'If you hear music, stay. In Comuna 13 there is always an improvised freestyle â€” it is part of the experience.',
  },
  'Escaleras electricas': {
    'emoji': 'ðŸŒ„',
    'es': 'Sube el Ãºltimo tramo despacio y mira hacia abajo. La ciudad aparece entera. Respira ese momento.',
    'en': 'Climb the last section slowly and look down. The whole city appears. Breathe that moment in.',
  },
  // â”€â”€ RUTA MEMORIA Y REFLEXIÃ“N â”€â”€
  'Parque Memorial InflexiÃ³n': {
    'emoji': 'ðŸ•Šï¸',
    'es': 'Detente frente al muro y respira 3 veces. Este silencio es parte del monumento.',
    'en': 'Stop in front of the wall and breathe 3 times. This silence is part of the monument.',
  },
  'Cementerio Jardines Montesacro': {
    'emoji': 'ðŸŒ¿',
    'es': 'Observa cÃ³mo la luz cambia entre los Ã¡rboles. Muchos vienen aquÃ­ solo a caminar en paz.',
    'en': 'Watch how the light shifts between the trees. Many come here just to walk in peace.',
  },
  // â”€â”€ RUTA PATRIMONIAL DEL CENTRO â”€â”€
  'Parque BerrÃ­o': {
    'emoji': 'ðŸ‘‚',
    'es': 'SiÃ©ntate 2 minutos. Escucha el murmullo del centro â€” vendedores, pÃ¡jaros, conversaciones. AsÃ­ suena MedellÃ­n.',
    'en': 'Sit for 2 minutes. Listen to the downtown murmur â€” vendors, birds, conversations. This is how MedellÃ­n sounds.',
  },
  'Pasaje JunÃ­n': {
    'emoji': 'ðŸš¶',
    'es': 'Camina despacio. Observa a la gente sentada en los cafÃ©s â€” estÃ¡n "juniniando", el deporte nacional paisa.',
    'en': 'Walk slowly. Watch people sitting at cafÃ©s â€” they are "juniniando", the paisa national sport.',
  },
  'Plaza Botero': {
    'emoji': 'ðŸŽ¨',
    'es': 'Toca una escultura. SÃ­ â€” estÃ¡ permitido. Sentir el bronce caliente es parte de la experiencia.',
    'en': 'Touch a sculpture. Yes â€” it is allowed. Feeling the warm bronze is part of the experience.',
  },
  // â”€â”€ RUTA CENTRO REPUBLICANO â”€â”€
  'Parque de las Luces': {
    'emoji': 'ðŸ’¡',
    'es': 'Ven al mediodÃ­a o despuÃ©s de las 6pm â€” las columnas de luz cambian la atmÃ³sfera completamente.',
    'en': 'Come at noon or after 6pm â€” the light columns completely change the atmosphere.',
  },
  'Parque San Antonio': {
    'emoji': 'ðŸ•Šï¸',
    'es': 'Observa ambas esculturas de Botero â€” la intacta y la daÃ±ada. EstÃ¡n asÃ­ a propÃ³sito, como memoria.',
    'en': 'Observe both Botero sculptures â€” intact and damaged. They are this way on purpose, as memory.',
  },
  // â”€â”€ RUTA VERDE DEL NORTE â”€â”€
  'JardÃ­n BotÃ¡nico JoaquÃ­n Antonio Uribe': {
    'emoji': 'ðŸŒ¬ï¸',
    'es': 'Huele el aire bajo los Ã¡rboles. Es uno de los pocos lugares de la ciudad donde respiras solo naturaleza.',
    'en': 'Smell the air under the trees. One of the few places in the city where you breathe pure nature.',
  },
  'Orquideorama': {
    'emoji': 'ðŸ‘ï¸',
    'es': 'Mira hacia arriba. El techo de guadua con orquÃ­deas colgantes es una obra arquitectÃ³nica Ãºnica.',
    'en': 'Look up. The guadua bamboo ceiling with hanging orchids is a unique architectural piece.',
  },
  // â”€â”€ RUTA METROCABLE & ARVÃ â”€â”€
  'Metrocable LÃ­nea K': {
    'emoji': 'ðŸŒ†',
    'es': 'Mira por la ventana sin tomar foto. Los barrios populares se despliegan como una alfombra de tejas rojas.',
    'en': 'Look out the window without taking a photo. The popular neighborhoods unfold like a red-tile carpet.',
  },
  'Parque ArvÃ­ (entrada)': {
    'emoji': 'ðŸŒ²',
    'es': 'Detente en el primer sendero. El aire cambia â€” es bosque nublado a 2.400 metros.',
    'en': 'Stop at the first trail. The air changes â€” this is cloud forest at 2,400 meters.',
  },
  // â”€â”€ Sitios compartidos (Poblado / Laureles) â”€â”€
  'Parque Lleras': {
    'emoji': 'ðŸŒ†',
    'es': 'SiÃ©ntate en una banca y observa el contraste â€” el parque tranquilo de dÃ­a, elÃ©ctrico de noche.',
    'en': 'Sit on a bench and feel the contrast â€” calm park by day, electric by night.',
  },
  'Primer Parque de Laureles': {
    'emoji': 'â˜•',
    'es': 'Pide un tinto en un kiosco del parque y siÃ©ntate. Observa a los abuelos jugando dominÃ³.',
    'en': 'Order a tinto at a park kiosk and sit. Watch the grandfathers playing dominoes.',
  },
  'Segundo Parque de Laureles': {
    'emoji': 'ðŸŒ‡',
    'es': 'Ven al atardecer â€” la luz entre los Ã¡rboles y la gente caminando es el alma de Laureles.',
    'en': 'Come at sunset â€” the light through the trees and people walking is the soul of Laureles.',
  },
  // â”€â”€ RUTA MIRADORES â”€â”€
  'Cerro Nutibara': {
    'emoji': 'ðŸ‘ï¸',
    'es': 'Gira 360Â° despacio desde la cima. Cada lado cuenta una historia diferente de la ciudad.',
    'en': 'Spin 360Â° slowly from the top. Each side tells a different story of the city.',
  },
  'Cerro de las Tres Cruces': {
    'emoji': 'ðŸ’¨',
    'es': 'Cuando llegues arriba, siÃ©ntate 5 minutos sin mÃ³vil. La ciudad se ve distinta en silencio.',
    'en': 'When you reach the top, sit 5 minutes without your phone. The city looks different in silence.',
  },
  // â”€â”€ RUTA CULTURAL NOCTURNA â”€â”€
  'Teatro Pablo TobÃ³n Uribe': {
    'emoji': 'ðŸŽ­',
    'es': 'Si puedes, entra aunque no haya funciÃ³n. El silencio del teatro vacÃ­o tiene su propia magia.',
    'en': 'If you can, enter even without a show. The silence of an empty theater has its own magic.',
  },
  'Quebrada La Presidenta (sendero)': {
    'emoji': 'ðŸ’§',
    'es': 'Detente y escucha. El agua de la quebrada es el Ãºnico sonido natural del centro de El Poblado.',
    'en': 'Stop and listen. The stream water is the only natural sound in central El Poblado.',
  },
  'El Castillo Museo y Jardines': {
    'emoji': 'ðŸŒ¹',
    'es': 'Camina los jardines antes de entrar al museo. Cada rincÃ³n fue diseÃ±ado para contemplar.',
    'en': 'Walk the gardens before entering the museum. Every corner was designed for contemplation.',
  },
  'Museo de Arte Moderno de MedellÃ­n (MAMM)': {
    'emoji': 'ðŸ­',
    'es': 'Observa las vigas de metal originales de la fÃ¡brica â€” son parte de la obra arquitectÃ³nica.',
    'en': 'Look at the original metal beams from the factory â€” they are part of the architectural piece.',
  },
  'Mercado del RÃ­o': {
    'emoji': 'ðŸ‘ƒ',
    'es': 'Camina primero sin pedir nada. Los aromas te van a guiar a tu elecciÃ³n final.',
    'en': 'Walk first without ordering. The aromas will guide you to your final choice.',
  },
  // â”€â”€ RUTA DEL ORIGEN PAISA A LA MODERNA â”€â”€
  'Pueblito Paisa (inicio ruta)': {
    'emoji': 'ðŸ“»',
    'es': 'Si escuchas mÃºsica paisa de fondo, detente. Es parte de la ambientaciÃ³n y vale la pena grabarla.',
    'en': 'If you hear paisa music in the background, stop. It is part of the atmosphere and worth recording.',
  },
  'Parque de los Pies Descalzos': {
    'emoji': 'ðŸ¦¶',
    'es': 'QuÃ­tate los zapatos. El diseÃ±o del parque solo tiene sentido si lo sientes con los pies.',
    'en': 'Take off your shoes. The park design only makes sense if you feel it with your feet.',
  },
  // â”€â”€ RUTA TRANVÃA CULTURAL â”€â”€
  'TranvÃ­a de Ayacucho (recorrido)': {
    'emoji': 'ðŸ‘‚',
    'es': 'Escucha el sonido del tranvÃ­a sobre los rieles. Es un sonido que MedellÃ­n habÃ­a perdido por 60 aÃ±os.',
    'en': 'Listen to the tram over the rails. A sound that MedellÃ­n had lost for 60 years.',
  },
  'Placita de FlÃ³rez': {
    'emoji': 'ðŸ‘ƒ',
    'es': 'Huele las flores y las frutas. El mercado es una explosiÃ³n sensorial que cuenta la cultura paisa.',
    'en': 'Smell the flowers and fruits. The market is a sensory explosion that tells paisa culture.',
  },
  // â”€â”€ RUTA GUATAPÃ‰ & LA PIEDRA â”€â”€
  'Mirador El Alto del Chocho': {
    'emoji': 'ðŸŒ¬ï¸',
    'es': 'Respira profundo â€” el aire cambia al bajar del valle. AquÃ­ empieza tu conexiÃ³n con el paisaje del oriente antioqueÃ±o.',
    'en': 'Breathe deeply â€” the air changes as you leave the valley. This is where your connection with eastern Antioquia landscape begins.',
  },
  'PeÃ±ol (pueblo)': {
    'emoji': 'ðŸ‘‚',
    'es': 'Detente un momento en la plaza. Escucha a los ancianos que aÃºn hablan del "viejo PeÃ±ol" â€” guardan una memoria colectiva Ãºnica.',
    'en': 'Pause for a moment in the square. Listen to the elders who still speak of the "old PeÃ±ol" â€” they hold a unique collective memory.',
  },
  'RÃ©plica Viejo PeÃ±ol': {
    'emoji': 'ðŸ’­',
    'es': 'Camina despacio. Imagina cÃ³mo era vivir en un pueblo que sabÃ­a que iba a desaparecer. Cada detalle de la rÃ©plica fue recreado con amor.',
    'en': 'Walk slowly. Imagine what it was like to live in a town that knew it would disappear. Every detail of the replica was recreated with love.',
  },
  'Piedra del PeÃ±ol (740 escalones)': {
    'emoji': 'ðŸ‘ï¸',
    'es': 'En la cima, tÃ³mate 3 minutos en silencio. Gira 360Â°. Esta es una de las mejores vistas de Colombia â€” ningÃºn video le hace justicia.',
    'en': 'At the top, take 3 minutes in silence. Spin 360Â°. This is one of the best views in Colombia â€” no video does it justice.',
  },
  'Parque Principal de GuatapÃ©': {
    'emoji': 'â˜•',
    'es': 'Pide un tinto en alguno de los cafÃ©s del parque y siÃ©ntate 10 minutos. Ver pasar la vida paisa-turÃ­stica es parte del viaje.',
    'en': 'Order a tinto at one of the park cafÃ©s and sit for 10 minutes. Watching paisa-tourist life go by is part of the journey.',
  },
  'Plazoleta de los ZÃ³calos': {
    'emoji': 'ðŸŽ¨',
    'es': 'AcÃ©rcate a un zÃ³calo y tÃ³calo â€” la pintura tiene relieve. Observa de cerca los detalles: cada figura fue hecha a mano.',
    'en': 'Approach a zÃ³calo and touch it â€” the paint has texture. Look closely at the details: every figure was made by hand.',
  },
  'MalecÃ³n de GuatapÃ©': {
    'emoji': 'ðŸŒ…',
    'es': 'Si llegas al atardecer, quÃ©date. El sol se pone detrÃ¡s de las montaÃ±as y el reflejo en el embalse es un espectÃ¡culo inolvidable.',
    'en': 'If you arrive at sunset, stay. The sun sets behind the mountains and the reflection on the reservoir is an unforgettable sight.',
  },
};

/// Misiones Ã©picas por ruta â€” multi-sitio (+15 pts al completar)
const Map<String, Map<String, dynamic>> kMisionesPorRuta = {
  'RUTA TRANSFORMACIÃ“N URBANA': {
    'nombre_es': 'Cazador de Murales',
    'nombre_en': 'Mural Hunter',
    'emoji': 'ðŸŽ¨',
    'descripcion_es': 'FotografÃ­a 5 murales distintos a lo largo de la ruta. No cuenten dos veces el mismo mural.',
    'descripcion_en': 'Photograph 5 different murals along the route. Do not count the same mural twice.',
    'objetivo': 5,
    'puntos': 15,
    'recompensa_es': 'Insignia especial "Cazador de Murales"',
    'recompensa_en': 'Special badge "Mural Hunter"',
  },
  'RUTA MEMORIA Y REFLEXIÃ“N': {
    'nombre_es': 'Testigo del Cambio',
    'nombre_en': 'Witness of Change',
    'emoji': 'ðŸ•Šï¸',
    'descripcion_es': 'Completa la ruta en un mismo dÃ­a y toma al menos 3 fotos que muestren el contraste entre pasado y presente.',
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
    'emoji': 'ðŸŒº',
    'descripcion_es': 'Identifica y fotografÃ­a 5 especies diferentes de flora a lo largo de la ruta.',
    'descripcion_en': 'Identify and photograph 5 different flora species along the route.',
    'objetivo': 5,
    'puntos': 15,
    'recompensa_es': 'Insignia "Guardabosque Urbano"',
    'recompensa_en': 'Badge "Urban Forester"',
  },
  'RUTA DEL METROCABLE & ARVÃ': {
    'nombre_es': 'Viajero de las Alturas',
    'nombre_en': 'Heights Traveler',
    'emoji': 'ðŸš¡',
    'descripcion_es': 'Recorre los 2 metrocables (K y L) y toma una foto panorÃ¡mica desde cada uno.',
    'descripcion_en': 'Ride both metrocables (K and L) and take a panoramic photo from each.',
    'objetivo': 2,
    'puntos': 15,
    'recompensa_es': 'Insignia "Viajero de las Alturas"',
    'recompensa_en': 'Badge "Heights Traveler"',
  },
  'RUTA DE LOS MIRADORES': {
    'nombre_es': 'CÃ³ndor de los Andes',
    'nombre_en': 'Andean Condor',
    'emoji': 'ðŸ¦…',
    'descripcion_es': 'Toma una foto panorÃ¡mica desde cada uno de los 5 miradores de la ruta.',
    'descripcion_en': 'Take a panoramic photo from each of the 5 viewpoints on the route.',
    'objetivo': 5,
    'puntos': 15,
    'recompensa_es': 'Insignia "CÃ³ndor de los Andes"',
    'recompensa_en': 'Badge "Andean Condor"',
  },
  // [eliminado] 'RUTA CULTURAL NOCTURNA': {
  'DEL ORIGEN PAISA A LA MEDELLÃN MODERNA': {
    'nombre_es': 'Embajador Paisa Moderno',
    'nombre_en': 'Modern Paisa Ambassador',
    'emoji': 'ðŸ—ºï¸',
    'descripcion_es': 'Toma foto en los 6 sitios mostrando la evoluciÃ³n de lo tradicional a lo moderno.',
    'descripcion_en': 'Photo at all 6 sites showing the evolution from traditional to modern.',
    'objetivo': 6,
    'puntos': 15,
    'recompensa_es': 'Insignia "Embajador Paisa Moderno"',
    'recompensa_en': 'Badge "Modern Paisa Ambassador"',
  },
  'TRANVÃA CULTURAL': {
    'nombre_es': 'Viajero del TranvÃ­a',
    'nombre_en': 'Tram Traveler',
    'emoji': 'ðŸšƒ',
    'descripcion_es': 'Viaja en el tranvÃ­a de ida y vuelta y conversa con al menos 1 pasajero local.',
    'descripcion_en': 'Ride the tram both ways and converse with at least 1 local passenger.',
    'objetivo': 1,
    'puntos': 15,
    'recompensa_es': 'Insignia "Viajero del TranvÃ­a"',
    'recompensa_en': 'Badge "Tram Traveler"',
  },
  'RUTA GUATAPÃ‰ & LA PIEDRA': {
    'nombre_es': 'Conquistador del PeÃ±ol',
    'nombre_en': 'PeÃ±ol Conqueror',
    'emoji': 'â›°ï¸',
    'descripcion_es': 'Sube los 740 escalones hasta la cima de La Piedra y toma una panorÃ¡mica del embalse desde arriba.',
    'descripcion_en': 'Climb all 740 steps to the top of La Piedra and take a panoramic shot of the reservoir from above.',
    'objetivo': 1,
    'puntos': 15,
    'recompensa_es': 'Insignia "Conquistador del PeÃ±ol"',
    'recompensa_en': 'Badge "PeÃ±ol Conqueror"',
  },
  'PARQUE JAIME DUQUE â€” CLÃSICA': {
    'nombre_es': 'El GuardiÃ¡n de la Memoria',
    'nombre_en': 'The Guardian of Memory',
    'emoji': 'ðŸ›ï¸',
    'descripcion_es': 'FotografÃ­a una rÃ©plica de monumento mundial, un animal nativo colombiano y una embarcaciÃ³n del Puerto Caribe â€” tres Colombia en una visita.',
    'descripcion_en': 'Photograph a world monument replica, a native Colombian animal, and a boat at Caribbean Port â€” three Colombias in one visit.',
    'objetivo': 3,
    'puntos': 360,
    'recompensa_es': 'Insignia Explorador del Parque Jaime Duque',
    'recompensa_en': 'Jaime Duque Park Explorer Badge',
  },
  'PARQUE JAIME DUQUE â€” FAMILIA': {
    'nombre_es': 'WakatÃ¡ el Jaguar',
    'nombre_en': 'WakatÃ¡ the Jaguar',
    'emoji': 'ðŸ¦',
    'descripcion_es': 'Toca la tierra del Ecoparque, moja la mano en Puerto Caribe y ruge frente al jaguar del Bioparque â€” tres Colombia con el cuerpo.',
    'descripcion_en': 'Touch the Ecopark soil, dip your hand in Caribbean Port, and roar at the jaguar â€” three Colombias with your body.',
    'objetivo': 3,
    'puntos': 300,
    'recompensa_es': 'Insignia Explorador PequeÃ±o WakatÃ¡',
    'recompensa_en': 'Little WakatÃ¡ Explorer Badge',
  },
  'PARQUE JAIME DUQUE â€” AVENTURA FAMILIAR': {
    'nombre_es': 'El Aviador Jaime',
    'nombre_en': 'The Aviator Jaime',
    'emoji': 'ðŸŽ¯',
    'descripcion_es': 'Completa las 12 estaciones antes del cierre â€” cada miembro de la familia debe liderar al menos una parada y contar un dato nuevo al resto del grupo.',
    'descripcion_en': 'Complete all 12 stations before closing â€” each family member must lead at least one stop and share a new fact with the group.',
    'objetivo': 12,
    'puntos': 500,
    'recompensa_es': 'Insignia CampeÃ³n Jaime Duque',
    'recompensa_en': 'Jaime Duque Champion Badge',
  },
};

