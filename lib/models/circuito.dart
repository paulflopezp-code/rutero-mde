// lib/models/circuito.dart
// Modelos de Circuitos/Pasaportes — extraído de main.dart (Fase 2 · 4-dic-2026)
// ════════════════════════════════════════════════════════════════════════════

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' show Color;
import '../design_system_rutero.dart' show RDSColor;
import '../core/constants.dart' show t, kLang;

enum ModoValidacion { gps, gpsQr, gpsKeyword }

// Modelo de trivia embebida en una parada
class TriviaParada {
  final String pregunta;
  final List<String> opciones;
  final int correctaIndex;
  final String explicacion;
  final int puntosBonus;
  final String preguntaEN;
  final List<String> opcionesEN;
  final String explicacionEN;

  String get preguntaT => kLang == 'en' && preguntaEN.isNotEmpty ? preguntaEN : pregunta;
  String get explicacionT => kLang == 'en' && explicacionEN.isNotEmpty ? explicacionEN : explicacion;
  // Solo se usan las opciones EN si tienen la misma cantidad (el índice correcto no cambia)
  List<String> get opcionesT =>
      kLang == 'en' && opcionesEN.length == opciones.length ? opcionesEN : opciones;

  const TriviaParada({
    required this.pregunta,
    required this.opciones,
    required this.correctaIndex,
    required this.explicacion,
    this.puntosBonus = 30,
    this.preguntaEN = '',
    this.opcionesEN = const [],
    this.explicacionEN = '',
  });

  factory TriviaParada.fromMap(Map<String, dynamic> d) {
    return TriviaParada(
      pregunta: d['pregunta']?.toString() ?? '',
      opciones: List<String>.from(d['opciones'] ?? []),
      correctaIndex: (d['correctaIndex'] as num?)?.toInt() ?? 0,
      explicacion: d['explicacion']?.toString() ?? '',
      puntosBonus: (d['puntosBonus'] as num?)?.toInt() ?? 30,
      preguntaEN: d['preguntaEN']?.toString() ?? '',
      opcionesEN: List<String>.from(d['opcionesEN'] ?? []),
      explicacionEN: d['explicacionEN']?.toString() ?? '',
    );
  }
}

class ParadaCircuito {
  final String id;
  final String sitioId;
  final String nombre;
  final String emoji;
  final double lat;
  final double lng;
  final int radioMetros;
  final ModoValidacion modoValidacion;
  final String? qrToken;
  final String? keywordHash;
  final bool cuentaParaVisita;
  final bool cuentaParaConsumo;
  final TriviaParada? trivia;
  final int puntosCheckin;
  // Campos de detalle del museo
  final String descripcion;
  final String direccion;
  final String barrio;
  final String zona;
  final String horario;
  final String beneficioPasaporte;
  final String entradaBase;
  final String metroEstacion;
  final String instagram;
  final String tiktok;
  final String whatsappBar;   // WhatsApp del bar (distinto del WhatsApp de Rutero)
  final String sitioWeb;
  final String imagenUrl;
  final int puntosTrivia;
  // Tips "antes de salir" — lista de recomendaciones gamificadas
  final List<String> antesDeSalir;
  // Calificación pública — promedio y total de votos
  final double rating;
  final int totalVotos;
  // Misión épica — desafío especial que el bar propone al visitante (máx. 200 chars)
  // Requerido por el formulario de inscripción de bares. Ej: "Tomá una foto con la
  // guitarra del fondo y subila a stories con #CircuitoRockMDE"
  final String misionEpica;
  // Galería de fotos del bar — cargadas por John Quiroz tras aprobación
  final String fotoFachada;
  final String fotoAmbiente;
  final String fotoTematica;
  // Evento especial activo en el bar — se activa desde pantalla de gestión
  final bool eventoActivo;
  final String eventoNombre;
  final String descripcionEvento;
  final String eventoHora;
  /// Código numérico de 4 dígitos para validación offline cuando GPS falla.
  /// El operador del lugar lo ve en Firebase Console y lo da al visitante.
  /// Rota manualmente. Si está vacío el fallback por código no está disponible.
  final String codigoFallback;
  /// UIDs de los encargados del bar: pueden generar la clave desde el engrane ⚙
  final List<String> adminUids;
  // Textos en inglés (campos *EN en Firestore). Vacíos → se usa el español.
  final String descripcionEN;
  final String beneficioPasaporteEN;
  final String misionEpicaEN;
  final String eventoNombreEN;
  final String descripcionEventoEN;
  final List<String> antesDeSalirEN;

