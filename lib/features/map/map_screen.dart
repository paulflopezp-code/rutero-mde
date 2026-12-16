// ═══════════════════════════════════════════════════════════════════════════════
//  MAP SCREEN — Rutero MDE
//  Fase 12 (5-dic-2026): Extraído de main.dart → lib/features/map/map_screen.dart
//  Clases:
//    MapScreen, _MapScreenState
//    _FabOpcion, _AvatarRutero, _AvatarRuteroState, _BubbleTailPainter
//    MisFotosScreen, _MisFotosScreenState
//    _PremioCard, _PremioCardState, _AliadoRutaCard, _WelcomeChip
//    _HeaderChip, _FiltroChip
//    _FeriaCountdownWidget, _FeriaCountdownWidgetState, _CountBox, _Sep
//    _ComoLlegarCard, _AntesDeSalirCard
//    _ConsejosCard, _ConsejosCardState
//    _RuteroAppBar, _MetaChip
//    _TransporteAliadoCard, _TransporteAliadoCardState
//    _MuseoEscobarCard, _MuseoEscobarCardState
//    _PasoHopOn, _SiteItem, _RDSMetricChip, _CardCodigoAliado
//    _MapStat, _ProfileStat, _BadgeChip, _SwitchTile, _ProfileMenuItem
//    _LogroCard, _LogroStat, _CamBtn, BottomNav, NavItem (públicas — usadas por main_shell.dart)
//  Constantes: kTipsZona, kRuteroMapStyle
//
//  Clases eliminadas (duplicadas en otros archivos):
//    HomeAvatarNivel, HomeStatsRow, _StatChip → home_screen.dart
//    HomeSectionHeader, HomeRouteCard, _CardGradientFallback → home_screen.dart
//    _RDSBadge, _InfoPill → home_screen.dart / main.dart
//    AvatarTip, _AvatarTipState → route_detail_screen.dart
//    _RDSButtonPrimary/Secondary/Tertiary/Google/Icon → welcome_screen.dart/planner_screen.dart
//    _GoldButton, _WelcomeStatChip, _OutlineButton, _GoogleButton → auth_screens.dart/welcome_screen.dart
// ═══════════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/dialogs.dart' show showRDSSheet;
import '../../core/navigation.dart' show RuteroNav;
import '../../design_system_rutero.dart';
import '../../models/aliado_comercial.dart' show AliadoComercial;
import '../../models/sitio_mapa.dart' show SitioMapa, kSitiosMapa;
import '../../services/auth_service.dart';
import '../../services/rutas_service.dart';
import '../home/home_screen.dart' show LeafPatternPainter, RDSBadge;
import '../planner/planner_screen.dart' show PlannerScreen;
import '../rutas/route_detail_screen.dart' show RouteDetailScreen, textoConWhoosh;

const Map<String, String> kTipsZona = {
  'Transformación Urbana': '¡Estás en la Comuna 13! Una de las transformaciones urbanas más admiradas del mundo. 🌟',
  'Patrimonial del Centro': '¡El corazón histórico de Medellín! Aquí nació la ciudad hace más de 300 años. 🏛️',
  'Verde del Norte': '¡La zona verde más importante de Medellín! Ciencia, naturaleza y cultura en un mismo lugar. 🌿',
  'Metrocable & Arví': '¡El metro cable fue el primero del mundo en usarse como transporte masivo! Medellín siempre innovando. 🚡',
  'Laureles & Tradición': '¡Laureles es el barrio más querido de los paisas! Aquí vive la tradición con estilo moderno. 🌺',
  'Ruta de los Miradores': '¡Medellín desde las alturas es simplemente espectacular! ¿Listo para la mejor vista? 🦅',
  'Cultural Nocturna': '¡Medellín de noche es mágica! La ciudad que nunca duerme te espera. 🌙',
  'Guatapé & La Piedra': '¡La Piedra del Peñol tiene 740 escalones! ¿Aceptas el reto? 💪',
  'Café en Santa Elena': '¡Santa Elena produce algunas de las mejores flores y cafés de Colombia! 🌸',
  'San Carlos & Charcos': '¡San Carlos tiene los charcos más cristalinos de Antioquia! ¡El agua está lista! 🌊',
  'Jardín Colonial': '¡Jardín es uno de los pueblos más bonitos de Colombia! Un viaje en el tiempo. 🏘️',
  'Santa Fe de Antioquia': '¡La primera capital de Antioquia! Aquí el tiempo se detuvo en el siglo XVIII. 🌅',
  'Envigado Natural': '¡El Parque El Salado es el pulmón verde del sur del Valle de Aburrá! 🌳',
  'Senderos de Agua y Naturaleza': '¡La Medellín Natural Oculta! Sigue el sonido del agua y deja que las quebradas te guíen hacia el Castillo. Disfruta cada paso. 🌿',
  'Arte, Ciudad y Sabores': '¡Arte, gastronomía y urbanismo en un solo recorrido! Estás en la Medellín más creativa y contemporánea. 🎨',
  'Del Origen Paisa a la Medellín Moderna': '¡Desde las raíces hasta el futuro! Este descenso conecta la tradición paisa con la ciudad global que es Medellín hoy. 🏘️',
  'Tranvía Cultural': '¡El Medellín que los turistas no ven! Barrios, mercados y tranvía en una experiencia cotidiana y auténtica. 🚃',
  'Senderos del Arriero y la Montaña': '¡Bienvenido al suroeste antioqueño! Cultura arriera, café y naturaleza salvaje en Ciudad Bolívar. ¡Una experiencia que no se olvida! 🐎',
};

