// ignore_for_file: use_build_context_synchronously
import 'dart:async';
import 'dart:io' show File, Directory, Platform;
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart' show rootBundle, SystemChrome, DeviceOrientation, Clipboard, ClipboardData;
import 'package:gal/gal.dart' show Gal;
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart' show getApplicationDocumentsDirectory;
import 'package:share_plus/share_plus.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'package:url_launcher/url_launcher.dart' show canLaunchUrl, launchUrl, LaunchMode;

import '../../design_system_rutero.dart' show RDSColor;
import '../../core/constants.dart'
    show t, kLang, RuteroAnalytics, esAdmin, kModoDemo, hashtagsPorContexto;
import '../../models/circuito.dart' show CircuitoFestival;
import '../../services/pasaportes_service.dart' show PasaportesService;
import '../../models/nivel_pasaporte.dart' show NivelPasaporte;

// ─────────────────────────────────────────────────────────────────────────────
//  _SushiArcadeScreen — pantalla arcade para Batalla de Sushi MDE
//  Diseño: fondo #080810, Press Start 2P, scanlines, ticker, tabs arcade
// ─────────────────────────────────────────────────────────────────────────────

// ── Colores del skin arcade ──────────────────────────────────────────────────
class ArcC {
  static const bg     = Color(0xFF080810);
  static const bg2    = Color(0xFF0D0D1A);
  static const panel  = Color(0xFF0F0F20);
  static const gold   = Color(0xFFFFD700);
  static const red    = Color(0xFFFF2200);
  static const red2   = Color(0xFF8B0000);
  static const cyan   = Color(0xFF00E5FF);
  static const cyan2  = Color(0xFF00B8CC);
  static const green  = Color(0xFF00FF44);
  static const silver = Color(0xFFC0C0D0);
  static const bronze = Color(0xFFCD7F32);
  static const pink   = Color(0xFFFF44AA);
  static const fg     = Color(0xFFF0E8FF);
  static const fg2    = Color(0xFFA090C0);
  static const fg3    = Color(0xFF604880);
}

// ── Google Font pixel (Press Start 2P fallback a monospace) ─────────────────
TextStyle pxS(double size, Color color, {double? letterSpacing, FontWeight? weight}) =>
  TextStyle(
    fontFamily: 'PressStart2P',
    fontFamilyFallback: const ['Press Start 2P', 'monospace'],
    fontSize: size,
    color: color,
    letterSpacing: letterSpacing ?? 0.5,
    fontWeight: weight ?? FontWeight.normal,
    decoration: TextDecoration.none,
  );

// ── Modelo liviano para el ranking sushi ─────────────────────────────────────
/// Una sede física de un participante (marca) con varias sedes.
class SushiSede {
  final String id;
  final String barrio;
  final String direccion;
  final String horario;
  final double lat;
  final double lng;
  final String codigoFallback;
  const SushiSede({
    required this.id,
    this.barrio = '',
    this.direccion = '',
    this.horario = '',
    this.lat = 0,
    this.lng = 0,
    this.codigoFallback = '',
  });
}

class SushiFighter {
  final String id;
  final String emoji;
  final String nombre;
  final String restaurante;
  final String barrio;
  final double powerScore;
  final int votos;
  final int presentacion; // 0–100
  final int sabor;
  final int originalidad;
  final bool subiendo;
  final bool esLider;
  final double lat;
  final double lng;
  // Campos reales del formulario de inscripción
  final String descripcion;
  final String tipoSushi;
  final String horario;
  final String direccion;
  final String instagram;
  final String tiktok;
  final String whatsapp;
  final String encargado;
  final String imagenUrl; // URL de Firebase Storage — foto real del plato
  /// Código de 4 dígitos para validación offline cuando GPS falla.
  final String codigoFallback;
  /// Marca (participante). Varias sedes con la misma marca = UN solo participante:
  /// un voto por plato, cuenta 1 de los 10 y 100 XP de check-in una sola vez.
  final String marca;
  /// Id de la parada "principal" de la marca: ahí se guardan votos y pasaporte.
  final String marcaId;
  final List<SushiSede> sedes;

  /// Clave de la parada para pasaporte, votos y ranking.
  String get key => marcaId.isNotEmpty ? marcaId : id;

  /// Sedes donde se puede votar (si no hay lista, la propia).
  List<SushiSede> get sedesVoto => sedes.isNotEmpty
      ? sedes
      : [SushiSede(id: id, barrio: barrio, direccion: direccion, horario: horario,
          lat: lat, lng: lng, codigoFallback: codigoFallback)];

  const SushiFighter({
    required this.id,
    required this.emoji,
    required this.nombre,
    required this.restaurante,
    required this.barrio,
    this.powerScore = 0,
    this.votos = 0,
    this.presentacion = 50,
    this.sabor = 50,
    this.originalidad = 50,
    this.subiendo = false,
    this.esLider = false,
    this.lat = 6.2088,
    this.lng = -75.5679,
    this.descripcion = '',
    this.tipoSushi = '',
    this.horario = '',
    this.direccion = '',
    this.instagram = '',
    this.tiktok = '',
    this.whatsapp = '',
    this.encargado = '',
    this.imagenUrl = '',
    this.codigoFallback = '',
    this.marca = '',
    this.marcaId = '',
    this.sedes = const [],
  });