  String get descripcionT =>
      kLang == 'en' && descripcionEN.isNotEmpty ? descripcionEN : descripcion;
  String get beneficioPasaporteT =>
      kLang == 'en' && beneficioPasaporteEN.isNotEmpty
          ? beneficioPasaporteEN : beneficioPasaporte;
  String get misionEpicaT =>
      kLang == 'en' && misionEpicaEN.isNotEmpty ? misionEpicaEN : misionEpica;
  String get eventoNombreT =>
      kLang == 'en' && eventoNombreEN.isNotEmpty ? eventoNombreEN : eventoNombre;
  String get descripcionEventoT =>
      kLang == 'en' && descripcionEventoEN.isNotEmpty
          ? descripcionEventoEN : descripcionEvento;
  List<String> get antesDeSalirT =>
      kLang == 'en' && antesDeSalirEN.isNotEmpty ? antesDeSalirEN : antesDeSalir;

  const ParadaCircuito({
    required this.id,
    required this.sitioId,
    required this.nombre,
    required this.emoji,
    required this.lat,
    required this.lng,
    this.radioMetros = 150,
    this.modoValidacion = ModoValidacion.gps,
    this.qrToken,
    this.keywordHash,
    this.cuentaParaVisita = true,
    this.cuentaParaConsumo = false,
    this.trivia,
    this.puntosCheckin = 50,
    this.descripcion = '',
    this.direccion = '',
    this.barrio = '',
    this.zona = '',
    this.horario = '',
    this.beneficioPasaporte = '',
    this.entradaBase = '',
    this.metroEstacion = '',
    this.instagram = '',
    this.tiktok = '',
    this.whatsappBar = '',
    this.sitioWeb = '',
    this.imagenUrl = '',
    this.puntosTrivia = 30,
    this.antesDeSalir = const [],
    this.rating = 0.0,
    this.totalVotos = 0,
    this.misionEpica = '',
    this.fotoFachada = '',
    this.fotoAmbiente = '',
    this.fotoTematica = '',
    this.eventoActivo = false,
    this.eventoNombre = '',
    this.descripcionEvento = '',
    this.eventoHora = '',
    this.codigoFallback = '',
    this.adminUids = const [],
    this.descripcionEN = '',
    this.beneficioPasaporteEN = '',
    this.misionEpicaEN = '',
    this.eventoNombreEN = '',
    this.descripcionEventoEN = '',
    this.antesDeSalirEN = const [],
  });