// Estilo oscuro compartido entre MapScreen y _MapaPasaporteScreen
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

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with TickerProviderStateMixin {
  Set<String> _rutasDesbloqueadas = {'RUTA TRANSFORMACIÓN URBANA'};
  GoogleMapController? _mapController;
  String _filtroRuta = 'Todas';
  SitioMapa? _sitioSeleccionado;
  CiudadRegistrada? _ciudadMapa;

  // ── Capa EnCicla ─────────────────────────────────────────────────────────
  bool _mostrarEnCicla = true; // siempre visible — puntos fijos en el mapa
  List<Map<String, dynamic>> _estacionesEnCicla = [];
  Map<String, dynamic>? _estacionEnCiclaSeleccionada;
  double _zoomActual = 13.5; // zoom inicial — EnCicla/Whoosh visible desde 12.0

  // ── Capa Whoosh ──────────────────────────────────────────────────────────
  bool _mostrarWhoosh = false;
  List<Map<String, dynamic>> _estacionesWhoosh = [];
  Map<String, dynamic>? _estacionWhooshSeleccionada;

  // Centro dinámico según ciudad detectada
  LatLng get _centerCiudad {
    if (_ciudadMapa != null) return LatLng(_ciudadMapa!.lat, _ciudadMapa!.lng);
    return const LatLng(6.2518, -75.5636); // fallback Medellín
  }

  // Animación pin seleccionado
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  final Map<String, BitmapDescriptor> _iconCache = {};
  bool _iconsLoaded = false;

  // ── Caché de marcadores y throttle de zoom ───────────────────────────────
  Set<Marker>? _markersCache;
  Timer? _zoomThrottle;
  bool _rutasDesbloqueadasCargadas = false;

  // ── Caché de sitios filtrados (evita reconstruir la lista en cada build) ──
  List<SitioMapa>? _sitiosFiltradosCache;
  String _filtroRutaCache = '';  // para detectar cambios de filtro

  @override
  void initState() {
    super.initState();
    unawaited(RuteroAnalytics.pantallaVista('mapa'));
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));
    // ── Escuchar cuando RutasService termina de cargar de Firestore ──
    RutasService().addListener(_onRutasCargadasMapa);
    // ── Diferir cargas pesadas: el mapa renderiza primero ─────────
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _cargarIconos();
      Future.delayed(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        _cargarRutasDesbloqueadas();
        _detectarCiudadMapa();
      });
      Future.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        _cargarEstacionesEnCicla();
        _cargarEstacionesWhoosh();
      });
      // ── Forzar carga si aún no está lista ──────────────────────────
      if (!RutasService().cargado) {
        RutasService().cargarEnBackground();
      } else {
        setState(() {});
      }
    });
  }

  void _onRutasCargadasMapa() {
    if (mounted) {
      if (!_rutasDesbloqueadasCargadas) _cargarRutasDesbloqueadas();
      // Invalidar ambas cachés cuando llegan datos nuevos de Firestore
      setState(() { _markersCache = null; _sitiosFiltradosCache = null; });
      // Reaplicar estilo después del setState — el rebuild del mapa puede perder el estilo
      Future.microtask(() { if (mounted) _reaplicarEstilo(); });
    }
  }

  Future<void> _reaplicarEstilo() async {
    final ctrl = _mapController;
    if (ctrl == null) return;
    try {
      await ctrl.setMapStyle(_mapStyle);
    } catch (e) {
      debugPrint('⚠️ setMapStyle falló: $e');
    }
  }

  Future<void> _cargarEstacionesEnCicla() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('capas_mapa')
          .doc('encicla_estaciones')
          .get();
      if (doc.exists) {
        final data = doc.data()!;
        final lista = (data['estaciones'] as List<dynamic>? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        if (mounted) setState(() { _estacionesEnCicla = lista; _markersCache = null; });
      }
    } catch (e) {
      debugPrint('EnCicla: error cargando estaciones — $e');
    }
  }

  Future<void> _detectarCiudadMapa() async {
    final ciudad = await detectarCiudadActual();
    if (mounted) {
      setState(() => _ciudadMapa = ciudad ?? kCiudadesRegistradas[0]);
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_centerCiudad, 13.5));
      // Reaplicar estilo tras el setState — el rebuild puede borrar el estilo aplicado
      Future.microtask(() { if (mounted) _reaplicarEstilo(); });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _zoomThrottle?.cancel();
    RutasService().removeListener(_onRutasCargadasMapa);
    super.dispose();
  }


  Future<BitmapDescriptor> _markerConLogo({
    Color fondo = const Color(0xFF2E7D32),
    String label = '',
  }) async {
    // Cargar logo
    final ByteData logoData = await rootBundle.load('assets/images/logo_splash.png');
    final ui.Codec codec = await ui.instantiateImageCodec(
      logoData.buffer.asUint8List(), targetWidth: 44, targetHeight: 44);
    final ui.FrameInfo fi = await codec.getNextFrame();
    final ui.Image logoImg = fi.image;

    // Canvas del marcador
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const double w = 64, h = 80, r = 28;
    const Offset c = Offset(w/2, r+4);

    // Sombra
    canvas.drawCircle(Offset(c.dx, c.dy+4), r+2,
      Paint()..color=Colors.black45..maskFilter=const MaskFilter.blur(BlurStyle.normal,6));
    // Fondo blanco
    canvas.drawCircle(c, r+3, Paint()..color=Colors.white);
    // Círculo de color
    canvas.drawCircle(c, r, Paint()..color=fondo);
    // Logo recortado en círculo
    final clip = Path()..addOval(Rect.fromCircle(center:c, radius:r-2));
    canvas.save(); canvas.clipPath(clip);
    canvas.drawImage(logoImg, Offset(c.dx-22, c.dy-22), Paint());
    canvas.restore();
    // Punta del pin
    final tri = Path()
      ..moveTo(w/2-8, c.dy+r-1)..lineTo(w/2, h-4)..lineTo(w/2+8, c.dy+r-1)..close();
    canvas.drawPath(tri, Paint()..color=fondo);
    canvas.drawPath(tri, Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=1.5);
    // Label si hay
    if (label.isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(text:label, style:const TextStyle(fontSize:10,color:Colors.white,fontWeight:FontWeight.w800)),
        textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(c.dx-tp.width/2, c.dy+r-tp.height-2));
    }

    final img = await recorder.endRecording().toImage(w.toInt(), h.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  Future<BitmapDescriptor> _crearPinBloqueado() async {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    const double w = 72.0, h = 88.0, r = 28.0;
    final Offset center = const Offset(w/2, r+6);
    c.drawCircle(Offset(center.dx, center.dy+4), r+2,
      Paint()..color=Colors.black45..maskFilter=const MaskFilter.blur(BlurStyle.normal,6));
    c.drawCircle(center, r+3, Paint()..color=Colors.white);
    c.drawCircle(center, r, Paint()..color=const Color(0xFF1B4332));
    c.drawCircle(center, r-3,
      Paint()..color=RDSColor.gold..style=PaintingStyle.stroke..strokeWidth=2);
    final tp = TextPainter(
      text: const TextSpan(text: '🔒', style: TextStyle(fontSize: 26)),
      textDirection: TextDirection.ltr)..layout();
    tp.paint(c, Offset(center.dx-tp.width/2, center.dy-tp.height/2-1));
    final tri = Path()
      ..moveTo(w/2-8, center.dy+r-1)..lineTo(w/2, h-4)..lineTo(w/2+8, center.dy+r-1)..close();
    c.drawPath(tri, Paint()..color=const Color(0xFF1B4332));
    c.drawPath(tri, Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=1.5);
    c.drawCircle(Offset(w/2, h-6), 2.5, Paint()..color=RDSColor.gold.withOpacity(0.8));
    final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  Future<BitmapDescriptor> _crearIconoAgrupado(int count) async {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    const double w = 72.0, h = 80.0;
    c.drawCircle(const Offset(w/2, w/2+3), w/2-2,
      Paint()..color=Colors.black.withOpacity(0.5)..maskFilter=const MaskFilter.blur(BlurStyle.normal,5));
    c.drawCircle(const Offset(w/2, w/2), w/2-3, Paint()..color=const Color(0xFFFFD700));
    c.drawCircle(const Offset(w/2, w/2), w/2-3,
      Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=2.5);
    final tp = TextPainter(
      text: const TextSpan(text: '🔒', style: TextStyle(fontSize: 26)),
      textDirection: TextDirection.ltr)..layout();
    tp.paint(c, Offset((w-tp.width)/2, (w/2-tp.height)/2));
    if (count > 0) {
      final label = TextPainter(
        text: TextSpan(text: t('$count RUTAS', '$count ROUTES'),
          style: const TextStyle(fontSize: 11, color: Colors.white,
            fontWeight: FontWeight.w800, letterSpacing: 0.5)),
        textDirection: TextDirection.ltr)..layout();
      label.paint(c, Offset((w-label.width)/2, w/2+6));
    }
    final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  Future<void> _cargarIconos() async {
    // Logo Rutero MDE — cargar uno a uno para no perder todos si uno falla
    try { _iconCache['Logo']         = await _markerConLogo(fondo: RDSColor.green); }
    catch (e) { debugPrint('🔴 Logo error: \$e'); }
    try { _iconCache['LogoVisitado'] = await _markerConLogo(fondo: RDSColor.gold, label: '✓'); }
    catch (e) { debugPrint('🔴 LogoVisitado error: \$e'); }
    try { _iconCache['LogoSel']      = await _markerConLogo(fondo: RDSColor.accent); }
    catch (e) { debugPrint('🔴 LogoSel error: \$e'); }
    // Candados
    try { _iconCache['PinBloqueado'] = await _crearPinBloqueado(); }
    catch (e) { debugPrint('🔴 PinBloqueado error: \$e'); }
    try { _iconCache['Agrupado_2']   = await _crearIconoAgrupado(2); }
    catch (e) { debugPrint('🔴 Agrupado_2 error: \$e'); }
    try { _iconCache['Agrupado_3']   = await _crearIconoAgrupado(3); }
    catch (e) { debugPrint('🔴 Agrupado_3 error: \$e'); }
    try { _iconCache['Agrupado_4']   = await _crearIconoAgrupado(4); }
    catch (e) { debugPrint('🔴 Agrupado_4 error: \$e'); }
    // Pin EnCicla — círculo verde pequeño con ícono de bicicleta
    try { _iconCache['encicla']     = await _crearPinEnCicla(seleccionado: false); }
    catch (e) { debugPrint('🔴 encicla error: $e'); }
    try { _iconCache['encicla_sel'] = await _crearPinEnCicla(seleccionado: true); }
    catch (e) { debugPrint('🔴 encicla_sel error: $e'); }
    try { _iconCache['whoosh']      = await _crearPinWhoosh(seleccionado: false); }
    catch (e) { debugPrint('🔴 whoosh error: $e'); }
    try { _iconCache['whoosh_sel']  = await _crearPinWhoosh(seleccionado: true); }
    catch (e) { debugPrint('🔴 whoosh_sel error: $e'); }
    if (mounted) setState(() => _iconsLoaded = true);
  }


  Future<void> _cargarEstacionesWhoosh() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('capas_mapa')
          .doc('whoosh_estaciones')
          .get();
      if (doc.exists) {
        final data = doc.data()!;
        final lista = (data['estaciones'] as List<dynamic>? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        if (mounted) setState(() { _estacionesWhoosh = lista; _markersCache = null; });
      }
    } catch (e) {
      debugPrint('Whoosh: error cargando estaciones — $e');
    }
  }

  Future<BitmapDescriptor> _crearPinWhoosh({required bool seleccionado}) async {
    const size = 28.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()
      ..color = seleccionado ? const Color(0xFFE6B800) : const Color(0xFFFFD700)
      ..style = PaintingStyle.fill;
    final border = Paint()
      ..color = Colors.white.withOpacity(seleccionado ? 1.0 : 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = seleccionado ? 2.5 : 1.5;
    canvas.drawCircle(const Offset(size / 2, size / 2), size / 2 - 1, paint);
    canvas.drawCircle(const Offset(size / 2, size / 2), size / 2 - 1, border);
    final tp = TextPainter(
      text: const TextSpan(text: '🛴', style: TextStyle(fontSize: 14)),
      textDirection: TextDirection.ltr);
    tp.layout();
    tp.paint(canvas, Offset((size - tp.width) / 2, (size - tp.height) / 2));
    final img = await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  Future<BitmapDescriptor> _crearPinEnCicla({required bool seleccionado}) async {
    const size = 28.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()
      ..color = seleccionado ? const Color(0xFF004FA3) : const Color(0xFF0066CC)
      ..style = PaintingStyle.fill;
    final border = Paint()
      ..color = Colors.white.withOpacity(seleccionado ? 1.0 : 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = seleccionado ? 2.5 : 1.5;
    canvas.drawCircle(const Offset(size / 2, size / 2), size / 2 - 1, paint);
    canvas.drawCircle(const Offset(size / 2, size / 2), size / 2 - 1, border);
    final tp = TextPainter(
      text: const TextSpan(text: '🚲', style: TextStyle(fontSize: 14)),
      textDirection: TextDirection.ltr);
    tp.layout();
    tp.paint(canvas, Offset((size - tp.width) / 2, (size - tp.height) / 2));
    final img = await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  Future<void> _cargarRutasDesbloqueadas() async {
    if (_rutasDesbloqueadasCargadas) return;
    _rutasDesbloqueadasCargadas = true;
    // Rutas siempre visibles (punto de entrada gratuito)
    final rutasBase = {
      'RUTA TRANSFORMACIÓN URBANA',
    };

    final user = AuthService.currentUser;
    if (user == null) {
      if (mounted) setState(() { _rutasDesbloqueadas = rutasBase; _markersCache = null; });
      return;
    }
    try {
      final snapC = await FirebaseFirestore.instance
        .collection('usuarios').doc(user.uid)
        .collection('rutasCompletadas').get();
      final completadas = snapC.docs.map((d) => d.id).toSet();

      final snapP = await FirebaseFirestore.instance
        .collection('usuarios').doc(user.uid)
        .collection('progreso')
        .where('completada', isEqualTo: true).get();
      final completadasProgreso = snapP.docs.map((d) => d.id).toSet();

      final snapR = await FirebaseFirestore.instance
        .collection('usuarios').doc(user.uid)
        .collection('rutasCompradas').get();
      final compradas = snapR.docs.map((d) => d.id).toSet();

      if (mounted) setState(() {
        _rutasDesbloqueadas = {...rutasBase, ...completadas, ...completadasProgreso, ...compradas};
        _markersCache = null;
      });
    } catch (e) {
      debugPrint('Error cargando rutas mapa: $e');
      if (mounted) setState(() { _rutasDesbloqueadas = rutasBase; _markersCache = null; });
    }
  }

  // Verifica si un sitio está visible
  // Ruta desbloqueada → todos sus sitios visibles
  // Ruta bloqueada → solo el primer sitio (pin 🔒 en el punto de inicio de la ruta)
  bool _sitioVisible(SitioMapa sitio) {
    // Ruta desbloqueada → todos los sitios visibles
    if (_rutasDesbloqueadas.contains(sitio.ruta)) return true;

    // Ruta bloqueada → mostrar solo el primer sitio de esa ruta (pin 🔒).
    // Usamos la caché de sitiosFiltrados para no reconstruir la lista.
    final sitiosDeRuta = _sitiosFiltrados.where((s) => s.ruta == sitio.ruta);
    final primero = sitiosDeRuta.isEmpty ? null : sitiosDeRuta.first;
    if (primero == null) return false;
    return sitio.posicion.latitude == primero.posicion.latitude &&
           sitio.posicion.longitude == primero.posicion.longitude;
  }

  bool _rutaBloqueada(String ruta) => !_rutasDesbloqueadas.contains(ruta);

  // _filtros se genera dinámicamente según ciudad seleccionada
  List<String> get _filtros {
    // Combinar rutas de kSitiosMapa + rutas de Firestore
    final rutasHardcoded = kSitiosMapa.map((s) => s.ruta).toSet();
    final rutasFirestore = <String>{};
    for (final ruta in RutasService().rutas) {
      final nombre = ruta['nombre']?.toString() ?? '';
      final gpsRaw = ruta['gpsSitios'];
      final gpsList = gpsRaw is List ? gpsRaw : <dynamic>[];
      final detalle = parseSitiosDetalle(ruta['sitiosDetalle']);
      if (nombre.isNotEmpty && (gpsList.isNotEmpty || detalle.isNotEmpty)) {
        rutasFirestore.add(nombre);
      }
    }
    final todas = {...rutasHardcoded, ...rutasFirestore}.toList()..sort();
    return ['Todas', ...todas];
  }

  static const _centerMDE = LatLng(6.2518, -75.5636);

  static const String _mapStyle = '''[
    {"elementType":"geometry","stylers":[{"color":"#0f1a0a"}]},
    {"elementType":"labels.text.fill","stylers":[{"color":"#8a9278"}]},
    {"elementType":"labels.text.stroke","stylers":[{"color":"#0d0d0d"}]},
    {"featureType":"road","elementType":"geometry","stylers":[{"color":"#1a2a14"}]},
    {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#2a3a1a"}]},
    {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0a1a2a"}]},
    {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#0d1f0d"}]},
    {"featureType":"transit","elementType":"geometry","stylers":[{"color":"#1a2a14"}]}
  ]''';

  /// Devuelve los sitios filtrados, usando caché para evitar reconstruir en cada build.
  /// Se invalida cuando cambia [_filtroRuta] o cuando RutasService notifica nuevas rutas.
  List<SitioMapa> get _sitiosFiltrados {
    if (_sitiosFiltradosCache != null && _filtroRutaCache == _filtroRuta) {
      return _sitiosFiltradosCache!;
    }
    _sitiosFiltradosCache = _computarSitiosFiltrados();
    _filtroRutaCache = _filtroRuta;
    return _sitiosFiltradosCache!;
  }

  List<SitioMapa> _computarSitiosFiltrados() {
    // Combinar sitios hardcodeados + sitios de Firestore (gpsSitios/sitiosDetalle)
    final todos = <SitioMapa>[...kSitiosMapa];

    // Agregar sitios de rutas de Firestore que NO están en kSitiosMapa
    final nombresExistentes = kSitiosMapa.map((s) => '${s.nombre}||${s.ruta}').toSet();
    for (final ruta in RutasService().rutas) {
      final rutaNombre = ruta['nombre']?.toString() ?? '';
      final acento = ruta['acento'];
      final color = acento is Color ? acento : const Color(0xFFC9A84C);

      // Usar sitiosDetalle si existe, sino gpsSitios
      final detalle = parseSitiosDetalle(ruta['sitiosDetalle']);
      final gpsRaw = ruta['gpsSitios'];
      final gpsList = gpsRaw is List ? gpsRaw : <dynamic>[];

      if (detalle.isNotEmpty) {
        for (final s in detalle) {
          if (s is! Map) continue;
          final nombre = s['nombre']?.toString() ?? '';
          final lat = (s['lat'] as num?)?.toDouble();
          final lng = (s['lng'] as num?)?.toDouble();
          if (nombre.isEmpty || lat == null || lng == null) continue;
          if (nombresExistentes.contains('$nombre||$rutaNombre')) continue;
          nombresExistentes.add('$nombre||$rutaNombre');
          todos.add(SitioMapa(
            nombre: nombre,
            emoji: s['emoji']?.toString() ?? '📍',
            posicion: LatLng(lat, lng),
            ruta: rutaNombre,
            color: color,
            radioGps: 60,
          ));
        }
      } else if (gpsList.isNotEmpty) {
        for (final g in gpsList) {
          if (g is! Map) continue;
          final nombre = g['nombre']?.toString() ?? '';
          final lat = (g['lat'] as num?)?.toDouble();
          final lng = (g['lng'] as num?)?.toDouble();
          if (nombre.isEmpty || lat == null || lng == null) continue;
          if (nombresExistentes.contains('$nombre||$rutaNombre')) continue;
          nombresExistentes.add('$nombre||$rutaNombre');
          todos.add(SitioMapa(
            nombre: nombre,
            emoji: '📍',
            posicion: LatLng(lat, lng),
            ruta: rutaNombre,
            color: color,
            radioGps: 60,
          ));
        }
      }
    }

    // Filtrar por ruta seleccionada
    return _filtroRuta == 'Todas'
        ? todos
        : todos.where((s) => s.ruta == _filtroRuta).toList();
  }

  // Zona de cada ruta para elegir ícono


  Set<Marker> _buildMarkers() {
    if (_markersCache != null) return _markersCache!;
    final bool selHay = _sitioSeleccionado != null;
    final Set<Marker> markers = {};

    // ── Marcadores Whoosh ─────────────────────────────────────────────────
    if (_mostrarWhoosh && _zoomActual >= 12.0) {
      for (final est in _estacionesWhoosh) {
        final lat = (est['lat'] as num?)?.toDouble() ?? 0;
        final lng = (est['lng'] as num?)?.toDouble() ?? 0;
        if (lat == 0 && lng == 0) continue;
        final id = est['id']?.toString() ?? '';
        final esSeleccionada = _estacionWhooshSeleccionada?['id'] == id;
        final icon = _iconCache['whoosh${esSeleccionada ? '_sel' : ''}']
            ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow);
        markers.add(Marker(
          markerId: MarkerId('whoosh_$id'),
          position: LatLng(lat, lng),
          icon: icon,
          zIndex: esSeleccionada ? 2.5 : 0.8,
          anchor: const Offset(0.5, 0.5),
          onTap: () {
            setState(() {
              _estacionWhooshSeleccionada = est;
              _sitioSeleccionado = null;
              _estacionEnCiclaSeleccionada = null;
            });
            _mapController?.animateCamera(
                CameraUpdate.newLatLngZoom(LatLng(lat, lng), 16));
            _mostrarInfoWhoosh(est);
          },
        ));
      }
    }

    // ── Marcadores EnCicla ────────────────────────────────────────────────
    if (_mostrarEnCicla && _zoomActual >= 12.0) {
      for (final est in _estacionesEnCicla) {
        final lat = (est['lat'] as num?)?.toDouble() ?? 0;
        final lng = (est['lng'] as num?)?.toDouble() ?? 0;
        if (lat == 0 && lng == 0) continue;
        final id = est['id']?.toString() ?? '';
        final nombre = est['nombre']?.toString() ?? '';
        final esSeleccionada = _estacionEnCiclaSeleccionada?['id'] == id;
        final icon = _iconCache['encicla${esSeleccionada ? '_sel' : ''}']
            ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
        markers.add(Marker(
          markerId: MarkerId('encicla_$id'),
          position: LatLng(lat, lng),
          icon: icon,
          zIndex: esSeleccionada ? 2.5 : 0.8,
          anchor: const Offset(0.5, 0.5),
          onTap: () {
            setState(() {
              _estacionEnCiclaSeleccionada = est;
              _sitioSeleccionado = null;
            });
            _mapController?.animateCamera(
                CameraUpdate.newLatLngZoom(LatLng(lat, lng), 16));
            _mostrarInfoEnCicla(est);
          },
        ));
      }
    }

    // ── Pre-computar estructuras auxiliares O(n) — evita O(n²) en el loop ──
    final sitiosFilt = _sitiosFiltrados; // una sola lectura de la caché
    final BitmapDescriptor logoFallback =
        _iconCache['Logo'] ?? BitmapDescriptor.defaultMarker;

    // Primer sitio de cada ruta (para saber qué pin de ruta bloqueada es visible)
    final Map<String, SitioMapa> primeroDeCadaRuta = {};
    for (final s in sitiosFilt) {
      primeroDeCadaRuta.putIfAbsent(s.ruta, () => s);
    }

    // Para cada coordKey, cuántas rutas bloqueadas distintas tienen su primer pin ahí
    final Map<String, Set<String>> rutasBloqueadasPorCoord = {};
    for (final s in sitiosFilt) {
      if (_rutaBloqueada(s.ruta)) {
        final primero = primeroDeCadaRuta[s.ruta];
        if (primero == null) continue;
        final coordKey = '${primero.posicion.latitude.toStringAsFixed(4)},${primero.posicion.longitude.toStringAsFixed(4)}';
        rutasBloqueadasPorCoord.putIfAbsent(coordKey, () => {}).add(s.ruta);
      }
    }

    // IDs de markers de candado ya agregados (para deduplicar)
    final Set<String> lockIdsAgregados = {};

    for (final sitio in sitiosFilt) {
      final bool bloqueado = _rutaBloqueada(sitio.ruta);

      if (bloqueado) {
        // Solo el primer sitio de cada ruta bloqueada lleva candado
        final primero = primeroDeCadaRuta[sitio.ruta];
        if (primero == null) continue;
        final bool esPrimero =
            sitio.posicion.latitude == primero.posicion.latitude &&
            sitio.posicion.longitude == primero.posicion.longitude;
        if (!esPrimero) continue;

        final String coordKey = '${sitio.posicion.latitude.toStringAsFixed(4)},${sitio.posicion.longitude.toStringAsFixed(4)}';
        final String lockId = 'lock_$coordKey';
        if (lockIdsAgregados.contains(lockId)) continue;
        lockIdsAgregados.add(lockId);

        final int rutasEnPunto = rutasBloqueadasPorCoord[coordKey]?.length ?? 1;
        final BitmapDescriptor icon = rutasEnPunto > 1
            ? (_iconCache['Agrupado_${rutasEnPunto.clamp(2, 4)}'] ?? _iconCache['PinBloqueado'] ?? logoFallback)
            : (_iconCache['PinBloqueado'] ?? logoFallback);

        markers.add(Marker(
          markerId: MarkerId(lockId),
          position: sitio.posicion,
          icon: icon,
          zIndex: 0.5,
          anchor: const Offset(0.5, 1.0),
          onTap: () {
            setState(() { _sitioSeleccionado = sitio; _fabExpandido = false; });
            _mapController?.animateCamera(
                CameraUpdate.newLatLngZoom(sitio.posicion, 16));
            _mostrarAlertaBloqueado(sitio.ruta);
          },
        ));
      } else {
        final bool esSel = selHay && sitio.nombre == (_sitioSeleccionado?.nombre ?? '');
        final BitmapDescriptor icon = esSel
            ? (_iconCache['LogoSel'] ?? logoFallback)
            : sitio.visitado
                ? (_iconCache['LogoVisitado'] ?? logoFallback)
                : logoFallback;

        markers.add(Marker(
          markerId: MarkerId(sitio.nombre),
          position: sitio.posicion,
          icon: icon,
          zIndex: esSel ? 2.0 : 1.0,
          anchor: const Offset(0.5, 1.0),
          onTap: () {
            setState(() { _sitioSeleccionado = sitio; _fabExpandido = false; });
            _mapController?.animateCamera(
                CameraUpdate.newLatLngZoom(sitio.posicion, 16));
          },
        ));
      }
    }
    _markersCache = markers;
    return markers;
  }

  Widget _enciclaInfoFila(String icon, String texto) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(icon, style: const TextStyle(fontSize: 14)),
      const SizedBox(width: 8),
      Expanded(child: Text(texto, style: const TextStyle(color: RDSColor.textMuted, fontSize: 12))),
    ]));

  void _mostrarInfoWhoosh(Map<String, dynamic> estacion) {
    final id = estacion['id']?.toString() ?? '';
    showModalBottomSheet(
      context: context,
      backgroundColor: RDSColor.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Text('🛴', style: TextStyle(fontSize: 24)),
            const SizedBox(width: 10),
            Text(t('Estación Whoosh', 'Whoosh Station'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: RDSColor.textPrimary)),
            const Spacer(),
            IconButton(icon: const Icon(Icons.close, color: RDSColor.textMuted),
                onPressed: () { Navigator.pop(context); setState(() => _estacionWhooshSeleccionada = null); }),
          ]),
          const SizedBox(height: 8),
          _enciclaInfoFila('📍', t('Punto Whoosh #$id', 'Whoosh Point #$id')),
          const SizedBox(height: 12),
          Text(t('¿Cómo usar Whoosh?', 'How to use Whoosh?'),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: RDSColor.textPrimary)),
          const SizedBox(height: 4),
          Text(
            t('1. Descarga la app Whoosh\n2. Escanea el código QR de la patineta\n3. Disfruta tu recorrido\n4. Deja la patineta en cualquier zona permitida',
              '1. Download the Whoosh app\n2. Scan the QR code on the scooter\n3. Enjoy your ride\n4. Leave the scooter in any permitted zone'),
            style: const TextStyle(fontSize: 12, color: RDSColor.textMuted, height: 1.6)),
          const SizedBox(height: 16),
        ]),
      ),
    ).whenComplete(() => setState(() => _estacionWhooshSeleccionada = null));
  }

  void _mostrarInfoEnCicla(Map<String, dynamic> estacion) {
    final nombre = estacion['nombre']?.toString() ?? '';
    final direccion = estacion['direccion']?.toString() ?? '';
    final referencia = estacion['referencia']?.toString() ?? '';
    final puestos = estacion['puestos']?.toString() ?? '';
    final tipo = estacion['tipo']?.toString() ?? '';
    final zona = estacion['zona']?.toString() ?? '';

    showModalBottomSheet(
      context: context,
      backgroundColor: RDSColor.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(RDSRadius.xl))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Handle
          Center(child: Container(width: 40, height: 4,
              decoration: BoxDecoration(color: RDSColor.textMuted.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          // Header
          Row(children: [
            Container(width: 44, height: 44,
              decoration: BoxDecoration(color: const Color(0xFF0066CC).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12)),
              child: const Center(child: Text('🚲', style: TextStyle(fontSize: 22)))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(nombre, style: const TextStyle(color: RDSColor.textPrimary, fontSize: 16,
                  fontWeight: FontWeight.w700)),
              Text(zona, style: const TextStyle(color: Color(0xFF0066CC), fontSize: 12)),
            ])),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: tipo == 'AUTOM.'
                      ? const Color(0xFF0066CC).withOpacity(0.15)
                      : RDSColor.gold.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8)),
              child: Text(tipo == 'AUTOM.' ? '⚡ Auto' : '👤 Manual',
                  style: TextStyle(fontSize: 11,
                      color: tipo == 'AUTOM.' ? const Color(0xFF0066CC) : RDSColor.gold))),
          ]),
          const SizedBox(height: 16),
          // Info
          _enciclaInfoFila('📍', direccion),
          if (referencia.isNotEmpty) _enciclaInfoFila('🗺️', referencia),
          _enciclaInfoFila('🚲', '$puestos puestos disponibles'),
          const SizedBox(height: 16),
          // Info tarjeta
          Container(padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFF0066CC).withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF0066CC).withOpacity(0.2))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('¿Cómo usar EnCicla?', 'How to use EnCicla?'),
                  style: TextStyle(color: RDSColor.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(t('1. Regístrate en encicla.gov.co o en Parque de los Deseos\n'
                  '2. Carga saldo en la estación automática\n'
                  '3. Acerca tu tarjeta — ¡30 min gratis al día!\n'
                  '4. Devuelve en cualquier estación EnCicla',
                  '1. Sign up at encicla.gov.co or at Parque de los Deseos\n'
                  '2. Add credit at the automatic station\n'
                  '3. Tap your card — 30 free minutes a day!\n'
                  '4. Return the bike at any EnCicla station'),
                  style: TextStyle(color: RDSColor.textMuted, fontSize: 12, height: 1.6)),
            ])),
          const SizedBox(height: 12),
          // Botón cómo llegar
          SizedBox(width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0066CC),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              icon: const Icon(Icons.directions_bike, size: 18),
              label: Text(t('Cómo llegar', 'Get Directions')),
              onPressed: () async {
                final lat = (estacion['lat'] as num?)?.toDouble() ?? 0;
                final lng = (estacion['lng'] as num?)?.toDouble() ?? 0;
                final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=bicycling');
                if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
            )),
        ]),
      ),
    ).whenComplete(() => setState(() => _estacionEnCiclaSeleccionada = null));
  }

  void _mostrarAlertaBloqueado(String ruta) {
    final sitio = kSitiosMapa.firstWhere(
      (s) => s.ruta == ruta,
      orElse: () => SitioMapa(nombre:'', emoji:'🗺️', posicion: const LatLng(0,0), ruta: ruta, color: RDSColor.gold));
    final String emoji = sitio.emoji.isNotEmpty ? sitio.emoji : '🗺️';
    showModalBottomSheet(
      context: context,
      backgroundColor: RDSColor.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(RDSRadius.xl))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          Text(emoji, style: const TextStyle(fontSize: 36)),
          const SizedBox(height: 4),
          const Text('🔒', style: TextStyle(fontSize: 28)),
          const SizedBox(height: 12),
          Text(ruta, textAlign: TextAlign.center,
            style: const TextStyle(color: RDSColor.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(tRutaBloqueadaMsg,
            textAlign: TextAlign.center,
            style: const TextStyle(color: RDSColor.textMuted, fontSize: 13, height: 1.5)),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () {
              if (Navigator.canPop(context)) Navigator.pop(context);
              final rutaCompleta = RutasService().rutas.firstWhere(
                (r) => r['nombre'] == ruta,
                orElse: () => {
                  'nombre': ruta,
                  'precio': r'$19.900',
                  'emoji': emoji,
                  'acento': _colorParaRuta(ruta),
                  'color1': RDSColor.base,
                  'color2': const Color(0xFF050A04),
                  'imagen': _imagenParaRuta(ruta),
                });
              // 🚧 Ruta pausada → no abrir, mostrar mensaje
              if (rutaCompleta['pausada'] == true) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(t(
                    '🚧 Esta ruta estará disponible pronto',
                    '🚧 This route will be available soon')),
                  backgroundColor: RDSColor.base,
                  duration: const Duration(seconds: 2)));
                return;
              }
              // 🚀 Modo lanzamiento → ir directo al detalle
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => RouteDetailScreen(ruta: rutaCompleta)));
            },
            child: Builder(builder: (ctx) {
              final rutaData = RutasService().rutas.firstWhere(
                (r) => r['nombre'] == ruta, orElse: () => {'pausada': false});
              final esPausada = rutaData['pausada'] == true;
              return Container(width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: esPausada
                    ? [RDSColor.base, const Color(0xFF050A04)]
                    : [RDSColor.green, RDSColor.green.withOpacity(0.7)]),
                  borderRadius: BorderRadius.circular(14),
                  border: esPausada
                    ? Border.all(color: RDSColor.textMuted.withOpacity(0.3))
                    : null),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(esPausada ? '🚧' : '🗺️', style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Text(
                    esPausada
                      ? t('PRÓXIMAMENTE', 'COMING SOON')
                      : t('VER RUTA GRATIS →', 'VIEW FREE ROUTE →'),
                    style: TextStyle(
                      color: esPausada ? RDSColor.textMuted : Colors.white,
                      fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 1)),
                ]));
            }),
          ),
          const SizedBox(height: 8),
        ])));
  }

  String _imagenParaRuta(String ruta) {
    const Map<String, String> imgs = {
      'RUTA TRANSFORMACIÓN URBANA':           'assets/images/rutas/ruta_01_transformacion.jpg',
  // [eliminado] 'RUTA PATRIMONIAL DEL CENTRO':          'assets/images/rutas/ruta_02_patrimonial
  // [eliminado] 'RUTA CENTRO REPUBLICANO':              'assets/images/rutas/ruta_02b_republican
      'RUTA VERDE DEL NORTE':                 'assets/images/rutas/ruta_03_verde_norte.jpg',
      'RUTA DEL METROCABLE & ARVÍ':           'assets/images/rutas/ruta_04_metrocable.jpg',
      'RUTA DE LOS MIRADORES':                'assets/images/rutas/ruta_07_miradores.jpg',
  // [eliminado] 'RUTA CULTURAL NOCTURNA':               'assets/images/rutas/ruta_08_nocturna.jp
      'RUTA GUATAPÉ & LA PIEDRA':             'assets/images/rutas/ruta_09_guatape.jpg',
      'RUTA DEL CAFÉ EN SANTA ELENA':         'assets/images/rutas/ruta_10_santa_elena.jpg',
      'RUTA SAN CARLOS & CHARCOS':            'assets/images/rutas/ruta_11_san_carlos.jpg',
      'RUTA JARDÍN COLONIAL':                 'assets/images/rutas/ruta_12_jardin.jpg',
      'RUTA SANTA FE DE ANTIOQUIA':           'assets/images/rutas/ruta_13_santa_fe.jpg',
      'RUTA ENVIGADO NATURAL':                'assets/images/rutas/ruta_14_envigado.jpg',
      'FERIA DE LAS FLORES':                  'assets/images/rutas/ruta_04_metrocable.jpg',
      'SENDEROS DEL ARRIERO Y LA MONTAÑA':    'assets/images/rutas/ruta_arriero_ciudad_bolivar.jpg',
      'VIVE EL POBLADO':                      'assets/images/rutas/ruta_vive_poblado.jpg',
      'DEL ORIGEN PAISA A LA MEDELLÍN MODERNA': 'assets/images/rutas/ruta_11_origen_paisa_moderno.jpg',
      'TRANVÍA CULTURAL':                     'assets/images/rutas/ruta_12_tranvia_cultural.jpg',
      'RUTA ESPÍRITU ARRIERO — JERICÓ':       'assets/images/rutas/ruta_jerico.jpg',
      'RUTA PARAÍSO NATURAL — SAN RAFAEL':    'assets/images/rutas/ruta_san_rafael.jpg',
      'RUTA MONTAÑA Y ANCESTRALIDAD — TÁMESIS': 'assets/images/rutas/ruta_tamesis.jpg',
    };
    return imgs[ruta] ?? '';
  }



  Color _colorParaRuta(String ruta) {
    // ── Rutas gastronómicas ──
    if (ruta.contains('SABOR DE BARRIO'))   return kCafeLight;
    if (ruta.contains('SABOR DE CANCHA'))   return RDSColor.green;
    if (ruta.contains('SABOR VIAJERO'))     return RDSColor.gold;
    if (ruta.contains('SABOR PAISA'))       return RDSColor.accent;
    if (ruta.contains('SABOR URBANO'))      return RDSColor.orchid;
    // ── Rutas Medellín ──
    if (ruta.contains('Patrimonial') || ruta.contains('Nocturna') || ruta.contains('Navideño')) return RDSColor.orchid;
    if (ruta.contains('Gourmet') || ruta.contains('Café') || ruta.contains('Laureles')) return kCafe;
    if (ruta.contains('Guatapé') || ruta.contains('Metrocable') || ruta.contains('Arví')) return const Color(0xFF4A90D9);
    if (ruta.contains('San Carlos')) return const Color(0xFF2AB8D0);
    if (ruta.contains('Miradores') || ruta.contains('Santa Fe')) return RDSColor.gold;
    if (ruta.contains('Alumbrado')) return const Color(0xFFFFD700);
    return RDSColor.green;
  }

  Set<Polyline> get _polylines {
    final Set<Polyline> lines = {};
    final Map<String, List<SitioMapa>> porRuta = {};
    // Solo polylines de rutas desbloqueadas
    for (final s in _sitiosFiltrados) {
      if (_rutaBloqueada(s.ruta)) continue;
      porRuta.putIfAbsent(s.ruta, () => []).add(s);
    }
    porRuta.forEach((ruta, sitios) {
      if (sitios.length < 2) return;
      final Color c = _colorParaRuta(ruta);
      // Línea de fondo más gruesa (glow)
      lines.add(Polyline(polylineId: PolylineId('${ruta}_glow'),
        points: sitios.map((s) => s.posicion).toList(),
        color: c.withOpacity(0.25), width: 8,
        patterns: [PatternItem.dash(20), PatternItem.gap(8)]));
      // Línea principal
      lines.add(Polyline(polylineId: PolylineId(ruta),
        points: sitios.map((s) => s.posicion).toList(),
        color: c.withOpacity(0.9), width: 3,
        patterns: [PatternItem.dash(20), PatternItem.gap(8)]));
    });
    return lines;
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  FEATURE 1 — RUTAS SUGERIDAS POR PROXIMIDAD
  // ═══════════════════════════════════════════════════════════════════════
  List<Map<String, dynamic>> _rutasCercanas({required LatLng desde, int cantidad = 3}) {
    final rutas = RutasService().rutas
      .where((r) => r['activa'] != false && r['pausada'] != true)
      .toList();
    final conDistancia = <Map<String, dynamic>>[];
    for (final ruta in rutas) {
      final detalle = parseSitiosDetalle(ruta['sitiosDetalle']);
      final gpsRaw  = ruta['gpsSitios'];
      final gpsList = gpsRaw is List ? gpsRaw : <dynamic>[];
      LatLng? primerSitio;
      if (detalle.isNotEmpty && detalle.first is Map) {
        final s = detalle.first as Map;
        final lat = (s['lat'] as num?)?.toDouble();
        final lng = (s['lng'] as num?)?.toDouble();
        if (lat != null && lng != null) primerSitio = LatLng(lat, lng);
      } else if (gpsList.isNotEmpty && gpsList.first is Map) {
        final g = gpsList.first as Map;
        final lat = (g['lat'] as num?)?.toDouble();
        final lng = (g['lng'] as num?)?.toDouble();
        if (lat != null && lng != null) primerSitio = LatLng(lat, lng);
      }
      if (primerSitio == null) continue;
      final distM = Geolocator.distanceBetween(
        desde.latitude, desde.longitude,
        primerSitio.latitude, primerSitio.longitude);
      conDistancia.add({...ruta, '_distanciaM': distM, '_primerSitio': primerSitio});
    }
    conDistancia.sort((a, b) =>
      (a['_distanciaM'] as double).compareTo(b['_distanciaM'] as double));
    return conDistancia.take(cantidad).toList();
  }

  Future<void> _mostrarRutasCercanas() async {
    LatLng posActual;
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 5));
      posActual = LatLng(pos.latitude, pos.longitude);
    } catch (_) {
      posActual = _centerCiudad;
    }
    final cercanas = _rutasCercanas(desde: posActual);
    if (!mounted) return;
    showRDSSheet(
      context: context,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(t('Rutas cerca de vos', 'Routes near you'),
            style: RDSType.headlineLg.copyWith(color: RDSColor.gold)),
          const SizedBox(height: 4),
          Text(t('Las más cercanas a tu posición actual', 'Closest to your current position'),
            style: RDSType.bodySm),
          const SizedBox(height: 20),
          ...cercanas.map((ruta) {
            final distM  = (ruta['_distanciaM'] as double).round();
            final distStr = distM < 1000 ? '$distM m' : '${(distM / 1000).toStringAsFixed(1)} km';
            final acento = ruta['acento'];
            final color  = acento is Color ? acento : RDSColor.green;
            final emoji  = ruta['emoji']?.toString() ?? '🗺️';
            return GestureDetector(
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => RouteDetailScreen(ruta: ruta)));
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: RDSSpace.sm),
                padding: const EdgeInsets.all(RDSSpace.md),
                decoration: BoxDecoration(
                  color: RDSColor.card,
                  borderRadius: RDSRadius.bMd,
                  border: Border.all(color: color.withOpacity(0.3))),
                child: Row(children: [
                  Container(width: 44, height: 44,
                    decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
                    child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20)))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(ruta['nombre']?.toString() ?? '',
                      style: RDSType.headlineMd.copyWith(color: RDSColor.textPrimary)),
                    Text(ruta['subtitulo']?.toString() ?? '',
                      style: RDSType.bodySm, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ])),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(distStr, style: RDSType.labelMd.copyWith(color: color)),
                    Text(t('de distancia', 'away'), style: RDSType.caption),
                  ]),
                ])));
          }),
        ])));
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  FEATURE 2 — FAB EXPANDIBLE DE CAPAS
  // ═══════════════════════════════════════════════════════════════════════
  bool _fabExpandido = false;

  Widget _buildFabCapas() {
    final opciones = [
      _FabOpcion(icon: RDSIcons.walk,        label: t('Mi ubicación','My location'),    color: RDSColor.green,
        onTap: () async {
          setState(() => _fabExpandido = false);
          try {
            final pos = await Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.medium, timeLimit: const Duration(seconds: 4));
            _mapController?.animateCamera(CameraUpdate.newLatLngZoom(LatLng(pos.latitude, pos.longitude), 15));
          } catch (_) {
            _mapController?.animateCamera(CameraUpdate.newLatLngZoom(_centerCiudad, 13));
          }
        }),
      _FabOpcion(icon: RDSIcons.navExplore,  label: t('Rutas cercanas','Nearby routes'), color: RDSColor.gold,
        onTap: () { setState(() => _fabExpandido = false); _mostrarRutasCercanas(); }),
      _FabOpcion(icon: RDSIcons.transport,   label: _mostrarEnCicla ? t('Ocultar EnCicla','Hide EnCicla') : t('Ver EnCicla','Show EnCicla'), color: const Color(0xFF0066CC),
        onTap: () => setState(() { _fabExpandido = false; _mostrarEnCicla = !_mostrarEnCicla; _markersCache = null; })),
      _FabOpcion(icon: RDSIcons.transport,   label: _mostrarWhoosh ? t('Ocultar Whoosh','Hide Whoosh') : t('Ver Whoosh 🛴','Show Whoosh 🛴'), color: const Color(0xFFFFD700),
        onTap: () => setState(() { _fabExpandido = false; _mostrarWhoosh = !_mostrarWhoosh; _markersCache = null; })),
      _FabOpcion(icon: RDSIcons.planner,     label: t('Ver ValentINA','View BenjamINT'),    color: RDSColor.orchid,
        onTap: () { setState(() => _fabExpandido = false); _mostrarCapaPlanner(); }),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        AnimatedSize(
          duration: RDSDuration.normal,
          curve: Curves.easeOutCubic,
          child: _fabExpandido
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: opciones.map((op) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    AnimatedOpacity(
                      opacity: _fabExpandido ? 1.0 : 0.0,
                      duration: RDSDuration.fast,
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: RDSColor.card.withOpacity(0.95),
                          borderRadius: RDSRadius.bFull,
                          border: Border.all(color: op.color.withOpacity(0.4))),
                        child: Text(op.label, style: RDSType.labelSm.copyWith(color: op.color)))),
                    GestureDetector(
                      onTap: op.onTap,
                      child: Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: op.color.withOpacity(0.15),
                          border: Border.all(color: op.color.withOpacity(0.6)),
                          boxShadow: RDSElevation.glow(color: op.color, opacity: 0.25)),
                        child: Center(child: Icon(op.icon, size: 20, color: op.color)))),
                  ]))).toList())
            : const SizedBox.shrink()),
        GestureDetector(
          onTap: () => setState(() => _fabExpandido = !_fabExpandido),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            width: 52, height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _fabExpandido ? RDSColor.accent : RDSColor.card,
              border: Border.all(color: _fabExpandido ? RDSColor.accent : RDSColor.gold.withOpacity(0.5)),
              boxShadow: RDSElevation.high()),
            child: Center(child: AnimatedRotation(
              turns: _fabExpandido ? 0.125 : 0,
              duration: RDSDuration.fast,
              child: Icon(
                _fabExpandido ? RDSIcons.close : Icons.layers_rounded,
                size: 24,
                color: _fabExpandido ? Colors.white : RDSColor.gold))))),
      ]);
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  FEATURE 3 — CAPA PLANNER EN EL MAPA
  // ═══════════════════════════════════════════════════════════════════════
  List<Map<String, dynamic>> _plannerDias = [];
  bool _mostrarCapaPlannerActiva = false;
  static const List<Color> _coloresDia = [
    RDSColor.gold, RDSColor.green, RDSColor.orchid, RDSColor.accent,
  ];

  Future<void> _mostrarCapaPlanner() async {
    final uid = AuthService.currentUser?.uid;
    if (uid == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t('Iniciá sesión para ver el plan de ValentINA en el mapa',
                       'Sign in to see your Planner on the map')),
        backgroundColor: RDSColor.accent));
      return;
    }
    try {
      // Leer itinerario real de ValentINA desde SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('planner_ultimo_itinerario');
      if (jsonStr == null || !mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('Todavía no le preguntaste a ValentINA',
                         'You haven\'t generated an itinerary yet')),
          backgroundColor: RDSColor.card));
        return;
      }

      Map<String, dynamic> itinerario;
      try {
        itinerario = jsonDecode(jsonStr) as Map<String, dynamic>;
      } catch (_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('Error leyendo el itinerario. Generá uno nuevo.',
                         'Error reading itinerary. Generate a new one.')),
          backgroundColor: RDSColor.accent));
        return;
      }
      final dias = itinerario['dias'] as List<dynamic>? ?? [];

      if (dias.isEmpty || !mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('El itinerario de ValentINA no tiene rutas con coordenadas',
                         'BenjamINT\'s itinerary has no routes with coordinates')),
          backgroundColor: RDSColor.card));
        return;
      }

      // Mapear rutas del itinerario a rutas reales con coordenadas
      final todasRutas = RutasService().rutas;
      final plannerDias = <Map<String, dynamic>>[];

      for (int i = 0; i < dias.length && i < 4; i++) {
        final dia = dias[i] as Map<String, dynamic>;
        // El JSON de ValentINA usa 'bloques'; fallback a 'actividades' por compatibilidad
        final bloques = (dia['bloques'] as List<dynamic>?)
            ?? (dia['actividades'] as List<dynamic>?)
            ?? [];
        // Color fijo por día — todas las rutas del mismo día comparten color
        final colorDia = _coloresDia[i % _coloresDia.length];
        for (final bloque in bloques) {
          if (bloque is! Map) continue;
          // El JSON usa 'rutaNombre'; fallback a 'ruta' / 'nombre'
          final nombreRuta = bloque['rutaNombre']?.toString()
              ?? bloque['ruta']?.toString()
              ?? bloque['nombre']?.toString()
              ?? '';
          if (nombreRuta.isEmpty) continue;
          // Evitar duplicar la misma ruta si ValentINA la repite en el mismo día
          final yaAgregada = plannerDias.any((d) =>
            d['dia'] == i + 1 &&
            (d['ruta'] as Map)['nombre'] == nombreRuta);
          if (yaAgregada) continue;
          final rutaReal = todasRutas.firstWhere(
            (r) => (r['nombre']?.toString() ?? '').toLowerCase().contains(nombreRuta.toLowerCase()) ||
                   nombreRuta.toLowerCase().contains((r['nombre']?.toString() ?? '').toLowerCase()),
            orElse: () => <String, dynamic>{});
          if (rutaReal.isNotEmpty && rutaReal.containsKey('sitiosDetalle')) {
            plannerDias.add({
              'dia': i + 1,
              'ruta': rutaReal,
              'color': colorDia,
            });
            // Sin break — pintamos todas las rutas del día
          }
        }
      }

      if (!mounted) return;
      if (plannerDias.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('ValentINA no encontró rutas con coordenadas para mostrar en el mapa',
                         'BenjamINT couldn\'t find routes with coordinates to show on the map')),
          backgroundColor: RDSColor.card));
        return;
      }
      setState(() {
        _mostrarCapaPlannerActiva = true;
        _plannerDias = plannerDias;
      });
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(_centerCiudad, 12));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t('Mostrando el plan de ValentINA en el mapa','Showing BenjamINT\'s plan on the map')),
        backgroundColor: RDSColor.green, duration: const Duration(seconds: 2)));
    } catch (e) {
      debugPrint('Planner mapa error: $e');
    }
  }

  Set<Polyline> get _polylinaesPlanner {
    if (!_mostrarCapaPlannerActiva || _plannerDias.isEmpty) return {};
    final lines = <Polyline>{};
    for (int idx = 0; idx < _plannerDias.length; idx++) {
      final dia    = _plannerDias[idx];
      final ruta   = dia['ruta'] as Map<String, dynamic>;
      final color  = dia['color'] as Color;
      final numDia = dia['dia'] as int;
      final nombreRuta = (ruta['nombre']?.toString() ?? 'r$idx')
          .replaceAll(' ', '_').toLowerCase();
      final detalle = parseSitiosDetalle(ruta['sitiosDetalle']);
      final puntos  = <LatLng>[];
      for (final s in detalle) {
        if (s is! Map) continue;
        final lat = (s['lat'] as num?)?.toDouble();
        final lng = (s['lng'] as num?)?.toDouble();
        if (lat != null && lng != null) puntos.add(LatLng(lat, lng));
      }
      if (puntos.length < 2) continue;
      // ID único por ruta (día + índice + nombre) — evita colisión cuando hay
      // múltiples rutas en el mismo día
      lines.add(Polyline(polylineId: PolylineId('pg${numDia}i$idx'),
        points: puntos, color: color.withOpacity(0.30), width: 10));
      lines.add(Polyline(polylineId: PolylineId('pl${numDia}i$idx'),
        points: puntos, color: color.withOpacity(0.95), width: 4));
    }
    return lines;
  }

  Widget _buildLeyendaPlanner() {
    if (!_mostrarCapaPlannerActiva || _plannerDias.isEmpty) return const SizedBox.shrink();
    return Positioned(
      top: 16, left: 16,
      child: Container(
        padding: const EdgeInsets.all(RDSSpace.sm),
        decoration: BoxDecoration(
          color: RDSColor.card.withOpacity(0.95),
          borderRadius: RDSRadius.bMd,
          border: Border.all(color: RDSColor.gold.withOpacity(0.3))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            const Icon(RDSIcons.planner, size: 14, color: RDSColor.gold),
            const SizedBox(width: 4),
            Text(t('Plan de ValentINA', 'BenjamINT\'s Plan'), style: RDSType.labelSm.copyWith(color: RDSColor.gold)),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => setState(() { _mostrarCapaPlannerActiva = false; _plannerDias = []; }),
              child: const Icon(RDSIcons.close, size: 14, color: RDSColor.textMuted)),
          ]),
          const SizedBox(height: 6),
          ...(() {
            // Agrupar rutas por día para la leyenda
            final Map<int, List<Map<String, dynamic>>> porDia = {};
            for (final dia in _plannerDias) {
              final numDia = dia['dia'] as int;
              porDia.putIfAbsent(numDia, () => []).add(dia);
            }
            return porDia.entries.map((entry) {
              final numDia = entry.key;
              final rutas  = entry.value;
              final color  = rutas.first['color'] as Color;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 12, height: 3, margin: const EdgeInsets.only(top: 6),
                    decoration: BoxDecoration(color: color, borderRadius: RDSRadius.bFull)),
                  const SizedBox(width: 6),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(t('Día $numDia', 'Day $numDia'),
                      style: RDSType.labelSm.copyWith(color: color)),
                    ...rutas.map((r) {
                      final nombre = (r['ruta'] as Map)['nombre']?.toString() ?? '';
                      return Text('· ${nombre.split(' ').take(3).join(' ')}',
                        style: RDSType.caption.copyWith(color: RDSColor.textPrimary));
                    }),
                  ]),
                ]));
            }).toList();
          })(),
        ])));
  }

  // ── BUILD ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Column(children: [
        Container(decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF080C06), Color(0xFF0F1A08), Color(0xFF080C06)])),
          child: SafeArea(child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: LeafPatternPainter())),
            Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 16), child: Column(children: [
              Row(children: [
                GestureDetector(
                  onTap: () { if (Navigator.canPop(context)) Navigator.pop(context); },
                  child: Container(width: 36, height: 36,
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.3), shape: BoxShape.circle),
                    child: const Center(child: Icon(RDSIcons.back, color: RDSColor.textPrimary, size: 18)))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tMapaRutero, style: RDSType.displaySm.copyWith(letterSpacing: 0.5)),
                  Text('${_ciudadMapa?.ciudad ?? 'Medellín'} · ${_sitiosFiltrados.length} ${t("sitios","spots")}',
                    style: RDSType.caption),
                ])),
                GestureDetector(
                  onTap: () async {
                    final uri = Uri.parse('https://whoosh.bike/es_la');
                    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                  child: Image.asset('assets/images/servicios/whoosh_movilidad_oficial.png',
                    width: 162, height: 80, fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Text('WHOOSH',
                      style: TextStyle(color: Color(0xFFFFD000), fontSize: 16,
                        fontWeight: FontWeight.w900, letterSpacing: 1)))),
              ]),
              // ── Filtro de rutas removido — mapa muestra todos los sitios ──
            ])),
          ]))),
        Expanded(child: Stack(children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: _centerCiudad, zoom: 13.5),
            mapType: MapType.normal,
            // Estilo oscuro en el constructor — aplicado antes del primer render.
            // Esto evita el problema de DEVELOPER_ERROR en Samsung/GMS restringido
            // donde setMapStyle post-construcción se descarta silenciosamente.
            style: _mapStyle,
            markers: _buildMarkers(),
            polylines: {..._polylines, ..._polylinaesPlanner},
            onMapCreated: (c) {
              _mapController = c;
              // Intentos escalonados: el primer rebuild de _detectarCiudadMapa
              // ocurre ~300ms después del frame; el estilo debe aplicarse después.
              Future.delayed(const Duration(milliseconds: 400), () {
                if (mounted) _reaplicarEstilo();
              });
              Future.delayed(const Duration(milliseconds: 900), () {
                if (mounted) _reaplicarEstilo();
              });
              Future.delayed(const Duration(milliseconds: 2500), () {
                if (mounted) _reaplicarEstilo();
              });
            },
            onCameraIdle: () {
              if (_mapController != null) _reaplicarEstilo();
            },
            onTap: (_) => setState(() { _sitioSeleccionado = null; _fabExpandido = false; }),
            onCameraMove: (pos) {
              // Throttle: 300ms — solo invalida markers (EnCicla/Whoosh aparecen en zoom ≥12)
              _zoomActual = pos.zoom;
              _zoomThrottle?.cancel();
              _zoomThrottle = Timer(const Duration(milliseconds: 300), () {
                if (mounted) setState(() { _markersCache = null; });
              });
            },
            myLocationEnabled: true, myLocationButtonEnabled: false,
            zoomControlsEnabled: false, mapToolbarEnabled: false, compassEnabled: false),

          // Leyenda Planner — arriba izquierda
          _buildLeyendaPlanner(),

          // FAB expandible — arriba derecha
          Positioned(top: 16, right: 16, child: _buildFabCapas()),

          // Panel sitio seleccionado — abajo
          if (_sitioSeleccionado != null)
            Positioned(bottom: 16, left: 16, right: 16,
              child: AnimatedSlide(
                offset: Offset(0, _sitioSeleccionado != null ? 0 : 1),
                duration: RDSDuration.normal,
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: _sitioSeleccionado != null ? 1.0 : 0.0,
                  duration: RDSDuration.fast,
                  child: Container(
                    decoration: BoxDecoration(
                      color: RDSColor.card,
                      borderRadius: RDSRadius.bXl,
                      border: Border.all(color: (_sitioSeleccionado?.color ?? RDSColor.green).withOpacity(0.5), width: 1.5),
                      boxShadow: [
                        BoxShadow(color: (_sitioSeleccionado?.color ?? RDSColor.green).withOpacity(0.15), blurRadius: 20, spreadRadius: 2),
                        ...RDSElevation.high(),
                      ]),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(height: 4,
                        decoration: BoxDecoration(
                          color: (_sitioSeleccionado?.color ?? RDSColor.green),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(RDSRadius.xl)))),
                      Padding(padding: const EdgeInsets.all(RDSSpace.md), child: Row(children: [
                        AnimatedBuilder(
                          animation: _pulseAnim,
                          builder: (_, __) => Transform.scale(
                            scale: _pulseAnim.value,
                            child: Container(width: 56, height: 56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: (_sitioSeleccionado?.color ?? RDSColor.green).withOpacity(0.2),
                                border: Border.all(color: (_sitioSeleccionado?.color ?? RDSColor.green), width: 2),
                                boxShadow: RDSElevation.glow(color: (_sitioSeleccionado?.color ?? RDSColor.green))),
                              child: Center(child: Text((_sitioSeleccionado?.emoji ?? '📍'),
                                style: const TextStyle(fontSize: 26)))))),
                        const SizedBox(width: 14),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text((_sitioSeleccionado?.nombre ?? ''), style: RDSType.displaySm.copyWith(height: 1.2)),
                          const SizedBox(height: 4),
                          Row(children: [
                            Container(width: 8, height: 8,
                              decoration: BoxDecoration(color: (_sitioSeleccionado?.color ?? RDSColor.green), shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Flexible(child: Text((_sitioSeleccionado?.ruta ?? ''),
                              style: RDSType.labelSm.copyWith(color: (_sitioSeleccionado?.color ?? RDSColor.green)))),
                          ]),
                          const SizedBox(height: 4),
                          RDSBadge(
                            label: (_sitioSeleccionado?.visitado ?? false)
                              ? t('Ya visitaste este sitio', 'Already visited')
                              : t('Pendiente de visitar', 'Yet to visit'),
                            color: (_sitioSeleccionado?.visitado ?? false)
                              ? RDSColor.green.withOpacity(0.15) : Colors.white.withOpacity(0.05),
                            textColor: (_sitioSeleccionado?.visitado ?? false) ? RDSColor.green : RDSColor.textMuted),
                        ])),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => setState(() => _sitioSeleccionado = null),
                          child: Container(width: 30, height: 30,
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), shape: BoxShape.circle),
                            child: const Center(child: Icon(RDSIcons.close, size: 16, color: RDSColor.textMuted)))),
                      ])),
                    ]))))),

          // Stats bar + ValentINA — cuando no hay sitio seleccionado
          if (_sitioSeleccionado == null)
            Positioned(bottom: 16, left: 16, right: 16,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                // ── Fila ValentINA — siempre visible encima del stats bar ──
                if (!_mostrarCapaPlannerActiva)
                  GestureDetector(
                    onTap: () => RuteroNav.push(context, const PlannerScreen()),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: RDSSpace.md, vertical: RDSSpace.sm + 2),
                      decoration: BoxDecoration(
                        color: RDSColor.card.withOpacity(0.96),
                        borderRadius: RDSRadius.bLg,
                        border: Border.all(color: RDSColor.gold.withOpacity(0.40), width: 1.0),
                        boxShadow: [
                          BoxShadow(color: RDSColor.gold.withOpacity(0.12), blurRadius: 10, spreadRadius: 1),
                          ...RDSElevation.high(),
                        ]),
                      child: Row(children: [
                        Container(
                          width: 32, height: 32,
                          decoration: BoxDecoration(
                            color: RDSColor.gold.withOpacity(0.10),
                            borderRadius: RDSRadius.bMd,
                            border: Border.all(color: RDSColor.gold.withOpacity(0.35))),
                          child: const Center(child: Icon(RDSIcons.planner, color: RDSColor.gold, size: 17))),
                        const SizedBox(width: RDSSpace.sm + 2),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(t('✦ VALENTINA', '✦ BENJAMINT'),
                              style: const TextStyle(
                                fontFamily: 'SpaceGrotesk', fontSize: 9,
                                fontWeight: FontWeight.w700, letterSpacing: 2.0,
                                color: RDSColor.gold)),
                            const SizedBox(height: 1),
                            Text(
                              t('Tu guía local · Planea tu día',
                                'Your local guide · Plan your day'),
                              style: RDSType.bodySm.copyWith(fontSize: 11)),
                          ])),
                        const SizedBox(width: RDSSpace.sm),
                        const Icon(RDSIcons.actionExplore, color: RDSColor.gold, size: 16),
                      ]))),
                // ── Stats bar ──
                Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: RDSColor.card.withOpacity(0.95),
                  borderRadius: RDSRadius.bMd,
                  border: Border.all(color: RDSColor.green.withOpacity(0.2)),
                  boxShadow: RDSElevation.high()),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  _MapStat(
                    valor: '${RutasService().rutas.fold<int>(0, (s,r) => s + ((r['sitiosDetalle'] as List?)?.length ?? 0))}',
                    label: t('Sitios\ntotales','Total\nspots'), color: RDSColor.gold),
                  Container(width: 1, height: 30, color: Colors.white.withOpacity(0.08)),
                  StreamBuilder<QuerySnapshot>(
                    stream: AuthService.currentUser != null
                      ? FirebaseFirestore.instance.collection('usuarios')
                          .doc(AuthService.currentUser!.uid)
                          .collection('progreso').where('completada', isEqualTo: true).snapshots()
                      : const Stream.empty(),
                    builder: (_, snap) {
                      final completadas = snap.data?.docs.length ?? 0;
                      return _MapStat(valor: '$completadas',
                        label: t('Rutas\ndescubiertas','Routes\ndiscovered'), color: RDSColor.green);
                    }),
                  Container(width: 1, height: 30, color: Colors.white.withOpacity(0.08)),
                  _MapStat(valor: '${RutasService().rutas.length}',
                    label: t('Rutas\ntotales','Total\nroutes'), color: RDSColor.orchid),
                  Container(width: 1, height: 30, color: Colors.white.withOpacity(0.08)),
                  GestureDetector(
                    onTap: () { if (Navigator.canPop(context)) Navigator.pop(context); },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [RDSColor.green, RDSColor.gold]),
                        borderRadius: RDSRadius.bSm),
                      child: Text(tRutasLabel,
                        style: const TextStyle(color: Colors.white, fontSize: 10,
                          fontWeight: FontWeight.w800, letterSpacing: 1)))),
                ])),  // fin stats bar Container
              ])),    // fin Column del Positioned
        ])),
      ]),
    );
  }
}