  factory SushiFighter.fromFirestore(String docId, Map<String, dynamic> d) {
    return SushiFighter(
      id: docId,
      emoji: d['emoji']?.toString() ?? '🍣',
      nombre: d['nombrePlato']?.toString() ?? d['nombre']?.toString() ?? '???',
      restaurante: d['restaurante']?.toString() ?? '',
      barrio: d['barrio']?.toString() ?? '',
      powerScore: (() {
        final total = (d['powerScoreTotal'] as num?)?.toDouble() ?? 0;
        final cnt   = (d['votosCount'] as num?)?.toDouble() ?? 0;
        if (cnt > 0) return (total / cnt).clamp(0.0, 10.0);
        return (d['powerScore'] as num?)?.toDouble() ?? 0;
      })(),
      votos: (d['votosCount'] as num?)?.toInt() ?? (d['votos'] as num?)?.toInt() ?? 0,
      presentacion: (() {
        final total = (d['presentacionTotal'] as num?)?.toDouble() ?? 0;
        final cnt   = (d['votosCount'] as num?)?.toDouble() ?? 0;
        if (cnt > 0) return ((total / cnt) * 10).round().clamp(0, 100);
        return (d['presentacion'] as num?)?.toInt() ?? 0;
      })(),
      sabor: (() {
        final total = (d['saborTotal'] as num?)?.toDouble() ?? 0;
        final cnt   = (d['votosCount'] as num?)?.toDouble() ?? 0;
        if (cnt > 0) return ((total / cnt) * 10).round().clamp(0, 100);
        return (d['sabor'] as num?)?.toInt() ?? 0;
      })(),
      originalidad: (() {
        final total = (d['originalidadTotal'] as num?)?.toDouble() ?? 0;
        final cnt   = (d['votosCount'] as num?)?.toDouble() ?? 0;
        if (cnt > 0) return ((total / cnt) * 10).round().clamp(0, 100);
        return (d['originalidad'] as num?)?.toInt() ?? 0;
      })(),
      subiendo: d['subiendo'] as bool? ?? false,
      esLider: d['esLider'] as bool? ?? false,
      lat: (d['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (d['lng'] as num?)?.toDouble() ?? 0.0,
      descripcion: d['descripcion']?.toString() ?? '',
      tipoSushi: d['tipoSushi']?.toString() ?? '',
      horario: d['horario']?.toString() ?? '',
      direccion: d['direccion']?.toString() ?? '',
      instagram: d['instagram']?.toString() ?? '',
      tiktok: d['tiktok']?.toString() ?? '',
      whatsapp: d['whatsapp']?.toString() ?? '',
      encargado: d['encargado']?.toString() ?? '',
      imagenUrl: d['fotoURL']?.toString() ?? '',
      codigoFallback: d['codigoFallback']?.toString() ?? '',
      marca: d['marca']?.toString() ?? '',
      marcaId: (d['marca']?.toString() ?? '').isEmpty ? '' : (d['marcaId']?.toString() ?? ''),
    );
  }

  /// Une las sedes de una misma marca en UN solo participante.
  /// Los votos viven en la parada principal; las demás sedes aportan solo ubicación.
  static List<SushiFighter> agruparPorMarca(List<SushiFighter> src) {
    final out = <SushiFighter>[];
    final grupos = <String, List<SushiFighter>>{};
    for (final x in src) {
      if (x.marca.isEmpty) { out.add(x); } else { grupos.putIfAbsent(x.marca, () => []).add(x); }
    }
    grupos.forEach((m, l) {
      l.sort((a, b) => a.id.compareTo(b.id));
      final llave = l.first.marcaId.isNotEmpty ? l.first.marcaId : l.first.id;
      final p = l.firstWhere((x) => x.id == llave, orElse: () => l.first);
      final totalVotos = l.fold<int>(0, (s, x) => s + x.votos);
      double pond(double Function(SushiFighter) g) => totalVotos > 0
          ? l.fold<double>(0, (s, x) => s + g(x) * x.votos) / totalVotos
          : g(p);
      out.add(SushiFighter(
        id: p.id,
        emoji: p.emoji,
        nombre: p.nombre,
        restaurante: m,
        barrio: l.length > 1 ? '${l.length} sedes' : p.barrio,
        powerScore: pond((x) => x.powerScore),
        votos: totalVotos,
        presentacion: pond((x) => x.presentacion.toDouble()).round(),
        sabor: pond((x) => x.sabor.toDouble()).round(),
        originalidad: pond((x) => x.originalidad.toDouble()).round(),
        subiendo: p.subiendo,
        esLider: p.esLider,
        lat: p.lat,
        lng: p.lng,
        descripcion: p.descripcion,
        tipoSushi: p.tipoSushi,
        horario: p.horario,
        direccion: p.direccion,
        instagram: p.instagram,
        tiktok: p.tiktok,
        whatsapp: p.whatsapp,
        encargado: p.encargado,
        imagenUrl: p.imagenUrl.isNotEmpty
            ? p.imagenUrl
            : l.firstWhere((x) => x.imagenUrl.isNotEmpty, orElse: () => p).imagenUrl,
        codigoFallback: p.codigoFallback,
        marca: m,
        marcaId: llave,
        sedes: [for (final x in l) SushiSede(id: x.id, barrio: x.barrio,
            direccion: x.direccion, horario: x.horario, lat: x.lat, lng: x.lng,
            codigoFallback: x.codigoFallback)],
      ));
    });
    return out;
  }

  // Demo data con coordenadas reales de zonas sushi en Medellín
  static List<SushiFighter> get demo => [
    const SushiFighter(id:'f0',  emoji:'🌸', nombre:'SAKURA MÁGICO ROLL',  restaurante:'NIKKEI MDE',    barrio:'EL POBLADO', powerScore:9.3, votos:1412, presentacion:94, sabor:91, originalidad:88, esLider:true,  lat:6.2088, lng:-75.5679),
    const SushiFighter(id:'f1',  emoji:'🐉', nombre:'DRAGON TEMPURA',       restaurante:'UMAMI BAR',     barrio:'LAURELES',   powerScore:8.6, votos:923,  presentacion:86, sabor:89, originalidad:84, subiendo:true, lat:6.2305, lng:-75.5888),
    const SushiFighter(id:'f2',  emoji:'🔥', nombre:'FUEGO URAMAKI',        restaurante:'KAZAN SUSHI',   barrio:'ESTADIO',    powerScore:8.1, votos:741,  presentacion:80, sabor:83, originalidad:79,               lat:6.2514, lng:-75.5825),
    const SushiFighter(id:'f3',  emoji:'🌊', nombre:'MAREA ROLL',           restaurante:'SUMIOSHI MDE',  barrio:'ENVIGADO',   powerScore:7.7, votos:618,  presentacion:76, sabor:78, originalidad:76,               lat:6.1706, lng:-75.5852),
    const SushiFighter(id:'f4',  emoji:'⚡', nombre:'RAYO NIGIRI',          restaurante:'TENSAI SUSHI',  barrio:'POBLADO',    powerScore:7.4, votos:556,  presentacion:73, sabor:76, originalidad:72, subiendo:true, lat:6.2060, lng:-75.5658),
    const SushiFighter(id:'f5',  emoji:'🎋', nombre:'BAMBÚ WARRIOR',        restaurante:'YOSHI MDE',     barrio:'LAURELES',   powerScore:7.0, votos:487,  presentacion:69, sabor:71, originalidad:70,               lat:6.2350, lng:-75.5955),
    const SushiFighter(id:'f6',  emoji:'🐟', nombre:'KOI SASHIMI',          restaurante:'KOI MEDELLÍN', barrio:'CENTRO',     powerScore:6.7, votos:421,  presentacion:65, sabor:68, originalidad:67,               lat:6.2518, lng:-75.5636),
    const SushiFighter(id:'f7',  emoji:'🥑', nombre:'CALIFORNIA MDE',       restaurante:'VERDE ROLL',    barrio:'BELÉN',      powerScore:6.3, votos:378,  presentacion:61, sabor:65, originalidad:62,               lat:6.2340, lng:-75.6062),
    const SushiFighter(id:'f8',  emoji:'🦐', nombre:'EBI KAISEN',           restaurante:'KAISEN MDE',    barrio:'SABANETA',   powerScore:6.0, votos:312,  presentacion:58, sabor:62, originalidad:59,               lat:6.1484, lng:-75.6165),
    const SushiFighter(id:'f9',  emoji:'🌙', nombre:'LUNA TEMAKI',          restaurante:'TSUKI BAR',     barrio:'ARANJUEZ',   powerScore:5.6, votos:267,  presentacion:54, sabor:58, originalidad:55,               lat:6.2735, lng:-75.5542),
    const SushiFighter(id:'f10', emoji:'🌺', nombre:'HIBISCUS GUNKAN',      restaurante:'HANAMI MDE',    barrio:'ROBLEDO',    powerScore:5.2, votos:224,  presentacion:50, sabor:54, originalidad:51,               lat:6.2745, lng:-75.6095),
    const SushiFighter(id:'f11', emoji:'🏔️', nombre:'MONTAÑA BENTO',       restaurante:'YAMA SUSHI',    barrio:'BELLO',      powerScore:4.8, votos:198,  presentacion:47, sabor:49, originalidad:46,               lat:6.3380, lng:-75.5600),
    const SushiFighter(id:'f12', emoji:'🎯', nombre:'DIANA MAKI',           restaurante:'DIANA SUSHI',   barrio:'BOSTON',     powerScore:4.4, votos:171,  presentacion:43, sabor:45, originalidad:43,               lat:6.2401, lng:-75.5536),
    const SushiFighter(id:'f13', emoji:'🍃', nombre:'JADE ROLL',            restaurante:'JADE NIKKEI',   barrio:'ITAGÜÍ',     powerScore:4.0, votos:143,  presentacion:39, sabor:41, originalidad:39,               lat:6.1853, lng:-75.5985),
    const SushiFighter(id:'f14', emoji:'🎲', nombre:'RANDOM BOMBER',        restaurante:'SUSHI LAB MDE', barrio:'CENTRO',     powerScore:3.5, votos:112,  presentacion:34, sabor:36, originalidad:34,               lat:6.2459, lng:-75.5713),
  ];
}

// ── Screen principal arcade ───────────────────────────────────────────────────
class SushiArcadeScreen extends StatefulWidget {
  final CircuitoFestival circuito;
  const SushiArcadeScreen({required this.circuito});
  @override
  State<SushiArcadeScreen> createState() => _SushiArcadeScreenState();
}

class _SushiArcadeScreenState extends State<SushiArcadeScreen>
    with TickerProviderStateMixin {

  late final TabController _tabCtrl;
  late final AnimationController _blinkCtrl;
  late final AnimationController _tickerCtrl;
  late final Animation<double> _blinkAnim;

  List<SushiFighter> _fighters = [];
  bool _cargando = true;
  SushiFighter? _fighterSeleccionado;
  int? _fighterSeleccionadoIdx;

  // ── Niveles Sushi ──────────────────────────────────────────────────────────
  List<NivelPasaporte>? _nivelesSushi;
  int _restaurantesVisitados = 0;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this, initialIndex: 0);
    _blinkCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700))
      ..repeat(reverse: true);
    _tickerCtrl = AnimationController(
      vsync: this, duration: const Duration(seconds: 18))
      ..repeat();
    _blinkAnim = CurvedAnimation(parent: _blinkCtrl, curve: Curves.easeInOut);
    _cargarFighters();
    _cargarNivelesSushi();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _blinkCtrl.dispose();
    _tickerCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarFighters() async {
    // Si es demo data, usamos los estáticos
    if (widget.circuito.esDemoData) {
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      setState(() { _fighters = SushiFighter.demo; _cargando = false; });
      return;
    }
    // Producción: cargar desde subcolección paradas ordenadas por powerScore
    try {
      final snap = await FirebaseFirestore.instance
          .collection('circuitos_festivales')
          .doc(widget.circuito.id)
          .collection('paradas')
          .get();
      if (!mounted) return;
      final list = SushiFighter.agruparPorMarca(snap.docs
          .map((d) => SushiFighter.fromFirestore(d.id, d.data()))
          .toList());
      // Ordenar en cliente: powerScore desc, desempate por votos desc
      list.sort((a, b) {
        final cmp = b.powerScore.compareTo(a.powerScore);
        if (cmp != 0) return cmp;
        return b.votos.compareTo(a.votos);
      });
      // Si hay fighters reales (aunque sean pocos), mostrarlos.
      // Solo caer al demo si Firestore está completamente vacío Y es demo data.
      setState(() { _fighters = list; _cargando = false; });
    } catch (_) {
      if (!mounted) return;
      // En error de red, mostrar lista vacía (no el demo inventado)
      setState(() { _fighters = []; _cargando = false; });
    }
  }

  Future<void> _cargarNivelesSushi() async {
    try {
      // Cargar lista de niveles desde Firestore (con caché 30 min)
      final niveles = await PasaportesService.obtenerNivelesSushi();
      // Cargar paradas visitadas del usuario en este circuito
      int visitadas = 0;
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        final snap = await FirebaseFirestore.instance
            .collection('usuarios').doc(uid)
            .collection('pasaportes').doc(widget.circuito.id)
            .collection('paradas').get();
        visitadas = snap.docs.length;
      }
      if (!mounted) return;
      setState(() {
        _nivelesSushi = niveles;
        _restaurantesVisitados = visitadas;
      });
    } catch (e) {
      debugPrint('⚠️ _cargarNivelesSushi error: $e');
      if (!mounted) return;
      setState(() { _nivelesSushi = NivelPasaporte.nivelesSushi; });
    }
  }

  SushiFighter? get _lider =>
      _fighters.isNotEmpty ? _fighters.first : null;

  void _irAFighter(int idx) {
    final f = _fighters[idx];
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => SushiFighterDetalleScreen(
        fighter: f,
        rank: idx + 1,
        circuito: widget.circuito,
      )));
  }



  // ── Ticket XP por acción ──────────────────────────────────────────────────
  List<(String, String, String)> get _xpGuia => [
    ('📍', t('Check-in GPS en restaurante', 'GPS check-in at restaurant'), '+100 XP'),
    ('⭐', t('Calificar el plato (3 dimensiones)', 'Rate the dish (3 dimensions)'), '+150 XP'),
    ('📸', t('Foto de tu experiencia con marca de agua', 'Photo of your experience with watermark'), '+100 XP'),
    ('🏁', t('Completar los 10 restaurantes', 'Complete all 10 restaurants'), '+500 XP'),
    ('🔗', t('Compartir en redes sociales', 'Share on social media'), '+50 XP'),
    ('🏆', t('Liderar el jurado popular (se entrega al cierre)', 'Lead the popular jury (awarded at close)'), '+200 XP'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArcC.bg,
      body: Stack(children: [
        // ── Scanlines overlay ─────────────────────────────────────────────
        Positioned.fill(child: IgnorePointer(child: CustomPaint(
          painter: ScanlinesPainter()))),
        // ── Contenido principal ───────────────────────────────────────────
        SafeArea(
          child: Column(children: [
            // Ticker animado
            _buildTicker(),
            // Header arcade
            _buildHeader(),
            // VS bar
            _buildVsBar(),
            // Tabs
            _buildTabBar(),
            // Contenido del tab
            Expanded(child: _cargando
                ? _buildLoading()
                : TabBarView(
                    controller: _tabCtrl,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _buildTabXP(),
                      _buildTabArena(),
                      _buildTabRanking(),
                      _buildTabJurado(),
                    ])),
          ])),
        // ── Botón volver ─────────────────────────────────────────────────
        Positioned(
          top: MediaQuery.of(context).padding.top + 4,
          left: 8,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: ArcC.bg2,
                border: Border.all(color: ArcC.red.withOpacity(0.6)),
                borderRadius: BorderRadius.circular(4)),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: ArcC.gold, size: 14)))),
      ]));
  }

  // ── Ticker superior ───────────────────────────────────────────────────────
  Widget _buildTicker() {
    final nFighters = _fighters.isNotEmpty ? '${_fighters.length}' : '?';
    final msg = t('⚔ BATALLA DE SUSHI · MDE 2027 ⚔  ★ $nFighters COMPETIDORES · VOTA · GANA XP ★  ⚔ GPS + FOTO CON MARCA DE AGUA ⚔  ★ RUTERO MDE · CRÉAME ALCALDÍA ★  ', '⚔ SUSHI BATTLE · MDE 2027 ⚔  ★ $nFighters COMPETITORS · VOTE · WIN XP ★  ⚔ GPS + WATERMARKED PHOTO ⚔  ★ RUTERO MDE · CRÉAME ALCALDÍA ★  ');
    return Container(
      height: 24,
      color: ArcC.red,
      child: AnimatedBuilder(
        animation: _tickerCtrl,
        builder: (_, __) {
          return ClipRect(child: OverflowBox(
            maxWidth: double.infinity,
            child: Transform.translate(
              offset: Offset(-_tickerCtrl.value * 800, 0),
              child: Row(children: [
                Text(msg + msg, style: pxS(5.5, ArcC.gold, letterSpacing: 1)),
              ]))));
        }));
  }

  // ── Header arcade ─────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      color: ArcC.bg2,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('⚔ RUTERO MDE · 2027 ⚔', style: pxS(5, ArcC.red)),
        const SizedBox(height: 5),
        RichText(text: TextSpan(children: [
          TextSpan(text: 'BATALLA\nDE ', style: pxS(18, ArcC.fg, letterSpacing: 1)),
          TextSpan(text: 'SUSHI', style: pxS(18, ArcC.gold, letterSpacing: 1)),
        ])),
        const SizedBox(height: 8),
        Wrap(spacing: 5, runSpacing: 4, children: [
          _chip(t('⚔ ${_fighters.length} RIVALES', '⚔ ${_fighters.length} RIVALS'), ArcC.red),
          _chip(t('GPS VALIDADO', 'GPS VERIFIED'), ArcC.cyan),
          _chip(widget.circuito.esActivo ? t('EN BATALLA', 'IN BATTLE') : t('PRÓXIMAMENTE', 'COMING SOON'), ArcC.green, blink: true),
          _chip('MEDELLÍN', ArcC.gold),
        ]),
      ]));
  }

  Widget _chip(String label, Color color, {bool blink = false}) {
    final txt = Text(label, style: pxS(5, color));
    final box = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        border: Border.all(color: color.withOpacity(0.5))),
      child: txt);
    if (!blink) return box;
    return FadeTransition(opacity: _blinkAnim, child: box);
  }

  // ── VS bar ────────────────────────────────────────────────────────────────
  Widget _buildVsBar() {
    return Container(
      height: 24,
      color: ArcC.bg,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        Expanded(child: Container(height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              Colors.transparent, ArcC.red])))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text('★ VS ★', style: pxS(7, ArcC.gold))),
        Expanded(child: Container(height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              ArcC.red, Colors.transparent])))),
      ]));
  }

  // ── TabBar arcade ─────────────────────────────────────────────────────────
  Widget _buildTabBar() {
    final labels = ['⭐ XP', '⚔ ARENA', 'RANKING', t('JURADO', 'JURY')];
    return Container(
      color: ArcC.bg2,
      child: TabBar(
        controller: _tabCtrl,
        isScrollable: true,
        indicatorColor: ArcC.red,
        indicatorWeight: 2,
        labelColor: ArcC.gold,
        unselectedLabelColor: ArcC.fg3,
        labelStyle: pxS(7, ArcC.gold),
        unselectedLabelStyle: pxS(7, ArcC.fg3),
        tabs: labels.map((l) => Tab(
          height: 36,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(l, style: pxS(7, ArcC.fg))))).toList()));
  }

  // ── Loading ───────────────────────────────────────────────────────────────
  Widget _buildLoading() {
    return Center(child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FadeTransition(opacity: _blinkAnim,
          child: Text(t('CARGANDO\nBATALLA...', 'LOADING\nBATTLE...'), style: pxS(10, ArcC.red),
            textAlign: TextAlign.center)),
        const SizedBox(height: 20),
        const CircularProgressIndicator(color: ArcC.gold, strokeWidth: 2),
      ]));
  }

  // ══ TAB ARENA ════════════════════════════════════════════════════════════════
  Widget _buildTabArena() {
    final lider = _lider;
    // Estado vacío — aún no hay competidores registrados
    if (_fighters.isEmpty) {
      return Center(child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          FadeTransition(opacity: _blinkAnim,
            child: const Text('⚔', style: TextStyle(fontSize: 48))),
          const SizedBox(height: 16),
          Text('INSCRIPCIONES\nABIERTAS', style: pxS(14, ArcC.red),
            textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(t('LOS FIGHTERS SE REVELARÁN\nPRÓXIMAMENTE', 'THE FIGHTERS WILL BE\nREVEALED SOON'), style: pxS(6, ArcC.fg3),
            textAlign: TextAlign.center),
        ])));
    }
    return ListView(padding: const EdgeInsets.only(bottom: 80), children: [
      // Leader banner
      if (lider != null) _buildLeaderBanner(lider),
      // Selector "Elige tu rival"
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
        child: Row(children: [
          Text(t('⚔ ELIGE TU RIVAL', '⚔ CHOOSE YOUR RIVAL'), style: pxS(7, ArcC.fg)),
          const Spacer(),
          FadeTransition(opacity: _blinkAnim,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              color: ArcC.red,
              child: Text('${_fighters.length} FIGHTERS', style: pxS(7, ArcC.gold)))),
        ])),
      // Grid 3 columnas — tap abre pantalla detalle
      _buildCharGrid(),
      // Instrucción tap
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
        child: Text(t('⚔ TOCA UN RIVAL PARA VER SU FICHA Y VOTAR', '⚔ TAP A RIVAL TO SEE THEIR CARD AND VOTE'),
          style: pxS(4.5, ArcC.fg3), textAlign: TextAlign.center)),
      // Legal
      _buildLegal(),
    ]);
  }

  // ── Leader banner ─────────────────────────────────────────────────────────
  Widget _buildLeaderBanner(SushiFighter lider) {
    final tieneImagen = lider.imagenUrl.isNotEmpty;
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => SushiFighterDetalleScreen(
          fighter: lider,
          rank: 1,
          circuito: widget.circuito))),
      child: FadeTransition(
        opacity: _blinkAnim,
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          decoration: BoxDecoration(
            color: ArcC.bg2,
            border: Border.all(color: ArcC.gold, width: 1.5),
            boxShadow: [
              BoxShadow(color: ArcC.gold.withOpacity(0.18),
                blurRadius: 16, spreadRadius: 3)]),
          child: Column(children: [
            // — Header badge
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 7),
              color: ArcC.gold.withOpacity(0.12),
              child: Text(t('★ LIDER DE LA BATALLA ★', '★ BATTLE LEADER ★'),
                style: pxS(6, ArcC.gold), textAlign: TextAlign.center)),
            // — Foto del plato (o emoji fallback)
            if (tieneImagen)
              Stack(children: [
                // Imagen real del plato
                ClipRect(
                  child: SizedBox(
                    width: double.infinity,
                    height: 200,
                    child: Image(image: CachedNetworkImageProvider(lider.imagenUrl),
                      fit: BoxFit.cover,
                      loadingBuilder: (ctx, child, prog) => prog == null
                          ? child
                          : Container(
                              height: 200,
                              color: ArcC.bg2,
                              child: Center(child: CircularProgressIndicator(
                                color: ArcC.gold,
                                value: prog.expectedTotalBytes != null
                                    ? prog.cumulativeBytesLoaded / prog.expectedTotalBytes!
                                    : null))),
                      errorBuilder: (_, __, ___) => Container(
                        height: 200, color: ArcC.bg2,
                        child: Center(child: Text(lider.emoji,
                          style: const TextStyle(fontSize: 56)))),
                    ))),
                // Gradiente inferior sobre la imagen
                Positioned(
                  bottom: 0, left: 0, right: 0,
                  child: Container(
                    height: 90,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          ArcC.bg2.withOpacity(0.95),
                        ])))),
                // Nombre + restaurante sobre la imagen
                Positioned(
                  bottom: 10, left: 12, right: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center, children: [
                    Text(lider.nombre,
                      style: pxS(8.5, ArcC.gold),
                      textAlign: TextAlign.center,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 3),
                    Text('${lider.restaurante} · ${lider.barrio}',
                      style: pxS(5, ArcC.cyan), textAlign: TextAlign.center),
                  ])),
              ])
            else
              // Fallback: emoji grande centrado
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(children: [
                  Text(lider.emoji, style: const TextStyle(fontSize: 56)),
                  const SizedBox(height: 8),
                  Text(lider.nombre, style: pxS(9, ArcC.gold),
                    textAlign: TextAlign.center,
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Text('${lider.restaurante} · ${lider.barrio}',
                    style: pxS(5, ArcC.cyan)),
                ])),
            // — Power Score + votos
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              color: ArcC.gold.withOpacity(0.06),
              child: Column(children: [
                Text(lider.powerScore.toStringAsFixed(1),
                  style: pxS(20, ArcC.gold)),
                Text(t('POWER SCORE · ${_fmt(lider.votos)} VOTOS', 'POWER SCORE · ${_fmt(lider.votos)} VOTES'),
                  style: pxS(5, ArcC.fg3)),
              ])),
          ]))));
  }

  // ── Char grid ─────────────────────────────────────────────────────────────
  Widget _buildCharGrid() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Fix #2 — leyenda de bordes de color
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: Wrap(spacing: 10, runSpacing: 4, children: [
          _legendChip(t('👑 LÍDER', '👑 LEADER'), ArcC.gold),
          _legendChip(t('▲ SUBIENDO', '▲ RISING'), ArcC.cyan),
          _legendChip(t('⚔ TOCA PARA RETAR', '⚔ TAP TO CHALLENGE'), ArcC.fg2),
        ])),
      Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 0.72,
          crossAxisSpacing: 6,
          mainAxisSpacing: 6),
        itemCount: _fighters.length,
        itemBuilder: (_, i) => _buildCharSlot(i))),
    ]);
  }

  Widget _legendChip(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
      border: Border.all(color: color.withOpacity(0.6)),
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(2)),
    child: Text(label, style: pxS(4.5, color)));

  Widget _buildCharSlot(int idx) {
    final f = _fighters[idx];
    final hpPct = (f.powerScore / 10).clamp(0.0, 1.0);
    final borderColor = f.esLider
        ? ArcC.gold
        : f.subiendo
            ? ArcC.cyan.withOpacity(0.7)
            : ArcC.red.withOpacity(0.25);
    const isSelected = false; // Sin selección embebida — se abre pantalla separada

    return GestureDetector(
      onTap: () => _irAFighter(idx),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: ArcC.panel,
          border: Border.all(
            color: isSelected ? ArcC.gold : borderColor,
            width: isSelected ? 2 : 1),
          boxShadow: f.esLider
              ? [BoxShadow(color: ArcC.gold.withOpacity(0.15),
                  blurRadius: 8)]
              : null),
        child: Column(children: [
          // Foto del plato si existe, emoji como fallback
          if (f.imagenUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image(image: CachedNetworkImageProvider(f.imagenUrl),
                width: 48, height: 48, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                  Text(f.emoji, style: const TextStyle(fontSize: 28))))
          else
            Text(f.emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(height: 4),
          Text(f.nombre, style: pxS(5.5, ArcC.fg),
            textAlign: TextAlign.center, maxLines: 2,
            overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(f.restaurante, style: pxS(5, ArcC.cyan),
            textAlign: TextAlign.center, maxLines: 1,
            overflow: TextOverflow.ellipsis),
          const SizedBox(height: 5),
          // HP bar
          Container(
            height: 5,
            decoration: BoxDecoration(
              color: Colors.black,
              border: Border.all(color: ArcC.red.withOpacity(0.2))),
            child: FractionallySizedBox(
              widthFactor: hpPct,
              alignment: Alignment.centerLeft,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [ArcC.red2, ArcC.gold]))))),
          const SizedBox(height: 4),
          Text(f.powerScore.toStringAsFixed(1), style: pxS(9, ArcC.gold)),
          Text('${_fmt(f.votos)}v', style: pxS(5, ArcC.fg3)),
        ])));
  }

  // ── Fighter detail card ───────────────────────────────────────────────────
  // ══ TAB RANKING ══════════════════════════════════════════════════════════════
  Widget _buildTabRanking() {
    return ListView(padding: const EdgeInsets.only(bottom: 80), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
        child: Row(children: [
          Text('⚔ POWER RANKING', style: pxS(7, ArcC.fg)),
          const Spacer(),
          FadeTransition(opacity: _blinkAnim,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              color: ArcC.red,
              child: Text('LIVE', style: pxS(5, ArcC.gold)))),
        ])),
      ...List.generate(_fighters.length, (i) {
        final f = _fighters[i];
        final rank = i + 1;
        Color borderLeft;
        Color numColor;
        if (rank == 1) { borderLeft = ArcC.gold; numColor = ArcC.gold; }
        else if (rank == 2) { borderLeft = ArcC.silver; numColor = ArcC.silver; }
        else if (rank == 3) { borderLeft = ArcC.bronze; numColor = ArcC.bronze; }
        else { borderLeft = Colors.transparent; numColor = ArcC.fg3; }

        return GestureDetector(
          onTap: () => _irAFighter(i),
          child: Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: ArcC.panel,
              border: Border(
                left: BorderSide(color: borderLeft, width: 4),
                right: BorderSide(color: ArcC.red.withOpacity(0.12)),
                top: BorderSide(color: ArcC.red.withOpacity(0.12)),
                bottom: BorderSide(color: ArcC.red.withOpacity(0.12)))),
            child: Row(children: [
              SizedBox(width: 32,
                child: Text('$rank', style: pxS(13, numColor),
                  textAlign: TextAlign.center)),
              const SizedBox(width: 8),
              // Foto del plato si existe, emoji como fallback
              if (f.imagenUrl.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Image(image: CachedNetworkImageProvider(f.imagenUrl),
                    width: 52, height: 52, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                      Text(f.emoji, style: const TextStyle(fontSize: 28))))
              else
                Text(f.emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 10),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(f.nombre, style: pxS(7, ArcC.fg),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(f.restaurante, style: pxS(6, ArcC.cyan),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(f.barrio, style: pxS(5.5, ArcC.fg3),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                // Mini bar
                Container(height: 5,
                  color: Colors.black,
                  child: FractionallySizedBox(
                    widthFactor: (f.powerScore / 10).clamp(0.0, 1.0),
                    alignment: Alignment.centerLeft,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [ArcC.red2, ArcC.gold]))))),
              ])),
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(f.powerScore.toStringAsFixed(1), style: pxS(13, ArcC.gold)),
                const SizedBox(height: 4),
                Text('${_fmt(f.votos)} v', style: pxS(5.5, ArcC.fg3)),
              ]),
            ])));
      }),
      _buildLegal(),
    ]);
  }

  // ══ TAB JURADO ═══════════════════════════════════════════════════════════════
  Widget _buildTabJurado() {
    final miUid = FirebaseAuth.instance.currentUser?.uid;

    // Lee desde ranking_jurado — subcolección de circuitos_festivales.
    // El fallback de voto escribe aquí directamente (un doc por uid, con merge).
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('circuitos_festivales')
          .doc(widget.circuito.id)
          .collection('ranking_jurado')
          .orderBy('xp', descending: true)
          .limit(20)
          .snapshots(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: ArcC.cyan));
        }

        if (snap.hasError) {
          debugPrint('⚠️ ranking_jurado error: ${snap.error}');
          return _buildTabJuradoDesdeInscripciones(miUid);
        }

        // ── Leer docs — ya vienen uno por uid, ordenados por xp ─────────────
        final Map<String, Map<String, dynamic>> porUid = {};
        for (final doc in snap.data?.docs ?? []) {
          final d = doc.data() as Map<String, dynamic>;
          final uid = (d['uid'] ?? doc.id).toString();
          if (uid.isEmpty) continue;
          porUid[uid] = {
            'uid':      uid,
            'nickname': (d['nickname'] as String?)?.isNotEmpty == true
                ? d['nickname'] as String
                : uid.substring(0, 8).toUpperCase(),
            'emoji':    d['emoji'] as String? ?? '🍣',
            'votos':    (d['votos'] as num?)?.toInt() ?? 0,
            'fotos':    (d['fotos'] as num?)?.toInt() ?? 0,
            'xp':       (d['xp'] as num?)?.toInt() ?? 0,
          };
        }

        // Si ranking_jurado está vacío (votos anteriores al fix), fallback
        if (porUid.isEmpty) {
          return _buildTabJuradoDesdeInscripciones(miUid);
        }

        // Ordenar por XP descendente, top 10
        final ranking = porUid.values.toList()
          ..sort((a, b) => (b['xp'] as int).compareTo(a['xp'] as int));
        final top10 = ranking.take(10).toList();

        if (top10.isEmpty) {
          return ListView(padding: const EdgeInsets.only(bottom: 80), children: [
            const SizedBox(height: 60),
            Center(child: Column(children: [
              const Text('🍣', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text(t('¡Sé el primero en votar!', 'Be the first to vote!'), style: pxS(9, ArcC.cyan)),
              const SizedBox(height: 6),
              Text(t('El ranking se genera con los votos\ndel Jurado Popular', 'The ranking is built from the votes\nof the Popular Jury'),
                style: pxS(6, ArcC.fg3), textAlign: TextAlign.center),
            ])),
            _buildLegal(),
          ]);
        }

        final top1 = top10.first;
        final maxXp = (top1['xp'] as int).toDouble().clamp(1, double.infinity);

        return ListView(padding: const EdgeInsets.only(bottom: 80), children: [
          // ── Top 1 destacado ────────────────────────────────────────────
          Container(
            margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ArcC.panel,
              border: Border.all(
                color: (top1['uid'] == miUid) ? ArcC.gold : ArcC.cyan,
                width: 2)),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                color: (top1['uid'] == miUid) ? ArcC.gold : ArcC.cyan,
                child: Text(
                  (top1['uid'] == miUid) ? t('⭐ JURADO #1 — TÚ', '⭐ JURY #1 — YOU') : t('👾 JURADO #1', '👾 JURY #1'),
                  style: pxS(7, ArcC.bg))),
              const SizedBox(height: 10),
              Text(top1['emoji'] as String, style: const TextStyle(fontSize: 42)),
              const SizedBox(height: 6),
              Text(top1['nickname'] as String, style: pxS(11, ArcC.cyan)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 4, children: [
                _juradoBadge(t('${top1['votos']} VOTOS ★', '${top1['votos']} VOTES ★'), ArcC.gold),
                _juradoBadge(t('${top1['fotos']} FOTOS 📤', '${top1['fotos']} PHOTOS 📤'), ArcC.pink),
              ]),
              const SizedBox(height: 10),
              Text('${_fmt(top1['xp'] as int)} XP', style: pxS(22, ArcC.cyan)),
              const SizedBox(height: 3),
              Text(t('★ LÍDER DEL JURADO POPULAR ★', '★ POPULAR JURY LEADER ★'), style: pxS(6, ArcC.green)),
            ])),

          // ── Header ranking ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: Row(children: [
              Text(t('JURADO POPULAR', 'POPULAR JURY'), style: pxS(8, ArcC.fg)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                color: ArcC.gold.withOpacity(0.2),
                child: Text('TOP ${top10.length}', style: pxS(6, ArcC.gold))),
            ])),

          // ── Tu posición real (si no estás en el top 10) ────────────────
          if (miUid != null && !top10.any((j) => j['uid'] == miUid))
            _MiPosicionJurado(
              circuitoId: widget.circuito.id,
              miUid: miUid,
              xpTop10: top10.last['xp'] as int),

          // ── Lista ranking ──────────────────────────────────────────────
          ...List.generate(top10.length, (i) {
            final j = top10[i];
            final isTop = i < 3;
            final esMio = j['uid'] == miUid;
            final xp = j['xp'] as int;
            final fraccion = (xp / maxXp).clamp(0.0, 1.0);

            return Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: esMio ? ArcC.gold.withOpacity(0.07) : ArcC.panel,
                border: Border(
                  left: BorderSide(
                    color: esMio ? ArcC.gold : (isTop ? ArcC.cyan : Colors.transparent),
                    width: 4),
                  right: BorderSide(color: ArcC.cyan.withOpacity(0.12)),
                  top: BorderSide(color: ArcC.cyan.withOpacity(0.12)),
                  bottom: BorderSide(color: ArcC.cyan.withOpacity(0.12)))),
              child: Row(children: [
                SizedBox(width: 32,
                  child: Text('${i + 1}',
                    style: pxS(13, esMio ? ArcC.gold : (isTop ? ArcC.cyan : ArcC.fg3)),
                    textAlign: TextAlign.center)),
                const SizedBox(width: 8),
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: esMio ? ArcC.gold.withOpacity(0.7) : ArcC.cyan.withOpacity(0.5),
                      width: 2)),
                  child: Center(child: Text(j['emoji'] as String,
                    style: const TextStyle(fontSize: 20)))),
                const SizedBox(width: 10),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: Text(j['nickname'] as String,
                      style: pxS(7, esMio ? ArcC.gold : ArcC.fg),
                      overflow: TextOverflow.ellipsis)),
                    if (esMio) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        color: ArcC.gold.withOpacity(0.2),
                        child: Text('TÚ', style: pxS(5, ArcC.gold))),
                    ],
                  ]),
                  const SizedBox(height: 5),
                  Wrap(spacing: 4, runSpacing: 3, children: [
                    _juradoBadge('${j['votos']} ★', ArcC.gold),
                    _juradoBadge('📤 ${j['fotos']}', ArcC.pink),
                  ]),
                  const SizedBox(height: 5),
                  // XP bar
                  Container(height: 4, color: Colors.black,
                    child: FractionallySizedBox(
                      widthFactor: fraccion,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: esMio
                              ? [ArcC.gold.withOpacity(0.7), ArcC.gold]
                              : [ArcC.cyan2, ArcC.cyan]))))),
                ])),
                const SizedBox(width: 10),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(_fmt(xp), style: pxS(10, esMio ? ArcC.gold : ArcC.cyan)),
                  const SizedBox(height: 3),
                  Text('XP', style: pxS(5.5, ArcC.fg3)),
                ]),
              ]));
          }),

          // ── Posición del usuario si no está en top 10 ─────────────────
          if (miUid != null && !top10.any((j) => j['uid'] == miUid))
            Builder(builder: (_) {
              final posIdx = ranking.indexWhere((j) => j['uid'] == miUid);
              if (posIdx < 0) return const SizedBox.shrink();
              final miData = ranking[posIdx];
              final xpMio = miData['xp'] as int;
              return Container(
                margin: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ArcC.gold.withOpacity(0.07),
                  border: Border.all(color: ArcC.gold.withOpacity(0.4), width: 1)),
                child: Row(children: [
                  Text('· · ·', style: pxS(10, ArcC.fg3)),
                  const SizedBox(width: 10),
                  Text('#${posIdx + 1}', style: pxS(13, ArcC.gold)),
                  const SizedBox(width: 10),
                  Text(miData['emoji'] as String, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    Row(children: [
                      Flexible(child: Text(miData['nickname'] as String,
                        style: pxS(7, ArcC.gold), overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        color: ArcC.gold.withOpacity(0.2),
                        child: Text('TÚ', style: pxS(5, ArcC.gold))),
                    ]),
                    const SizedBox(height: 4),
                    Text(t('Sigue votando para subir al Top 10', 'Keep voting to climb into the Top 10'), style: pxS(5.5, ArcC.fg3)),
                  ])),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(_fmt(xpMio), style: pxS(10, ArcC.gold)),
                    Text('XP', style: pxS(5.5, ArcC.fg3)),
                  ]),
                ]));
            }),

          _buildLegal(),
        ]);
      },
    );
  }

  // Fallback: construye ranking leyendo votos desde usuarios/{uid}/votos_sushi
  // o mostrando solo al usuario actual si tiene votos registrados en su perfil.
  Widget _buildTabJuradoDesdeInscripciones(String? miUid) {
    // Leer colección usuarios/{miUid}/votos para construir la posición del usuario
    if (miUid == null) {
      return ListView(padding: const EdgeInsets.only(bottom: 80), children: [
        const SizedBox(height: 60),
        Center(child: Column(children: [
          const Text('🍣', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text(t('Inicia sesión para ver el ranking', 'Sign in to see the ranking'), style: pxS(9, ArcC.cyan)),
        ])),
        _buildLegal(),
      ]);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('usuarios')
          .doc(miUid)
          .collection('votos_sushi')
          .snapshots(),
      builder: (ctx2, snap2) {
        if (snap2.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: ArcC.cyan));
        }

        final misVotos = snap2.data?.docs.length ?? 0;
        final tieneFotos = snap2.data?.docs
            .where((d) => ((d.data() as Map)['fotoUrl'] as String? ?? '').isNotEmpty)
            .length ?? 0;
        final miXp = misVotos * 250 + tieneFotos * 100;
        final miNick = FirebaseAuth.instance.currentUser?.displayName
            ?? miUid.substring(0, 8).toUpperCase();

        return ListView(padding: const EdgeInsets.only(bottom: 80), children: [
          // Banner info
          Container(
            margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ArcC.panel,
              border: Border.all(color: ArcC.gold, width: 2)),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                color: ArcC.gold,
                child: Text(t('⭐ TU POSICIÓN', '⭐ YOUR POSITION'), style: pxS(7, ArcC.bg))),
              const SizedBox(height: 10),
              const Text('🍣', style: TextStyle(fontSize: 42)),
              const SizedBox(height: 6),
              Text(miNick, style: pxS(11, ArcC.gold)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 4, children: [
                _juradoBadge(t('$misVotos VOTOS ★', '$misVotos VOTES ★'), ArcC.gold),
                _juradoBadge(t('$tieneFotos FOTOS 📤', '$tieneFotos PHOTOS 📤'), ArcC.pink),
              ]),
              const SizedBox(height: 10),
              Text('${_fmt(miXp)} XP', style: pxS(22, ArcC.cyan)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ArcC.cyan.withOpacity(0.07),
                  border: Border.all(color: ArcC.cyan.withOpacity(0.3))),
                child: Text(
                  t('El ranking completo estará disponible\ncuando se habiliten los permisos de lectura\nen Firestore → votos_sushi', 'The full ranking will be available\nonce read permissions are enabled\nin Firestore → votos_sushi'),
                  style: pxS(5.5, ArcC.fg3), textAlign: TextAlign.center)),
            ])),
          _buildLegal(),
        ]);
      },
    );
  }

  Widget _juradoBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        border: Border.all(color: color.withOpacity(0.35))),
      child: Text(label, style: pxS(5.5, color)));
  }

  // ══ TAB XP ═══════════════════════════════════════════════════════════════════
  Widget _buildPreciosCard() {
    final p = widget.circuito.precios;
    if (p.isEmpty || (p['sushi'] ?? 0) == 0) return const SizedBox.shrink();
    String _fmt(int v) => '\$${v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
    final items = [
      ('🍣', 'Sushi', p['sushi'] ?? 0),
      ('🥤', 'Sushi + Soda Hatsu', p['sushiSoda'] ?? 0),
      ('🍺', 'Sushi + Cerveza', p['sushiCerveza'] ?? 0),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ArcC.panel,
        border: Border.all(color: ArcC.gold.withOpacity(0.4))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t('💴 PRECIOS DEL MENÚ', '💴 MENU PRICES'), style: pxS(7, ArcC.gold)),
        const SizedBox(height: 10),
        ...items.map((item) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Text(item.$1, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(child: Text(item.$2,
              style: const TextStyle(fontSize: 13, color: ArcC.fg2,
                decoration: TextDecoration.none))),
            Text(_fmt(item.$3), style: pxS(9, ArcC.green)),
          ]))),
      ]));
  }

  // ── Widget de nivel del usuario en el circuito Sushi ──────────────────────
  Widget _buildNivelSushiCard() {
    final nivelActual = NivelPasaporte.actualConLista(
      _restaurantesVisitados,
      esSushi: true,
      totalSitios: widget.circuito.paradasTotal,
      listaSushi: _nivelesSushi,
    );
    final proximo = NivelPasaporte.proximoConLista(
      _restaurantesVisitados,
      esSushi: true,
      totalSitios: widget.circuito.paradasTotal,
      listaSushi: _nivelesSushi,
    );

    // Sin nivel aún (0 restaurantes visitados)
    if (nivelActual == null) {
      return Container(
        margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ArcC.panel,
          border: Border.all(color: ArcC.cyan.withOpacity(0.35))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('🍣 TU NIVEL SUSHI', '🍣 YOUR SUSHI LEVEL'), style: pxS(7, ArcC.cyan)),
          const SizedBox(height: 10),
          Text(t('Visita tu primer restaurante para desbloquear tu nivel.', 'Visit your first restaurant to unlock your level.'),
            style: const TextStyle(fontSize: 13, color: ArcC.fg2,
              decoration: TextDecoration.none, height: 1.4)),
          if (proximo != null) ...[
            const SizedBox(height: 8),
            Text(t('Próximo: ${proximo.emoji} ${proximo.nombreT} — desde ${proximo.minMuseos} restaurante${proximo.minMuseos == 1 ? '' : 's'}', 'Next: ${proximo.emoji} ${proximo.nombreT} — from ${proximo.minMuseos} restaurant${proximo.minMuseos == 1 ? '' : 's'}'),
              style: pxS(6.5, ArcC.fg3)),
          ],
        ]));
    }

    // Con nivel activo — mostrar progreso
    final totalSitios = widget.circuito.paradasTotal > 0
        ? widget.circuito.paradasTotal
        : (_nivelesSushi?.last.minMuseos ?? 11);
    final progresoPct = (totalSitios > 0
        ? (_restaurantesVisitados / totalSitios).clamp(0.0, 1.0)
        : 0.0);

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ArcC.panel,
        border: Border.all(color: ArcC.gold.withOpacity(0.45))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t('🍣 TU NIVEL SUSHI', '🍣 YOUR SUSHI LEVEL'), style: pxS(7, ArcC.gold)),
        const SizedBox(height: 12),
        // Nivel actual
        Row(children: [
          Text(nivelActual.emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(nivelActual.nombreT.toUpperCase(),
              style: pxS(9, ArcC.fg)),
            const SizedBox(height: 2),
            Text(nivelActual.descripcionT,
              style: const TextStyle(fontSize: 11.5, color: ArcC.fg3,
                decoration: TextDecoration.none, height: 1.4)),
          ])),
        ]),
        const SizedBox(height: 12),
        // Barra de progreso
        Row(children: [
          Text(t('$_restaurantesVisitados / $totalSitios restaurantes', '$_restaurantesVisitados / $totalSitios restaurants'),
            style: pxS(6.5, ArcC.fg3)),
          const Spacer(),
          if (proximo != null)
            Text(t('Siguiente: ${proximo.emoji} ${proximo.nombreT}', 'Next: ${proximo.emoji} ${proximo.nombreT}'),
              style: pxS(6.5, ArcC.cyan)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: progresoPct,
            minHeight: 6,
            backgroundColor: ArcC.bg,
            valueColor: AlwaysStoppedAnimation<Color>(
              proximo == null ? ArcC.gold : ArcC.green),
          )),
        if (proximo == null) ...[
          const SizedBox(height: 8),
          Text(t('⚡ ¡Leyenda del Sushi! Completaste el circuito.', '⚡ Sushi Legend! You completed the circuit.'),
            style: pxS(6.5, ArcC.gold)),
        ],
      ]));
  }

  Widget _buildTabXP() {
    final c = widget.circuito;
    return ListView(padding: const EdgeInsets.only(bottom: 80), children: [
      // ── 1. Nivel personal — lo más relevante para el usuario ─────────────
      _buildNivelSushiCard(),
      // ── 2. Cómo ganar XP ─────────────────────────────────────────────────
      Container(
        margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ArcC.panel,
          border: Border.all(color: ArcC.gold.withOpacity(0.25))),
        child: Column(children: [
          Text(t('⭐ CÓMO GANAR XP', '⭐ HOW TO EARN XP'), style: pxS(7, ArcC.gold)),
          const SizedBox(height: 10),
          ..._xpGuia.map((xp) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Text(xp.$1, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 10),
              Expanded(child: Text(xp.$2,
                style: const TextStyle(fontSize: 13, color: ArcC.fg2,
                  decoration: TextDecoration.none, height: 1.4))),
              Text(xp.$3, style: pxS(9, ArcC.green)),
            ]))),
        ])),
      // ── 3. Reglas de la batalla ───────────────────────────────────────────
      Container(
        margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ArcC.panel,
          border: Border.all(color: ArcC.red.withOpacity(0.2))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('⚔ REGLAS DE LA BATALLA', '⚔ BATTLE RULES'), style: pxS(6, ArcC.red)),
          const SizedBox(height: 10),
          _regla('1', t('Debes tomar foto de tu factura — es obligatorio para participar', 'You must take a photo of your receipt — required to take part')),
          _regla('2', t('GPS obligatorio — debes estar en el restaurante para votar', 'GPS required — you must be at the restaurant to vote')),
          _regla('3', t('Un voto por restaurante — no puedes repetir', 'One vote per restaurant — no repeats')),
          _regla('4', t('Califica las 3 dimensiones: presentación, sabor y originalidad', 'Rate all 3 dimensions: presentation, taste and originality')),
          _regla('5', t('La foto de la experiencia es opcional pero suma +100 XP adicionales', 'The experience photo is optional but adds +100 XP')),
          _regla('6', t('El PowerScore final = promedio ponderado de todos los votos', 'The final PowerScore = weighted average of all votes')),
        ])),
      // ── 4. Premios ────────────────────────────────────────────────────────
      Container(
        margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ArcC.panel,
          border: Border.all(color: ArcC.gold.withOpacity(0.5))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(t('🏆 PREMIOS', '🏆 PRIZES'), style: pxS(8, ArcC.gold)),
            const SizedBox(width: 8),
            Text(t('BATALLA DE SUSHI MDE 2027', 'SUSHI BATTLE MDE 2027'), style: pxS(5, ArcC.fg3)),
          ]),
          const SizedBox(height: 2),
          Container(height: 1, color: ArcC.gold.withOpacity(0.3),
            margin: const EdgeInsets.only(bottom: 12)),
          _premioItem('🥇', t('#1 en ranking — Consola retro', '#1 in the ranking — Retro console'),
            t('Comensal — Mayor puntaje acumulado en app', 'Diner — Highest score accumulated in the app'), ArcC.gold),
          _premioItem('🎮', t('Consola retro al azar', 'Random retro console'),
            t('Comensal — Sorteo entre todos los participantes', 'Diner — Raffle among all participants'), ArcC.cyan),
          _premioItem('🍱', t('10 anchetas productos asiáticos JP + KR', '10 gift baskets of Japanese + Korean Asian products'),
            t('Comensales — Sorteo', 'Diners — Raffle'), ArcC.green),
          _premioItem('🎟️', t('10 bonos cortesía', '10 complimentary vouchers'),
            t('Comensales — Sorteo', 'Diners — Raffle'), ArcC.fg2),
          _premioItem('🖼️', t('Cuadro consola dorado', 'Golden console frame'),
            t('Restaurante ganador', 'Winning restaurant'), ArcC.gold),
          const SizedBox(height: 4),
          Text(
            t('* Los sorteos se realizan al cierre del evento entre todos los comensales que votaron.', '* Raffles are held at the end of the event among all diners who voted.'),
            style: pxS(4, ArcC.fg3)),
        ])),
      // ── 5. Precios (solo si están configurados en Firestore) ─────────────
      _buildPreciosCard(),
      // ── 6. Sobre el circuito — colapsable, al fondo ──────────────────────
      if (c.contexto.isNotEmpty || c.instrucciones.isNotEmpty)
        const SizedBox(height: 10),
      if (c.contexto.isNotEmpty)
        _SushiInfoCard(
          titulo: t('🍣 SOBRE ESTE CIRCUITO', '🍣 ABOUT THIS CIRCUIT'),
          // En inglés usa contextoEN (lo genera la traducción automática); si aún no existe, cae al español
          contenido: kLang == 'en' && c.contextoEN.isNotEmpty ? c.contextoEN : c.contexto,
          acento: ArcC.fg3,
        ),
      if (c.instrucciones.isNotEmpty)
        _SushiInfoCard(
          titulo: t('📋 BASES Y CONDICIONES', '📋 TERMS AND CONDITIONS'),
          contenido: kLang == 'en' && c.instruccionesEN.isNotEmpty ? c.instruccionesEN : c.instrucciones,
          acento: ArcC.fg3,
        ),
      _buildLegal(),
    ]);
  }

  Widget _premioItem(String emoji, String nombre, String categoria, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 10),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(nombre,
            style: TextStyle(fontSize: 13, color: color,
              fontWeight: FontWeight.w700, decoration: TextDecoration.none)),
          Text(categoria,
            style: const TextStyle(fontSize: 11, color: ArcC.fg3,
              decoration: TextDecoration.none)),
        ])),
      ]));
  }

  Widget _regla(String num, String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 24, height: 24,
          color: ArcC.red.withOpacity(0.2),
          child: Center(child: Text(num, style: pxS(7, ArcC.red)))),
        const SizedBox(width: 10),
        Expanded(child: Text(texto,
          style: const TextStyle(fontSize: 13, color: ArcC.fg2,
            height: 1.5, decoration: TextDecoration.none))),
      ]));
  }

  // ── Legal footer ──────────────────────────────────────────────────────────
  Widget _buildLegal() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Text(
        'DNDA 1-2025-110420 · CRÉAME ALCALDÍA DE MEDELLÍN\n'
        'PARTICIPANTE BTIF 2026 · RUTERO MDE®',
        style: pxS(4.5, ArcC.fg3), textAlign: TextAlign.center));
  }

  String _fmt(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }
}