  factory ParadaCircuito.fromFirestore(String docId, Map<String, dynamic> d) {
    final modoStr = d['modoValidacion']?.toString() ?? 'gps';
    final modo = modoStr == 'gps_qr'
        ? ModoValidacion.gpsQr
        : modoStr == 'gps_keyword'
            ? ModoValidacion.gpsKeyword
            : ModoValidacion.gps;
    final triviaMap = d['trivia'] as Map<String, dynamic>?;
    return ParadaCircuito(
      id: docId,
      sitioId: d['sitioId']?.toString() ?? docId,
      nombre: d['nombre']?.toString() ?? '',
      emoji: d['emoji']?.toString() ?? '📍',
      lat: (d['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (d['lng'] as num?)?.toDouble() ?? 0.0,
      radioMetros: (d['radioMetros'] as num?)?.toInt() ?? 150,
      modoValidacion: modo,
      qrToken: d['qrToken']?.toString(),
      keywordHash: d['keywordHash']?.toString(),
      cuentaParaVisita: d['cuentaParaVisita'] as bool? ?? true,
      cuentaParaConsumo: d['cuentaParaConsumo'] as bool? ?? false,
      trivia: triviaMap != null ? TriviaParada.fromMap(triviaMap) : null,
      puntosCheckin: (d['puntosCheckin'] as num?)?.toInt() ?? 50,
      descripcion: d['descripcion']?.toString() ?? '',
      direccion: d['direccion']?.toString() ?? '',
      barrio: d['barrio']?.toString() ?? '',
      zona: d['zona']?.toString() ?? '',
      horario: (d['horario']?.toString().isNotEmpty == true
          ? d['horario']
          : d['horarios'])?.toString() ?? '',
      beneficioPasaporte: d['beneficioPasaporte']?.toString() ?? '',
      entradaBase: d['entradaBase']?.toString() ?? '',
      metroEstacion: d['metroEstacion']?.toString() ?? '',
      instagram: d['instagram']?.toString() ?? '',
      tiktok: d['tiktok']?.toString() ?? '',
      whatsappBar: d['whatsapp']?.toString() ?? '',
      sitioWeb: d['sitioWeb']?.toString() ?? '',
      imagenUrl: d['imagenUrl']?.toString() ?? '',
      puntosTrivia: (d['puntosTrivia'] as num?)?.toInt() ?? 30,
      antesDeSalir: (d['antesDeSalir'] as List<dynamic>?)
          ?.map((e) => e.toString()).toList() ??
          // fallback: campo 'consejos' como string separado por "|" o "\n"
          ((d['consejos']?.toString() ?? '').isNotEmpty
            ? (d['consejos'] as String)
                .split(RegExp(r'[|\n]'))
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList()
            : []),
      rating: (d['rating'] as num?)?.toDouble() ?? 0.0,
      totalVotos: (d['totalVotos'] as num?)?.toInt() ?? 0,
      misionEpica: d['misionEpica']?.toString() ?? '',
      // Fotos antiguas: solo tienen imagenUrl → se usa como fachada
      fotoFachada: (d['fotoFachada']?.toString().isNotEmpty == true)
          ? d['fotoFachada'].toString()
          : (d['imagenUrl']?.toString() ?? ''),
      fotoAmbiente: d['fotoAmbiente']?.toString() ?? '',
      fotoTematica: d['fotoTematica']?.toString() ?? '',
      eventoActivo: d['eventoActivo'] as bool? ?? false,
      eventoNombre: d['eventoNombre']?.toString() ?? '',
      descripcionEvento: d['descripcionEvento']?.toString() ?? '',
      eventoHora: d['eventoHora']?.toString() ?? '',
      // codigoFallback: vacío → fallback por código no disponible en esta parada.
      // El operador lo configura en Firebase Console; rota manualmente.
      codigoFallback: d['codigoFallback']?.toString() ?? '',
      adminUids: (d['adminUids'] is List)
          ? (d['adminUids'] as List).map((e) => e.toString()).toList()
          : const [],
      descripcionEN: d['descripcionEN']?.toString() ?? '',
      beneficioPasaporteEN: d['beneficioPasaporteEN']?.toString() ?? '',
      misionEpicaEN: d['misionEpicaEN']?.toString() ?? '',
      eventoNombreEN: d['eventoNombreEN']?.toString() ?? '',
      descripcionEventoEN: d['descripcionEventoEN']?.toString() ?? '',
      antesDeSalirEN: (d['antesDeSalirEN'] is List)
          ? (d['antesDeSalirEN'] as List).map((e) => e.toString()).toList()
          : const [],
    );
  }
}

class CircuitoFestival {
  final String id;
  final String nombre;
  final String ciudad;
  final String tipo;
  final String estado;
  final DateTime fechaInicio;
  final DateTime fechaFin;
  final int paradasTotal;
  final int paradasParaPremio;
  final String premioNombre;
  /// Nombre del premio en inglés (campo `premioNombreEN` en Firestore). Vacío → usa `premioNombre`.
  final String premioNombreEN;
  final String premioEmoji;
  final List<String> gradienteHero;
  final List<ParadaCircuito> paradas;
  /// Ruta local del asset de imagen (ej: 'assets/images/rutas/circuito_rock_mde.jpg')
  /// Si está vacío, se usa el gradiente como fondo hero.
  final String imagenAsset;

  /// Orden de aparición en la sección Pasaportes (1 = primero).
  /// Se lee del campo `ordenDisplay` en Firestore. 999 = sin orden definido.
  final int ordenDisplay;
  /// Texto largo que explica la temática del circuito — qué es, qué va a vivir el usuario.
  /// Se muestra encima de la lista de paradas. Vacío si no está en Firestore.
  final String contexto;
  /// Versión en inglés del campo `contexto`.
  final String contextoEN;
  /// Paso a paso de cómo participar — check-in, trivia, pines, premio final.
  /// Se muestra como lista expandible encima de las paradas. Vacío si no está en Firestore.
  final String instrucciones;
  /// Versión en inglés del campo `instrucciones`.
  final String instruccionesEN;
  /// Nombre del circuito en inglés.
  final String nombreEN;
  /// Skin visual del circuito — ej: 'arcade_sushi', 'rock_nea'. Vacío = genérico.
  final String skin;
  /// Indica si el circuito usa datos de demostración (fighters placeholder)
  final bool esDemoData;
  /// Precios del menú para circuitos tipo Sushi.
  /// Mapa con claves: sushi, sushiSoda, sushiCerveza (valores en COP).
  final Map<String, int> precios;
  /// Control de visibilidad operacional desde Firestore.
  /// true  = aparece en la lista de pasaportes (default cuando el campo no existe).
  /// false = oculto para todos sin necesidad de build ni deploy.
  /// Distinto de `pausado` (que oculta sin borrar) y de `esProspecto` (hardcodeado).
  final bool visible;

  const CircuitoFestival({
    required this.id,
    required this.nombre,
    required this.ciudad,
    required this.tipo,
    required this.estado,
    required this.fechaInicio,
    required this.fechaFin,
    required this.paradasTotal,
    required this.paradasParaPremio,
    required this.premioNombre,
    this.premioNombreEN = '',
    required this.premioEmoji,
    required this.gradienteHero,
    required this.paradas,
    this.imagenAsset = '',
    this.ordenDisplay = 999,
    this.contexto = '',
    this.contextoEN = '',
    this.instrucciones = '',
    this.instruccionesEN = '',
    this.nombreEN = '',
    this.skin = '',
    this.esDemoData = false,
    this.precios = const {},
    this.visible = true,
  });

  factory CircuitoFestival.fromFirestore(String docId, Map<String, dynamic> d,
      List<ParadaCircuito> paradas) {
    return CircuitoFestival(
      id: docId,
      nombre: d['nombre']?.toString() ?? '',
      ciudad: d['ciudad']?.toString() ?? 'Medellín',
      tipo: d['tipo']?.toString() ?? 'mixto',
      estado: d['estado']?.toString() ?? 'proximo',
      fechaInicio: (d['fechaInicio'] as Timestamp?)?.toDate() ?? DateTime.now(),
      fechaFin: (d['fechaFin'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paradasTotal: (d['paradasTotal'] as num?)?.toInt() ?? (d['totalParadas'] as num?)?.toInt() ?? (d['paradas'] as num?)?.toInt() ?? 0,
      paradasParaPremio: (d['paradasParaPremio'] as num?)?.toInt() ?? 0,
      premioNombre: d['premioNombre']?.toString() ?? 'Insignia',
      premioNombreEN: d['premioNombreEN']?.toString() ?? '',
      premioEmoji: d['premioEmoji']?.toString() ?? '🏆',
      gradienteHero: List<String>.from(d['gradienteHero'] as List? ?? ['#1A1A1A', '#2D2D2D']),
      paradas: paradas,
      imagenAsset: d['imagenAsset']?.toString() ?? '',
      ordenDisplay: (d['ordenDisplay'] as num?)?.toInt() ?? 999,
      contexto: d['contexto']?.toString() ?? '',
      contextoEN: d['contextoEN']?.toString() ?? '',
      instrucciones: d['instrucciones']?.toString() ?? '',
      instruccionesEN: d['instruccionesEN']?.toString() ?? '',
      nombreEN: d['nombreEN']?.toString() ?? '',
      skin:     d['skin']?.toString() ?? '',
      esDemoData: d['esDemoData'] as bool? ?? false,
      // visible: null/ausente → true (retrocompatible — circuitos existentes
      // sin el campo siguen apareciendo). Solo false explícito los oculta.
      visible: d['visible'] as bool? ?? true,
      precios: () {
        final raw = d['precios'];
        if (raw is Map) {
          return {
            'sushi':        (raw['sushi'] as num?)?.toInt() ?? 0,
            'sushiSoda':    (raw['sushiSoda'] as num?)?.toInt() ?? 0,
            'sushiCerveza': (raw['sushiCerveza'] as num?)?.toInt() ?? 0,
          };
        }
        return <String, int>{};
      }(),
    );
  }

  bool get esSushi    => skin == 'arcade_sushi' || id == 'sushi_mde_2027';
  bool get esCerveza  => tipo == 'cerveza_artesanal' || skin == 'craft_beer';
  // Un circuito se oculta si visible==false en Firestore.
  // Sin campo o visible==true → se muestra (retrocompatible).
  // Para activar/desactivar: editar campo `visible` en Firebase Console, sin build.
  bool get esProspecto => !visible;

  Color get colorGradienteA {
    try { return Color(int.parse(gradienteHero[0].replaceAll('#', '0xFF'))); }
    catch (_) { return RDSColor.surface; }
  }

  Color get colorGradienteB {
    try {
      return Color(int.parse(
        (gradienteHero.length > 1 ? gradienteHero[1] : gradienteHero[0])
          .replaceAll('#', '0xFF')));
    } catch (_) { return RDSColor.card; }
  }

  // Sushi MDE siempre aparece como activo (lanzamiento manual override)
  bool get esActivo => estado == 'activo' || esSushi;
  bool get esProximo => estado == 'proximo' && !esSushi;

  String get premioTexto =>
      kLang == 'en' && premioNombreEN.isNotEmpty ? premioNombreEN : premioNombre;

  String get etiquetaFecha {
    if (esActivo) return t('Hasta ${_fmtFecha(fechaFin)}', 'Until ${_fmtFecha(fechaFin)}');
    final diff = fechaInicio.difference(DateTime.now()).inDays;
    if (diff == 0) return t('Comienza hoy', 'Starts today');
    if (diff == 1) return t('Comienza mañana', 'Starts tomorrow');
    return t('Desde ${_fmtFecha(fechaInicio)}', 'From ${_fmtFecha(fechaInicio)}');
  }

  static const _meses = ['ene','feb','mar','abr','may','jun','jul','ago','sep','oct','nov','dic'];
  static const _mesesEN = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  static String _fmtFecha(DateTime d) => kLang == 'en'
      ? '${_mesesEN[d.month - 1]} ${d.day}'
      : '${d.day} ${_meses[d.month - 1]}';
}