// Modelo para opciones del FAB expandible
class _FabOpcion {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _FabOpcion({required this.icon, required this.label, required this.color, required this.onTap});
}

//  AVATAR RUTERO WIDGET
// ─────────────────────────────────────────
class _AvatarRutero extends StatefulWidget {
  final String mensaje;
  final String pose; // 'normal','tip','celebracion','camara','señalando','listo'
  final bool visible;
  final VoidCallback? onCerrar;
  const _AvatarRutero({required this.mensaje, this.pose = 'normal',
    this.visible = true, this.onCerrar});
  @override
  State<_AvatarRutero> createState() => _AvatarRuteroState();
}

class _AvatarRuteroState extends State<_AvatarRutero>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _slideAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _slideAnim = Tween<double>(begin: 80, end: 0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    if (widget.visible) _ctrl.forward();
  }

  @override
  void didUpdateWidget(_AvatarRutero old) {
    super.didUpdateWidget(old);
    if (widget.visible && !old.visible) _ctrl.forward();
    else if (!widget.visible && old.visible) _ctrl.reverse();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  String get _imgPose {
    switch (widget.pose) {
      case 'celebracion': return 'assets/images/avatar/avatar_celebracion.png';
      case 'camara':      return 'assets/images/avatar/avatar_camara.png';
      case 'señalando':   return 'assets/images/avatar/avatar_señalando.png';
      case 'listo':       return 'assets/images/avatar/avatar_listo.png';
      case 'tip':         return 'assets/images/avatar/avatar_tip.png';
      default:            return 'assets/images/avatar/avatar_normal.png';
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, __) => Transform.translate(
      offset: Offset(0, _slideAnim.value),
      child: Opacity(opacity: _fadeAnim.value,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Image.asset(_imgPose, height: 130, fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Text('🧑', style: TextStyle(fontSize: 60))),
            const SizedBox(width: 8),
            Flexible(child: Stack(children: [
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: RDSColor.card,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16), topRight: Radius.circular(16),
                    bottomRight: Radius.circular(16)),
                  border: Border.all(color: RDSColor.green.withOpacity(0.3), width: 1.5),
                  boxShadow: [BoxShadow(color: RDSColor.green.withOpacity(0.1), blurRadius: 12)]),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: RDSColor.green.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8)),
                      child: const Text('RUTERO MDE', style: TextStyle(
                        color: RDSColor.green, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1))),
                    const Spacer(),
                    if (widget.onCerrar != null)
                      GestureDetector(onTap: widget.onCerrar,
                        child: const Text('✕', style: TextStyle(color: RDSColor.textMuted, fontSize: 12))),
                  ]),
                  const SizedBox(height: 6),
                  Text(widget.mensaje,
                    style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12, height: 1.4)),
                ])),
              Positioned(left: 0, bottom: 0,
                child: CustomPaint(size: const Size(12, 10),
                  painter: _BubbleTailPainter())),
            ])),
          ]))));
}