// ── Card info circuito (contexto / instrucciones) — estilo arcade Sushi ───────
class _SushiInfoCard extends StatefulWidget {
  final String titulo;
  final String contenido;
  final Color acento;
  const _SushiInfoCard({required this.titulo, required this.contenido, required this.acento});
  @override
  State<_SushiInfoCard> createState() => _SushiInfoCardState();
}

class _SushiInfoCardState extends State<_SushiInfoCard> {
  bool _expandido = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _expandido = !_expandido),
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
        decoration: BoxDecoration(
          color: ArcC.panel,
          border: Border.all(color: widget.acento.withOpacity(0.35))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Header colapsable
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              Expanded(child: Text(widget.titulo,
                style: TextStyle(
                  fontFamily: 'PressStart2P',
                  fontSize: 6,
                  color: widget.acento,
                  letterSpacing: 0.5,
                  decoration: TextDecoration.none))),
              Icon(_expandido ? Icons.expand_less : Icons.expand_more,
                color: widget.acento, size: 18),
            ])),
          // Contenido expandible
          if (_expandido)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Text(widget.contenido,
                style: const TextStyle(
                  fontSize: 13, color: ArcC.fg2,
                  height: 1.6, decoration: TextDecoration.none))),
        ])));
  }
}

// ── Painter: scanlines overlay ────────────────────────────────────────────────
class ScanlinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withOpacity(0.06)
      ..strokeWidth = 1;
    for (double y = 0; y < size.height; y += 3) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }
  @override bool shouldRepaint(_) => false;
}