class _BubbleTailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = RDSColor.card;
    final path = Path()
      ..moveTo(0, 0) ..lineTo(size.width, 0) ..lineTo(size.width, size.height) ..close();
    canvas.drawPath(path, p);
    final border = Paint()..color = RDSColor.green.withOpacity(0.3)..style = PaintingStyle.stroke..strokeWidth = 1.5;
    canvas.drawPath(path, border);
  }
  @override bool shouldRepaint(_) => false;
}

// ─────────────────────────────────────────
//  WIDGETS REUTILIZABLES
// ─────────────────────────────────────────

// ─────────────────────────────────────────
//  WIDGET AVATAR CON TIP
class MisFotosScreen extends StatefulWidget {
  const MisFotosScreen({super.key});
  @override
  State<MisFotosScreen> createState() => _MisFotosScreenState();
}

class _MisFotosScreenState extends State<MisFotosScreen> {
  String _filtroRuta = 'Todas';
  final List<String> _rutas = ['Todas'];

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Column(children: [
        // Header
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF0A1A0A), Color(0xFF0F2010)])),
          child: SafeArea(child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(children: [
              Row(children: [
                GestureDetector(onTap: () => Navigator.of(context, rootNavigator: false).pop(),
                  child: Container(width: 36, height: 36,
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.4), shape: BoxShape.circle),
                    child: const Center(child: Icon(RDSIcons.back, color: RDSColor.textPrimary, size: 18)))),
                const SizedBox(width: 14),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tMisFotos, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
                    color: RDSColor.textPrimary, letterSpacing: 2)),
                  Text(tRecuerdosRutas, style: const TextStyle(fontSize: 11, color: RDSColor.textMuted)),
                ]),
              ]),
            ])))),

        // Contenido
        Expanded(
          child: user == null
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('🔒', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 12),
                Text(tIniciarSesionFotos,
                  style: const TextStyle(color: RDSColor.textMuted, fontSize: 14)),
              ]))
            : StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                  .collection('usuarios').doc(user.uid)
                  .collection('fotos')
                  .orderBy('fecha', descending: true)
                  .snapshots(),
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting)
                    return const Center(child: CircularProgressIndicator(color: RDSColor.green));
                  final fotos = snap.data?.docs ?? [];
                  if (fotos.isEmpty)
                    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text('📸', style: TextStyle(fontSize: 64)),
                      const SizedBox(height: 16),
                      Text(t('Aún no tienes fotos', 'No photos yet'),
                        style: const TextStyle(color: RDSColor.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Text(t('Completa sitios en tus rutas\npara coleccionar recuerdos',
                             'Complete spots on your routes\nto collect memories'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: RDSColor.textMuted, fontSize: 13, height: 1.5)),
                      const SizedBox(height: 24),
                      GestureDetector(
                        onTap: () { if (Navigator.canPop(context)) Navigator.pop(context); },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [RDSColor.green, RDSColor.gold]),
                            borderRadius: BorderRadius.circular(RDSRadius.xl)),
                          child: Text(t('EXPLORAR RUTAS', 'EXPLORE ROUTES'),
                            style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)))),
                    ]));

                  // Construir lista de rutas para filtro
                  final rutasSet = {'Todas', ...fotos.map((f) => (f.data() as Map)['ruta']?.toString() ?? '')};
                  final rutasList = rutasSet.where((r) => r.isNotEmpty).toList();

                  final fotosFiltradas = _filtroRuta == 'Todas'
                    ? fotos
                    : fotos.where((f) => (f.data() as Map)['ruta'] == _filtroRuta).toList();

                  return Column(children: [
                    // Stats bar
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      color: RDSColor.card,
                      child: Row(children: [
                        _MapStat(valor: '${fotos.length}', label: 'Fotos', color: RDSColor.green),
                        Container(width: 1, height: 30, color: Colors.white.withOpacity(0.08),
                          margin: const EdgeInsets.symmetric(horizontal: 16)),
                        _MapStat(valor: '${rutasList.length - 1}', label: 'Rutas', color: RDSColor.gold),
                        Container(width: 1, height: 30, color: Colors.white.withOpacity(0.08),
                          margin: const EdgeInsets.symmetric(horizontal: 16)),
                        _MapStat(valor: '${fotosFiltradas.length}', label: 'Mostrando', color: RDSColor.orchid),
                      ])),

                    // Filtro por ruta
                    if (rutasList.length > 2)
                      Container(
                        height: 44,
                        color: RDSColor.surface,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          itemCount: rutasList.length,
                          itemBuilder: (_, i) {
                            final ruta = rutasList[i];
                            final activo = _filtroRuta == ruta;
                            return GestureDetector(
                              onTap: () => setState(() => _filtroRuta = ruta),
                              child: Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                decoration: BoxDecoration(
                                  color: activo ? RDSColor.green.withOpacity(0.2) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: activo ? RDSColor.green : Colors.white.withOpacity(0.12))),
                                child: Text(ruta == 'Todas' ? 'Todas' : ruta.split(' ').first,
                                  style: TextStyle(
                                    color: activo ? RDSColor.green : RDSColor.textMuted,
                                    fontSize: 11, fontWeight: activo ? FontWeight.w700 : FontWeight.normal))));
                          })),

                    // Grid de fotos
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.75),
                        itemCount: fotosFiltradas.length,
                        itemBuilder: (ctx, i) {
                          final data = fotosFiltradas[i].data() as Map<String, dynamic>;
                          final url = data['storageUrl']?.toString().isNotEmpty == true
                              ? data['storageUrl']?.toString()
                              : data['url']?.toString();
                          final sitio = data['sitio']?.toString() ?? '';
                          final ruta = data['ruta']?.toString() ?? '';
                          final emoji = data['emoji']?.toString() ?? '📍';
                          final rutaEmoji = data['rutaEmoji']?.toString() ?? '🗺️';
                          final acento = data['acento'] != null
                            ? Color((data['acento'] as int?) ?? 0)
                            : RDSColor.green;
                          final fecha = (data['fecha'] as Timestamp?)?.toDate();

                          return GestureDetector(
                            onTap: () => _verFotoCompleta(context, data),
                            child: Container(
                              decoration: BoxDecoration(
                                color: RDSColor.card,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: acento.withOpacity(0.3)),
                                boxShadow: [BoxShadow(
                                  color: Colors.black.withOpacity(0.3), blurRadius: 8)]),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Stack(fit: StackFit.expand, children: [
                                  // Foto: URL real > archivo local > placeholder
                                  url != null
                                    ? Image(image: CachedNetworkImageProvider(url), fit: BoxFit.cover,
                                        loadingBuilder: (_, child, progress) => progress == null
                                          ? child
                                          : Container(color: RDSColor.surface,
                                              child: const Center(child: CircularProgressIndicator(
                                                color: RDSColor.green, strokeWidth: 2))),
                                        errorBuilder: (_, __, ___) {
                                          final localPath = data['localPath']?.toString();
                                          return localPath != null && File(localPath).existsSync()
                                            ? Image.file(File(localPath), fit: BoxFit.cover)
                                            : _placeholderFoto(emoji, acento);
                                        })
                                    : (() {
                                        final localPath = data['localPath']?.toString();
                                        return localPath != null && File(localPath).existsSync()
                                          ? Image.file(File(localPath), fit: BoxFit.cover)
                                          : _placeholderFoto(emoji, acento);
                                      })(),
                                  // Overlay inferior
                                  Positioned(bottom: 0, left: 0, right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.bottomCenter, end: Alignment.topCenter,
                                          colors: [Colors.black87, Colors.transparent])),
                                      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min, children: [
                                        Text('$emoji $sitio',
                                          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 11,
                                            fontWeight: FontWeight.w700),
                                          maxLines: 1, overflow: TextOverflow.ellipsis),
                                        Text('$rutaEmoji ${ruta.split(' ').take(2).join(' ')}',
                                          style: TextStyle(color: acento, fontSize: 9),
                                          maxLines: 1, overflow: TextOverflow.ellipsis),
                                        if (fecha != null)
                                          Text('${fecha.day}/${fecha.month}/${fecha.year}',
                                            style: const TextStyle(color: RDSColor.textMuted, fontSize: 9)),
                                      ]))),
                                  // Badge compartir
                                  Positioned(top: 8, right: 8,
                                    child: GestureDetector(
                                      onTap: () => _compartirFoto(data),
                                      child: Container(width: 30, height: 30,
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.6),
                                          shape: BoxShape.circle),
                                        child: const Center(
                                          child: Text('↗️', style: TextStyle(fontSize: 14)))))),
                                ]))));
                        })),
                  ]);
                })),
      ]),
    );
  }

  Widget _placeholderFoto(String emoji, Color acento) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [acento.withOpacity(0.3), const Color(0xFF050A04)])),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(emoji, style: const TextStyle(fontSize: 40)),
        const SizedBox(height: 8),
        Text(t('📸 Foto demo', '📸 Demo photo'), style: TextStyle(color: RDSColor.textMuted, fontSize: 10)),
      ]));
  }

  void _verFotoCompleta(BuildContext context, Map<String, dynamic> data) {
    final url = data['url']?.toString();
    final sitio = data['sitio']?.toString() ?? '';
    final ruta = data['ruta']?.toString() ?? '';
    final emoji = data['emoji']?.toString() ?? '📍';
    final acento = data['acento'] != null ? Color((data['acento'] as int?) ?? 0) : RDSColor.green;

    showDialog(context: context, builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      child: Container(
        decoration: BoxDecoration(
          color: RDSColor.card,
          borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.55,
              maxWidth: double.infinity),
            child: Stack(children: [
              SizedBox(width: double.infinity,
                child: (() {
                  final localPath = data['localPath']?.toString();
                  if (localPath != null && localPath.isNotEmpty && File(localPath).existsSync()) {
                    return Image.file(File(localPath), fit: BoxFit.cover, width: double.infinity);
                  } else if (url != null) {
                    return Image(image: CachedNetworkImageProvider(url), fit: BoxFit.cover, width: double.infinity,
                      errorBuilder: (_, __, ___) => _placeholderFoto(emoji, acento));
                  }
                  return _placeholderFoto(emoji, acento);
                })()),
              Positioned(bottom: 0, left: 0, right: 0,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter, end: Alignment.topCenter,
                      colors: [Colors.black87, Colors.transparent])),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('$emoji $sitio',
                      style: const TextStyle(color: RDSColor.textPrimary, fontSize: 16, fontWeight: FontWeight.w800),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(ruta, style: TextStyle(color: acento, fontSize: 12),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]))),
            ]))),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Row(children: [
            Expanded(
              child: GestureDetector(
                onTap: () { Navigator.of(context, rootNavigator: true).pop(); _compartirFoto(data); },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: RDSColor.green.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: RDSColor.green.withOpacity(0.5))),
                  child: Center(child: Text(t('↗️ Compartir', '↗️ Share'),
                    style: TextStyle(color: RDSColor.green, fontWeight: FontWeight.w700)))))),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.of(context, rootNavigator: true).pop(),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14)),
                  child: Center(child: Text(t('✕ Cerrar', '✕ Close'),
                    style: TextStyle(color: RDSColor.textMuted, fontWeight: FontWeight.w700)))))),
          ])),
      ]))));
  }

  Future<void> _compartirFoto(Map<String, dynamic> data) async {
    final sitio  = data['sitio']?.toString() ?? '';
    final ruta   = data['ruta']?.toString() ?? '';
    final url    = data['url']?.toString();
    final localPath = data['localPath']?.toString();

    try {
      // Texto de acompañamiento con hashtags según la ruta
      final tags = hashtagsPorContexto(ruta, restaurante: sitio);
      final texto = t(
        '📍 Visité $sitio en la ruta "$ruta" con Rutero MDE 🌿\n'
        '¡Descubre Medellín de forma gamificada! 🗺️\n'
        '\n$tags\n'
        'rutero-mde.web.app',
        '📍 I visited $sitio on the "$ruta" route with Rutero MDE 🌿\n'
        'Discover Medellín in a gamified way! 🗺️\n'
        '\n#RuteroMDE #Medellin #TourismMedellin\n'
        'rutero-mde.web.app');

      // Intentar compartir imagen si existe localmente
      // En iOS solo funciona desde directorio temporal
      if (localPath != null && File(localPath).existsSync()) {
        final tempDir = await getTemporaryDirectory();
        final tempShare = File('${tempDir.path}/rutero_share_${DateTime.now().millisecondsSinceEpoch}.jpg');
        await File(localPath).copy(tempShare.path);
        await Share.shareXFiles(
          [XFile(tempShare.path)],
          text: texto,
          subject: 'Rutero MDE — $sitio',
          sharePositionOrigin: Rect.fromLTWH(
            MediaQuery.of(context).size.width / 4,
            MediaQuery.of(context).size.height / 2,
            MediaQuery.of(context).size.width / 2, 100));
        return;
      }

      // Si solo tiene URL (Firebase Storage) — descargar temporalmente y compartir
      if (url != null && url.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('Preparando foto...', 'Preparing photo...')),
          backgroundColor: RDSColor.green,
          duration: const Duration(seconds: 2)));

        final response = await http.get(Uri.parse(url));
        if (response.statusCode == 200) {
          final tempDir = await getTemporaryDirectory();
          final tempFile = File(
            '${tempDir.path}/rutero_${sitio.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.jpg');
          await tempFile.writeAsBytes(response.bodyBytes);
          await Share.shareXFiles(
            [XFile(tempFile.path)],
            text: texto,
            subject: 'Rutero MDE — $sitio',
            sharePositionOrigin: Rect.fromLTWH(
              MediaQuery.of(context).size.width / 4,
              MediaQuery.of(context).size.height / 2,
              MediaQuery.of(context).size.width / 2, 100));
          return;
        }
      }

      // Fallback: compartir solo texto
      await Share.share(texto,
        subject: 'Rutero MDE — $sitio',
        sharePositionOrigin: Rect.fromLTWH(
          MediaQuery.of(context).size.width / 4,
          MediaQuery.of(context).size.height / 2,
          MediaQuery.of(context).size.width / 2, 100));

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('Error al compartir: $e', 'Error sharing: $e')),
          backgroundColor: RDSColor.accent,
          duration: const Duration(seconds: 3)));
      }
    }
  }
}