class SushiFighterDetalleScreen extends StatefulWidget {
  final SushiFighter fighter;
  final int rank;
  final CircuitoFestival circuito;
  const SushiFighterDetalleScreen({
    required this.fighter,
    required this.rank,
    required this.circuito,
  });
  @override
  State<SushiFighterDetalleScreen> createState() =>
      _SushiFighterDetalleScreenState();
}

class _SushiFighterDetalleScreenState
    extends State<SushiFighterDetalleScreen>
    with TickerProviderStateMixin {

  late final AnimationController _blinkCtrl;
  late final Animation<double> _blinkAnim;

  int _starP = 0, _starS = 0, _starO = 0;
  bool _votoEnviado = false;
  bool _gpsConfirmado = false;
  bool _gpsSinVerificar = false; // se votó sin poder leer el GPS (queda marcado)
  bool _yaVoto = false;          // ya votó este plato (en esta u otra sede de la marca)
  String? _sedeActualId;         // sede donde hizo el check-in
  bool _gpsVerificando = false;
  String? _gpsMensaje; // null = sin intentar, '' = ok, 'TEXTO' = error
  // Fallback por código cuando el GPS falla en circuito Sushi
  bool _fallbackIntentado = false;
  final _fallbackCodigoCtrl = TextEditingController();
  File? _fotoPlato;    // opcional — foto de la experiencia con marca de agua arcade
  bool _compartido = false; // true cuando el sistema confirma que se eligió una app para compartir
  File? _fotoFactura;  // obligatoria — foto de la factura (habilita la participación)

  // ── Celular del comensal (opcional — para notificar si gana) ──────────────
  final _celularCtrl = TextEditingController();

  // ── Tips expandibles ──────────────────────────────────────────────────────
  bool _tipsExpandido = false;

  @override
  void initState() {
    super.initState();
    unawaited(RuteroAnalytics.pantallaVista('sushi_${f.id}'));
    unawaited(_verificarYaVoto());
    _blinkCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700))
      ..repeat(reverse: true);
    _blinkAnim = CurvedAnimation(parent: _blinkCtrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _blinkCtrl.dispose();
    _fallbackCodigoCtrl.dispose();
    _celularCtrl.dispose();
    super.dispose();
  }

  SushiFighter get f => widget.fighter;

  /// Botón que abre Google Maps con la ruta hacia unas coordenadas.
  Widget _btnNavegar(String etiqueta, double lat, double lng) {
    return GestureDetector(
      onTap: () async {
        final url = Uri.parse(
          'https://www.google.com/maps/dir/?api=1'
          '&destination=$lat,$lng'
          '&travelmode=transit');
        if (await canLaunchUrl(url)) launchUrl(url,
          mode: LaunchMode.externalApplication);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: ArcC.cyan.withOpacity(0.1),
          border: Border.all(color: ArcC.cyan.withOpacity(0.6))),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.directions_rounded, color: ArcC.cyan, size: 20),
          const SizedBox(width: 10),
          Flexible(child: Text(etiqueta, style: pxS(6.5, ArcC.cyan))),
        ])));
  }

  /// ¿Ya votó este plato? (la parada del pasaporte es la de la marca)
  Future<void> _verificarYaVoto() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final doc = await FirebaseFirestore.instance
          .collection('usuarios').doc(uid)
          .collection('pasaportes').doc(widget.circuito.id)
          .collection('paradas').doc(f.key).get()
          .timeout(const Duration(seconds: 6));
      if (mounted && doc.data()?['votoSushi'] != null) {
        setState(() => _yaVoto = true);
      }
    } catch (_) {}
  }

  /// Fallback por código para el flujo Sushi.
  Future<void> _mostrarFallbackCodigo() async {
    _fallbackCodigoCtrl.clear();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: RDSColor.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        String? errorLocal;
        bool procesandoLocal = false;
        return StatefulBuilder(
          builder: (ctx2, setLocal) => Padding(
            padding: EdgeInsets.only(
              left: 24, right: 24, top: 24,
              bottom: MediaQuery.of(ctx2).viewInsets.bottom + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('🔐', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 10),
                  Text(t('Código del lugar', 'Venue code'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700,
                      color: RDSColor.textPrimary)),
                ]),
                const SizedBox(height: 8),
                Text(
                  t('Pídele al staff el código de 4 dígitos y escríbelo abajo.', 'Ask the staff for the 4-digit code and type it below.'),
                  style: TextStyle(fontSize: 14, color: RDSColor.textMuted)),
                const SizedBox(height: 20),
                TextField(
                  controller: _fallbackCodigoCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800,
                    letterSpacing: 12),
                  decoration: InputDecoration(
                    hintText: '• • • •',
                    counterText: '',
                    errorText: errorLocal,
                    filled: true,
                    fillColor: RDSColor.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: procesandoLocal ? null : () async {
                      final codigo = _fallbackCodigoCtrl.text.trim();
                      if (codigo.length < 4) {
                        setLocal(() => errorLocal = t('Ingresa los 4 dígitos', 'Enter the 4 digits'));
                        return;
                      }
                      final sedeCod = f.sedesVoto.where((s) => s.codigoFallback.isNotEmpty && s.codigoFallback == codigo).toList();
                      if (sedeCod.isEmpty) {
                        setLocal(() => errorLocal =
                          t('Código incorrecto · Pídelo de nuevo al staff', 'Wrong code · Ask the staff again'));
                        return;
                      }
                      setLocal(() { errorLocal = null; procesandoLocal = true; });
                      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
                      if (uid.isEmpty) { Navigator.pop(ctx2); return; }
                      final ok = await PasaportesService.registrarCheckIn(
                        uid: uid,
                        circuitoId: widget.circuito.id,
                        paradaId: f.key,
                        esConsumo: false,
                        latUsuario: sedeCod.first.lat,
                        lngUsuario: sedeCod.first.lng,
                        metodo: 'fallback_codigo');
                      if (mounted) {
                        Navigator.pop(ctx2);
                        if (ok) setState(() { _gpsConfirmado = true; _sedeActualId = sedeCod.first.id; });
                        if (!ok) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content:  Text(
                              t('⚠️ No se pudo registrar el check-in. Intenta de nuevo.', '⚠️ Could not register the check-in. Try again.')),
                            backgroundColor: Colors.red[700]));
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: RDSColor.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14))),
                    child: procesandoLocal
                      ? const SizedBox(height: 20, width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                      :  Text(t('Validar código', 'Validate code'),
                          style: TextStyle(fontSize: 16,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _verificarGPS() async {
    setState(() { _gpsVerificando = true; _gpsMensaje = null; });
    try {
      // 1 — permisos
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        unawaited(RuteroAnalytics.checkinFallido(
          circuitoId: widget.circuito.id,
          paradaId: f.id,
          motivo: 'permiso_denegado',
        ));
        if (!mounted) return;
        setState(() {
          _gpsVerificando = false;
          _gpsMensaje = t('Permiso GPS denegado · actívalo en ajustes', 'GPS permission denied · enable it in settings');
        });
        return;
      }
      // 2 — posición actual
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15));
      if (!mounted) return;
      // 3 — distancia al restaurante (en metros)
      // Con varias sedes basta estar en cualquiera: se toma la más cercana
      double distM = double.infinity;
      String? sedeCerca;
      for (final sd in f.sedesVoto) {
        final dd = Geolocator.distanceBetween(
          pos.latitude, pos.longitude, sd.lat, sd.lng);
        if (dd < distM) { distM = dd; sedeCerca = sd.id; }
      }
      const radioPermitidoM = 100.0; // 100m — dentro del restaurante
      // Solo el modo demo (activable por el admin) permite validar a distancia.
      // En modo real TODOS, incluido el admin, deben estar en el restaurante.
      if (distM <= radioPermitidoM || kModoDemo) {
        setState(() {
          _gpsConfirmado = true;
          _sedeActualId = sedeCerca;
          _gpsVerificando = false;
          _gpsMensaje = '';
          _gpsUltimaLat = pos.latitude;
          _gpsUltimaLng = pos.longitude;
        });
      } else {
        unawaited(RuteroAnalytics.checkinFallido(
          circuitoId: widget.circuito.id,
          paradaId: f.id,
          motivo: 'distancia',
        ));
        final distTxt = distM >= 1000
          ? '${(distM / 1000).toStringAsFixed(1)} km'
          : '${distM.round()} m';
        setState(() {
          _gpsVerificando = false;
          _gpsMensaje = t('Estás a $distTxt del restaurante · acércate más', 'You are $distTxt from the restaurant · get closer');
        });
      }
    } catch (_) {
      unawaited(RuteroAnalytics.checkinFallido(
        circuitoId: widget.circuito.id,
        paradaId: f.id,
        motivo: 'gps_error',
      ));
      if (!mounted) return;
      // Sin señal GPS: no se le pide nada al mesero. Puede continuar; la foto de la
      // factura es la prueba y el voto queda marcado "sin GPS" para revisión.
      setState(() {
        _gpsVerificando = false;
        _gpsConfirmado = true;
        _gpsSinVerificar = true;
        _gpsMensaje = '';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: ArcC.panel,
          content: Text(t('Sin señal GPS · continúa: tu voto se enviará en cuanto haya conexión',
              'No GPS signal · keep going: your vote will be sent as soon as you are connected'),
            style: pxS(6, ArcC.gold)),
          duration: const Duration(seconds: 4)));
      }
    }
  }

  /// Toma foto de la FACTURA — sin marca de agua, solo captura rápida.
  /// Obligatoria para habilitar la participación en el sorteo.
  Future<void> _tomarFotoFactura() async {
    try {
      await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      final picker = ImagePicker();
      final raw = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80, maxWidth: 1080, maxHeight: 1920,
        preferredCameraDevice: CameraDevice.rear);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight]);
      if (raw == null || !mounted) return;
      setState(() => _fotoFactura = File(raw.path));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          backgroundColor: Color(0xFF1A6B2F),
          duration: Duration(seconds: 2),
          content: Text('🧾 Factura capturada · consumo verificado',
            style: TextStyle(color: Colors.white, fontSize: 13))));
      }
    } catch (_) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight]);
    }
  }

  /// Toma foto del PLATO — con marca de agua arcade, opcional (+XP).
  Future<void> _tomarFotoPlato() async {
    try {
      await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      final picker = ImagePicker();
      final raw = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85, maxWidth: 1080, maxHeight: 1920,
        preferredCameraDevice: CameraDevice.rear);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight]);
      if (raw == null || !mounted) return;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: const Color(0xFF1A1A2E),
          duration: const Duration(seconds: 5),
          content: Row(children: [
            const SizedBox(width: 18, height: 18,
              child: CircularProgressIndicator(
                color: Color(0xFF00FFDD), strokeWidth: 2)),
            const SizedBox(width: 12),
            Text(t('Aplicando marca de agua…', 'Applying watermark…'),
              style: const TextStyle(color: Colors.white, fontSize: 13)),
          ])));
      }

      final compuesta = await _componerFotoSushi(File(raw.path), f);

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        setState(() { _fotoPlato = compuesta ?? File(raw.path); _compartido = false; });
        // Igual que el circuito Rock: la foto queda lista para compartir de inmediato
        await _compartir();
      }
    } catch (_) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight]);
    }
  }

  Future<File?> _componerFotoSushi(File foto, SushiFighter fighter) async {
    try {
      final fotoBytes = await foto.readAsBytes();
      final fotoImg = await decodeImageFromList(fotoBytes);

      // Mismo logo badge que el circuito Rock
      final logoData = await rootBundle.load('assets/images/logo_rutero_badge.png');
      final logoImg = await decodeImageFromList(logoData.buffer.asUint8List());

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final w = fotoImg.width.toDouble();
      final h = fotoImg.height.toDouble();
      final escala = w / 1080;

      // Foto de fondo
      canvas.drawImage(fotoImg, Offset.zero, Paint());

      // Marco inferior (20% de la altura)
      final marcoH = h * 0.20;

      // Gradiente suave de transición
      final gradPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Colors.transparent, Color(0xF0080810)],
        ).createShader(Rect.fromLTWH(0, h - marcoH - 60 * escala, w, 60 * escala));
      canvas.drawRect(
        Rect.fromLTWH(0, h - marcoH - 60 * escala, w, 60 * escala), gradPaint);

      // Fondo sólido del marco
      canvas.drawRect(
        Rect.fromLTWH(0, h - marcoH, w, marcoH),
        Paint()..color = const Color(0xF2080810));

      // Logo — esquina inferior izquierda, centrado verticalmente en el marco
      final logoH = marcoH * 0.65;
      final logoW = logoImg.width * (logoH / logoImg.height);
      final logoY = h - marcoH + (marcoH - logoH) / 2;
      canvas.drawImageRect(
        logoImg,
        Rect.fromLTWH(0, 0, logoImg.width.toDouble(), logoImg.height.toDouble()),
        Rect.fromLTWH(20 * escala, logoY, logoW, logoH),
        Paint());

      // Separador vertical dorado tenue
      canvas.drawLine(
        Offset(logoW + 36 * escala, h - marcoH + 14 * escala),
        Offset(logoW + 36 * escala, h - 14 * escala),
        Paint()
          ..color = const Color(0xFFFFD700).withOpacity(0.4)
          ..strokeWidth = 1.5 * escala);

      final textX = logoW + 52 * escala;

      // Línea 1 — nombre del restaurante (blanco, grande)
      final tpNombre = TextPainter(
        text: TextSpan(
          text: '${fighter.emoji} ${fighter.restaurante}',
          style: TextStyle(
            color: Colors.white,
            fontSize: 52 * escala,
            fontWeight: FontWeight.w800,
            decoration: TextDecoration.none)),
        textDirection: TextDirection.ltr,
        maxLines: 1, ellipsis: '...');
      tpNombre.layout(maxWidth: w - textX - 20 * escala);
      tpNombre.paint(canvas, Offset(textX, h - marcoH + marcoH * 0.10));

      // Línea 2 — circuito (dorado)
      final tpCircuito = TextPainter(
        text: TextSpan(
          text: t('Batalla de Sushi MDE · ${fighter.barrio}', 'Sushi Battle MDE · ${fighter.barrio}'),
          style: TextStyle(
            color: const Color(0xFFFFD700).withOpacity(0.90),
            fontSize: 34 * escala,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.none)),
        textDirection: TextDirection.ltr,
        maxLines: 1, ellipsis: '...');
      tpCircuito.layout(maxWidth: w - textX - 20 * escala);
      tpCircuito.paint(canvas, Offset(textX, h - marcoH + marcoH * 0.47));

      // Línea 3 — fecha (tenue)
      final hoy = DateTime.now();
      final fechaStr = '${hoy.day}/${hoy.month}/${hoy.year}';
      final tpFecha = TextPainter(
        text: TextSpan(
          text: fechaStr,
          style: TextStyle(
            color: Colors.white.withOpacity(0.55),
            fontSize: 26 * escala,
            decoration: TextDecoration.none)),
        textDirection: TextDirection.ltr);
      tpFecha.layout();
      tpFecha.paint(canvas, Offset(textX, h - marcoH + marcoH * 0.73));

      // Exportar imagen compuesta
      final img = await recorder.endRecording().toImage(fotoImg.width, fotoImg.height);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      final composedBytes = byteData!.buffer.asUint8List();

      // Guardar en documentos persistentes (no directorio temporal)
      final dir = await getApplicationDocumentsDirectory();
      final ruteroDir = Directory('${dir.path}/RuteroMDE');
      if (!await ruteroDir.exists()) await ruteroDir.create(recursive: true);
      final ts = DateTime.now().millisecondsSinceEpoch;
      final archivo = File('${ruteroDir.path}/sushi_$ts.png');
      await archivo.writeAsBytes(composedBytes);

      // Guardar en galería del celular (álbum Rutero MDE)
      bool guardadaEnGaleria = false;
      try {
        final tieneAcceso = await Gal.hasAccess(toAlbum: true);
        if (!tieneAcceso) await Gal.requestAccess(toAlbum: true);
        await Gal.putImage(archivo.path, album: 'Rutero MDE');
        guardadaEnGaleria = true;
        debugPrint('✅ Foto Sushi guardada en galería: ${archivo.path}');
      } catch (galError) {
        debugPrint('⚠️ Gal.putImage Sushi falló: $galError');
      }

      // Feedback al usuario
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: guardadaEnGaleria
            ? const Color(0xFF1A6B2F)
            : const Color(0xFF8B4513),
          duration: const Duration(seconds: 3),
          content: Text(
            guardadaEnGaleria
              ? t('📸 Foto guardada en álbum "Rutero MDE" con marca de agua', '📸 Photo saved to the "Rutero MDE" album with watermark')
              : t('📸 Foto lista (no se pudo guardar en galería — revisa permisos)', '📸 Photo ready (could not save to gallery — check permissions)'),
            style: const TextStyle(color: Colors.white, fontSize: 13))));
      }

      return archivo;
    } catch (e) {
      debugPrint('❌ Error componiendo foto sushi: $e');
      return null;
    }
  }

  Future<void> _compartir() async {
    final foto = _fotoPlato;
    if (foto == null || !mounted) return;
    final tags = hashtagsPorContexto('sushi', restaurante: f.restaurante, barrio: f.barrio);
    final texto = [
      t('⚔ ¡Voté en la Batalla de Sushi MDE 2027! ⚔', '⚔ I voted in the Sushi Battle MDE 2027! ⚔'),
      '🍣 ${f.emoji} ${f.restaurante} · ${f.barrio}',
      '',
      tags,
      '',
      t('📲 Descarga Rutero MDE y vota: rutero-mde.web.app', '📲 Download Rutero MDE and vote: rutero-mde.web.app'),
    ].join('\n');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.88,
        decoration: BoxDecoration(
          color: ArcC.bg2,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          border: Border.all(color: ArcC.cyan, width: 1)),
        child: Column(children: [
          Center(child: Container(
            margin: const EdgeInsets.only(top: 12),
            width: 36, height: 3,
            decoration: BoxDecoration(
              color: ArcC.fg3, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 12),
          Text(t('📤 ¡LISTA PARA COMPARTIR!', '📤 READY TO SHARE!'), style: pxS(7, ArcC.gold)),
          const SizedBox(height: 10),
          // Foto en grande
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(foto, fit: BoxFit.cover, width: double.infinity)))),
          const SizedBox(height: 12),
          // Texto con hashtags + copiar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: ArcC.panel,
                border: Border.all(color: ArcC.fg3.withOpacity(0.4))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text(texto,
                  style: const TextStyle(
                    fontSize: 10, color: ArcC.fg2,
                    decoration: TextDecoration.none, height: 1.5))),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: texto));
                    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                      content: Text(t('Texto copiado 📋', 'Text copied 📋')),
                      duration: const Duration(seconds: 2)));
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: ArcC.cyan.withOpacity(0.1),
                      border: Border.all(color: ArcC.cyan.withOpacity(0.5))),
                    child: const Icon(Icons.copy_rounded, color: ArcC.cyan, size: 18))),
              ]))),
          const SizedBox(height: 12),
          // Botones: retomar + compartir
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            child: Row(children: [
              GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  _tomarFotoPlato();
                },
                child: Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    color: ArcC.panel,
                    border: Border.all(color: ArcC.fg3.withOpacity(0.6))),
                  child: const Icon(Icons.camera_alt_rounded, color: ArcC.fg2, size: 22))),
              const SizedBox(width: 12),
              Expanded(child: GestureDetector(
                onTap: () async {
                  Navigator.pop(ctx);
                  final res = await Share.shareXFiles(
                    [XFile(foto.path)],
                    text: texto,
                    subject: t('⚔ Batalla de Sushi MDE 2027', '⚔ Sushi Battle MDE 2027'));
                  // Solo cuenta si el usuario realmente eligió una app (no si cerró el menú)
                  if (res.status == ShareResultStatus.success && mounted) {
                    setState(() => _compartido = true);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: ArcC.red,
                    border: Border.all(color: ArcC.gold, width: 2)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.share_rounded, color: ArcC.gold, size: 16),
                    const SizedBox(width: 8),
                    Flexible(child: Text(
                      t('COMPARTIR EN REDES · +50 XP', 'SHARE ON SOCIAL MEDIA · +50 XP'),
                      textAlign: TextAlign.center,
                      style: pxS(6, ArcC.gold))),
                  ])))),
            ])),
        ])));
  }

  // ── Fallback directo a Firestore (usado mientras votarSushi CF no esté desplegada) ──
  // p10: true si el voto tardó más de 12 s en confirmarse (queda en cola y se sincroniza solo)
  bool _escrituraLenta = false;

  Future<int> _registrarVotoSushiFallback({
    required int presentacion,
    required int sabor,
    required int originalidad,
    String? fotoFacturaUrl,
    String? fotoPlatoUrl,
    bool conFoto = false,
    bool conCompartido = false,
    String? celular,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    final uid = currentUser?.uid ?? '';
    if (uid.isEmpty) return 0;
    final db = FirebaseFirestore.instance;
    // powerScore escala 1.0–10.0 (estrellas 1-5 promediadas × 2)
    final powerScore = (((presentacion + sabor + originalidad) / 3.0) * 2)
        .clamp(0.0, 10.0);
    const xpVoto = 150;     // calificar el plato
    const xpCheckin = 100;  // check-in GPS (el voto exige estar en el restaurante)
    const xpFoto = 100;     // foto de la experiencia
    const xpCompartir = 50; // compartida de verdad en una app
    const xpCompletar = 500; // visitó y calificó los 10 restaurantes (una sola vez)
    // ¿Este voto completa los 10 restaurantes? Cuenta los ya votados + este.
    int bonusCompletar = 0;
    try {
      final pasRef = db.collection('usuarios').doc(uid)
          .collection('pasaportes').doc(widget.circuito.id);
      final pasSnap = await pasRef.get().timeout(const Duration(seconds: 6));
      final yaPagado = (pasSnap.data()?['bonusCompletarSushi'] == true);
      if (!yaPagado) {
        final paradasSnap = await pasRef.collection('paradas').get()
            .timeout(const Duration(seconds: 6));
        final votados = paradasSnap.docs
            .where((d) => d.id != f.key && d.data()['votoSushi'] != null)
            .length + 1;
        if (votados >= 10) bonusCompletar = xpCompletar;
      }
    } catch (_) {
      // Sin red o timeout: no se da el bono ahora (no bloquea el voto)
    }
    final xpTotalVoto = bonusCompletar + xpVoto + xpCheckin + ((conFoto || (fotoPlatoUrl?.isNotEmpty == true) || (fotoFacturaUrl?.isNotEmpty == true)) ? xpFoto : 0) + (conCompartido ? xpCompartir : 0);
    final batch = db.batch();
    final nickname = currentUser?.displayName?.isNotEmpty == true
        ? currentUser!.displayName!
        : (currentUser?.email?.split('@').first ?? uid.substring(0, 8).toUpperCase());

    // Voto en pasaporte del usuario
    final paradaRef = db.collection('usuarios').doc(uid)
        .collection('pasaportes').doc(widget.circuito.id)
        .collection('paradas').doc(f.key);
    batch.set(paradaRef, {
      'marca': f.marca,
      'sedeId': _sedeActualId ?? f.id,
      'gpsVerificado': !_gpsSinVerificar,
      'votoSushi': {
        'presentacion':   presentacion,
        'sabor':          sabor,
        'originalidad':   originalidad,
        'powerScore':     powerScore,
        'fotoFacturaUrl': fotoFacturaUrl ?? '',
        'fotoVotoUrl':    fotoPlatoUrl ?? '',
        'celular':        celular ?? '',  // para notificar si gana premio
        'timestamp':      FieldValue.serverTimestamp(),
      },
      'xpVoto': xpVoto,
    }, SetOptions(merge: true));

    // XP en el circuito del usuario
    batch.set(db.collection('usuarios').doc(uid)
        .collection('pasaportes').doc(widget.circuito.id), {
      'puntosTotal':      FieldValue.increment(xpTotalVoto),
      'ultimaActividad':  FieldValue.serverTimestamp(),
      if (bonusCompletar > 0) 'bonusCompletarSushi': true,
    }, SetOptions(merge: true));

    // XP global
    batch.set(db.collection('usuarios').doc(uid), {
      'puntosTotal': FieldValue.increment(xpTotalVoto),
    }, SetOptions(merge: true));

    // Acumulados en la parada del circuito (para ranking y barras)
    batch.set(db.collection('circuitos_festivales')
        .doc(widget.circuito.id)
        .collection('paradas').doc(f.key), {
      'votosCount':        FieldValue.increment(1),
      'powerScoreTotal':   FieldValue.increment(powerScore),
      'presentacionTotal': FieldValue.increment(presentacion),
      'saborTotal':        FieldValue.increment(sabor),
      'originalidadTotal': FieldValue.increment(originalidad),
    }, SetOptions(merge: true));

    // Ranking Jurado Popular — doc por uid (el tab Jurado lee de aquí)
    final tieneFoto = conFoto || (fotoFacturaUrl?.isNotEmpty == true) || (fotoPlatoUrl?.isNotEmpty == true);
    batch.set(db.collection('circuitos_festivales')
        .doc(widget.circuito.id)
        .collection('ranking_jurado').doc(uid), {
      'uid':      uid,
      'nickname': nickname,
      'emoji':    '🍣',
      'votos':    FieldValue.increment(1),
      'fotos':    FieldValue.increment(tieneFoto ? 1 : 0),
      'xp':       FieldValue.increment(xpTotalVoto),
    }, SetOptions(merge: true));

    await batch.commit().timeout(
      const Duration(seconds: 12),
      onTimeout: () {
        debugPrint('⚠️ Sushi batch.commit() timeout — voto posiblemente guardado de todas formas');
        _escrituraLenta = true;
        // No lanzamos excepción: el voto puede haberse escrito aunque el ack llegue tarde
      },
    );    return bonusCompletar;
  }

  Future<void> _votar() async {
    if (_yaVoto) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: ArcC.red,
        content: Text(t('Ya votaste este plato (cuenta en todas sus sedes)', 'You already voted for this dish (it counts across all its locations)'),
          style: pxS(6, ArcC.gold)),
        duration: const Duration(seconds: 3)));
      return;
    }
    // ── Validaciones en cliente (doble seguridad) ─────────────────────────
    // En modo demo se saltan GPS, código y foto — solo las estrellas son requeridas.
    if (!kModoDemo && !_gpsConfirmado) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: ArcC.red,
        content: Text(t('📍 PASO 1: verifica tu ubicación GPS primero', '📍 STEP 1: verify your GPS location first'),
          style: pxS(6, ArcC.gold)),
        duration: const Duration(seconds: 3)));
      return;
    }
    if (_fotoFactura == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: ArcC.red,
        content: Text(t('🧾 PASO 2: toma foto de tu factura para confirmar el consumo', '🧾 STEP 2: take a photo of your receipt to confirm your purchase'),
          style: pxS(6, ArcC.gold)),
        duration: const Duration(seconds: 3)));
      await _tomarFotoFactura();
      return;
    }
    if (_starP == 0 || _starS == 0 || _starO == 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: ArcC.red,
        content: Text(t('⚔ PASO 3: califica las 3 dimensiones del plato', '⚔ STEP 3: rate the 3 dimensions of the dish'),
          style: pxS(6, ArcC.gold)),
        duration: const Duration(seconds: 2)));
      return;
    }
    setState(() => _votoEnviado = true);

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid ?? 'anon';
      final ts = DateTime.now().millisecondsSinceEpoch;

      // ── 1. Registrar voto en Firestore PRIMERO (no bloquear por Storage) ─
      final bonusCompletar = await _registrarVotoSushiFallback(
        presentacion:   _starP,
        sabor:          _starS,
        originalidad:   _starO,
        fotoFacturaUrl: null,  // se actualiza después si Storage sube
        fotoPlatoUrl:   null,
        conFoto:        _fotoPlato != null,
        conCompartido:  _fotoPlato != null && _compartido,
        celular:        _celularCtrl.text.trim(),
      );

      // ── 2. Subir fotos en background (best-effort, no bloquea éxito) ─────
      unawaited(() async {
        try {
          String? fotoFacturaUrl;
          String? fotoPlatoUrl;
          if (_fotoFactura != null) {
            final refFactura = FirebaseStorage.instance
                .ref('facturas_sushi/${f.id}/${userId}_$ts.jpg');
            await refFactura.putFile(_fotoFactura!)
                .timeout(const Duration(seconds: 30));
            fotoFacturaUrl = await refFactura.getDownloadURL()
                .timeout(const Duration(seconds: 10));
          }
          if (_fotoPlato != null) {
            final refVoto = FirebaseStorage.instance
                .ref('votos_sushi/${f.id}/${userId}_$ts.jpg');
            await refVoto.putFile(_fotoPlato!)
                .timeout(const Duration(seconds: 30));
            fotoPlatoUrl = await refVoto.getDownloadURL()
                .timeout(const Duration(seconds: 10));
          }
          // Si Storage subió bien, actualizar las URLs en Firestore
          if (fotoFacturaUrl != null || fotoPlatoUrl != null) {
            final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
            if (uid.isNotEmpty) {
              final db = FirebaseFirestore.instance;
              final update = <String, dynamic>{};
              if (fotoFacturaUrl != null) update['votoSushi.fotoFacturaUrl'] = fotoFacturaUrl;
              if (fotoPlatoUrl != null)   update['votoSushi.fotoVotoUrl']    = fotoPlatoUrl;
              db.collection('usuarios').doc(uid)
                  .collection('pasaportes').doc(widget.circuito.id)
                  .collection('paradas').doc(f.key)
                  .update(update)
                  .catchError((e) => debugPrint('⚠️ update fotos urls: $e'));
            }
          }
        } catch (e) {
          debugPrint('⚠️ Storage sushi (background, no crítico): $e');
        }
      }());
      if (_escrituraLenta && mounted) {
        _escrituraLenta = false;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          duration: const Duration(seconds: 6),
          content: Text(t(
            'Conexión lenta: tu voto quedó guardado y se sincronizará solo cuando vuelva la red.',
            'Slow connection: your vote is saved and will sync automatically when the network is back.'))));
      }
      final xpGanado = bonusCompletar + 250 + (_fotoPlato != null ? 100 : 0) + (_fotoPlato != null && _compartido ? 50 : 0);

      // ── 3. Registrar foto en colección fotos (storageUrl se actualizará en background) ─
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null && _fotoPlato != null) {
        FirebaseFirestore.instance
          .collection('usuarios').doc(uid).collection('fotos')
          .add({
            'sitio':      f.restaurante,
            'ruta':       'Batalla de Sushi MDE',
            'emoji':      f.emoji,
            'rutaEmoji':  '🍣',
            'acento':     const Color(0xFF00FFDD).value,
            'fecha':      FieldValue.serverTimestamp(),
            'localPath':  _fotoPlato!.path,
            'storageUrl': '',  // Storage sube en background y actualiza este campo
          }).then<void>((_) {}).catchError((e) => debugPrint('⚠️ fotos sushi Firestore: $e'));
      }

      // ── 4. Éxito ─────────────────────────────────────────────────────────
      if (!mounted) return;
      await _mostrarExitoVoto(xpGanado);
      if (mounted) Navigator.pop(context);

    } on FirebaseFunctionsException catch (e) {
      if (!mounted) return;
      setState(() => _votoEnviado = false);
      final msg = e.code == 'failed-precondition'
          ? e.message ?? t('No se pudo registrar el voto', 'Could not register the vote')
          : t('Error al enviar voto · revisa tu conexión', 'Error sending vote · check your connection');
      _mostrarError('ERROR ⚔', msg);
    } catch (e) {
      if (!mounted) return;
      setState(() => _votoEnviado = false);
      _mostrarError(t('ERROR DE CONEXIÓN', 'CONNECTION ERROR'),
        t('No se pudo enviar tu voto. Verifica tu internet e intenta de nuevo.', 'Could not send your vote. Check your internet and try again.'));
    }
  }

  // GPS coords guardadas al verificar (para enviar a CF)
  double _gpsUltimaLat = 0;
  double _gpsUltimaLng = 0;

  void _mostrarError(String titulo, String mensaje) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ArcC.bg2,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: ArcC.red, width: 2),
          borderRadius: BorderRadius.zero),
        title: Text(titulo, style: pxS(8, ArcC.red)),
        content: Text(mensaje,
          style: const TextStyle(fontSize: 14, color: ArcC.fg,
            decoration: TextDecoration.none, height: 1.5)),
        actions: [
          GestureDetector(
            onTap: () => Navigator.pop(ctx),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              color: ArcC.red,
              child: Text('OK', style: pxS(7, ArcC.gold)))),
        ]));
  }

  Future<void> _mostrarExitoVoto(int xp) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: ArcC.bg2,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: ArcC.gold, width: 2),
          borderRadius: BorderRadius.zero),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('⚔', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 10),
          Text(t('¡VOTO REGISTRADO!', 'VOTE REGISTERED!'), style: pxS(10, ArcC.gold),
            textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text('${f.emoji} ${f.restaurante}', style: pxS(7, ArcC.cyan),
            textAlign: TextAlign.center),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: ArcC.gold, width: 1),
                            bottom: BorderSide(color: ArcC.gold, width: 1))),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('+$xp', style: pxS(22, ArcC.gold)),
              const SizedBox(width: 8),
              Text('XP', style: pxS(10, ArcC.fg3)),
            ])),
          const SizedBox(height: 10),
          Text(t('Tu opinión cuenta en la\nBatalla de Sushi MDE 2027', 'Your opinion counts in the\nSushi Battle MDE 2027'),
            style: pxS(5.5, ArcC.fg2), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: ArcC.bg2,
              border: Border.all(color: ArcC.cyan.withOpacity(0.5))),
            child: Column(children: [
              Text(t('🎲 QUEDASTE INSCRITO EN EL SORTEO', '🎲 YOU ARE ENTERED IN THE RAFFLE'),
                style: pxS(5.5, ArcC.cyan), textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(t('Consola retro · Anchetas asiáticas · Bonos cortesía', 'Retro console · Asian gift baskets · Complimentary vouchers'),
                style: pxS(4.5, ArcC.fg3), textAlign: TextAlign.center),
            ])),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => Navigator.pop(ctx),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              color: ArcC.red,
              child: Text(t('⚔ VOLVER A LA ARENA', '⚔ BACK TO THE ARENA'), style: pxS(6.5, ArcC.gold),
                textAlign: TextAlign.center))),
        ])));
  }

  Widget _statBar(String label, int value, LinearGradient gradient) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: pxS(4.5, ArcC.fg2)),
        Text('$value', style: pxS(4.5, ArcC.fg2)),
      ]),
      const SizedBox(height: 3),
      Container(
        height: 7,
        decoration: BoxDecoration(
          color: Colors.black,
          border: Border.all(color: ArcC.red.withOpacity(0.15))),
        child: FractionallySizedBox(
          widthFactor: value / 100.0,
          alignment: Alignment.centerLeft,
          child: Container(decoration: BoxDecoration(gradient: gradient)))),
    ]);
  }

  Widget _starRow(String label, int val, void Function(int) onSet) {
    return Row(children: [
      Expanded(child: Text(label, style: pxS(5, ArcC.fg2))),
      Row(children: List.generate(5, (i) => GestureDetector(
        onTap: () => onSet(i + 1),
        child: Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Text('⭐', style: TextStyle(
            fontSize: 22,
            color: i < val ? Colors.white : Colors.white.withOpacity(0.2)))))),
    )]);
  }

  @override
  Widget build(BuildContext context) {
    final rank = widget.rank;
    final facturaLista = _fotoFactura != null; // también en demo: el admin hace el mismo recorrido del comensal
    final fotoPlatoLista = _fotoPlato != null; // opcional
    final calificacionLista = _starP > 0 && _starS > 0 && _starO > 0;
    final votoListo = (kModoDemo || _gpsConfirmado) && facturaLista && calificacionLista;

    return Scaffold(
      backgroundColor: ArcC.bg,
      body: Stack(children: [
        Positioned.fill(child: IgnorePointer(child: CustomPaint(
          painter: ScanlinesPainter()))),
        SafeArea(
          child: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
            // ── Barra superior con rank y nombre ──
            Stack(children: [
              Container(
                color: ArcC.bg2,
                padding: const EdgeInsets.fromLTRB(50, 10, 14, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('#$rank ${rank == 1 ? t("★ LÍDER DE LA BATALLA ★", "★ BATTLE LEADER ★") : ""}',
                    style: pxS(5, rank == 1 ? ArcC.gold : ArcC.red)),
                  const SizedBox(height: 4),
                  Text(f.nombre, style: pxS(10, ArcC.gold),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                  Text('${f.restaurante} · ${f.barrio}', style: pxS(5, ArcC.cyan)),
                ])),
              // ── Botón admin: solo visible para administradores ──────────────
              if (esAdmin)
                Positioned(
                  top: 6, right: 6,
                  child: GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => SushiAdminParadaScreen(
                        paradaId: f.id,
                        restauranteNombre: f.restaurante,
                        circuitoId: widget.circuito.id,
                      ))),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF9B59B6).withOpacity(0.85),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: ArcC.gold.withOpacity(0.5))),
                      child: const Text('⚙', style: TextStyle(fontSize: 16))))),
            ]),
            // Línea roja/dorada
            Container(height: 3,
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [ArcC.red, ArcC.gold, ArcC.red]))),
            // ── Portrait + Power Score ──
            Container(
              margin: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ArcC.bg2,
                border: Border.all(
                  color: rank == 1 ? ArcC.gold : ArcC.red.withOpacity(0.4)),
                boxShadow: rank == 1
                  ? [BoxShadow(color: ArcC.gold.withOpacity(0.1), blurRadius: 16)]
                  : null),
              child: Row(children: [
                FadeTransition(
                  opacity: rank == 1 ? _blinkAnim : const AlwaysStoppedAnimation(1.0),
                  child: f.imagenUrl.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image(image: CachedNetworkImageProvider(f.imagenUrl),
                          width: 80, height: 80, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                            Text(f.emoji, style: const TextStyle(fontSize: 56))))
                    : Text(f.emoji, style: const TextStyle(fontSize: 56))),
                const SizedBox(width: 16),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(f.powerScore.toStringAsFixed(1),
                      style: pxS(22, ArcC.gold)),
                    const SizedBox(width: 8),
                    if (f.subiendo)
                      Text('▲', style: pxS(10, ArcC.cyan)),
                  ]),
                  Text('POWER SCORE', style: pxS(4.5, ArcC.fg3)),
                  const SizedBox(height: 6),
                  Text(t('${_fmtN(f.votos)} VOTOS', '${_fmtN(f.votos)} VOTES'), style: pxS(5, ArcC.fg2)),
                ])),
              ])),
            // ── Stats de batalla ──
            Container(
              margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ArcC.panel,
                border: Border.all(color: ArcC.red.withOpacity(0.2))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('⚔ STATS DE BATALLA', '⚔ BATTLE STATS'), style: pxS(5.5, ArcC.red)),
                const SizedBox(height: 10),
                _statBar(t('🎨 PRESENTACIÓN', '🎨 PRESENTATION'), f.presentacion,
                  const LinearGradient(colors: [Color(0xFFCC1100), ArcC.gold])),
                const SizedBox(height: 8),
                _statBar(t('👅 SABOR', '👅 TASTE'), f.sabor,
                  const LinearGradient(colors: [Color(0xFF9900FF), ArcC.pink])),
                const SizedBox(height: 8),
                _statBar(t('💡 ORIGINALIDAD', '💡 ORIGINALITY'), f.originalidad,
                  const LinearGradient(colors: [ArcC.cyan2, ArcC.cyan])),
              ])),
            // ── Info del restaurante ──
            Container(
              margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ArcC.panel,
                border: Border.all(color: ArcC.cyan.withOpacity(0.25))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('🍣 INFO DEL RESTAURANTE', '🍣 RESTAURANT INFO'), style: pxS(7, ArcC.cyan)),
                const SizedBox(height: 14),
                _infoRow(t('🏯 LUGAR', '🏯 PLACE'), f.restaurante),
                const SizedBox(height: 6),
                _infoRow(t('📍 BARRIO', '📍 NEIGHBORHOOD'), f.barrio),
                if (f.sedes.length > 1) ...[
                  const SizedBox(height: 6),
                  for (final sd in f.sedes) ...[
                    _infoRow(t('📍 SEDE', '📍 LOCATION'),
                        [sd.barrio, sd.direccion].where((x) => x.isNotEmpty).join(' · ')),
                    const SizedBox(height: 4),
                  ],
                  Text(t('Vota una sola vez: cuenta en todas las sedes.', 'Vote once: it counts at every location.'),
                      style: pxS(5, ArcC.gold)),
                ] else if (f.direccion.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _infoRow(t('🗺 DIRECCIÓN', '🗺 ADDRESS'), f.direccion),
                ],
                const SizedBox(height: 6),
                _infoRow(t('🌸 PLATO', '🌸 DISH'), f.nombre),
                if (f.tipoSushi.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _infoRow(t('🍱 TIPO', '🍱 TYPE'), f.tipoSushi),
                ],
                if (f.descripcion.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(t('📜 DESCRIPCIÓN', '📜 DESCRIPTION'), style: pxS(5.5, ArcC.fg3)),
                  const SizedBox(height: 6),
                  Text(f.descripcion,
                    style: const TextStyle(fontSize: 15, color: ArcC.fg2,
                      decoration: TextDecoration.none, height: 1.6)),
                ],
                const SizedBox(height: 10),
                _infoRow(t('⚔ CATEGORÍA', '⚔ CATEGORY'), t('BATALLA DE SUSHI MDE 2027', 'SUSHI BATTLE MDE 2027')),
                const SizedBox(height: 6),
                _infoRow(t('🏆 POSICIÓN', '🏆 POSITION'), '#$rank'),
              ])),
            // ── Horarios ──
            if (f.horario.isNotEmpty)
              Container(
                margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ArcC.panel,
                  border: Border.all(color: ArcC.gold.withOpacity(0.35))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('🕐', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Text(t('HORARIOS DE ATENCIÓN', 'OPENING HOURS'), style: pxS(6.5, ArcC.gold)),
                  ]),
                  const SizedBox(height: 12),
                  _buildHorariosGrid(f.horario),
                ])),
            // ── Cómo llegar ──
            Container(
              margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ArcC.panel,
                border: Border.all(color: ArcC.cyan.withOpacity(0.35))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('🗺 CÓMO LLEGAR', '🗺 HOW TO GET THERE'), style: pxS(7, ArcC.cyan)),
                const SizedBox(height: 6),
                Text('${f.barrio.toUpperCase()} · MEDELLÍN',
                  style: pxS(5, ArcC.fg3)),
                if (f.sedes.length > 1) ...[
                  for (final sd in f.sedes) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ArcC.cyan.withOpacity(0.06),
                        border: Border.all(color: ArcC.cyan.withOpacity(0.2))),
                      child: Row(children: [
                        const Icon(Icons.place_rounded, color: ArcC.cyan, size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: Text(
                          [sd.barrio, sd.direccion].where((x) => x.isNotEmpty).join(' · '),
                          style: const TextStyle(fontSize: 15, color: ArcC.fg,
                            decoration: TextDecoration.none, height: 1.5,
                            fontWeight: FontWeight.w600))),
                      ])),
                  ],
                ] else if (f.direccion.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ArcC.cyan.withOpacity(0.06),
                      border: Border.all(color: ArcC.cyan.withOpacity(0.2))),
                    child: Row(children: [
                      const Icon(Icons.place_rounded, color: ArcC.cyan, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(f.direccion,
                        style: const TextStyle(fontSize: 15, color: ArcC.fg,
                          decoration: TextDecoration.none, height: 1.5,
                          fontWeight: FontWeight.w600))),
                    ])),
                ],
                const SizedBox(height: 16),
                // ── Tips de viaje (expandible) ─────────────────────────────
                GestureDetector(
                  onTap: () => setState(() => _tipsExpandido = !_tipsExpandido),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: ArcC.panel,
                      border: Border.all(color: ArcC.fg3.withOpacity(0.25))),
                    child: Row(children: [
                      const Text('🧳', style: TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
                      Text(t('TIPS DE VIAJE', 'TRAVEL TIPS'), style: pxS(6.5, ArcC.fg3)),
                      const Spacer(),
                      Icon(
                        _tipsExpandido
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                        color: ArcC.fg3, size: 22),
                    ]))),
                if (_tipsExpandido) ...[
                  const SizedBox(height: 8),
                  _buildTipsViaje(f.barrio),
                ],
                const SizedBox(height: 14),
                // ── Botón navegación Google Maps (uno por sede) ────────────
                if (f.sedes.length > 1) ...[
                  for (final sd in f.sedes) ...[
                    _btnNavegar(
                      t('CÓMO LLEGAR — ${sd.barrio.toUpperCase()}', 'HOW TO GET THERE — ${sd.barrio.toUpperCase()}'),
                      sd.lat, sd.lng),
                    const SizedBox(height: 8),
                  ],
                ] else
                  _btnNavegar(t('CÓMO LLEGAR — NAVEGACIÓN', 'HOW TO GET THERE — NAVIGATION'), f.lat, f.lng),
              ])),
            // ── Redes sociales ──
            if (f.instagram.isNotEmpty || f.tiktok.isNotEmpty || f.whatsapp.isNotEmpty)
              Container(
                margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ArcC.panel,
                  border: Border.all(color: ArcC.pink.withOpacity(0.45))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('📲', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Text('REDES SOCIALES', style: pxS(6.5, ArcC.pink)),
                  ]),
                  const SizedBox(height: 12),
                  if (f.instagram.isNotEmpty)
                    GestureDetector(
                      onTap: () async {
                        final url = Uri.parse(
                          'https://instagram.com/${f.instagram.replaceAll("@", "")}');
                        await _abrirRedSocial(url);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A0A2E),
                          border: Border.all(color: ArcC.pink.withOpacity(0.5))),
                        child: Row(children: [
                          const Text('📸', style: TextStyle(fontSize: 22)),
                          const SizedBox(width: 12),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('INSTAGRAM', style: pxS(5.5, ArcC.fg3)),
                            const SizedBox(height: 2),
                            Text(f.instagram, style: pxS(7, ArcC.pink)),
                          ])),
                          const Icon(Icons.open_in_new_rounded,
                            color: ArcC.pink, size: 18),
                        ]))),
                  if (f.tiktok.isNotEmpty)
                    GestureDetector(
                      onTap: () async {
                        final url = Uri.parse(
                          'https://www.tiktok.com/@${f.tiktok.replaceAll("@", "")}');
                        await _abrirRedSocial(url);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A1A1A),
                          border: Border.all(color: ArcC.cyan.withOpacity(0.5))),
                        child: Row(children: [
                          const Text('🎵', style: TextStyle(fontSize: 22)),
                          const SizedBox(width: 12),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('TIKTOK', style: pxS(5.5, ArcC.fg3)),
                            const SizedBox(height: 2),
                            Text(f.tiktok, style: pxS(7, ArcC.cyan)),
                          ])),
                          const Icon(Icons.open_in_new_rounded,
                            color: ArcC.cyan, size: 18),
                        ]))),
                  if (f.whatsapp.isNotEmpty)
                    GestureDetector(
                      onTap: () async {
                        final num = f.whatsapp.replaceAll(RegExp(r'\D'), '');
                        final msg = Uri.encodeComponent(
                          '¡Hola! 👋 Vengo de Rutero MDE y me gustaría más info sobre ${f.restaurante}. 🍣');
                        final url = Uri.parse('https://wa.me/57$num?text=$msg');
                        if (await canLaunchUrl(url)) launchUrl(url,
                          mode: LaunchMode.externalApplication);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A1A0A),
                          border: Border.all(color: ArcC.green.withOpacity(0.5))),
                        child: Row(children: [
                          const Text('💬', style: TextStyle(fontSize: 22)),
                          const SizedBox(width: 12),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('WHATSAPP', style: pxS(5.5, ArcC.fg3)),
                            const SizedBox(height: 2),
                            Text(f.whatsapp, style: pxS(7, ArcC.green)),
                          ])),
                          const Icon(Icons.open_in_new_rounded,
                            color: ArcC.green, size: 18),
                        ]))),   // Row + Container + GestureDetector
                ])),            // Column children + Column + Container-card redes
            // ── Flujo para votar — narrativa gamificada ──
            Container(
              margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ArcC.panel,
                border: Border.all(color: ArcC.gold.withOpacity(0.3))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  FadeTransition(opacity: _blinkAnim,
                    child: Text('⚔', style: TextStyle(fontSize: 16))),
                  const SizedBox(width: 8),
                  Text(t('MISIÓN: JUZGAR AL FIGHTER', 'MISSION: JUDGE THE FIGHTER'), style: pxS(6.5, ArcC.gold)),
                ]),
                const SizedBox(height: 4),
                Text(t('Completa los 5 pasos · gana hasta +450 XP · entra al sorteo del premio mayor 🏆', 'Complete the 5 steps · earn up to +450 XP · enter the grand prize raffle 🏆'),
                  style: const TextStyle(fontSize: 12, color: ArcC.fg2,
                    decoration: TextDecoration.none, height: 1.5)),
                const SizedBox(height: 10),
                _flujoStep(1, t('📍 CONFIRMAR UBICACIÓN', '📍 CONFIRM LOCATION'),
                  _gpsConfirmado
                    ? t('✅ GPS verificado · estás en el restaurante · +100 XP', '✅ GPS verified · you are at the restaurant · +100 XP')
                    : t('Debes estar dentro del restaurante para activar la misión', 'You must be inside the restaurant to start the mission'),
                  active: !_gpsConfirmado,
                  done: _gpsConfirmado),
                const SizedBox(height: 4),
                _flujoStep(2, t('🧾 FOTO DE LA FACTURA', '🧾 RECEIPT PHOTO'),
                  facturaLista
                    ? t('✅ Factura registrada · consumo confirmado', '✅ Receipt registered · purchase confirmed')
                    : t('Toma foto de tu factura — confirma que consumiste aquí', 'Take a photo of your receipt — confirms you ate here'),
                  active: _gpsConfirmado && !facturaLista,
                  done: facturaLista),
                const SizedBox(height: 4),
                _flujoStep(3, t('⭐ CALIFICAR AL FIGHTER', '⭐ RATE THE FIGHTER'),
                  calificacionLista
                    ? t('✅ Calificación enviada · +150 XP', '✅ Rating sent · +150 XP')
                    : t('Presentación · Sabor · Originalidad', 'Presentation · Taste · Originality'),
                  active: facturaLista && !calificacionLista,
                  done: calificacionLista),
                const SizedBox(height: 4),
                _flujoStep(4, t('📸 FOTO DE LA EXPERIENCIA (OPCIONAL)', '📸 EXPERIENCE PHOTO (OPTIONAL)'),
                  fotoPlatoLista
                    ? t('✅ Foto de la experiencia lista · +100 XP', '✅ Experience photo ready · +100 XP')
                    : t('Toma foto de la experiencia y comparte · +100 XP extra', 'Take a photo of your experience and share · +100 XP extra'),
                  active: calificacionLista && !fotoPlatoLista,
                  done: fotoPlatoLista),
                const SizedBox(height: 4),
                _flujoStep(5, t('🏆 LANZAR VOTO', '🏆 CAST VOTE'),
                  votoListo
                    ? t('¡Todo listo! Toca el botón para registrar tu voto', 'All set! Tap the button to register your vote')
                    : t('Completa los pasos anteriores', 'Complete the previous steps'),
                  active: votoListo,
                  done: _votoEnviado),
              ])),
            // ── Sección de voto ──
            Container(
              margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ArcC.bg2,
                border: Border.all(color: ArcC.red.withOpacity(0.4))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('⚔ LANZA TU VOTO', '⚔ CAST YOUR VOTE'), style: pxS(6, ArcC.gold)),
                const SizedBox(height: 10),

                // ── PASO 1: Verificar GPS ──────────────────────────────────
                if (!_gpsConfirmado) ...[
                  GestureDetector(
                    onTap: _gpsVerificando ? null : _verificarGPS,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A1500),
                        border: Border.all(
                          color: _gpsMensaje != null && _gpsMensaje!.isNotEmpty
                            ? ArcC.red : ArcC.green, width: 2)),
                      child: _gpsVerificando
                        ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            const SizedBox(width: 16, height: 16,
                              child: CircularProgressIndicator(color: ArcC.green, strokeWidth: 2)),
                            const SizedBox(width: 10),
                            Text(t('VERIFICANDO UBICACIÓN...', 'VERIFYING LOCATION...'), style: pxS(6, ArcC.green)),
                          ])
                        : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            const Icon(Icons.gps_fixed_rounded, color: ArcC.green, size: 18),
                            const SizedBox(width: 10),
                            Text(t('📍 PASO 1 · VERIFICAR QUE ESTOY AQUÍ', '📍 STEP 1 · VERIFY I AM HERE'), style: pxS(6, ArcC.green)),
                          ]))),
                  if (_gpsMensaje != null && _gpsMensaje!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ArcC.red.withOpacity(0.1),
                        border: Border.all(color: ArcC.red.withOpacity(0.4))),
                      child: Text(_gpsMensaje!,
                        style: pxS(5.5, ArcC.red), textAlign: TextAlign.center)),
                    // Fallback por código (Sushi)
                    if (_fallbackIntentado && f.codigoFallback.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Center(
                          child: TextButton(
                            onPressed: _mostrarFallbackCodigo,
                            child: Text(
                              t('¿Problemas con el GPS? Usa el código del lugar', 'GPS problems? Use the venue code'),
                              style: TextStyle(
                                color: RDSColor.gold, fontSize: 11,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                                decorationColor: RDSColor.gold)),
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 10),
                  // Bloqueo visual pasos siguientes
                  Opacity(opacity: 0.25,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(height: 48, color: ArcC.panel,
                        child: Center(child: Text(t('🧾 PASO 2 · FOTO DE LA FACTURA', '🧾 STEP 2 · RECEIPT PHOTO'), style: pxS(6, ArcC.fg3)))),
                      const SizedBox(height: 8),
                      _starRow(t('🎨 PRESENTACIÓN', '🎨 PRESENTATION'), 0, (_) {}),
                      const SizedBox(height: 10),
                      _starRow(t('👅 SABOR', '👅 TASTE'), 0, (_) {}),
                      const SizedBox(height: 10),
                      _starRow(t('💡 ORIGINALIDAD', '💡 ORIGINALITY'), 0, (_) {}),
                      const SizedBox(height: 10),
                      Container(height: 60, color: ArcC.panel,
                        child: Center(child: Text(t('📸 FOTO DE LA EXPERIENCIA (OPCIONAL)', '📸 EXPERIENCE PHOTO (OPTIONAL)'), style: pxS(6, ArcC.fg3)))),
                    ])),

                ] else ...[
                  // ── GPS OK badge ───────────────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: ArcC.green.withOpacity(0.08),
                      border: Border.all(color: ArcC.green, width: 1.5)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.gps_fixed_rounded, color: ArcC.green, size: 14),
                      const SizedBox(width: 8),
                      Text(t('✅ UBICACIÓN CONFIRMADA · +100 XP', '✅ LOCATION CONFIRMED · +100 XP'), style: pxS(5.5, ArcC.green)),
                    ])),

                  // ── PASO 2: Foto de la factura ──────────────────────────
                  if (!facturaLista) ...[
                    GestureDetector(
                      onTap: _tomarFotoFactura,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A0A1A),
                          border: Border.all(color: ArcC.gold.withOpacity(0.6), width: 2)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            const Text('🧾', style: TextStyle(fontSize: 20)),
                            const SizedBox(width: 8),
                            Text(t('PASO 2 · FOTO DE LA FACTURA', 'STEP 2 · RECEIPT PHOTO'), style: pxS(6.5, ArcC.gold)),
                          ]),
                          const SizedBox(height: 8),
                          Text(
                            t('Toma foto de tu factura o tiquete de pago — confirma que consumiste '
                              'en este restaurante y te habilita para participar en el sorteo 🧾🍣',
                              'Take a photo of your receipt or payment slip — it confirms you ate '
                              'at this restaurant and qualifies you for the raffle 🧾🍣'),
                            style: const TextStyle(fontSize: 13, color: ArcC.fg2,
                              decoration: TextDecoration.none, height: 1.5)),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: ArcC.gold.withOpacity(0.08),
                              border: Border.all(color: ArcC.gold, width: 1.5)),
                            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              const Icon(Icons.camera_alt_rounded, color: ArcC.gold, size: 18),
                              const SizedBox(width: 10),
                              Text(t('📷 TOMAR FOTO DE LA FACTURA', '📷 TAKE RECEIPT PHOTO'), style: pxS(6, ArcC.gold)),
                            ])),
                        ]))),
                    const SizedBox(height: 10),
                    // Pasos siguientes bloqueados visualmente
                    Opacity(opacity: 0.25,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _starRow(t('🎨 PRESENTACIÓN', '🎨 PRESENTATION'), 0, (_) {}),
                        const SizedBox(height: 10),
                        _starRow(t('👅 SABOR', '👅 TASTE'), 0, (_) {}),
                        const SizedBox(height: 10),
                        _starRow(t('💡 ORIGINALIDAD', '💡 ORIGINALITY'), 0, (_) {}),
                        const SizedBox(height: 10),
                        Container(height: 60, color: ArcC.panel,
                          child: Center(child: Text(t('📸 FOTO DE LA EXPERIENCIA (OPCIONAL)', '📸 EXPERIENCE PHOTO (OPTIONAL)'), style: pxS(6, ArcC.fg3)))),
                      ])),
                  ] else ...[
                    // ── Factura OK badge ──────────────────────────────────
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: ArcC.gold.withOpacity(0.08),
                        border: Border.all(color: ArcC.gold, width: 1.5)),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Text('🧾', style: TextStyle(fontSize: 14)),
                        const SizedBox(width: 8),
                        Flexible(child: Text(
                          t('✅ FACTURA REGISTRADA · consumo confirmado',
                            '✅ RECEIPT REGISTERED · purchase confirmed'),
                          textAlign: TextAlign.center,
                          softWrap: true,
                          style: pxS(5.5, ArcC.gold))),
                      ])),

                    // ── PASO 3: Calificar ─────────────────────────────────
                    _starRow(t('🎨 PRESENTACIÓN', '🎨 PRESENTATION'), _starP, (v) => setState(() => _starP = v)),
                    const SizedBox(height: 10),
                    _starRow(t('👅 SABOR', '👅 TASTE'), _starS, (v) => setState(() => _starS = v)),
                    const SizedBox(height: 10),
                    _starRow(t('💡 ORIGINALIDAD', '💡 ORIGINALITY'), _starO, (v) => setState(() => _starO = v)),
                    const SizedBox(height: 14),

                    // ── PASO 4: Foto del plato (OPCIONAL) ─────────────────
                    GestureDetector(
                      onTap: _tomarFotoPlato,
                      child: Container(
                        width: double.infinity,
                        height: 90,
                        decoration: BoxDecoration(
                          color: fotoPlatoLista ? ArcC.green.withOpacity(0.1) : ArcC.panel,
                          border: Border.all(
                            color: fotoPlatoLista ? ArcC.green : ArcC.cyan, width: 2)),
                        child: fotoPlatoLista
                          ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              if (_fotoPlato != null) ClipRRect(
                                borderRadius: BorderRadius.circular(2),
                                child: Image.file(_fotoPlato!,
                                  width: 70, height: 70, fit: BoxFit.cover)),
                              const SizedBox(width: 10),
                              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                Text(t('✅ FOTO DE LA EXPERIENCIA LISTA', '✅ EXPERIENCE PHOTO READY'), style: pxS(6, ArcC.green)),
                                Text(t('+100 XP · toca para retomar', '+100 XP · tap to retake'),
                                  style: pxS(4.5, ArcC.fg2)),
                              ]),
                            ])
                          : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Text(t('📸 FOTO DE LA EXPERIENCIA · OPCIONAL', '📸 EXPERIENCE PHOTO · OPTIONAL'), style: pxS(6, ArcC.cyan)),
                              const SizedBox(height: 4),
                              Text(t('comparte tu experiencia · +100 XP extra', 'share your experience · +100 XP extra'),
                                style: const TextStyle(fontSize: 10, color: ArcC.fg2,
                                  decoration: TextDecoration.none)),
                            ]))),
                    // Compartir: la foto ya abre la hoja sola. Esta línea solo aparece
                    // si cerraste sin compartir; cuando se comparte, pasa a "COMPARTIDA".
                    if (fotoPlatoLista) ...[
                      const SizedBox(height: 8),
                      if (_compartido)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: ArcC.green.withOpacity(0.1),
                            border: Border.all(color: ArcC.green, width: 1.5)),
                          child: Center(child: Text(
                            t('✅ COMPARTIDA EN REDES · +50 XP', '✅ SHARED ON SOCIAL MEDIA · +50 XP'),
                            textAlign: TextAlign.center, style: pxS(5.5, ArcC.green))))
                      else
                        GestureDetector(
                          onTap: _compartir,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A0A2E),
                              border: Border.all(color: ArcC.cyan.withOpacity(0.7), width: 1.5)),
                            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              const Icon(Icons.share_rounded, color: ArcC.cyan, size: 15),
                              const SizedBox(width: 8),
                              Flexible(child: Text(
                                t('AÚN NO COMPARTES · TOCA PARA COMPARTIR +50 XP', 'NOT SHARED YET · TAP TO SHARE +50 XP'),
                                textAlign: TextAlign.center, style: pxS(5.5, ArcC.cyan))),
                            ]))),
                    ],
                  ],  // end else facturaLista
                ], // end else _gpsConfirmado
                const SizedBox(height: 10),
                // ── Celular opcional ─────────────────────────────────────────
                Container(
                  margin: const EdgeInsets.fromLTRB(0, 0, 0, 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ArcC.panel,
                    border: Border.all(color: ArcC.cyan.withOpacity(0.35))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text('📞 CELULAR', style: pxS(6, ArcC.cyan)),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        color: ArcC.bg2,
                        child: Text('OPCIONAL', style: pxS(4.5, ArcC.fg3))),
                    ]),
                    const SizedBox(height: 6),
                    Text(t('Si ganas te avisamos por aquí', 'If you win, we will let you know here'),
                      style: pxS(4.5, ArcC.fg3)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _celularCtrl,
                      keyboardType: TextInputType.phone,
                      style: pxS(7, ArcC.fg),
                      cursorColor: ArcC.cyan,
                      decoration: InputDecoration(
                        hintText: '300 000 0000',
                        hintStyle: pxS(7, ArcC.fg3),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                        filled: true,
                        fillColor: ArcC.bg2,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(
                            color: ArcC.cyan.withOpacity(0.3))),
                        focusedBorder: const OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(color: ArcC.cyan, width: 1.5)))),
                  ])),
                // Botón votar — siempre visible, bloqueado hasta completar todo
                GestureDetector(
                  onTap: votoListo && !_votoEnviado ? _votar : null,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: votoListo ? ArcC.red : ArcC.panel,
                      border: Border.all(
                        color: votoListo ? ArcC.gold : ArcC.fg3.withOpacity(0.3),
                        width: votoListo ? 2 : 1)),
                    child: _votoEnviado
                      ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const SizedBox(width: 16, height: 16,
                            child: CircularProgressIndicator(
                              color: ArcC.gold, strokeWidth: 2)),
                          const SizedBox(width: 10),
                          Text(t('ENVIANDO VOTO...', 'SENDING VOTE...'), style: pxS(6, ArcC.gold)),
                        ])
                      : Text(
                          _yaVoto ? t('✔ YA VOTASTE ESTE PLATO', '✔ YOU ALREADY VOTED FOR THIS DISH')
                          : votoListo ? t('⚔ ENVIAR VOTO · +150 XP', '⚔ SEND VOTE · +150 XP') : t('COMPLETA LOS 5 PASOS', 'COMPLETE THE 5 STEPS'),
                          style: pxS(6.5, votoListo ? ArcC.gold : ArcC.fg3),
                          textAlign: TextAlign.center))),
              ])),
            // Legal
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Text(
                'DNDA 1-2025-110420 · CRÉAME ALCALDÍA DE MEDELLÍN\n'
                'PARTICIPANTE BTIF 2026 · RUTERO MDE®',
                style: pxS(4.5, ArcC.fg3), textAlign: TextAlign.center)),
          ])),
        // ── Botón volver ──
        Positioned(
          top: MediaQuery.of(context).padding.top + 4,
          left: 8,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: ArcC.bg2,
                border: Border.all(color: ArcC.red.withOpacity(0.6)),
                borderRadius: BorderRadius.circular(4)),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: ArcC.gold, size: 14)))),
      ]));
  }

  /// Widget visual de horarios — parsea texto libre y lo muestra como filas
  /// Soporta separadores: coma, punto y coma, salto de línea, pipe
  Widget _buildHorariosGrid(String horarioRaw) {
    // Separar las franjas por delimitadores comunes
    final franjas = horarioRaw
        .split(RegExp(r'[,;\n|]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    // Días de la semana en español para detectar si la franja es "hoy"
    final diasSemana = ['', 'lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
    final hoy = diasSemana[DateTime.now().weekday]; // 1=lun...7=dom

    bool _esHoy(String franja) {
      final f = franja.toLowerCase();
      // Detecta "lun", "lunes", "lun-vie" etc.
      return f.contains(hoy) ||
          (hoy == 'sáb' && (f.contains('sab') || f.contains('sáb'))) ||
          (hoy == 'mié' && (f.contains('mie') || f.contains('mié')));
    }

    if (franjas.length == 1) {
      // Texto simple — mostrar en un solo bloque limpio
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: ArcC.gold.withOpacity(0.07),
          border: Border.all(color: ArcC.gold.withOpacity(0.3))),
        child: Row(children: [
          const Icon(Icons.access_time_rounded, color: ArcC.gold, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(franjas.first,
            style: const TextStyle(fontSize: 15, color: ArcC.fg,
              decoration: TextDecoration.none, height: 1.5,
              fontWeight: FontWeight.w600))),
        ]));
    }

    // Múltiples franjas — mostrar como lista de filas
    return Column(children: franjas.asMap().entries.map((entry) {
      final i = entry.key;
      final franja = entry.value;
      final esHoy = _esHoy(franja);

      // Intentar separar "días: horario" si tiene un patrón de dos partes
      String diasParte = '';
      String horaParte = franja;
      final sepIdx = franja.indexOf(RegExp(r'\d'));
      if (sepIdx > 1) {
        diasParte = franja.substring(0, sepIdx).trim().replaceAll(RegExp(r'[-–:]+$'), '').trim();
        horaParte = franja.substring(sepIdx).trim();
      }

      return Container(
        margin: EdgeInsets.only(bottom: i < franjas.length - 1 ? 6 : 0),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: esHoy ? ArcC.gold.withOpacity(0.12) : ArcC.gold.withOpacity(0.04),
          border: Border.all(
            color: esHoy ? ArcC.gold.withOpacity(0.7) : ArcC.gold.withOpacity(0.18),
            width: esHoy ? 1.5 : 1.0)),
        child: Row(children: [
          Icon(
            esHoy ? Icons.today_rounded : Icons.access_time_outlined,
            color: esHoy ? ArcC.gold : ArcC.fg3,
            size: 18),
          const SizedBox(width: 10),
          Expanded(child: diasParte.isNotEmpty
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(diasParte.toUpperCase(),
                  style: TextStyle(fontSize: 11, color: ArcC.fg3,
                    decoration: TextDecoration.none, fontWeight: FontWeight.w700,
                    letterSpacing: 0.5)),
                const SizedBox(height: 2),
                Text(horaParte,
                  style: TextStyle(fontSize: 14,
                    color: esHoy ? ArcC.gold : ArcC.fg,
                    decoration: TextDecoration.none, height: 1.3,
                    fontWeight: esHoy ? FontWeight.w700 : FontWeight.w500)),
              ])
            : Text(franja,
                style: TextStyle(fontSize: 14,
                  color: esHoy ? ArcC.gold : ArcC.fg,
                  decoration: TextDecoration.none, height: 1.3,
                  fontWeight: esHoy ? FontWeight.w700 : FontWeight.w500))),
          if (esHoy)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: ArcC.gold, borderRadius: BorderRadius.circular(2)),
              child: const Text('HOY',
                style: TextStyle(fontSize: 9, color: Colors.black,
                  fontWeight: FontWeight.w900, decoration: TextDecoration.none))),
        ]));
    }).toList());
  }

  /// Tarjeta individual de transporte
  Widget _transporteCard({
    required String emoji,
    required String medio,
    required String detalle,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        border: Border.all(color: color.withOpacity(0.35))),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(medio, style: TextStyle(
            fontSize: 13, color: color, fontWeight: FontWeight.w700,
            decoration: TextDecoration.none)),
          const SizedBox(height: 2),
          Text(detalle, style: const TextStyle(
            fontSize: 13, color: ArcC.fg2,
            decoration: TextDecoration.none, height: 1.4)),
        ])),
      ]));
  }

  /// Opciones de transporte basadas en el barrio del restaurante
  Widget _buildTransporteOptions(String barrio, double lat, double lng) {
    final b = barrio.toLowerCase();

    // Metro más cercano según zona
    String metroLinea = '';
    String metroEstacion = '';
    String metroInstrucciones = '';

    if (b.contains('poblado') || b.contains('envigado')) {
      metroLinea = t('Línea A', 'Line A');
      metroEstacion = 'El Poblado';
      metroInstrucciones = t('Sal por la salida principal · sube por la carrera 43A', 'Take the main exit · go up Carrera 43A');
    } else if (b.contains('laureles') || b.contains('estadio')) {
      metroLinea = t('Línea B', 'Line B');
      metroEstacion = t('Suramericana o Estadio', 'Suramericana or Estadio');
      metroInstrucciones = t('Baja hacia la carrera 70 · zona gastronómica', 'Head down toward Carrera 70 · dining area');
    } else if (b.contains('centro') || b.contains('boston') || b.contains('la candelaria')) {
      metroLinea = t('Línea A', 'Line A');
      metroEstacion = t('San Antonio o Parque Berrío', 'San Antonio or Parque Berrío');
      metroInstrucciones = t('Estás en el corazón de Medellín · todo a pie', 'You are in the heart of Medellín · everything on foot');
    } else if (b.contains('sabaneta') || b.contains('itagüí')) {
      metroLinea = t('Línea A Sur', 'Line A South');
      metroEstacion = 'Sabaneta';
      metroInstrucciones = t('Última estación del metro · zona parque El Vergel', 'Last metro station · El Vergel park area');
    } else if (b.contains('bello') || b.contains('aranjuez')) {
      metroLinea = t('Línea A Norte', 'Line A North');
      metroEstacion = 'Bello';
      metroInstrucciones = t('Zona norte · pide un taxi desde la estación', 'North zone · take a taxi from the station');
    } else if (b.contains('robledo')) {
      metroLinea = t('Línea B', 'Line B');
      metroEstacion = 'San Javier';
      metroInstrucciones = t('Desde San Javier toma la ruta 102 hacia Robledo', 'From San Javier take route 102 toward Robledo');
    } else {
      metroLinea = t('Línea A o B', 'Line A or B');
      metroEstacion = t('Más cercana al barrio', 'Closest to the neighborhood');
      metroInstrucciones = t('Consulta el sistema Metro de Medellín · app Metro', 'Check the Medellín Metro system · Metro app');
    }

    // Whoosh disponible en zonas clave
    final whooshZona = b.contains('poblado') || b.contains('laureles') ||
        b.contains('envigado') || b.contains('estadio') || b.contains('centro');

    return Column(children: [
      // Metro
      _transporteCard(
        emoji: '🚇',
        medio: 'METRO · $metroLinea',
        detalle: t('Estación $metroEstacion\n$metroInstrucciones', 'Station $metroEstacion\n$metroInstrucciones'),
        color: ArcC.cyan),
      // Bus integrado
      _transporteCard(
        emoji: '🚌',
        medio: t('TRANSPORTE MASIVO', 'PUBLIC TRANSPORT'),
        detalle: t('Sistema Integrado de Transporte — SITVA\nBuses + Metro + Tranvía · paga con tarjeta cívica', 'Integrated Transport System — SITVA\nBuses + Metro + Tram · pay with Cívica card'),
        color: const Color(0xFF4CAF50)),
      // Whoosh / patineta eléctrica
      if (whooshZona) _transporteCard(
        emoji: '🛴',
        medio: t('WHOOSH / PATINETA ELÉCTRICA', 'WHOOSH / ELECTRIC SCOOTER'),
        detalle: t('Disponible en $barrio\nDescarga la app Whoosh · ~\$3.000/min · ideal turismo', 'Available in $barrio\nDownload the Whoosh app · ~\$3,000 COP/min · great for sightseeing'),
        color: ArcC.gold),
      // A pie
      _transporteCard(
        emoji: '🚶',
        medio: t('A PIE — RECOMENDADO', 'ON FOOT — RECOMMENDED'),
        detalle: t('Medellín es una ciudad muy caminable\nExplora el barrio antes o después del sushi 🍣', 'Medellín is a very walkable city\nExplore the neighborhood before or after your sushi 🍣'),
        color: const Color(0xFFFF9800)),
      // Taxi / app
      _transporteCard(
        emoji: '🚗',
        medio: 'TAXI / INDRIVER / UBER',
        detalle: t('Fácil disponibilidad en toda la ciudad\nComparte la dirección exacta al conductor', 'Easy availability across the city\nShare the exact address with the driver'),
        color: const Color(0xFF9C27B0)),
    ]);
  }

  /// Tips de viaje: seguridad, qué llevar, consejo local
  Widget _buildTipsViaje(String barrio) {
    final b = barrio.toLowerCase();

    // Tip de seguridad por zona
    String tipSeguridad;
    if (b.contains('poblado') || b.contains('laureles') || b.contains('envigado')) {
      tipSeguridad = t('Zona turística segura · guarda tu celular en bolsillos internos · evita mostrarlo en la calle de noche', 'Safe tourist area · keep your phone in inner pockets · avoid showing it on the street at night');
    } else if (b.contains('centro') || b.contains('boston')) {
      tipSeguridad = t('Centro activo · mantén tus pertenencias cerca · usa mochilas al frente · evita caminar solo de noche', 'Busy downtown · keep your belongings close · wear backpacks in front · avoid walking alone at night');
    } else if (b.contains('sabaneta') || b.contains('itagüí')) {
      tipSeguridad = t('Zona sur tranquila · cuida tu celular en transporte público · viaja en grupos en horas nocturnas', 'Quiet southern area · watch your phone on public transport · travel in groups at night');
    } else {
      tipSeguridad = t('Zona residencial · confía en los locales · si necesitas ayuda pregunta en tiendas o farmacias cercanas', 'Residential area · trust the locals · if you need help ask at nearby shops or pharmacies');
    }

    // Tip de qué llevar
    String tipLlevar;
    if (b.contains('poblado') || b.contains('laureles') || b.contains('estadio')) {
      tipLlevar = t('Lleva agüita · bloqueador solar si es de día · tarjeta cívica para el metro · efectivo para propinas', 'Bring water · sunscreen if it is daytime · Cívica card for the metro · cash for tips');
    } else {
      tipLlevar = t('Lleva agüita · tarjeta cívica Metro · efectivo · ropa cómoda para caminar · paraguas si está nublado', 'Bring water · Cívica Metro card · cash · comfortable walking clothes · umbrella if cloudy');
    }

    // Tip del barrio (gastronómico / turístico)
    final tipBarrio = _getTipTuristico(barrio);

    return Column(children: [
      _tipCard(emoji: '🛡️', titulo: t('SEGURIDAD', 'SAFETY'), texto: tipSeguridad, color: ArcC.red),
      const SizedBox(height: 8),
      _tipCard(emoji: '🎒', titulo: t('QUÉ LLEVAR', 'WHAT TO BRING'), texto: tipLlevar, color: ArcC.gold),
      const SizedBox(height: 8),
      _tipCard(emoji: '💡', titulo: t('CONSEJO LOCAL', 'LOCAL TIP'), texto: tipBarrio, color: ArcC.cyan),
    ]);
  }

  Widget _tipCard({required String emoji, required String titulo, required String texto, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        border: Border.all(color: color.withOpacity(0.3))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(emoji, style: const TextStyle(fontSize: 20, decoration: TextDecoration.none)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo, style: pxS(5, color)),
          const SizedBox(height: 4),
          Text(texto, style: const TextStyle(fontSize: 13, color: ArcC.fg2,
            decoration: TextDecoration.none, height: 1.5)),
        ])),
      ]));
  }

  /// Tip turístico personalizado por barrio
  String _getTipTuristico(String barrio) {
    final b = barrio.toLowerCase();
    if (b.contains('poblado')) {
      return t('El Poblado es el epicentro gastronómico de Medellín. Después del sushi, explora el Parque Lleras, lleno de bares, restaurantes y vida nocturna internacional.', 'El Poblado is the dining hub of Medellín. After your sushi, explore Parque Lleras, full of bars, restaurants and international nightlife.');
    } else if (b.contains('laureles')) {
      return t('Laureles es el barrio más tranquilo y residencial de la ciudad. La carrera 70 es una de las calles gastronómicas más queridas por los locales.', 'Laureles is the calmest, most residential neighborhood in the city. Carrera 70 is one of the dining streets locals love most.');
    } else if (b.contains('estadio')) {
      return t('Zona Estadio tiene una energía única. Si hay partido del Nacional o Medellín, la vibra en las calles es indescriptible. ¡Bienvenido al corazón futbolero de Colombia!', 'The Estadio area has a unique energy. If Nacional or Medellín are playing, the vibe in the streets is unforgettable. Welcome to the football heart of Colombia!');
    } else if (b.contains('envigado')) {
      return t('Envigado es un municipio con identidad propia dentro del Área Metropolitana. Tranquilo, seguro y con una escena gastronómica en crecimiento.', 'Envigado is a municipality with its own identity within the Metropolitan Area. Calm, safe and with a growing dining scene.');
    } else if (b.contains('sabaneta')) {
      return t('Sabaneta es conocida por su Parque El Vergel y artesanías. Un destino familiar perfecto para complementar tu experiencia sushi.', 'Sabaneta is known for its El Vergel Park and handicrafts. A perfect family destination to complement your sushi experience.');
    } else if (b.contains('centro') || b.contains('boston')) {
      return t('El centro de Medellín es historia viva. El Parque de las Luces, el Museo de Antioquia y el Pasaje Junín están a minutos. ¡Medellín en su esencia!', 'Downtown Medellín is living history. Parque de las Luces, the Museo de Antioquia and Pasaje Junín are minutes away. Medellín at its core!');
    } else if (b.contains('bello')) {
      return t('Bello te da la perspectiva del norte metropolitano. Un barrio en transformación con mucha autenticidad y sabor local.', 'Bello gives you a view of the metropolitan north. A neighborhood in transformation with lots of authenticity and local flavor.');
    } else if (b.contains('robledo')) {
      return t('Robledo tiene una vista espectacular de la ciudad. Un barrio popular con mucho sabor paisa y cercanía al campus universitario de la UPB.', 'Robledo has a spectacular view of the city. A working-class neighborhood with plenty of paisa flavor, close to the UPB university campus.');
    } else if (b.contains('itagüí')) {
      return t('Itagüí es el municipio industrial del sur. Su Parque de las Aguas y su plaza principal son excelentes puntos de visita complementaria.', 'Itagüí is the industrial municipality of the south. Its Parque de las Aguas and main square are great additional places to visit.');
    } else if (b.contains('aranjuez')) {
      return t('Aranjuez es uno de los barrios más tradicionales del norte. Su mercado y su Parque Aranjuez son parada obligatoria para el turista auténtico.', 'Aranjuez is one of the most traditional neighborhoods in the north. Its market and Parque Aranjuez are a must-stop for the authentic traveler.');
    }
    return t('Medellín tiene más de 200 barrios con historias únicas. Este restaurante es tu punto de partida para explorar una zona auténtica de la ciudad.', 'Medellín has more than 200 neighborhoods with unique stories. This restaurant is your starting point to explore an authentic part of the city.');
  }

  Widget _infoRow(String label, String value) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 110,
        child: Text(label, style: pxS(5, ArcC.fg3))),
      Expanded(child: Text(value,
        style: const TextStyle(
          fontSize: 15, color: ArcC.fg, fontWeight: FontWeight.w600,
          decoration: TextDecoration.none, height: 1.4),
        maxLines: 3, overflow: TextOverflow.ellipsis)),
    ]);
  }

  Widget _flujoStep(int num, String title, String desc,
      {bool done = false, bool active = false}) {
    final borderColor = done
        ? ArcC.green.withOpacity(0.4)
        : active ? ArcC.cyan : ArcC.fg3.withOpacity(0.2);
    final numColor = done ? ArcC.green : active ? ArcC.cyan : ArcC.fg3;
    final titleColor = done ? ArcC.green : active ? ArcC.cyan : ArcC.fg3;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: borderColor),
        color: done ? ArcC.green.withOpacity(0.04) : Colors.transparent),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$num', style: pxS(9, numColor)),
        const SizedBox(width: 10),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: pxS(5.5, titleColor)),
          const SizedBox(height: 2),
          Text(desc, style: const TextStyle(
            fontSize: 11, color: ArcC.fg2,
            height: 1.5, decoration: TextDecoration.none)),
        ])),
        if (done) const Text('✅', style: TextStyle(fontSize: 14)),
      ]));
  }

  String _fmtN(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }
}

// ── Widgets auxiliares de Sushi ──────────────────────────────────────────────

class SushiSlider extends StatelessWidget {
  final String label;
  final int valor;
  final Color acento;
  final ValueChanged<int> onChange;
  const SushiSlider({
    required this.label, required this.valor,
    required this.acento, required this.onChange,
  });
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label,
          style: const TextStyle(color: Colors.white70, fontSize: 13,
            fontWeight: FontWeight.w700)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.black26,
            borderRadius: BorderRadius.circular(8)),
          child: Text('$valor / 10',
            style: const TextStyle(color: Colors.white,
              fontSize: 13, fontWeight: FontWeight.w900))),
      ]),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(
          activeTrackColor: Colors.white,
          inactiveTrackColor: Colors.white24,
          thumbColor: Colors.white,
          overlayColor: Colors.white24,
          trackHeight: 3,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
        ),
        child: Slider(
          value: valor.toDouble(),
          min: 1, max: 10, divisions: 9,
          onChanged: (v) => onChange(v.round()),
        )),
    ]);
  }
}

// ─── SUSHI VOTO BADGE ─────────────────────────────────────────────────────────
/// Badge pequeño que muestra el puntaje votado por dimensión.
class SushiVotoBadge extends StatelessWidget {
  final String emoji;
  final String label;
  final int valor;
  const SushiVotoBadge(this.emoji, this.label, this.valor, {super.key});
  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(emoji, style: const TextStyle(fontSize: 22)),
      const SizedBox(height: 4),
      Text('$valor/10',
        style: const TextStyle(color: Colors.white,
          fontSize: 14, fontWeight: FontWeight.w900)),
      Text(label,
        style: const TextStyle(color: Colors.white54, fontSize: 10)),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SushiAdminParadaScreen — Panel del restaurante para generar la palabra
//                           secreta on-demand.
//
// Acceso: solo admins (esAdmin == true, es decir paulflopezp@gmail.com en dev,
//         o adminUids[] en Firestore para los meseros del restaurante).
//
// Uso:
//   Navigator.push(context, MaterialPageRoute(
//     builder: (_) => SushiAdminParadaScreen(
//       paradaId: fighter.id,
//       restauranteNombre: fighter.restaurante,
//       circuitoId: 'sushi_mde_2027',
//     )));
// ─────────────────────────────────────────────────────────────────────────────
class SushiAdminParadaScreen extends StatefulWidget {
  final String paradaId;
  final String restauranteNombre;
  final String circuitoId;
  /// Si no es null, la clave vence a esos días de generada (Rock). Sushi no la usa.
  final int? venceEnDias;
  const SushiAdminParadaScreen({
    required this.paradaId,
    required this.restauranteNombre,
    required this.circuitoId,
    this.venceEnDias,
  });
  @override
  State<SushiAdminParadaScreen> createState() => _SushiAdminParadaScreenState();
}

class _SushiAdminParadaScreenState extends State<SushiAdminParadaScreen> {
  String? _palabraActual;
  String? _updatedAt;
  DateTime? _updatedDt;
  bool    _cargando    = false;
  bool    _generando   = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _cargarPalabraActual();
  }