class _PremioCard extends StatefulWidget {
  final Map<String, dynamic> ruta;
  final int totalSitios;
  const _PremioCard({required this.ruta, required this.totalSitios});
  @override
  State<_PremioCard> createState() => _PremioCardState();
}

class _PremioCardState extends State<_PremioCard> {
  late final String _codigo;
  late final String _qrData;
  bool _guardado = false;

  @override
  void initState() {
    super.initState();
    // Generar código UNA SOLA VEZ basado en nombre de ruta + timestamp fijo
    final nombre = widget.ruta['nombre'].toString().replaceAll(' ', '').toUpperCase();
    final prefijo = nombre.substring(0, nombre.length > 4 ? 4 : nombre.length);
    final ahora = DateTime.now();
    final num = (ahora.day * 1000 + ahora.month * 100 + widget.totalSitios * 7) % 9000 + 1000;
    _codigo = 'RUT-$prefijo-$num';
    _qrData = 'RUTERO-MDE|CODIGO:$_codigo|RUTA:${widget.ruta['nombre'] ?? ''}|PREMIO:${widget.ruta['premio'] ?? ''}|SITIOS:${widget.totalSitios}';
    // Guardar en Firebase una sola vez
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_guardado) {
        _guardado = true;
        AuthService.guardarPremio(_codigo, widget.ruta);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final Color acento = kRutaColor(widget.ruta['acento'], RDSColor.gold);
    final String codigo = _codigo;
    final String qrData = _qrData;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [RDSColor.card, acento.withOpacity(0.1)]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: acento.withOpacity(0.5), width: 1.5),
        boxShadow: [BoxShadow(color: acento.withOpacity(0.2), blurRadius: 20)]),
      child: Column(children: [
        // Insignia ilustrada o emoji fallback
        if (widget.ruta['insigniaImg'] != null)
          Image.asset(widget.ruta['insigniaImg'], width: 140, height: 140,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
              Text(widget.ruta['personaje'] ?? '🏆', style: const TextStyle(fontSize: 52)))
        else
          Text(widget.ruta['personaje'] ?? '🏆', style: const TextStyle(fontSize: 52)),
        const SizedBox(height: 8),
        Text(t('¡RUTA COMPLETADA!', 'ROUTE COMPLETED!'),
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
            color: acento, letterSpacing: 2)),
        const SizedBox(height: 6),
        // Insignia
        if (widget.ruta['insignia'] != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: acento.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: acento.withOpacity(0.4))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(widget.ruta['personaje'] ?? '🏅', style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Text('${t('Insignia', 'Badge')}: ${widget.ruta['insignia'] ?? ''}',
                style: TextStyle(color: acento, fontSize: 12, fontWeight: FontWeight.w700)),
            ])),
        Text(t('Has visitado los ${widget.totalSitios} sitios de esta ruta','You visited all ${widget.totalSitios} spots on this route'),
          style: const TextStyle(color: RDSColor.textMuted, fontSize: 12)),
        const SizedBox(height: 20),

        // Código + QR
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: RDSColor.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: RDSColor.gold.withOpacity(0.3))),
          child: Column(children: [
            Text(t('CÓDIGO DE PREMIO', 'REWARD CODE'),
              style: TextStyle(color: RDSColor.textMuted, fontSize: 10, letterSpacing: 2)),
            const SizedBox(height: 10),
            // Código alfanumérico
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: RDSColor.gold.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: RDSColor.gold.withOpacity(0.3))),
              child: Text(codigo,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900,
                  color: RDSColor.gold, letterSpacing: 4))),
            const SizedBox(height: 16),
            // QR Code
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12)),
              child: QrImageView(
                data: qrData,
                version: QrVersions.auto,
                size: 160,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Colors.black),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Colors.black))),
            const SizedBox(height: 10),
            Text(t('Muestra este QR al aliado para reclamar tu premio', 'Show this QR to the partner to claim your reward'),
              textAlign: TextAlign.center,
              style: TextStyle(color: RDSColor.textMuted, fontSize: 11)),
          ])),
        const SizedBox(height: 14),

        // Premio descripción
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: acento.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Text(widget.ruta['emoji']?.toString() ?? '🗺️', style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('Tu premio', 'Your reward'), style: TextStyle(color: RDSColor.textMuted, fontSize: 10)),
              Text((widget.ruta['premio'] ?? '').toString(),
                style: const TextStyle(color: RDSColor.gold, fontSize: 12,
                  fontWeight: FontWeight.w600, height: 1.4)),
            ])),
          ])),

        const SizedBox(height: 12),
        // Instrucciones
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: RDSColor.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.06))),
          child: Row(children: [
            Text('ℹ️', style: TextStyle(fontSize: 16)),
            SizedBox(width: 8),
            Expanded(child: Text(
              t('El código tiene validez de 30 días. Preséntalo en el establecimiento aliado junto con tu nombre.', 'The code is valid for 30 days. Present it at the partner venue together with your name.'),
              style: TextStyle(color: RDSColor.textMuted, fontSize: 11, height: 1.4))),
          ])),

        // ── ALIADO ASOCIADO A LA RUTA ──
        Builder(builder: (_) {
          final aliado = AliadosService().aliadoParaRuta(widget.ruta['nombre']?.toString() ?? '');
          if (aliado == null) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 14),
            child: _AliadoRutaCard(aliado: aliado, nombreRuta: widget.ruta['nombre']?.toString(), codigoRuta: _codigo));
        }),
      ]));
  }
}

// ─────────────────────────────────────────────────────────────────────────
//  _AliadoRutaCard — Tarjeta de aliado asociado a la ruta
// ─────────────────────────────────────────────────────────────────────────
class _AliadoRutaCard extends StatelessWidget {
  final Map<String, dynamic> aliado;
  final String? nombreRuta;   // nombre de la ruta para el mensaje WA
  final String? codigoRuta;   // código QR/premio para el mensaje WA
  const _AliadoRutaCard({required this.aliado, this.nombreRuta, this.codigoRuta});

  @override
  Widget build(BuildContext context) {
    final String nombre   = aliado['nombre']?.toString() ?? '';
    final String emoji    = aliado['emoji']?.toString() ?? '🤝';
    final String beneficio = aliado['beneficio']?.toString() ?? '';
    final String direccion = aliado['direccion']?.toString() ?? '';
    final String whatsapp  = aliado['whatsapp']?.toString() ?? aliado['contacto']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: RDSColor.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: RDSColor.green.withOpacity(0.35))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('ALIADO DE ESTA RUTA', 'ROUTE PARTNER'),
              style: TextStyle(color: RDSColor.green, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
            const SizedBox(height: 2),
            Text(nombre, style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: RDSColor.green.withOpacity(0.12), borderRadius: BorderRadius.circular(RDSRadius.xl)),
            child: Text(t('Activo', 'Active'),
              style: TextStyle(color: RDSColor.green, fontSize: 10, fontWeight: FontWeight.w600))),
        ]),
        if (beneficio.isNotEmpty) ...[ 
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: RDSColor.green.withOpacity(0.07), borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              const Text('🎁', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 8),
              Expanded(child: Text(beneficio,
                style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12, fontWeight: FontWeight.w600, height: 1.3))),
            ])),
        ],
        if (direccion.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(children: [
            const Text('📍', style: TextStyle(fontSize: 12)),
            const SizedBox(width: 6),
            Expanded(child: Text(direccion,
              style: const TextStyle(color: RDSColor.textMuted, fontSize: 11))),
          ]),
        ],
        if (whatsapp.isNotEmpty) ...[
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () {
              final tel = whatsapp.replaceAll(RegExp(r'[^0-9+]'), '');
              final ruta = nombreRuta ?? '';
              final beneficioMsg = beneficio.isNotEmpty ? beneficio : 'beneficio Rutero MDE';
              final codigo = codigoRuta?.isNotEmpty == true ? codigoRuta! : '—';
              final mensaje = Uri.encodeComponent(
                '¡Hola! Acabo de completar la $ruta en Rutero MDE. '
                'Soy uno de los exploradores que llegó hasta el final. '
                'Mi código es: $codigo — ¿cómo accedo al beneficio?');
              final url = Uri.parse('https://wa.me/$tel?text=$mensaje');
              launchUrl(url, mode: LaunchMode.externalApplication);
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF25D366).withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF25D366).withOpacity(0.4))),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('💬', style: TextStyle(fontSize: 14)),
                const SizedBox(width: 6),
                Text(t('Reclamar beneficio por WhatsApp', 'Claim benefit on WhatsApp'),
                  style: const TextStyle(color: Color(0xFF25D366), fontSize: 12, fontWeight: FontWeight.w600)),
              ])),
          ),
        ],
      ]));
  }
}