  /// Lee la palabraActual actual desde Firestore (sin generar una nueva)
  Future<void> _cargarPalabraActual() async {
    setState(() { _cargando = true; _errorMsg = null; });
    try {
      final snap = await FirebaseFirestore.instance
          .collection('circuitos_festivales')
          .doc(widget.circuitoId)
          .collection('paradas')
          .doc(widget.paradaId)
          .get()
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      final data = snap.data() ?? {};
      final ts   = data['palabraActualUpdatedAt'] as Timestamp?;
      setState(() {
        _cargando     = false;
        _palabraActual = (data['palabraActual'] as String?) ?? null;
        _updatedDt     = ts?.toDate();
        _updatedAt     = ts != null
            ? _formatTs(ts.toDate())
            : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando  = false;
        _errorMsg  = 'Error al cargar · revisa tu conexión';
      });
    }
  }

  /// Llama la Cloud Function generarPalabraSecreta para obtener una nueva clave
  Future<void> _generarNuevaPalabra() async {
    setState(() { _generando = true; _errorMsg = null; });
    try {
      final callable = FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('generarPalabraSecreta');
      final result = await callable.call({
        'paradaId':   widget.paradaId,
        'circuitoId': widget.circuitoId,
      }).timeout(const Duration(seconds: 25));
      if (!mounted) return;
      final data     = result.data as Map<String, dynamic>;
      final palabra  = data['palabraActual'] as String? ?? '';
      final updatedAt = data['updatedAt'] as String? ?? '';
      setState(() {
        _generando     = false;
        _palabraActual = palabra;
        _updatedDt     = (DateTime.tryParse(updatedAt) ?? DateTime.now()).toLocal();
        _updatedAt     = updatedAt.isNotEmpty
            ? _formatTs(DateTime.tryParse(updatedAt) ?? DateTime.now())
            : _formatTs(DateTime.now());
      });
    } on FirebaseFunctionsException catch (e) {
      if (!mounted) return;
      setState(() {
        _generando = false;
        _errorMsg  = '${e.message ?? 'No se pudo generar la clave'} [${e.code}]';
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _generando = false;
        _errorMsg  = 'La función tardó demasiado (más de 25 s) · revisa que generarPalabraSecreta esté desplegada';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _generando = false;
        _errorMsg  = 'Error: $e';
      });
    }
  }

  String _formatTs(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '$d/$mo ${h}:$m';
  }

  @override
  Widget build(BuildContext context) {
    const bg    = Color(0xFF0A0A14);
    const gold  = Color(0xFFFFD700);
    const purple = Color(0xFF9B59B6);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: gold,
        title: Text('⚔ ADMIN · ${widget.restauranteNombre}',
          style: const TextStyle(color: gold, fontSize: 14,
            fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // ── Título ──────────────────────────────────────────────────────
            const Text('CLAVE SECRETA ACTIVA',
              style: TextStyle(color: Colors.white54, fontSize: 12,
                letterSpacing: 2, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),

            // ── Palabra actual ───────────────────────────────────────────────
            if (_cargando)
              const CircularProgressIndicator(color: gold)
            else if (_palabraActual != null && _palabraActual!.isNotEmpty)
              Column(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                  decoration: BoxDecoration(
                    border: Border.all(color: gold, width: 2),
                    borderRadius: BorderRadius.circular(12),
                    color: gold.withOpacity(0.08),
                  ),
                  child: Text(_palabraActual!,
                    style: const TextStyle(
                      color: gold, fontSize: 42,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 6)),
                ),
                if (_updatedAt != null) ...[
                  const SizedBox(height: 10),
                  Text('Generada: $_updatedAt',
                    style: const TextStyle(color: Colors.white38, fontSize: 12)),
                  if (widget.venceEnDias != null && _updatedDt != null) ...[
                    const SizedBox(height: 4),
                    Builder(builder: (_) {
                      final vence = _updatedDt!.add(Duration(days: widget.venceEnDias!));
                      final vencida = DateTime.now().isAfter(vence);
                      return Text(
                        vencida
                          ? 'VENCIDA · genera una nueva para que los visitantes puedan validar'
                          : 'Vence: ${_formatTs(vence)}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: vencida ? const Color(0xFFE74C3C) : Colors.white54,
                          fontSize: 12, fontWeight: FontWeight.w700));
                    }),
                  ],
                ],
              ])
            else
              const Text('Sin clave configurada · genera una nueva',
                style: TextStyle(color: Colors.white38, fontSize: 14),
                textAlign: TextAlign.center),

            const SizedBox(height: 40),

            // ── Error ────────────────────────────────────────────────────────
            if (_errorMsg != null) ...[
              Text(_errorMsg!,
                style: const TextStyle(color: Color(0xFFE74C3C), fontSize: 13),
                textAlign: TextAlign.center),
              const SizedBox(height: 20),
            ],

            // ── Botón generar ────────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _generando ? null : _generarNuevaPalabra,
                style: ElevatedButton.styleFrom(
                  backgroundColor: purple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w900,
                    letterSpacing: 2),
                ),
                child: _generando
                    ? const SizedBox(
                        height: 20, width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                    : const Text('⚡ GENERAR NUEVA CLAVE'),
              ),
            ),

            const SizedBox(height: 16),

            // ── Instrucciones ────────────────────────────────────────────────
            const Text(
              'Di esta clave al comensal DESPUÉS de que haya pagado.\n'
              'Puedes cambiarla cuando quieras — el sistema se actualiza al instante.',
              style: TextStyle(color: Colors.white38, fontSize: 12,
                height: 1.6),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}