class _WelcomeChip extends StatelessWidget {
  final IconData? icon;
  final String? emoji;
  final String label;
  const _WelcomeChip({this.icon, this.emoji, required this.label});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: RDSSpace.md, vertical: RDSSpace.xs + 2),
    decoration: BoxDecoration(
      color: RDSColor.surface,
      borderRadius: RDSRadius.bFull,
      border: Border.all(color: RDSColor.borderSubtle)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null)
        Icon(icon, color: RDSColor.green, size: 13)
      else
        Text(emoji ?? '', style: const TextStyle(fontSize: 13)),
      const SizedBox(width: RDSSpace.xs),
      Text(label, style: RDSType.labelSm),
    ]));
}
class _HeaderChip extends StatelessWidget {
  final String emoji, label; final Color color;
  const _HeaderChip({required this.emoji, required this.label, required this.color});
  @override
  Widget build(BuildContext context) => _RDSMetricChip(
    icon: null, emoji: emoji, label: label, color: color);
}
class _FiltroChip extends StatelessWidget {
  final String label;
  final bool activo;
  final VoidCallback onTap;
  const _FiltroChip({required this.label, required this.activo, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: RDSDuration.fast,                        // Duration(ms:200) → token
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: activo ? RDSColor.green.withOpacity(0.15) : RDSColor.card,
        borderRadius: RDSRadius.bFull,                   // circular(20) → token
        border: Border.all(
          color: activo ? RDSColor.gold : RDSColor.borderSubtle,
          width: activo ? 1.0 : 0.5),
        boxShadow: activo
            ? RDSElevation.low(color: RDSColor.gold, opacity: 0.15)
            : null),
      child: Text(label,
        style: RDSType.bodySm.copyWith(               // fontSize:12 Inter → token
          color: activo ? RDSColor.gold : RDSColor.textMuted,
          fontWeight: activo ? FontWeight.w700 : FontWeight.w400,
          letterSpacing: activo ? 0.3 : 0))));
}
// ─────────────────────────────────────────────────────────────────────────
//  🌹 FERIA DE LAS FLORES — Countdown Widget
//  Muestra contador regresivo hasta el 31 de julio de 2026
//  + botón para ver los sitios que se van a visitar (abrebocas)
// ─────────────────────────────────────────────────────────────────────────
class _FeriaCountdownWidget extends StatefulWidget {
  const _FeriaCountdownWidget();
  @override
  State<_FeriaCountdownWidget> createState() => _FeriaCountdownWidgetState();
}

class _FeriaCountdownWidgetState extends State<_FeriaCountdownWidget> {
  late Timer _timer;
  Duration _restante = Duration.zero;
  bool _mostrarSitios = false;

  // Fecha de inicio Feria de las Flores 2026
  static final DateTime _fechaFeria = DateTime(2026, 7, 31, 8, 0, 0);

  static const List<String> _sitiosFeria = [
    '🎤 Parque de los Deseos — Trova y música',
    '🌸 Orquideorama — Exposición de flores',
    '🌾 Finca Silletera — Santa Elena',
    '🎪 Plaza Mayor — Exhibición de silletas',
    '🌺 Placita de Flórez — Plaza de Flores',
    '🎭 Avenida Guayabal — Desfile Silleteros',
    '🎵 Parques del Río — Tablado musical',
    '🏟️ Atanasio Girardot — Autos Clásicos',
  ];

  @override
  void initState() {
    super.initState();
    _actualizar();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _actualizar());
  }

  void _actualizar() {
    final ahora = DateTime.now();
    final diff = _fechaFeria.difference(ahora);
    if (mounted) setState(() => _restante = diff.isNegative ? Duration.zero : diff);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final dias   = _restante.inDays;
    final horas  = _restante.inHours % 24;
    final mins   = _restante.inMinutes % 60;
    final segs   = _restante.inSeconds % 60;
    final yaEsFeria = _restante == Duration.zero;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A0A10), Color(0xFF2A1020)],
          begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE85D26).withOpacity(0.4))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Row(children: [
          const Text('🌹', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('FERIA DE LAS FLORES 2026', 'FERIA DE LAS FLORES 2026'),
              style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
            Text(t('Edición 69 · 31 jul – 9 ago · GRATIS', '69th Edition · Jul 31 – Aug 9 · FREE'),
              style: const TextStyle(color: RDSColor.textMuted, fontSize: 10)),
          ])),
        ]),
        const SizedBox(height: 8),
        // Lema oficial 2026
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: kFeriaDorado.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kFeriaDorado.withOpacity(0.3))),
          child: Text(t('"Medellín te quiere" 🌺', '"Medellín te quiere" 🌺'),
            style: const TextStyle(
              fontFamily: 'Inter',
              color: kFeriaDorado, fontSize: 11,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w600))),
        const SizedBox(height: 14),

        // Contador
        if (!yaEsFeria) ...[
          Text(t('FALTAN', 'STARTS IN'),
            style: const TextStyle(color: RDSColor.textMuted, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _CountBox(valor: dias.toString(), label: t('DÍAS','DAYS')),
            _Sep(),
            _CountBox(valor: _pad(horas), label: t('HORAS','HRS')),
            _Sep(),
            _CountBox(valor: _pad(mins), label: t('MIN','MIN')),
            _Sep(),
            _CountBox(valor: _pad(segs), label: t('SEG','SEC')),
          ]),
        ] else ...[
          Center(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE85D26).withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE85D26).withOpacity(0.5))),
            child: Text(t('🌹 ¡LA FERIA HA COMENZADO!', '🌹 THE FESTIVAL HAS STARTED!'),
              style: const TextStyle(color: Color(0xFFE85D26), fontSize: 13, fontWeight: FontWeight.w900)))),
        ],

        const SizedBox(height: 14),

        // Botón abrebocas — ver sitios
        GestureDetector(
          onTap: () => setState(() => _mostrarSitios = !_mostrarSitios),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE85D26).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE85D26).withOpacity(0.35))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(_mostrarSitios ? '👆 ' : '👇 ', style: const TextStyle(fontSize: 13)),
              Text(
                _mostrarSitios
                  ? t('Ocultar sitios', 'Hide locations')
                  : t('Ver dónde vamos a ir 🌸', 'See where we will go 🌸'),
                style: const TextStyle(color: Color(0xFFE85D26), fontSize: 11, fontWeight: FontWeight.w700)),
            ]))),

        // Lista de sitios (abrebocas)
        if (_mostrarSitios) ...[
          const SizedBox(height: 10),
          ..._sitiosFeria.map((s) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              const SizedBox(width: 4),
              Expanded(child: Text(s,
                style: const TextStyle(color: RDSColor.textMuted, fontSize: 11, height: 1.4))),
            ]))),
        ],
      ]),
    );
  }
}

class _CountBox extends StatelessWidget {
  final String valor;
  final String label;
  const _CountBox({required this.valor, required this.label});
  @override
  Widget build(BuildContext context) => Column(children: [
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFE85D26).withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE85D26).withOpacity(0.3))),
      child: Text(valor,
        style: const TextStyle(color: RDSColor.textPrimary, fontSize: 22, fontWeight: FontWeight.w900, fontFamily: 'monospace'))),
    const SizedBox(height: 3),
    Text(label, style: const TextStyle(color: RDSColor.textMuted, fontSize: 8, letterSpacing: 1.5)),
  ]);
}

class _Sep extends StatelessWidget {
  const _Sep();
  @override
  Widget build(BuildContext context) =>
    const Padding(padding: EdgeInsets.fromLTRB(6, 0, 6, 12),
      child: Text(':', style: TextStyle(color: RDSColor.gold, fontSize: 22, fontWeight: FontWeight.w900)));
}
class _ComoLlegarCard extends StatelessWidget {
  final Map<String, dynamic> ruta;
  const _ComoLlegarCard({required this.ruta});

  @override
  Widget build(BuildContext context) {
    final nombre = ruta['nombre']?.toString() ?? '';
    // Normalizar comoLlegar — puede venir como String, List o Map desde Firestore
    String comoLlegar = '';
    final rawComoLlegar = ruta['comoLlegar'];
    if (rawComoLlegar is String && rawComoLlegar.isNotEmpty) {
      comoLlegar = rawComoLlegar;
    } else if (rawComoLlegar is List) {
      comoLlegar = rawComoLlegar.map((e) => e.toString()).join('\n');
    } else if (rawComoLlegar is Map) {
      // { 'es': '...', 'en': '...' } — tomar según idioma
      final val = rawComoLlegar[kLang == 'en' ? 'en' : 'es'];
      if (val is String) comoLlegar = val;
      else if (val is List) comoLlegar = val.map((e) => e.toString()).join('\n');
    }
    // Fallback a mapa local si Firestore no tiene comoLlegar
    if (comoLlegar.isEmpty) comoLlegar = kComoLlegarPorRuta[nombre] ?? '';
    final transporte = ruta['transporte']?.toString() ?? '';
    if (comoLlegar.isEmpty && transporte.isEmpty) return const SizedBox.shrink();

    final Color acento = kRutaColor(ruta['acento'], RDSColor.green);

    // Split comoLlegar by numbered steps (1️⃣, 2️⃣, etc or plain newlines)
    final pasos = comoLlegar.isNotEmpty
        ? comoLlegar.split('\n').where((s) => s.trim().isNotEmpty).toList()
        : <String>[];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: RDSColor.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: acento.withOpacity(0.25))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(children: [
            Container(width: 36, height: 36,
              decoration: BoxDecoration(
                color: acento.withOpacity(0.12), shape: BoxShape.circle),
              child: const Center(child: Text('🗺️', style: TextStyle(fontSize: 18)))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('Cómo llegar', 'Getting there'),
                style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
              textoConWhoosh(transporte, fontSize: 11, baseColor: acento, fontWeight: FontWeight.w600),
            ])),
          ])),
        // Pasos
        if (pasos.isNotEmpty) ...[
          Container(height: 1, color: acento.withOpacity(0.1)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: pasos.map((paso) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(paso,
                  style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12, height: 1.5)),
              )).toList())),
        ],
      ]));
  }
}

// ─── ANTES DE SALIR ───────────────────────────────────────────────────────────
class _AntesDeSalirCard extends StatelessWidget {
  final Map<String, dynamic> ruta;
  const _AntesDeSalirCard({required this.ruta});

  @override
  Widget build(BuildContext context) {
    final antesDeSalir = (kLang == 'en'
        ? (ruta['antesDeSalirEN'] ?? ruta['antesDeSalir'])
        : ruta['antesDeSalir'])?.toString() ?? '';
    if (antesDeSalir.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [kFeriaDorado.withOpacity(0.08), RDSColor.green.withOpacity(0.05)],
          begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kFeriaDorado.withOpacity(0.35))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('✅', style: TextStyle(fontSize: 20)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('Antes de salir', 'Before you go'),
            style: const TextStyle(
              color: kFeriaDorado, fontSize: 11,
              fontWeight: FontWeight.w800, letterSpacing: 0.8)),
          const SizedBox(height: 5),
          Text(antesDeSalir,
            style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12, height: 1.5)),
        ])),
      ]));
  }
}

class _ConsejosCard extends StatefulWidget {
  final Map<String, dynamic> ruta;
  const _ConsejosCard({required this.ruta});
  @override
  State<_ConsejosCard> createState() => _ConsejosCardState();
}

class _ConsejosCardState extends State<_ConsejosCard> {
  bool _expandido = false; // Usuario despliega manualmente
  @override
  Widget build(BuildContext context) {
    final raw = (kLang == 'en' ? widget.ruta['consejosEN'] : widget.ruta['consejos']);
    final List<String> consejos = raw is List
        ? List<String>.from(raw.map((e) => e.toString()))
        : raw is String && raw.isNotEmpty
          ? [raw]
          : [];
    if (consejos.isEmpty) return const SizedBox.shrink();
    final Color acento = kRutaColor(widget.ruta['acento'], RDSColor.green);
    final String momentoClave = (kLang == 'en'
      ? widget.ruta['momentoClaveEN']
      : widget.ruta['momentoClave']) ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(color: RDSColor.card, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RDSColor.gold.withOpacity(0.25))),
      child: Column(children: [
        GestureDetector(
          onTap: () => setState(() => _expandido = !_expandido),
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              Container(width: 36, height: 36,
                decoration: BoxDecoration(color: RDSColor.gold.withOpacity(0.12), shape: BoxShape.circle),
                child: const Center(child: Text('🛡️', style: TextStyle(fontSize: 18)))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('Consejos de seguridad & experiencia', 'Safety & experience tips'),
                  style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                Text(t('${consejos.length} recomendaciones para tu ruta', '${consejos.length} recommendations for your route'),
                  style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
              ])),
              Icon(_expandido ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                color: RDSColor.gold.withOpacity(0.7), size: 20),
            ]))),
        if (_expandido) ...[
          Container(height: 1, color: RDSColor.gold.withOpacity(0.1)),
          Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ...consejos.map((c) => Padding(padding: const EdgeInsets.only(bottom: 10),
                child: textoConWhoosh(c, fontSize: 12))),
              if (momentoClave.isNotEmpty) ...[
                const SizedBox(height: 4),
                Container(padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: acento.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: acento.withOpacity(0.25))),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('⭐', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t('Momento clave', 'Key moment'),
                        style: TextStyle(color: acento, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
                      const SizedBox(height: 4),
                      Text(momentoClave, style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12, height: 1.4, fontStyle: FontStyle.italic)),
                    ])),
                  ])),
                const SizedBox(height: 12),
              ],
            ])),
        ],
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  _RuteroAppBar — AppBar estándar del Design System
//
//  Úsalo en Fase 3 cuando migres cada pantalla. Por ahora los AppBar
//  inline siguen funcionando; este componente es el destino de migración.
//
//  VARIANTES
//  ─────────
//  standard  → título centrado, fondo RDSColor.base, back arrow ← (default)
//  transparent → fondo transparente, para pantallas con hero image
//  colored   → fondo personalizado (para Feria, rutas con color propio)
//
//  USO
//  ───
//  appBar: _RuteroAppBar(title: t('Mi Ruta', 'My Route'))
//  appBar: _RuteroAppBar.transparent(title: t('Detalle', 'Detail'))
//  appBar: _RuteroAppBar(title: 'Feria', backgroundColor: kFeriaRojo)
// ════════════════════════════════════════════════════════════════════════════
class _RuteroAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Color? backgroundColor;
  final bool transparent;
  final List<Widget>? actions;
  final bool showBack;
  final Widget? leading;

  const _RuteroAppBar({
    required this.title,
    this.backgroundColor,
    this.transparent = false,
    this.actions,
    this.showBack = true,
    this.leading,
  });

  // Constructor named para pantallas con hero image
  const _RuteroAppBar.transparent({
    required this.title,
    this.actions,
    this.showBack = true,
  })  : backgroundColor = Colors.transparent,
        transparent = true,
        leading = null;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final Color bg = transparent
        ? Colors.transparent
        : (backgroundColor ?? RDSColor.base);   // RDSColor.base → token

    return AppBar(
      backgroundColor: bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,

      // Back button con ícono del sistema
      leading: showBack
          ? (leading ??
              IconButton(
                icon: const Icon(RDSIcons.back, size: 22),  // Icons.arrow_back → token
                color: RDSColor.textPrimary,
                onPressed: () => Navigator.of(context).pop()))
          : null,
      automaticallyImplyLeading: false,

      // Título con tipografía del sistema
      title: Text(
        title,
        style: RDSType.headlineLg.copyWith(letterSpacing: 0.2)),

      // Separador inferior sutil (solo en variante standard)
      bottom: transparent
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(0.5),
              child: Divider(
                height: 0.5,
                color: RDSColor.borderSubtle)),

      // Acciones opcionales
      actions: actions,
    );
  }
}
// ── _MetaChip — reemplaza _InfoPill con iconos Material Symbols ──────────
// Úsalo en RouteDetail para mostrar tiempo, sitios, transporte, etc.
class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    if (label.trim().isEmpty) return const SizedBox.shrink();
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: RDSSpace.sm + 4, vertical: RDSSpace.xs + 2),
        decoration: BoxDecoration(
          color: RDSColor.surface,
          borderRadius: RDSRadius.bFull,
          border: Border.all(color: RDSColor.borderSubtle)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 12, color: RDSColor.textMuted),
          const SizedBox(width: RDSSpace.xs),
          Flexible(child: Text(label,
            style: RDSType.caption.copyWith(
              color: RDSColor.textMuted,
              fontWeight: FontWeight.w500),
            softWrap: true,
            overflow: TextOverflow.visible)),
        ])));
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  ALIANZA LOCAL TOURS — Card de transporte Hop-On/Hop-Off (16/05/2026)
// ════════════════════════════════════════════════════════════════════════════
//  CONTEXTO ESTRATÉGICO:
//   • Modelo: Transporte como valor agregado SIN cobro adicional al turista
//   • Turista contacta a Alianza Local Tours directamente por WhatsApp
//   • Rutero MDE cobra comisión por referido (10-15%)
//   • Sin doble pago, sin necesidad de Wompi para esta integración
//   • Permite validar el modelo ANTES de tener Wompi integrado
//
//  TÉCNICO:
//   • Card embebida en RouteDetailScreen entre Premio y Sitios
//   • Solo se muestra si la ruta cubre destinos de Alianza Local Tours
//   • Genera código único RUT-XXX-NNNN al tocar WhatsApp
//   • Mensaje predefinido bilingüe ES/EN
//   • Cumple control: códigos generados quedan en log para cruce con Alianza
//
//  DESTINOS CUBIERTOS POR ALIANZA LOCAL TOURS:
// ════════════════════════════════════════════════════════════════════════════