/// Abre un enlace de red social: primero intenta la app instalada
/// (TikTok / Instagram) y, si no hay app que lo maneje, usa el navegador.
Future<void> _abrirRedSocial(Uri url) async {
  // Android + TikTok: abrir en una tarea NUEVA (como Instagram), para que
  // TikTok no quede encima de Rutero y al volver la app siga donde estaba.
  if (Platform.isAndroid && url.host.contains('tiktok.com')) {
    try {
      await AndroidIntent(
        action: 'action_view',
        data: url.toString(),
        package: 'com.zhiliaoapp.musically',
        flags: <int>[Flag.FLAG_ACTIVITY_NEW_TASK],
      ).launch();
      return;
    } catch (_) {/* sin TikTok instalado → sigue al flujo normal */}
  }
  try {
    final enApp = await launchUrl(url,
        mode: LaunchMode.externalNonBrowserApplication);
    if (enApp) return;
  } catch (_) {}
  try {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (_) {}
}


// ═══════════════════════════════════════════════════════════════════════════
//  Tu posición en el Jurado Popular — aunque estés fuera del top 10
//  Usa conteos sobre ranking_jurado (campo xp): no descarga a los demás usuarios.
// ═══════════════════════════════════════════════════════════════════════════
class _MiPosicionJurado extends StatefulWidget {
  final String circuitoId;
  final String miUid;
  final int xpTop10; // XP del último puesto visible, para calcular lo que falta
  const _MiPosicionJurado({
    required this.circuitoId, required this.miUid, required this.xpTop10});
  @override
  State<_MiPosicionJurado> createState() => _MiPosicionJuradoState();
}

class _MiPosicionJuradoState extends State<_MiPosicionJurado> {
  late Future<Map<String, dynamic>?> _fut;

  @override
  void initState() { super.initState(); _fut = _calcular(); }

  @override
  void didUpdateWidget(covariant _MiPosicionJurado old) {
    super.didUpdateWidget(old);
    if (old.xpTop10 != widget.xpTop10 || old.miUid != widget.miUid) {
      _fut = _calcular();
    }
  }

  Future<Map<String, dynamic>?> _calcular() async {
    try {
      final col = FirebaseFirestore.instance
          .collection('circuitos_festivales').doc(widget.circuitoId)
          .collection('ranking_jurado');
      final mi = await col.doc(widget.miUid).get()
          .timeout(const Duration(seconds: 8));
      if (!mi.exists) return {'sinVotos': true};
      final xp = (mi.data()?['xp'] as num?)?.toInt() ?? 0;
      final arriba = (await col.where('xp', isGreaterThan: xp).count().get()
          .timeout(const Duration(seconds: 8))).count ?? 0;
      final total = (await col.count().get()
          .timeout(const Duration(seconds: 8))).count ?? 0;
      int? xpSiguiente;
      if (arriba > 0) {
        final sig = await col.where('xp', isGreaterThan: xp)
            .orderBy('xp').limit(1).get()
            .timeout(const Duration(seconds: 8));
        if (sig.docs.isNotEmpty) {
          xpSiguiente = (sig.docs.first.data()['xp'] as num?)?.toInt();
        }
      }
      return {
        'posicion': arriba + 1,
        'xp': xp,
        'total': total < arriba + 1 ? arriba + 1 : total,
        'xpSiguiente': xpSiguiente,
      };
    } catch (e) {
      debugPrint('ℹ️ _MiPosicionJurado: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _fut,
      builder: (ctx, snap) {
        final d = snap.data;
        if (d == null) return const SizedBox.shrink();
        String titulo;
        String detalle;
        if (d['sinVotos'] == true) {
          titulo = t('AÚN NO ESTÁS EN EL JURADO', 'YOU\'RE NOT IN THE JURY YET');
          detalle = t('Vota tu primer plato (+250 XP) y entra al ranking.',
                      'Vote on your first dish (+250 XP) and join the ranking.');
        } else {
          final int pos = d['posicion'] as int;
          final int xp = d['xp'] as int;
          final int total = d['total'] as int;
          final int? sig = d['xpSiguiente'] as int?;
          final int aTop10 = (widget.xpTop10 - xp + 1).clamp(1, 1 << 30);
          titulo = t('TU POSICIÓN: #$pos DE $total', 'YOUR POSITION: #$pos OF $total');
          final partes = <String>[
            t('$xp XP', '$xp XP'),
            if (sig != null)
              t('a ${sig - xp} XP del puesto anterior', '${sig - xp} XP from the spot above'),
            t('te faltan $aTop10 XP para el top 10', '$aTop10 XP to reach the top 10'),
          ];
          detalle = partes.join(' · ');
        }
        return Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: ArcC.gold.withOpacity(0.07),
            border: Border.all(color: ArcC.gold.withOpacity(0.6), width: 1.5)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: pxS(7, ArcC.gold)),
            const SizedBox(height: 6),
            Text(detalle, style: pxS(5.5, ArcC.fg3)),
            const SizedBox(height: 4),
            Text(t('Vota más platos y comparte fotos para subir.',
                   'Vote on more dishes and share photos to climb.'),
              style: pxS(5.5, ArcC.fg3)),
          ]));
      });
  }
}