/// Determina si una ruta tiene aliado de transporte (Alianza Local Tours).
/// Por ahora se evalúa por palabras clave en el nombre. En el futuro:
/// se obtendrá de Firestore (campo aliados[] de la ruta).
bool _tieneAliadoTransporte(Map<String, dynamic> ruta) {
  // 🚫 PAUSADO — Alianza Local Tours pendiente de formalizar alianza
  // Reactivar cuando se confirme convenio con Fredy (573148057983)
  return false;
}

/// Devuelve el prefijo del código según la ruta (RUT-GTP, RUT-CON, etc.)
String _prefijoCodigoTransporte(Map<String, dynamic> ruta) {
  final nombre = (ruta['nombre']?.toString() ?? '').toUpperCase();
  if (nombre.contains('GUATAP') || nombre.contains('PEÑOL') || nombre.contains('PENOL')) return 'RUT-GTP';
  if (nombre.contains('CONCEPCI')) return 'RUT-CON';
  if (nombre.contains('ALEJANDR')) return 'RUT-ALE';
  if (nombre.contains('SAN VICENTE')) return 'RUT-SVI';
  if (nombre.contains('CISNEROS')) return 'RUT-CIS';
  if (nombre.contains('SAN RAFAEL')) return 'RUT-SRF';
  if (nombre.contains('NECOCL')) return 'RUT-NEC';
  return 'RUT-GEN';  // genérico (no debería ocurrir si pasa _tieneAliadoTransporte)
}

/// Devuelve el destino legible según la ruta (para WhatsApp message)
String _destinoLegibleTransporte(Map<String, dynamic> ruta) {
  final nombre = (ruta['nombre']?.toString() ?? '').toUpperCase();
  if (nombre.contains('GUATAP') || nombre.contains('PEÑOL') || nombre.contains('PENOL')) return 'Guatapé';
  if (nombre.contains('ALEJANDR')) return 'Alejandría';
  if (nombre.contains('SAN VICENTE')) return 'San Vicente Ferrer';
  if (nombre.contains('CISNEROS')) return 'Cisneros';
  if (nombre.contains('SAN RAFAEL')) return 'San Rafael';
  return 'destino';
}

class _TransporteAliadoCard extends StatefulWidget {
  final Map<String, dynamic> ruta;
  const _TransporteAliadoCard({required this.ruta});

  @override
  State<_TransporteAliadoCard> createState() => _TransporteAliadoCardState();
}

class _TransporteAliadoCardState extends State<_TransporteAliadoCard> {
  // WhatsApp oficial de Alianza Local Tours — ver kWhatsappAlianza (top-level, línea ~24)

  late final String _codigo;
  late final String _destino;
  late final String _prefijo;

  @override
  void initState() {
    super.initState();
    // Generar código único UNA SOLA VEZ por sesión de visualización
    // Formato: RUT-{DESTINO}-{4 dígitos aleatorios}
    // Ejemplo: RUT-GTP-7341
    _prefijo = _prefijoCodigoTransporte(widget.ruta);
    _destino = _destinoLegibleTransporte(widget.ruta);
    final rnd = math.Random();
    final numero = (1000 + rnd.nextInt(9000)).toString();  // 1000-9999
    _codigo = '$_prefijo-$numero';
  }

  Future<void> _abrirWhatsApp() async {
    // Mensajes predefinidos bilingües con código incrustado
    final mensajeES =
        'Hola Alianza Local Tours 👋 Vengo de Rutero MDE 🗺️ '
        'Me interesa el bus a $_destino. '
        'Mi código Rutero: $_codigo '
        '¿Cuál es el próximo horario de salida?';

    final mensajeEN =
        'Hi Alianza Local Tours 👋 I found you through Rutero MDE 🗺️ '
        "I'd like to take the bus to $_destino. "
        'My Rutero code: $_codigo '
        "What's the next departure time?";

    final mensaje = kLang == 'en' ? mensajeEN : mensajeES;
    final urlMensaje = Uri.encodeComponent(mensaje);
    final url = Uri.parse('https://wa.me/$kWhatsappAlianza?text=$urlMensaje');

    try {
      final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text(t('No se pudo abrir WhatsApp', 'Could not open WhatsApp'))));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text(t('Error al abrir WhatsApp: $e', 'Error opening WhatsApp: $e'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [RDSColor.card, RDSColor.green.withOpacity(0.08)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RDSColor.green.withOpacity(0.35), width: 1.2),
        boxShadow: [BoxShadow(color: RDSColor.green.withOpacity(0.10), blurRadius: 16, offset: const Offset(0, 4))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── Header: badge ALIADO + nombre + logo ──
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: RDSColor.green.withOpacity(0.18),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: RDSColor.green.withOpacity(0.4))),
            child: Text(t('ALIADO OFICIAL', 'OFFICIAL PARTNER'),
              style: TextStyle(color: RDSColor.green, fontSize: 9,
                fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          ),
          const Spacer(),
          const Text('🚌', style: TextStyle(fontSize: 22)),
        ]),
        const SizedBox(height: 10),

        // ── Título principal ──
        const Text('Alianza Local Tours',
          style: TextStyle(color: RDSColor.textPrimary, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 0.3)),
        const SizedBox(height: 2),
        Text(t('Respaldados por Sotra San Vicente · 70 años',
              'Backed by Sotra San Vicente · 70 years'),
          style: const TextStyle(color: RDSColor.textMuted, fontSize: 11, fontStyle: FontStyle.italic)),

        const SizedBox(height: 14),

        // ── Descripción del servicio ──
        Text(t('🚌 Hop On / Hop Off a $_destino', '🚌 Hop On / Hop Off to $_destino'),
          style: TextStyle(color: RDSColor.gold, fontSize: 13, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(t(
            'Sube y baja del bus las veces que quieras durante el día. Frecuencia cada 15–20 minutos. Sin recargo por paradas extras.',
            'Get on and off the bus as many times as you want during the day. Frequency every 15–20 minutes. No extra charge for additional stops.'),
          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12, height: 1.4)),

        const SizedBox(height: 12),

        // ── Cómo funciona — 4 pasos ──
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: kDark.withOpacity(0.3),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withOpacity(0.05))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('CÓMO FUNCIONA', 'HOW IT WORKS'),
              style: TextStyle(color: RDSColor.textMuted, fontSize: 10,
                fontWeight: FontWeight.w800, letterSpacing: 1.5)),
            const SizedBox(height: 8),
            _PasoHopOn(numero: '1', texto: t(
              'Compras un tiquete de día completo con Alianza',
              'You buy a full-day ticket with Alianza')),
            _PasoHopOn(numero: '2', texto: t(
              'Bajas en cada sitio de la ruta y validas en Rutero MDE',
              'You get off at each spot on the route and validate in Rutero MDE')),
            _PasoHopOn(numero: '3', texto: t(
              'Subes al siguiente bus cada 15–20 minutos',
              'You hop on the next bus every 15–20 minutes')),
            _PasoHopOn(numero: '4', texto: t(
              'Completas la ruta y reclamas tu premio',
              'You complete the route and claim your reward'),
              ultimo: true),
          ]),
        ),

        const SizedBox(height: 14),

        // ── Código único + WhatsApp ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: RDSColor.gold.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: RDSColor.gold.withOpacity(0.25))),
          child: Row(children: [
            const Text('🎫', style: TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('Tu código Rutero', 'Your Rutero code'),
                style: const TextStyle(color: RDSColor.textMuted, fontSize: 9, letterSpacing: 1)),
              const SizedBox(height: 1),
              Text(_codigo,
                style: const TextStyle(color: RDSColor.gold, fontSize: 14,
                  fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            ])),
          ]),
        ),

        const SizedBox(height: 12),

        // ── Botón principal: contactar por WhatsApp ──
        GestureDetector(
          onTap: _abrirWhatsApp,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF25D366), Color(0xFF128C7E)]),  // verde WhatsApp
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: const Color(0xFF25D366).withOpacity(0.35),
                blurRadius: 12, offset: const Offset(0, 4))]),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('💬', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Text(t('CONTACTAR POR WHATSAPP', 'CONTACT VIA WHATSAPP'),
                style: const TextStyle(color: Colors.white, fontSize: 13,
                  fontWeight: FontWeight.w900, letterSpacing: 1.2)),
            ]),
          ),
        ),

        const SizedBox(height: 8),

        // ── Disclaimer pequeño ──
        Text(t(
            '💡 El servicio se paga directamente a Alianza Local Tours',
            '💡 The service is paid directly to Alianza Local Tours'),
          style: const TextStyle(color: RDSColor.textMuted, fontSize: 10, fontStyle: FontStyle.italic)),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  MUSEO DE PABLO ESCOBAR (San Javier) — Card de agenda de visita (29/06/2026)
// ════════════════════════════════════════════════════════════════════════════
//  CONTEXTO:
//   • Reunión con Laura Escobar (sobrina de Pablo Escobar, cel 302 244 9897)
//     el 29/06/2026. Propietaria/gestora del museo en San Javier.
//   • Modelo: turista contacta directo por WhatsApp para programar su visita.
//   • Rutero MDE genera código único por sesión (RUT-PEM-NNNN) para que Laura
//     pueda identificar referidos de la app y aplicar comisión del 10% sobre
//     compras del turista en el museo.
//   • Sin cobro adicional al turista — el museo cobra su entrada/compras directo.
//   • TODO: cuando se formalice como aliado en admin.html CRM, mover el número
//     de WhatsApp y % comisión a Firestore (mismo patrón AliadosService).
// ════════════════════════════════════════════════════════════════════════════

bool _tieneAliadoMuseoEscobar(Map<String, dynamic> ruta) {
  final nombre = (ruta['nombre']?.toString() ?? '').toUpperCase();
  // Solo en RUTA MEMORIA Y REFLEXIÓN — no en MEMORIA Y DERECHOS HUMANOS ni TRANSFORMACIÓN
  if (nombre.contains('DERECHOS')) return false;
  if (nombre.contains('TRANSFORMACI')) return false;
  return nombre.contains('MEMORIA') || nombre.contains('REFLEXI');
}

class _MuseoEscobarCard extends StatefulWidget {
  final Map<String, dynamic> ruta;
  const _MuseoEscobarCard({required this.ruta});

  @override
  State<_MuseoEscobarCard> createState() => _MuseoEscobarCardState();
}

class _MuseoEscobarCardState extends State<_MuseoEscobarCard> {
  // WhatsApp de Laura Escobar — Museo Beyond Escobar (confirmado 29/06/2026)
  // Calle 39 # 107-72, Barrio 20 de Julio, Comuna 13, Medellín
  // Metro: Floresta (Línea B) a 3 min caminando
  // TODO: mover a Firestore cuando se formalice como aliado en admin.html
  static const String _whatsappMuseo = '573022449897';

  late final String _codigo;

  @override
  void initState() {
    super.initState();
    // Código único por sesión de visualización — formato RUT-PEM-NNNN
    final rnd = math.Random();
    final numero = (1000 + rnd.nextInt(9000)).toString();
    _codigo = 'RUT-PEM-$numero';
  }

  Future<void> _abrirWhatsApp() async {
    final mensajeES =
        'Hola 👋 Vengo de Rutero MDE 🗺️ '
        'Quiero programar mi visita al Museo Beyond Escobar. '
        'Mi código Rutero: $_codigo '
        '¿Qué horarios tienen disponibles?';

    final mensajeEN =
        'Hi 👋 I found you through Rutero MDE 🗺️ '
        "I'd like to schedule my visit to the Museo Beyond Escobar. "
        'My Rutero code: $_codigo '
        'What times are available?';

    final mensaje = kLang == 'en' ? mensajeEN : mensajeES;
    final urlMensaje = Uri.encodeComponent(mensaje);
    final url = Uri.parse('https://wa.me/$_whatsappMuseo?text=$urlMensaje');

    try {
      final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text(t('No se pudo abrir WhatsApp', 'Could not open WhatsApp'))));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text(t('Error al abrir WhatsApp: $e', 'Error opening WhatsApp: $e'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [RDSColor.card, RDSColor.gold.withOpacity(0.08)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RDSColor.gold.withOpacity(0.35), width: 1.2),
        boxShadow: [BoxShadow(color: RDSColor.gold.withOpacity(0.10), blurRadius: 16, offset: const Offset(0, 4))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: RDSColor.gold.withOpacity(0.18),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: RDSColor.gold.withOpacity(0.4))),
            child: Text(t('ALIADO', 'PARTNER'),
              style: TextStyle(color: RDSColor.gold, fontSize: 9,
                fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          ),
          const Spacer(),
          const Text('🏛️', style: TextStyle(fontSize: 22)),
        ]),
        const SizedBox(height: 10),

        Text(t('Museo Beyond Escobar', 'Museo Beyond Escobar'),
          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 0.3)),
        const SizedBox(height: 2),
        Text(t('Cl. 39 # 107-72 · Barrio 20 de Julio · Metro Floresta · Cita previa',
              'Cl. 39 # 107-72 · 20 de Julio · Metro Floresta · By appointment'),
          style: const TextStyle(color: RDSColor.textMuted, fontSize: 11, fontStyle: FontStyle.italic)),

        const SizedBox(height: 12),
        Text(t(
            '⚠️ Visita bajo tu propio criterio y siguiendo las recomendaciones de seguridad del recorrido.',
            "⚠️ Visit at your own discretion and follow the route's safety guidance."),
          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12, height: 1.4)),

        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: RDSColor.gold.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: RDSColor.gold.withOpacity(0.25))),
          child: Row(children: [
            const Text('🎫', style: TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('Tu código Rutero', 'Your Rutero code'),
                style: const TextStyle(color: RDSColor.textMuted, fontSize: 9, letterSpacing: 1)),
              const SizedBox(height: 1),
              Text(_codigo,
                style: const TextStyle(color: RDSColor.gold, fontSize: 14,
                  fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            ])),
          ]),
        ),

        const SizedBox(height: 12),

        GestureDetector(
          onTap: _abrirWhatsApp,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF25D366), Color(0xFF128C7E)]),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: const Color(0xFF25D366).withOpacity(0.35),
                blurRadius: 12, offset: const Offset(0, 4))]),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('💬', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Text(t('PROGRAMAR VISITA POR WHATSAPP', 'SCHEDULE VISIT VIA WHATSAPP'),
                style: const TextStyle(color: Colors.white, fontSize: 13,
                  fontWeight: FontWeight.w900, letterSpacing: 1.2)),
            ]),
          ),
        ),

        const SizedBox(height: 8),

        Text(t(
            '💡 La entrada y compras se pagan directamente en el museo',
            '💡 Admission and purchases are paid directly at the museum'),
          style: const TextStyle(color: RDSColor.textMuted, fontSize: 10, fontStyle: FontStyle.italic)),
      ]),
    );
  }
}

/// Widget auxiliar para cada paso del Hop-On/Hop-Off
class _PasoHopOn extends StatelessWidget {
  final String numero;
  final String texto;
  final bool ultimo;
  const _PasoHopOn({required this.numero, required this.texto, this.ultimo = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: ultimo ? 0 : 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 22, height: 22,
          decoration: BoxDecoration(
            color: RDSColor.green.withOpacity(0.2),
            shape: BoxShape.circle,
            border: Border.all(color: RDSColor.green.withOpacity(0.5))),
          child: Center(child: Text(numero,
            style: TextStyle(color: RDSColor.green, fontSize: 11, fontWeight: FontWeight.w900))),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(texto,
          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 11, height: 1.4))),
      ]),
    );
  }
}

class _SiteItem extends StatelessWidget {
  final int numero; final String nombre, desc, estado, emoji;
  final Color acento;
  final VoidCallback? onValidar;
  final bool rutaComprada;
  final double? distanciaMetros; // distancia GPS al sitio activo
  final String? rutaNombre; // FIX (junio 2026): para resolver colisión de nombres en kSitiosMapa
  const _SiteItem({required this.numero, required this.nombre, required this.desc,
    required this.estado, required this.emoji, required this.acento,
    this.onValidar, this.rutaComprada = false, this.distanciaMetros, this.rutaNombre});
  @override
  Widget build(BuildContext context) {
    Color numColor; Color textColor; String icono;
    switch (estado) {
      case 'done': numColor = RDSColor.green; textColor = RDSColor.textPrimary; icono = '✅'; break;
      case 'active': numColor = acento; textColor = acento; icono = '📷'; break;
      default: numColor = const Color(0xFF050A04); textColor = RDSColor.textMuted; icono = '🔒';
    }
    // FIX UX (16/05/2026): Obtener coords del sitio activo para botón "Cómo llegar"
    // FIX (junio 2026): filtrar por rutaNombre para evitar colisión de nombres entre rutas.
    double lat = 0, lng = 0;
    if (estado == 'active') {
      try {
        final rn = rutaNombre ?? '';
        final s = rn.isNotEmpty
          ? kSitiosMapa.firstWhere((s) => s.nombre == nombre && s.ruta == rn,
              orElse: () => kSitiosMapa.firstWhere((s) => s.nombre == nombre))
          : kSitiosMapa.firstWhere((s) => s.nombre == nombre);
        lat = s.posicion.latitude;
        lng = s.posicion.longitude;
      } catch (_) {
        // Sitio no está en kSitiosMapa — buscar en gpsSitios o sitiosDetalle de Firestore
        try {
          final rutaData = RutasService().rutas.firstWhere(
            (r) => r['nombre']?.toString() == (rutaNombre ?? ''), orElse: () => {});

          // 1. Buscar en gpsSitios
          final gpsRaw = rutaData['gpsSitios'];
          final gpsList = gpsRaw is List ? gpsRaw : <dynamic>[];
          final gps = gpsList.firstWhere(
            (g) => g is Map && g['nombre']?.toString() == nombre, orElse: () => null);
          if (gps != null && gps is Map) {
            lat = (gps['lat'] as num?)?.toDouble() ?? 0;
            lng = (gps['lng'] as num?)?.toDouble() ?? 0;
          }

          // 2. Si no encontró en gpsSitios, buscar en sitiosDetalle (Feria, Vive Centro, etc.)
          if (lat == 0 && lng == 0) {
            final detalle = parseSitiosDetalle(rutaData['sitiosDetalle']);
            final sitio = detalle.firstWhere(
              (s) => s is Map && s['nombre']?.toString() == nombre, orElse: () => null);
            if (sitio != null && sitio is Map) {
              lat = (sitio['lat'] as num?)?.toDouble() ?? 0;
              lng = (sitio['lng'] as num?)?.toDouble() ?? 0;
            }
          }

          // 3. Buscar en kFeriaRutasCompletas si sigue sin encontrar
          if (lat == 0 && lng == 0) {
            for (final feriaRuta in kFeriaRutasCompletas) {
              final feriaDetalle = parseSitiosDetalle(feriaRuta['sitiosDetalle']);
              final sitio = feriaDetalle.firstWhere(
                (s) => s is Map && s['nombre']?.toString() == nombre, orElse: () => null);
              if (sitio != null && sitio is Map) {
                lat = (sitio['lat'] as num?)?.toDouble() ?? 0;
                lng = (sitio['lng'] as num?)?.toDouble() ?? 0;
                break;
              }
            }
          }
        } catch (_) {}
      }

    }
    return Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: RDSColor.card, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: estado == 'active' ? acento.withOpacity(0.3) : Colors.white.withOpacity(0.05))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          // ── Cuadro número de orden + distancia (21/05/2026) ──
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: estado == 'done'
                ? RDSColor.green.withOpacity(0.12)
                : estado == 'active'
                  ? RDSColor.gold.withOpacity(0.12)
                  : Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: estado == 'done'
                ? RDSColor.green.withOpacity(0.3)
                : estado == 'active'
                  ? RDSColor.gold.withOpacity(0.4)
                  : Colors.white.withOpacity(0.08))),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(
                numero.toString().padLeft(2, '0'),
                style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w500, height: 1,
                  color: estado == 'done'
                    ? RDSColor.green
                    : estado == 'active'
                      ? RDSColor.gold
                      : const Color(0xFF555555))),
              const SizedBox(height: 2),
              Text(
                estado == 'active' && distanciaMetros != null
                  ? (distanciaMetros! < 1000
                      ? '${distanciaMetros!.toInt()} m'
                      : '${(distanciaMetros! / 1000).toStringAsFixed(1)} km')
                  : estado == 'done' ? 'listo' : '—',
                style: TextStyle(
                  fontSize: 9, fontWeight: FontWeight.w500,
                  color: estado == 'done'
                    ? RDSColor.green.withOpacity(0.6)
                    : estado == 'active'
                      ? RDSColor.gold
                      : const Color(0xFF444444))),
            ])),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(nombre, style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w600)),
            Text(desc, style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
          ])),
          Text(icono, style: const TextStyle(fontSize: 18)),
        ]),
        // FIX UX (16/05/2026): Botones "Cómo llegar" + "Validar Sitio" SOLO en sitio ACTIVO
        // FIX (8/07/2026): En kModoLanzamiento, mostrar botón sin esperar rutaComprada
        if (estado == 'active' && (rutaComprada || kModoLanzamiento)) ...[
          const SizedBox(height: 10),
          Row(children: [
            // Botón izquierda: CÓMO LLEGAR (Google Maps)
            Expanded(
              child: GestureDetector(
                onTap: (lat != 0 && lng != 0) ? () async {
                  final url = Uri.parse(
                    'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving');
                  try {
                    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        backgroundColor: Colors.red.shade700,
                        content: Text(t('No se pudo abrir Google Maps', 'Could not open Google Maps'))));
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        backgroundColor: Colors.red.shade700,
                        content: Text(t('Error al abrir Maps: $e', 'Error opening Maps: $e'))));
                    }
                  }
                } : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: RDSColor.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: acento.withOpacity(0.6), width: 1.5),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('🗺️', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(t('CÓMO LLEGAR', 'GET DIRECTIONS'),
                        style: TextStyle(color: acento, fontSize: 11,
                          fontWeight: FontWeight.w800, letterSpacing: 0.5),
                        overflow: TextOverflow.ellipsis),
                    ),
                  ]),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Botón derecha: VALIDAR SITIO (abre SitioInfoScreen)
            Expanded(
              child: GestureDetector(
                onTap: onValidar,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [acento, acento.withOpacity(0.7)]),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [BoxShadow(color: acento.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('📷', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(t('VALIDAR SITIO', 'VALIDATE SPOT'),
                        style: const TextStyle(color: Colors.white, fontSize: 11,
                          fontWeight: FontWeight.w800, letterSpacing: 0.5),
                        overflow: TextOverflow.ellipsis),
                    ),
                  ]),
                ),
              ),
            ),
          ]),
        ],
      ]));
  }
}

// _StatChip — ver definición en sección Home

// ── _RDSMetricChip — chip de métrica premium ──────────────────────────────
// Reemplaza _HeaderChip con soporte de ícono (IconData) O emoji.
// El emoji se mantiene para BETA y casos donde el ícono no aplica.
// Para métricas de navegación, usar icon: RDSIcons.metricXxx.
class _RDSMetricChip extends StatelessWidget {
  final IconData? icon;      // ícono premium (Material Symbol)
  final String? emoji;       // emoji fallback (BETA chip, etc.)
  final String label;
  final Color color;

  const _RDSMetricChip({
    this.icon,
    this.emoji,
    required this.label,
    required this.color,
  }) : assert(icon != null || emoji != null,
         '_RDSMetricChip requiere icon o emoji');

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: RDSRadius.bFull,                  // circular(20) → token
      border: Border.all(color: color.withOpacity(0.30))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null)
        Icon(icon, size: 13, color: color)            // ícono premium
      else
        Text(emoji!, style: const TextStyle(fontSize: 11)),  // emoji fallback
      const SizedBox(width: RDSSpace.xs),
      Text(label,
        style: RDSType.labelSm.copyWith(              // fontSize:10 → token labelSm
          color: color, letterSpacing: 0.5)),
    ]));
}
// ════════════════════════════════════════════════════════════════
//  _CardCodigoAliado — Sprint 1: Aliado Final con código de canje
// ════════════════════════════════════════════════════════════════
//  Card que aparece en RewardScreen cuando el turista valida un
//  sitio que es Aliado Final. Muestra:
//    - Nombre y emoji del aliado
//    - Beneficio prometido (descuento, regalo)
//    - Código único grande, copiable
//    - Instrucciones para canje
// ════════════════════════════════════════════════════════════════
class _CardCodigoAliado extends StatelessWidget {
  final AliadoComercial aliado;
  final String codigo;
  const _CardCodigoAliado({required this.aliado, required this.codigo});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [RDSColor.gold.withOpacity(0.18), RDSColor.orchid.withOpacity(0.12)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RDSColor.gold.withOpacity(0.5), width: 1.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Row(children: [
          Text(aliado.emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('💎 ${kLang == 'en' ? 'PARTNER REWARD' : 'PREMIO ALIADO'}',
              style: TextStyle(color: RDSColor.gold, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
            const SizedBox(height: 2),
            Text(aliado.nombre,
              style: const TextStyle(color: RDSColor.textPrimary, fontSize: 16, fontWeight: FontWeight.w800)),
          ])),
        ]),
        const SizedBox(height: 12),

        // Beneficio
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: RDSColor.card.withOpacity(0.6),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('🎁', style: TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Expanded(child: Text(
              aliado.beneficio,
              style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12, fontWeight: FontWeight.w600, height: 1.4),
              maxLines: 3, overflow: TextOverflow.ellipsis,
            )),
          ]),
        ),
        const SizedBox(height: 14),

        // Código (lo más prominente)
        Text(
          kLang == 'en' ? 'YOUR CODE' : 'TU CÓDIGO',
          style: TextStyle(color: RDSColor.textMuted, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () {
            Clipboard.setData(ClipboardData(text: codigo));
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(kLang == 'en' ? '✅ Code copied!' : '✅ ¡Código copiado!'),
              backgroundColor: RDSColor.green,
              duration: const Duration(seconds: 2),
            ));
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: RDSColor.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: RDSColor.gold.withOpacity(0.4), width: 1.5),
            ),
            child: Row(children: [
              Expanded(child: Text(
                codigo,
                style: const TextStyle(
                  color: RDSColor.gold,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  fontFamily: 'monospace',
                ),
                textAlign: TextAlign.center,
              )),
              const Icon(Icons.copy, color: RDSColor.gold, size: 18),
            ]),
          ),
        ),
        const SizedBox(height: 10),

        // QR Code — para Mobiplab (aliado piloto B2B)
        if (aliado.id == 'mobiplab') ...[
          const SizedBox(height: 8),
          Center(child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12)),
            child: QrImageView(
              data: 'RUTERO-MOBIPLAB-$codigo',
              version: QrVersions.auto,
              size: 160,
              backgroundColor: Colors.white,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: Colors.black),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: Colors.black)))),
          const SizedBox(height: 6),
          Center(child: Text(
            kLang == 'en'
              ? 'Show this QR at Mobiplab — Calle 50 N° 55-50, 2nd floor'
              : 'Muestra este QR en Mobiplab · Calle 50 N° 55-50 piso 2',
            style: const TextStyle(color: RDSColor.textMuted, fontSize: 10),
            textAlign: TextAlign.center)),
        ],

        // Instrucciones
        Row(children: [
          const Text('📍', style: TextStyle(fontSize: 12)),
          const SizedBox(width: 6),
          Expanded(child: Text(
            aliado.ubicacion,
            style: const TextStyle(color: RDSColor.textMuted, fontSize: 11, height: 1.4),
          )),
        ]),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: RDSColor.green.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            kLang == 'en'
              ? '💡 Show this code to the partner before paying to get your benefit.'
              : '💡 Muestra este código al aliado antes de pagar para obtener tu beneficio.',
            style: const TextStyle(color: RDSColor.textPrimary, fontSize: 11, height: 1.5),
          ),
        ),
      ]),
    );
  }
}

class _MapStat extends StatelessWidget {
  final String valor, label; final Color color;
  const _MapStat({required this.valor, required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(valor, style: TextStyle(
      fontFamily: 'SpaceGrotesk',
      fontSize: 18, fontWeight: FontWeight.w700, color: color)),
    const SizedBox(height: 2),
    Text(label, textAlign: TextAlign.center,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 9, color: RDSColor.textMuted, height: 1.2)),
  ]);
}

class ProfileStat extends StatelessWidget {
  final String valor, label;
  final IconData icon;
  final Color color;
  const ProfileStat({
    required this.valor, required this.label,
    required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Expanded(child: Container(
    padding: const EdgeInsets.symmetric(vertical: RDSSpace.md),
    decoration: BoxDecoration(
      color: color.withOpacity(0.07),
      borderRadius: RDSRadius.bLg,
      border: Border.all(color: color.withOpacity(0.2))),
    child: Column(children: [
      Icon(icon, color: color, size: 18),
      const SizedBox(height: RDSSpace.xs),
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: double.tryParse(valor) ?? 0),
        duration: RDSDuration.slow,
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => Text(v.toInt().toString(),
          style: RDSType.labelLg.copyWith(color: color, fontSize: 22))),
      const SizedBox(height: 2),
      Text(label, textAlign: TextAlign.center,
        style: RDSType.caption),
    ])));
}

class BadgeChip extends StatelessWidget {
  final String emoji, nombre;
  final bool desbloqueado;
  final String? insigniaImg;
  const BadgeChip({required this.emoji, required this.nombre,
    required this.desbloqueado, this.insigniaImg});
  @override
  Widget build(BuildContext context) => Column(children: [
    Container(width: 68, height: 68,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: desbloqueado
          ? RDSColor.gold.withOpacity(0.06)
          : RDSColor.surface,
        border: Border.all(
          color: desbloqueado
            ? RDSColor.gold.withOpacity(0.4)
            : RDSColor.borderSubtle,
          width: desbloqueado ? 1.5 : 1.0),
        boxShadow: desbloqueado
          ? RDSElevation.glow(color: RDSColor.gold, opacity: 0.15)
          : null),
      child: desbloqueado && insigniaImg != null
        ? Padding(padding: const EdgeInsets.all(4),
            child: Image.asset(insigniaImg!, fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Center(
                child: Text(emoji, style: const TextStyle(fontSize: 26)))))
        : Center(child: desbloqueado
            ? Text(emoji, style: const TextStyle(fontSize: 26))
            : Icon(RDSIcons.actionLock,
                color: RDSColor.textMuted.withOpacity(0.3), size: 22))),
    const SizedBox(height: RDSSpace.xs),
    Text(nombre,
      textAlign: TextAlign.center,
      style: RDSType.caption.copyWith(
        color: desbloqueado ? RDSColor.textMuted : RDSColor.textMuted.withOpacity(0.3))),
  ]);
}

class SwitchTile extends StatelessWidget {
  final String emoji, titulo, subtitulo;
  final bool valor;
  final Function(bool) onChange;
  const SwitchTile({required this.emoji, required this.titulo,
    required this.subtitulo, required this.valor, required this.onChange});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(color: RDSColor.surface, borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white.withOpacity(0.06))),
    child: Row(children: [
      Text(emoji, style: const TextStyle(fontSize: 20)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titulo, style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
        Text(subtitulo, style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
      ])),
      Switch(value: valor, onChanged: onChange,
        activeColor: RDSColor.green, inactiveTrackColor: Colors.white12),
    ]));
}

class ProfileMenuItem extends StatelessWidget {
  final String? emoji;
  final IconData? icon;
  final Color? color;
  final String label;
  final String? sublabel;
  final bool isRed;
  final VoidCallback? onTap;
  const ProfileMenuItem({
    this.emoji, this.icon, this.color,
    required this.label, this.sublabel,
    this.isRed = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final Color c = isRed
      ? const Color(0xFFE05252)
      : color ?? RDSColor.textPrimary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: RDSSpace.xs + 2),
        padding: const EdgeInsets.symmetric(
          horizontal: RDSSpace.md, vertical: RDSSpace.md),
        decoration: BoxDecoration(
          color: RDSColor.surface,
          borderRadius: RDSRadius.bMd,
          border: Border.all(
            color: isRed
              ? const Color(0xFFE05252).withOpacity(0.2)
              : RDSColor.borderSubtle)),
        child: Row(children: [
          // Ícono o emoji
          if (icon != null)
            Icon(icon, color: c.withOpacity(0.85), size: 20)
          else if (emoji != null)
            Text(emoji!, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: RDSSpace.md),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Text(label,
              style: RDSType.headlineMd.copyWith(color: c)),
            if (sublabel != null)
              Text(sublabel!,
                style: RDSType.bodySm),
          ])),
          Icon(RDSIcons.actionExplore,
            color: isRed
              ? const Color(0xFFE05252).withOpacity(0.4)
              : RDSColor.textMuted.withOpacity(0.35),
            size: 16),
        ])));
  }
}

class _LogroCard extends StatelessWidget {
  final Map<String, dynamic> logro;
  const _LogroCard({required this.logro});
  @override
  Widget build(BuildContext context) {
    final bool d = logro['desbloqueado'] == true;
    return Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: RDSColor.card, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: d ? RDSColor.gold.withOpacity(0.2) : Colors.white.withOpacity(0.05))),
      child: Row(children: [
        Container(width: 64, height: 64,
          decoration: BoxDecoration(shape: BoxShape.circle,
            color: d ? RDSColor.green.withOpacity(0.1) : const Color(0xFF050A04),
            border: Border.all(color: d ? RDSColor.green.withOpacity(0.4) : Colors.white.withOpacity(0.06))),
          child: d && logro['insigniaImg'] != null
            ? Image.asset(logro['insigniaImg'], width: 64, height: 64, fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Center(child: Text(logro['emoji'], style: const TextStyle(fontSize: 24))))
            : Center(child: Text(d ? logro['emoji'] : '🔒', style: const TextStyle(fontSize: 24)))),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(logro['nombre'], style: TextStyle(color: d ? RDSColor.textPrimary : RDSColor.textMuted, fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(logro['desc'], style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
          if (d && logro['fecha'] != '')
            Padding(padding: const EdgeInsets.only(top: 4),
              child: Text(logro['fecha'], style: TextStyle(color: RDSColor.gold.withOpacity(0.5), fontSize: 10))),
        ])),
        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: d ? RDSColor.gold.withOpacity(0.1) : const Color(0xFF050A04), borderRadius: BorderRadius.circular(8)),
          child: Text('+${logro['puntos']}', style: TextStyle(color: d ? RDSColor.gold : RDSColor.textMuted, fontSize: 12, fontWeight: FontWeight.w700))),
      ]));
  }
}

class LogroStat extends StatelessWidget {
  final String valor, label; final Color color;
  const LogroStat({required this.valor, required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(valor, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: color)),
    Text(label, style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
  ]);
}

class _CamBtn extends StatelessWidget {
  final String emoji; final VoidCallback onTap;
  const _CamBtn({required this.emoji, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(onTap: onTap,
    child: Container(width: 46, height: 46,
      decoration: BoxDecoration(color: Colors.black.withOpacity(0.4), shape: BoxShape.circle),
      child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20)))));
}

// BottomNav es pública para que MainShell (main_shell.dart) pueda importarla
class BottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final bool feriaActiva;
  const BottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.feriaActiva = false,
  });

  @override
  Widget build(BuildContext context) {
    // Tabs base con íconos del Design System (RDSIcons).
    // Emojis eliminados de navegación; se conservan solo en logros/insignias.
    final base = [
      NavItem(icon: RDSIcons.navMap,     label: t('Mapa', 'Map')),
      NavItem(icon: RDSIcons.navExplore, label: t('Explorar', 'Explore')),
      NavItem(icon: RDSIcons.navAchiev,  label: t('Logros', 'Achievements')),
      NavItem(icon: RDSIcons.navProfile, label: t('Perfil', 'Profile')),
    ];
    // Durante la feria: tab Feria va primero
    final items = feriaActiva
        ? [NavItem(icon: RDSIcons.navFeria, label: t('Feria', 'Festival')), ...base]
        : base;

    return Container(
      decoration: BoxDecoration(
        color: RDSColor.base,  // Unificado — elimina RDSColor.base hardcodeado
        border: Border(
          top: BorderSide(color: RDSColor.gold.withOpacity(0.20), width: 0.5)),
        boxShadow: RDSElevation.high()),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: items.asMap().entries.map((e) {
            final isActive    = e.key == currentIndex;
            final isFeria     = e.value.label == t('Feria', 'Festival');
            final activeColor = isFeria ? RDSColor.feriaRed : RDSColor.green;

            return GestureDetector(
              onTap: () => onTap(e.key),
              child: AnimatedContainer(
                duration: RDSDuration.fast,             // Duration(ms:200) → token
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isActive
                      ? activeColor.withOpacity(0.12)
                      : Colors.transparent,
                  borderRadius: RDSRadius.bMd),         // circular(12) → token
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedScale(
                      scale: isActive ? 1.15 : 1.0,
                      duration: RDSDuration.fast,
                      child: Icon(
                        e.value.icon,
                        size: 22,
                        color: isActive ? activeColor : RDSColor.textMuted,
                        shadows: isActive
                            ? [Shadow(color: activeColor.withOpacity(0.50), blurRadius: 8)]
                            : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      e.value.label,
                      style: RDSType.caption.copyWith(  // fontSize:9 → token caption (11)
                        color: isActive ? activeColor : RDSColor.textMuted,
                        fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// NavItem — modelo tipado para cada tab (público para uso en main_shell.dart)
class NavItem {
  final IconData icon;
  final String label;
  const NavItem({required this.icon, required this.label});
}
// ═══════════════════════════════════════════════════════════════════════════
//  SISTEMA DE BOTONES — Rutero Design System v1.0
//
//  Jerarquía de 3 niveles:
//  1. _RDSButtonPrimary   — CTA principal (Ingresar, Continuar, Explorar)
//  2. _RDSButtonSecondary — Acción alternativa (outline con borde visible)
//  3. _RDSButtonTertiary  — Acción de bajo peso (texto plano, sin fondo)
//
//  Más botones especializados:
//  _RDSButtonGoogle       — Login con Google
//  _RDSButtonIcon         — Ícono + label compacto (para filas de acciones)
//
//  ALIASES de compatibilidad al final — _GoldButton y _OutlineButton siguen
//  funcionando sin cambiar ninguna línea del código existente.
// ═══════════════════════════════════════════════════════════════════════════

