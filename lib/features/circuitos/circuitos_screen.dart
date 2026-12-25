// ignore_for_file: use_build_context_synchronously
// lib/features/circuitos/circuitos_screen.dart
// Bloque Circuitos / Pasaportes — extraído de main.dart Fase 6
// Clases públicas referenciadas desde main.dart:
//   PasaportesSection (antes _PasaportesSection)
//   PinQRScreen (antes _PinQRScreen)
//   PasaporteDetalleScreen, PasaporteParadaScreen

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart' show Gal;
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart' show getApplicationDocumentsDirectory;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../design_system_rutero.dart' show RDSColor, RDSElevation, RDSRadius, RDSType;
import '../../core/constants.dart'
    show t, RuteroAnalytics, kLang, kModoDemo, esAdmin, hashtagsPorContexto,
         kInsigniaPorRuta, kRuteroMapStyle;
import '../../core/navigation.dart' show RuteroNav;
import '../../core/dialogs.dart' show showRDSDialog, RDSDialogAction;
import '../../core/deep_link_manager.dart' show DeepLinkManager;
import '../../models/circuito.dart' show CircuitoFestival, ParadaCircuito, ModoValidacion;
import '../../models/nivel_pasaporte.dart' show NivelPasaporte;
import '../../services/auth_service.dart' show AuthService;
import '../../services/pasaportes_service.dart' show PasaportesService;
import '../../features/sushi/sushi_arcade_screen.dart'
    show ArcC, pxS, SushiArcadeScreen, SushiFighterDetalleScreen,
         SushiFighter, ScanlinesPainter, SushiSlider, SushiVotoBadge,
         SushiAdminParadaScreen;
import '../../core/shared_widgets.dart'
    show SectionHeader, LeafPatternPainter, VasoCerveza,
         QRScannerScreen, TriviaMuseoScreen, GestionEventoScreen;

//  _PinQRScreen — muestra el QR de un solo uso para canjear el pin físico
// ─────────────────────────────────────────────────────────────────────────────

class PinQRScreen extends StatefulWidget {
  final String nivelNombre;
  final String circuitoId;
  final String paradaId;        // opcional — bar donde se solicita el pin
  final Color colorAccent;
  final int totalBares;
  final int baresVisitados;
  const PinQRScreen({
    required this.nivelNombre,
    required this.circuitoId,
    required this.colorAccent,
    this.paradaId = '',
    this.totalBares = 10,
    this.baresVisitados = 0,
  });
  @override
  State<PinQRScreen> createState() => _PinQRScreenState();
}

class _PinQRScreenState extends State<PinQRScreen> {
  String? _tokenId;
  bool _cargando = true;
  bool _yaCanjeado = false;
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    _cargarToken();
    // Refresca el estado cada 10 s para detectar si el bartender ya escaneó
    _refresh = Timer.periodic(const Duration(seconds: 10), (_) => _verificarCanje());
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  Future<void> _cargarToken() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final tokenId = await PasaportesService.obtenerTokenPin(
      uid: uid,
      nivel: widget.nivelNombre,
      circuitoId: widget.circuitoId,
      paradaId: widget.paradaId,
      totalBares: widget.totalBares,
      baresVisitados: widget.baresVisitados,
    );
    if (!mounted) return;
    // tokenId == null puede ser "ya canjeado" O un error (permisos / red).
    // Solo se muestra "Pin entregado" si de verdad está canjeado.
    bool canjeado = false;
    if (tokenId == null) {
      try {
        final d = await FirebaseFirestore.instance
            .collection('usuarios').doc(uid)
            .collection('pines_rock').doc(widget.nivelNombre)
            .get();
        canjeado = d.exists && d.data()?['canjeado'] == true;
      } catch (_) {
        canjeado = false;
      }
    }
    if (!mounted) return;
    setState(() {
      _cargando = false;
      _tokenId = tokenId;
      _yaCanjeado = canjeado;
    });
  }

  Future<void> _verificarCanje() async {
    if (_tokenId == null || _yaCanjeado) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('tokens_pines').doc(_tokenId!)
          .get();
      if (!mounted) return;
      if (doc.exists && doc.data()?['canjeado'] == true) {
        setState(() => _yaCanjeado = true);
        _refresh?.cancel();
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final info = PasaportesService.infoPines[widget.nivelNombre]!;
    return Scaffold(
      backgroundColor: RDSColor.base,
      appBar: AppBar(
        backgroundColor: RDSColor.base,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context)),
        title: Text('Pin ${info['pin']}',
          style: const TextStyle(color: Colors.white, fontSize: 16,
            fontWeight: FontWeight.w700)),
        centerTitle: true),
      body: SafeArea(
        child: Center(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: RDSColor.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: widget.colorAccent.withOpacity(0.4), width: 1.5)),
              child: Column(children: [
                Text(info['emoji']!, style: const TextStyle(fontSize: 56)),
                const SizedBox(height: 8),
                Text(info['pin']!,
                  style: TextStyle(color: widget.colorAccent,
                    fontSize: 22, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(widget.nivelNombre,
                  style: const TextStyle(color: RDSColor.textMuted, fontSize: 13)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: widget.colorAccent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20)),
                  child: Text(info['desc']!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: widget.colorAccent, fontSize: 11,
                      fontWeight: FontWeight.w600))),
              ])),
            const SizedBox(height: 28),

            if (_cargando) ...[
              CircularProgressIndicator(color: widget.colorAccent),
              const SizedBox(height: 16),
              Text(t('Generando tu código QR...', 'Generating your QR code...'),
                style: TextStyle(color: RDSColor.textMuted, fontSize: 13)),
            ] else if (_yaCanjeado) ...[
              // ── Estado: pin ya canjeado ──
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: RDSColor.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: RDSColor.green.withOpacity(0.5), width: 1.5)),
                child: Column(children: [
                  const Text('✅', style: TextStyle(fontSize: 56)),
                  const SizedBox(height: 12),
                  Text(t('¡Pin entregado!', 'Pin delivered!'),
                    style: TextStyle(color: RDSColor.green, fontSize: 20,
                      fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text(t('Tu ${info['pin']} ya fue canjeado.\n¡Lúcelo con orgullo 🤘!', 'Your ${info['pin']} has been redeemed.\nWear it with pride 🤘!'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: RDSColor.textMuted,
                      fontSize: 13, height: 1.5)),
                ])),
            ] else if (_tokenId != null) ...[
              // ── QR activo ──
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: widget.colorAccent.withOpacity(0.3),
                      blurRadius: 24, spreadRadius: 2)
                  ]),
                child: QrImageView(
                  // URL completa → bartender escanea → abre validar-pin.html (página dedicada)
                  data: 'https://rutero-mde.web.app/validar-pin.html'
                      '?token=${Uri.encodeComponent(_tokenId!)}'
                      '&nivel=${Uri.encodeComponent(widget.nivelNombre)}'
                      '&bar=${Uri.encodeComponent(widget.circuitoId)}',
                  version: QrVersions.auto,
                  size: 220,
                  backgroundColor: Colors.white,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Colors.black),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Colors.black))),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: RDSColor.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12)),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.info_outline_rounded,
                    color: widget.colorAccent, size: 16),
                  const SizedBox(width: 8),
                  Flexible(child: Text(
                    t('Muestra este QR al bartender para recibir tu pin físico.\n'
                    'Válido por 24 horas · Uso único',
                    'Show this QR to the bartender to receive your physical pin.\n'
                    'Valid for 24 hours · Single use'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: RDSColor.textMuted,
                      fontSize: 11, height: 1.5))),
                ])),
              const SizedBox(height: 12),
              // ID corto para referencia visual
              Text('${t('Código', 'Code')}: ${_tokenId!.substring(0, 8).toUpperCase()}',
                style: const TextStyle(color: RDSColor.textMuted,
                  fontSize: 10, letterSpacing: 1.5)),
            ] else ...[
              // Error o pin ya canjeado antes de cargar
              const Icon(Icons.warning_amber_rounded,
                color: RDSColor.textMuted, size: 48),
              const SizedBox(height: 12),
              Text(t('No se pudo generar el QR', 'Could not generate the QR'),
                style: TextStyle(color: RDSColor.textMuted, fontSize: 14)),
              const SizedBox(height: 6),
              Text(t('Revisa tu conexión e inténtalo de nuevo.', 'Check your connection and try again.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: RDSColor.textMuted.withOpacity(0.7), fontSize: 12)),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () {
                  setState(() { _cargando = true; _tokenId = null; _yaCanjeado = false; });
                  _cargarToken();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: widget.colorAccent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: widget.colorAccent)),
                  child: Text(t('Reintentar', 'Retry'),
                    style: TextStyle(color: widget.colorAccent,
                      fontSize: 13, fontWeight: FontWeight.w700)))),
            ],
            const SizedBox(height: 32),
          ])))));
  }
}

// ── Sección inline en HomeBody ─────────────────────────────────────────────────

class PasaportesSection extends StatefulWidget {
  final String ciudadDetectada;
  const PasaportesSection({required this.ciudadDetectada});
  @override
  State<PasaportesSection> createState() => _PasaportesSectionState();
}

class _PasaportesSectionState extends State<PasaportesSection> {
  List<CircuitoFestival>? _circuitos;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final data = await PasaportesService.obtenerPorCiudad(widget.ciudadDetectada);
    if (mounted) setState(() { _circuitos = data; _cargando = false; });
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(
          color: RDSColor.gold, strokeWidth: 2)));
    }
    // Excluir circuitos marcados como prospecto (aún no vigentes públicamente)
    final visibles = _circuitos?.where((c) => !c.esProspecto).toList() ?? [];
    final activos = visibles.where((c) => c.esActivo).toList();
    final proximos = visibles.where((c) => c.esProximo).toList();
    // Ocultos (visible: false): solo el admin los ve para seguir trabajando en ellos
    final ocultos = esAdmin
        ? (_circuitos?.where((c) => c.esProspecto).toList() ?? <CircuitoFestival>[])
        : <CircuitoFestival>[];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(
        titulo: t('🗂️ PASAPORTES', '🗂️ PASSPORTS'),
        subtitulo: kLang == 'en'
          ? '${activos.length} active · ${proximos.length} upcoming in ${widget.ciudadDetectada}'
          : '${activos.length} activo${activos.length == 1 ? '' : 's'} · '
            '${proximos.length} próximo${proximos.length == 1 ? '' : 's'} '
            'en ${widget.ciudadDetectada}'),
      const SizedBox(height: 12),
      if (visibles.isEmpty && ocultos.isEmpty)
        _PasaportesEmpty(ciudad: widget.ciudadDetectada)
      else ...[
        if (activos.isNotEmpty) ...[
          _PasSubLabel(t('🟢 ACTIVOS AHORA', '🟢 ACTIVE NOW')),
          ...activos.map((c) => _CircuitoCardGrande(circuito: c)),
          const SizedBox(height: 4),
        ],
        if (proximos.isNotEmpty) ...[
          _PasSubLabel(t('🔜 PRÓXIMOS', '🔜 UPCOMING')),
          ...proximos.map((c) => _CircuitoCardChico(circuito: c)),
        ],
      ],
      if (ocultos.isNotEmpty) ...[
        const SizedBox(height: 12),
        _PasSubLabel(t('🔒 OCULTOS · SOLO TÚ LOS VES (ADMIN)', '🔒 HIDDEN · ONLY YOU SEE THESE (ADMIN)')),
        ...ocultos.map((c) => _CircuitoCardGrande(circuito: c)),
      ],
      const SizedBox(height: 8),
    ]);
  }
}

Widget _PasSubLabel(String texto) => Padding(
  padding: const EdgeInsets.only(bottom: 8, left: 2),
  child: Text(texto,
    style: const TextStyle(
      color: RDSColor.gold, fontSize: 11,
      fontWeight: FontWeight.w800, letterSpacing: 1.3)));

// ── Card grande — circuito activo ──────────────────────────────────────────────

class _CircuitoCardGrande extends StatelessWidget {
  final CircuitoFestival circuito;
  const _CircuitoCardGrande({required this.circuito});

  String _labelTipo(String tipo) {
    switch (tipo) {
      case 'gastronomico': return t('🍽️ Gastronómico', '🍽️ Gastronomic');
      case 'cultural':     return t('🎭 Cultural',      '🎭 Cultural');
      case 'artistico':    return t('🎨 Artístico',     '🎨 Artistic');
      case 'musico':             return t('🎸 Rock & Bar',         '🎸 Rock & Bar');
      case 'cerveza_artesanal': return t('🍺 Craft Beer',          '🍺 Craft Beer');
      case 'novena':             return t('🕯️ Navideño',            '🕯️ Christmas');
      default:             return t('✨ Mixto',          '✨ Mixed');
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final c = circuito;
    // ── Sushi: card con skin arcade ──────────────────────────────────────────
    if (c.esSushi) {
      return GestureDetector(
        onTap: () => RuteroNav.push(context, PasaporteDetalleScreen(circuito: c)),
        child: Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ArcC.red.withOpacity(0.7), width: 1.5),
            boxShadow: [
              BoxShadow(color: ArcC.red.withOpacity(0.25),
                blurRadius: 18, spreadRadius: 1, offset: const Offset(0, 4)),
              BoxShadow(color: Colors.black.withOpacity(0.6),
                blurRadius: 10, offset: const Offset(0, 4)),
            ]),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // ── Hero arcade ──────────────────────────────────────────────
              Container(
                height: 182,
                color: ArcC.bg,
                child: Stack(children: [
                  // Imagen hardcodeada del torneo (asset local)
                  Positioned.fill(child: Image.asset(
                    'assets/images/rutas/batalla_de_sushi_arcade.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Image.asset(
                      'assets/images/rutas/batalla_de_sushi_arcade.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(color: ArcC.bg)))),
                  // Overlay scanlines estilo arcade
                  Positioned.fill(child: IgnorePointer(child: CustomPaint(
                    painter: ScanlinesPainter()))),
                  // Overlay degradado sutil solo en bordes (preserva la imagen)
                  Positioned.fill(child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter, end: Alignment.bottomCenter,
                        colors: [
                          ArcC.bg.withOpacity(0.25),
                          ArcC.bg.withOpacity(0.55),
                        ])))),
                  // Badge ACTIVO (estilo pixel)
                  Positioned(top: 12, left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: ArcC.red.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: ArcC.red)),
                      child: Text(t('▶ ACTIVO', '▶ ACTIVE'),
                        style: pxS(5, Colors.white)))),
                  // Badge tipo — estilo arcade
                  Positioned(top: 12, right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: ArcC.bg2.withOpacity(0.80),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: ArcC.gold.withOpacity(0.6))),
                      child: Text(t('⚔ BATALLA', '⚔ BATTLE'),
                        style: pxS(5, ArcC.gold)))),
                  // Número de restaurantes — esquina inferior izquierda
                  Positioned(bottom: 10, left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: ArcC.bg2.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: ArcC.red.withOpacity(0.5))),
                      child: Text('${c.paradasTotal} ${t('restaurantes', 'restaurants')}',
                        style: pxS(5, ArcC.red)))),
                  // Ciudad — esquina inferior derecha
                  Positioned(bottom: 10, right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: ArcC.bg2.withOpacity(0.75),
                        borderRadius: BorderRadius.circular(4)),
                      child: Text(c.ciudad,
                        style: pxS(5, ArcC.fg2)))),
                ])),
              // ── Línea arcade rojo→dorado→rojo ────────────────────────────
              Container(height: 2,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [ArcC.red, ArcC.gold, ArcC.red]))),
              // ── Cuerpo ───────────────────────────────────────────────────
              Container(
                color: ArcC.bg2,
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // Info row
                  Row(children: [
                    Icon(Icons.place_rounded, size: 13, color: ArcC.fg2),
                    const SizedBox(width: 4),
                    Text('${c.paradasTotal} ${t('restaurantes', 'restaurants')}',
                      style: TextStyle(color: ArcC.fg2, fontSize: 11)),
                    const SizedBox(width: 10),
                    Icon(Icons.calendar_today_rounded, size: 12, color: ArcC.fg2),
                    const SizedBox(width: 4),
                    Flexible(child: Text(c.etiquetaFecha,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: ArcC.fg2, fontSize: 11))),
                  ]),
                  const SizedBox(height: 10),
                  if (uid != null)
                    FutureBuilder<Map<String, bool>>(
                      future: PasaportesService.progresoCircuito(uid, c.id),
                      builder: (ctx, snap) {
                        final visitadas = snap.data?.length ?? 0;
                        final pct = c.paradasTotal > 0 ? visitadas / c.paradasTotal : 0.0;
                        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          // Barra de progreso arcade
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: pct,
                              backgroundColor: ArcC.panel,
                              color: ArcC.red,
                              minHeight: 4)),
                          const SizedBox(height: 5),
                          Text(t('$visitadas / ${c.paradasTotal} restaurantes visitados',
                              '$visitadas / ${c.paradasTotal} restaurants visited'),
                            style: TextStyle(color: ArcC.fg3, fontSize: 10)),
                          const SizedBox(height: 10),
                          // Accesos rápidos — colores arcade
                          Row(children: [
                            _BotonAccesoRapido(
                              icon: Icons.map_rounded,
                              label: t('Mapa', 'Map'),
                              color: ArcC.cyan,
                              onTap: () => RuteroNav.push(context,
                                _MapaPasaporteScreen(circuito: c, progreso: snap.data ?? {})),
                            ),
                            const SizedBox(width: 6),
                            _BotonAccesoRapido(
                              icon: Icons.leaderboard_rounded,
                              label: t('Ranking', 'Ranking'),
                              color: ArcC.gold,
                              onTap: () => RuteroNav.push(context,
                                _RankingPasaporteScreen(circuito: c)),
                            ),
                          ]),
                        ]);
                      }),
                  const SizedBox(height: 10),
                  Text('${c.premioEmoji} ${c.premioTexto}',
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: ArcC.fg, fontSize: 11,
                      fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  // Botón principal arcade
                  SizedBox(
                    width: double.infinity,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: ArcC.red,
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: [BoxShadow(
                          color: ArcC.red.withOpacity(0.4),
                          blurRadius: 8, offset: const Offset(0, 3))]),
                      child: Text(t('▶ ENTRAR AL TORNEO', '▶ ENTER TOURNAMENT'),
                        textAlign: TextAlign.center,
                        style: pxS(6.5, Colors.white)))),
                ])),
            ]))));
    }

    // ── GoRock / genérico ─────────────────────────────────────────────────────
    return GestureDetector(
      onTap: () => RuteroNav.push(context, PasaporteDetalleScreen(circuito: c)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          // Rock: borde dorado más pronunciado; otros: borde sutil
          border: Border.all(
            color: c.tipo == 'musico'
                ? RDSColor.gold.withOpacity(0.55)
                : c.esCerveza
                    ? const Color(0xFFD4860A).withOpacity(0.60)
                    : RDSColor.gold.withOpacity(0.2)),
          boxShadow: [BoxShadow(
            color: c.tipo == 'musico' || c.esCerveza
                ? Colors.black.withOpacity(0.5)
                : Colors.black.withOpacity(0.35),
            blurRadius: 14, offset: const Offset(0, 5))]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Hero
            Container(
              height: (c.tipo == 'musico' || c.esCerveza) ? 170 : 156,
              decoration: BoxDecoration(
                color: c.tipo == 'musico' ? const Color(0xFF0A0A0A)
                     : c.esCerveza       ? const Color(0xFF0D0700) : null,
                gradient: (c.tipo != 'musico' && !c.esCerveza) ? LinearGradient(
                  colors: [c.colorGradienteA, c.colorGradienteB],
                  begin: Alignment.topLeft, end: Alignment.bottomRight) : null),
              child: Stack(children: [
                // Imagen de fondo si existe, si no patrón decorativo
                if (c.imagenAsset.isNotEmpty)
                  Positioned.fill(child: c.imagenAsset.startsWith('http')
                    ? Image(image: CachedNetworkImageProvider(c.imagenAsset), fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) {
                          debugPrint('❌ imagenAsset network falla: "${c.imagenAsset}" — $err');
                          return CustomPaint(painter: LeafPatternPainter());
                        })
                    : Image.asset(c.imagenAsset, fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) {
                          debugPrint('❌ imagenAsset falla: "${c.imagenAsset}" — $err');
                          return CustomPaint(painter: LeafPatternPainter());
                        }))
                else
                  Positioned.fill(child: CustomPaint(painter: LeafPatternPainter())),
                // Rock/Cerveza: overlay más oscuro para look nocturno
                Positioned.fill(child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: c.tipo == 'musico'
                          ? [Colors.black.withOpacity(0.45), Colors.black.withOpacity(0.80)]
                          : c.esCerveza
                              ? [const Color(0xFF3D1C00).withOpacity(0.50), Colors.black.withOpacity(0.82)]
                              : [Colors.black.withOpacity(0.35), Colors.black.withOpacity(0.65)])))),
                // Badge ACTIVO
                Positioned(top: 12, left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: RDSColor.green.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20)),
                    child: Text(t('● ACTIVO', '● ACTIVE'),
                      style: const TextStyle(color: Colors.white, fontSize: 10,
                        fontWeight: FontWeight.w800, letterSpacing: 1)))),
                // Badge de tipo — Rock/Cerveza tienen badge especial
                Positioned(top: 12, right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: c.tipo == 'musico'
                          ? RDSColor.gold.withOpacity(0.18)
                          : c.esCerveza
                              ? const Color(0xFFD4860A).withOpacity(0.20)
                              : Colors.black.withOpacity(0.45),
                      borderRadius: BorderRadius.circular(12),
                      border: c.tipo == 'musico'
                          ? Border.all(color: RDSColor.gold.withOpacity(0.55))
                          : c.esCerveza
                              ? Border.all(color: const Color(0xFFD4860A).withOpacity(0.70))
                              : null),
                    child: Text(_labelTipo(c.tipo),
                      style: TextStyle(
                        color: c.tipo == 'musico'
                            ? RDSColor.gold
                            : c.esCerveza
                                ? const Color(0xFFFFB347)
                                : Colors.white70,
                        fontSize: 10, fontWeight: FontWeight.w700,
                        fontFamily: (c.tipo == 'musico' || c.esCerveza) ? 'SpaceGrotesk' : null)))),
                // Título — solo para circuitos sin imagen propia
                if (c.imagenAsset.isEmpty)
                  Center(child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(kLang == 'en' && c.nombreEN.isNotEmpty ? c.nombreEN : c.nombre,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: (c.tipo == 'musico' || c.esCerveza) ? 22 : 18,
                        fontWeight: FontWeight.w900,
                        fontFamily: (c.tipo == 'musico' || c.esCerveza) ? 'SpaceGrotesk' : null,
                        letterSpacing: (c.tipo == 'musico' || c.esCerveza) ? -0.5 : 0,
                        shadows: const [Shadow(color: Colors.black54, blurRadius: 8)])))),
                // Rock/Cerveza: número de paradas en esquina inferior izquierda
                if (c.tipo == 'musico' || c.esCerveza)
                  Positioned(bottom: 10, left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: c.esCerveza
                              ? const Color(0xFFD4860A).withOpacity(0.50)
                              : RDSColor.gold.withOpacity(0.35))),
                      child: Text(
                        c.esCerveza
                            ? '${c.paradasTotal} ${t('cervecerías', 'breweries')}'
                            : '${c.paradasTotal} ${t('bares', 'bars')}',
                        style: TextStyle(
                          color: c.esCerveza ? const Color(0xFFFFB347) : RDSColor.gold,
                          fontSize: 10, fontWeight: FontWeight.w700,
                          fontFamily: 'SpaceGrotesk')))),
              ])),
            // Cuerpo
            Container(
              color: c.tipo == 'musico' ? const Color(0xFF111410)
                   : c.esCerveza       ? const Color(0xFF100800)
                   : RDSColor.card,
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.place_rounded, size: 13, color: RDSColor.textMuted),
                  const SizedBox(width: 4),
                  Text('${c.paradasTotal} ${c.tipo == 'musico' ? t('bares', 'bars') : c.esCerveza ? t('cervecerías', 'breweries') : t('paradas', 'stops')}',
                    style: const TextStyle(color: RDSColor.textMuted, fontSize: 12)),
                  const SizedBox(width: 10),
                  Icon(Icons.calendar_today_rounded, size: 12, color: RDSColor.textMuted),
                  const SizedBox(width: 4),
                  Flexible(child: Text(c.etiquetaFecha,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: RDSColor.textMuted, fontSize: 12))),
                  const SizedBox(width: 8),
                  Text(c.ciudad,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: RDSColor.gold, fontSize: 11,
                      fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 10),
                if (uid != null)
                  FutureBuilder<Map<String, bool>>(
                    future: PasaportesService.progresoCircuito(uid, c.id),
                    builder: (ctx, snap) {
                      final visitadas = snap.data?.length ?? 0;
                      final pct = c.paradasTotal > 0 ? visitadas / c.paradasTotal : 0.0;
                      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct,
                            backgroundColor: RDSColor.surface,
                            // Rock: acento del circuito (rojo); otros: dorado
                            color: (c.tipo == 'musico' || c.esCerveza) ? c.colorGradienteA : RDSColor.gold,
                            minHeight: 5)),
                        const SizedBox(height: 5),
                        Text(c.tipo == 'musico'
                            ? t('$visitadas / ${c.paradasTotal} bares visitados',
                                '$visitadas / ${c.paradasTotal} bars visited')
                            : c.esCerveza
                                ? t('$visitadas / ${c.paradasTotal} cervecerías visitadas',
                                    '$visitadas / ${c.paradasTotal} breweries visited')
                                : t('$visitadas / ${c.paradasTotal} paradas visitadas',
                                    '$visitadas / ${c.paradasTotal} stops visited'),
                          style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
                        const SizedBox(height: 10),
                        // ── Accesos rápidos ────────────────────────────────
                        Row(children: [
                          _BotonAccesoRapido(
                            icon: Icons.map_rounded,
                            label: t('Mapa', 'Map'),
                            color: const Color(0xFF5BAD6F),
                            onTap: () => RuteroNav.push(context,
                              _MapaPasaporteScreen(circuito: c, progreso: snap.data ?? {})),
                          ),
                          const SizedBox(width: 6),
                          _BotonAccesoRapido(
                            icon: Icons.leaderboard_rounded,
                            label: t('Clasificación', 'Ranking'),
                            // Sushi: usar dorado para máximo contraste sobre fondo oscuro arcade
                            color: c.esSushi ? RDSColor.gold : c.colorGradienteA,
                            onTap: () => RuteroNav.push(context,
                              _RankingPasaporteScreen(circuito: c)),
                          ),
                        ]),
                      ]);
                    }),
                const SizedBox(height: 10),
                Text('${c.premioEmoji} ${c.premioTexto}',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12,
                    fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                // Botón principal — Rock: rojo rock con texto blanco SpaceGrotesk
                SizedBox(
                  width: double.infinity,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: c.tipo == 'musico'
                          ? c.colorGradienteA
                          : c.esCerveza
                              ? const Color(0xFFD4860A)
                              : RDSColor.gold,
                      borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      t('Ver pasaporte →', 'View passport →'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: (c.tipo == 'musico' || c.esCerveza) ? Colors.white : Colors.black,
                        fontSize: 12, fontWeight: FontWeight.w800,
                        fontFamily: (c.tipo == 'musico' || c.esCerveza) ? 'SpaceGrotesk' : null)))),
              ])),
          ]))));
  }
}

// ── Botón acceso rápido (Mapa / Ranking) ─────────────────────────────────────

class _BotonAccesoRapido extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _BotonAccesoRapido({
    required this.icon, required this.label,
    required this.color, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: RDSColor.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.25))),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
            Text(label,
              style: TextStyle(color: color, fontSize: 11,
                fontWeight: FontWeight.w700)),
          ]))));
  }
}

// ── Card chica — próximos ──────────────────────────────────────────────────────

class _CircuitoCardChico extends StatelessWidget {
  final CircuitoFestival circuito;
  const _CircuitoCardChico({required this.circuito});

  @override
  Widget build(BuildContext context) {
    final c = circuito;
    return GestureDetector(
      onTap: () => RuteroNav.push(context, PasaporteDetalleScreen(circuito: c)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: c.tipo == 'musico' ? const Color(0xFF131510) : RDSColor.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: c.tipo == 'musico'
                ? c.colorGradienteA.withOpacity(0.22)
                : RDSColor.card.withOpacity(0.4))),
        child: Row(children: [
          Container(
            width: 5, height: 70,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [c.colorGradienteA, c.colorGradienteB],
                begin: Alignment.topCenter, end: Alignment.bottomCenter),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(14),
                bottomLeft: Radius.circular(14)))),
          const SizedBox(width: 12),
          Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(kLang == 'en' && c.nombreEN.isNotEmpty ? c.nombreEN : c.nombre,
                style: TextStyle(
                  color: RDSColor.textPrimary, fontSize: 13,
                  fontWeight: FontWeight.w700,
                  fontFamily: (c.tipo == 'musico' || c.esCerveza) ? 'SpaceGrotesk' : null),
                maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 3),
              Text(
                c.tipo == 'musico'
                    ? '${c.paradasTotal} ${t('bares', 'bars')} · ${c.ciudad}'
                    : c.esCerveza
                        ? '${c.paradasTotal} ${t('cervecerías', 'breweries')} · ${c.ciudad}'
                        : '${c.paradasTotal} ${t('paradas', 'stops')} · ${c.ciudad}',
                style: TextStyle(
                  color: (c.tipo == 'musico' || c.esCerveza)
                      ? c.colorGradienteA.withOpacity(0.7)
                      : RDSColor.textMuted,
                  fontSize: 11)),
            ]))),
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: (c.tipo == 'musico' || c.esCerveza)
                  ? c.colorGradienteA.withOpacity(0.12)
                  : RDSColor.surface,
              borderRadius: BorderRadius.circular(12),
              border: (c.tipo == 'musico' || c.esCerveza)
                  ? Border.all(color: c.colorGradienteA.withOpacity(0.3))
                  : null),
            child: Text(c.etiquetaFecha,
              style: TextStyle(
                color: (c.tipo == 'musico' || c.esCerveza) ? c.colorGradienteA : RDSColor.gold,
                fontSize: 10, fontWeight: FontWeight.w700,
                fontFamily: (c.tipo == 'musico' || c.esCerveza) ? 'SpaceGrotesk' : null))),
        ])));
  }
}

// ── Empty state ────────────────────────────────────────────────────────────────

class _PasaportesEmpty extends StatelessWidget {
  final String ciudad;
  const _PasaportesEmpty({required this.ciudad});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 20, bottom: 20),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: RDSColor.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RDSColor.gold.withOpacity(0.15))),
      child: Column(children: [
        const Text('🗂️', style: TextStyle(fontSize: 48)),
        const SizedBox(height: 12),
        Text(t('Próximamente en $ciudad', 'Coming soon to $ciudad'),
          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 15,
            fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(t('Los primeros pasaportes temáticos están en camino.',
          'The first themed passports are on their way.'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: RDSColor.textMuted, fontSize: 13)),
      ]));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────
//  NivelPasaporte — lógica de niveles por museos visitados
// ─────────────────────────────────────────────────────────────────────────────


// (NivelPasaporte → NivelPasaporte en lib/models/nivel_pasaporte.dart)


//  _RankingPasaporteScreen
// ─────────────────────────────────────────────────────────────────────────────

class _RankingPasaporteScreen extends StatefulWidget {
  final CircuitoFestival circuito;
  const _RankingPasaporteScreen({required this.circuito});
  @override
  State<_RankingPasaporteScreen> createState() => _RankingPasaporteScreenState();
}

class _RankingPasaporteScreenState extends State<_RankingPasaporteScreen> {
  List<Map<String, dynamic>> _ranking = [];
  List<NivelPasaporte> _nivelesRock = NivelPasaporte.nivelesRock;
  // Para Sushi: ranking de fighters (platos)
  List<SushiFighter> _fightersRanking = [];
  bool _cargando = true;
  String? _uidActual;
  // Posición real del usuario (aunque esté fuera del top 20). null = no disponible.
  Map<String, dynamic>? _miPos;

  @override
  void initState() {
    super.initState();
    _uidActual = FirebaseAuth.instance.currentUser?.uid;
    unawaited(RuteroAnalytics.pantallaVista('ranking_${widget.circuito.id}'));
    _cargar();
  }

  Future<void> _cargar() async {
    // ── Sushi: cargar fighters desde Firestore (o demo) ───────────────────────
    if (widget.circuito.esSushi) {
      List<SushiFighter> fighters;
      try {
        final snap = await FirebaseFirestore.instance
            .collection('circuitos_festivales').doc(widget.circuito.id)
            .collection('paradas').orderBy('powerScore', descending: true)
            .get();
        final list = snap.docs
            .map((d) => SushiFighter.fromFirestore(d.id, d.data()))
            .toList();
        fighters = list.isNotEmpty ? SushiFighter.agruparPorMarca(list) : SushiFighter.demo;
      } catch (_) {
        fighters = SushiFighter.demo;
      }
      if (!mounted) return;
      setState(() { _fightersRanking = fighters; _cargando = false; });
      return;
    }
    // ── Otros circuitos: ranking de usuarios ──────────────────────────────────
    try {
      final results = await Future.wait([
        PasaportesService.rankingCircuito(widget.circuito.id),
        if (widget.circuito.tipo == 'musico')
          PasaportesService.obtenerNivelesRock(),
      ]);
      Map<String, dynamic>? miPos;
      if (_uidActual != null) {
        miPos = await PasaportesService
            .miPosicionRanking(widget.circuito.id, _uidActual!)
            .timeout(const Duration(seconds: 8), onTimeout: () => null);
      }
      if (!mounted) return;
      setState(() {
        _miPos = miPos;
        _ranking = results[0] as List<Map<String, dynamic>>;
        if (widget.circuito.tipo == 'musico' && results.length > 1) {
          _nivelesRock = results[1] as List<NivelPasaporte>;
        }
        _cargando = false;
      });
    } catch (e) {
      debugPrint('⚠️ _RankingPasaporteScreen._cargar error: $e');
      if (mounted) setState(() { _ranking = []; _cargando = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.circuito;
    // Acento del circuito — viene de Firestore (gradienteHero[0])
    final Color acento = c.colorGradienteA;

    // ── Sushi: render especial de ranking de fighters ─────────────────────────
    if (c.esSushi) {
      return Scaffold(
        backgroundColor: ArcC.bg,
        body: Stack(children: [
          Positioned.fill(child: IgnorePointer(child: CustomPaint(
            painter: ScanlinesPainter()))),
          SafeArea(child: Column(children: [
            // AppBar arcade
            Container(
              color: ArcC.bg2,
              padding: const EdgeInsets.fromLTRB(50, 10, 14, 10),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('⚔ POWER RANKING', style: pxS(8, ArcC.gold)),
                  Text(t('BATALLA DE SUSHI MDE 2027', 'SUSHI BATTLE MDE 2027'), style: pxS(5, ArcC.red)),
                ])),
                Text('${_fightersRanking.length} ${t('LUCHADORES', 'FIGHTERS')}',
                  style: pxS(5, ArcC.fg3)),
              ])),
            Container(height: 3,
              decoration: const BoxDecoration(gradient: LinearGradient(
                colors: [ArcC.red, ArcC.gold, ArcC.red]))),
            // Lista
            if (_cargando)
              const Expanded(child: Center(child: CircularProgressIndicator(
                color: ArcC.gold, strokeWidth: 2)))
            else
              Expanded(child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 80, top: 8),
                itemCount: _fightersRanking.length,
                itemBuilder: (context, i) {
                  final f = _fightersRanking[i];
                  final pos = i + 1;
                  final medalla = pos == 1 ? '🥇' : pos == 2 ? '🥈' : pos == 3 ? '🥉' : '#$pos';
                  final Color borderColor = pos == 1 ? ArcC.gold
                      : pos <= 3 ? ArcC.red.withOpacity(0.5)
                      : ArcC.fg3.withOpacity(0.15);
                  return GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => SushiFighterDetalleScreen(
                        fighter: f, rank: pos, circuito: widget.circuito))),
                    child: Container(
                      margin: EdgeInsets.fromLTRB(12, i == 0 ? 8 : 4, 12, 0),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: pos == 1 ? ArcC.gold.withOpacity(0.07) : ArcC.panel,
                        border: Border.all(color: borderColor, width: pos == 1 ? 1.5 : 1)),
                      child: Row(children: [
                        // Posición / medalla
                        SizedBox(width: 36,
                          child: Text(medalla,
                            style: TextStyle(
                              fontSize: pos <= 3 ? 20 : 13,
                              color: ArcC.gold,
                              decoration: TextDecoration.none,
                              fontWeight: FontWeight.w700))),
                        // Emoji
                        Text(f.emoji, style: const TextStyle(fontSize: 28)),
                        const SizedBox(width: 10),
                        // Info
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(f.nombre, style: pxS(5.5, ArcC.fg),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('${f.restaurante} · ${f.barrio}',
                            style: pxS(4.5, ArcC.fg2),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                          if (f.subiendo)
                            Text('▲ SUBIENDO', style: pxS(4, ArcC.cyan)),
                        ])),
                        // Score y votos
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text(f.powerScore.toStringAsFixed(1),
                            style: pxS(10, ArcC.gold)),
                          Text('${f.votos}v', style: pxS(4.5, ArcC.fg3)),
                        ]),
                        const SizedBox(width: 6),
                        const Icon(Icons.chevron_right_rounded,
                          color: ArcC.fg3, size: 16),
                      ])));
                })),
          ])),
          // Botón volver
          Positioned(
            top: MediaQuery.of(context).padding.top + 4, left: 8,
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
    // ── Fin bloque Sushi ──────────────────────────────────────────────────────

    return Scaffold(
      backgroundColor: const Color(0xFF0D110C),
      body: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: const Color(0xFF0D110C),
          leading: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white10, borderRadius: BorderRadius.circular(20)),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 16))),
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Ranking', style: TextStyle(
              color: acento, fontSize: 18,
              fontWeight: FontWeight.w900, letterSpacing: 0.5,
              fontFamily: c.tipo == 'musico' ? 'SpaceGrotesk' : null)),
            Text(c.nombre, style: TextStyle(
              color: Colors.white54, fontSize: 11,
              fontFamily: c.tipo == 'musico' ? 'SpaceGrotesk' : null)),
          ]),
        ),
        SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(children: [
            const Icon(Icons.info_outline_rounded, color: Colors.white30, size: 13),
            const SizedBox(width: 6),
            Expanded(child: Text(
              t('Explorador con más puntos = check-ins + trivias correctas', 'Explorer with the most points = check-ins + correct trivia'),
              style: TextStyle(color: Colors.white38, fontSize: 11))),
          ]))),
        // ── Card "Tu posición en el ranking" ─────────────────────────────────
        if (!_cargando && _uidActual != null)
          Builder(builder: (_) {
            final idx = _ranking.indexWhere((e) => e['uid'] == _uidActual);
            // Posición real calculada con conteos: sirve aunque esté fuera del top 20
            final mp = _miPos;
            if (mp != null) {
              final int pos = mp['posicion'] as int;
              final int mios = mp['puntos'] as int;
              int? ptsTop20;
              if (pos > 20 && _ranking.length >= 20) {
                final p20 = (_ranking.last['puntosTotal'] as int?) ?? 0;
                ptsTop20 = (p20 - mios + 1).clamp(1, 1 << 30);
              }
              return SliverToBoxAdapter(child: _RankingMotivacionCard(
                acento: acento,
                circuito: c,
                posicion: pos,
                ptsActuales: mios,
                ptsSiguiente: mp['ptsSiguiente'] as int?,
                total: mp['total'] as int?,
                ptsParaTop20: ptsTop20));
            }
            if (idx < 0) {
              // Usuario no está en el ranking — motivar a entrar
              return SliverToBoxAdapter(child: _RankingMotivacionCard(
                acento: acento,
                circuito: c,
                posicion: null,
                ptsActuales: 0,
                ptsSiguiente: null));
            }
            final int ptsActuales = _ranking[idx]['puntosTotal'] ?? 0;
            final int? ptsSiguiente = idx > 0
                ? (_ranking[idx - 1]['puntosTotal'] ?? 0) as int
                : null; // ya está en el top
            return SliverToBoxAdapter(child: _RankingMotivacionCard(
              acento: acento,
              circuito: c,
              posicion: idx + 1,
              ptsActuales: ptsActuales,
              ptsSiguiente: ptsSiguiente));
          }),
        if (_cargando)
          SliverFillRemaining(child: Center(child: CircularProgressIndicator(
            color: acento, strokeWidth: 2)))
        else if (_ranking.isEmpty)
          SliverFillRemaining(child: Center(child: Column(
            mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(widget.circuito.tipo == 'musico' ? '🎸' : '🏛️',
                style: const TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text(t('Sé el primero en explorar', 'Be the first to explore'),
                style: TextStyle(color: Colors.white70, fontSize: 15,
                  fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(widget.circuito.tipo == 'musico'
                  ? t('Visita bares y acumula puntos', 'Visit bars and earn points')
                  : t('Visita museos y acumula puntos', 'Visit museums and earn points'),
                style: const TextStyle(color: Colors.white38, fontSize: 12)),
            ])))
        else
          SliverList(delegate: SliverChildBuilderDelegate(
            (context, i) {
              final entry = _ranking[i];
              final pos = i + 1;
              final esYo = entry['uid'] == _uidActual;
              final String nombre = entry['nombre'] ?? 'Rutero';
              final int pts = entry['puntosTotal'] ?? 0;
              final String foto = entry['foto'] ?? '';
              final String medalla = pos == 1 ? '🥇' : pos == 2 ? '🥈' : pos == 3 ? '🥉' : '';
              return Container(
                margin: EdgeInsets.fromLTRB(16, i == 0 ? 16 : 6, 16, 0),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: esYo
                      ? acento.withOpacity(0.13)
                      : const Color(0xFF1C2018),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: esYo
                        ? acento.withOpacity(0.5)
                        : pos <= 3
                            ? acento.withOpacity(0.18)
                            : Colors.transparent,
                    width: esYo ? 1.5 : 1)),
                child: Row(children: [
                  // Posición
                  SizedBox(width: 32, child: medalla.isNotEmpty
                      ? Text(medalla, style: const TextStyle(fontSize: 20))
                      : Text('$pos',
                          style: const TextStyle(color: Colors.white38,
                            fontSize: 14, fontWeight: FontWeight.w700))),
                  const SizedBox(width: 10),
                  // Avatar
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFF2A3028),
                    backgroundImage: foto.isNotEmpty ? CachedNetworkImageProvider(foto) : null,
                    child: foto.isEmpty
                        ? Text(nombre.isNotEmpty ? nombre[0].toUpperCase() : 'R',
                            style: TextStyle(color: acento,
                              fontWeight: FontWeight.w900, fontSize: 15))
                        : null),
                  const SizedBox(width: 12),
                  // Nombre + tag yo
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(child: Text(nombre,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: esYo ? acento : Colors.white,
                          fontWeight: FontWeight.w700, fontSize: 13,
                          fontFamily: c.tipo == 'musico' ? 'SpaceGrotesk' : null))),
                      if (esYo) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: acento.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8)),
                          child: Text('Tú',
                            style: TextStyle(color: acento,
                              fontSize: 10, fontWeight: FontWeight.w700))),
                      ],
                    ]),
                    Builder(builder: (_) {
                      final bool esRock = widget.circuito.tipo == 'musico';
                      final bool esCerveza = widget.circuito.esCerveza;
                      // 30 pts por parada (esRock) · 80 pts por museo (cultural)
                      final int sitiosEntry = pts ~/ (esRock ? 30 : 80);
                      final nivel = NivelPasaporte.actualConLista(sitiosEntry,
                          esRock: esRock, totalSitios: widget.circuito.paradasTotal,
                          listaRock: esRock ? _nivelesRock : null);
                      final String unidad = esRock
                          ? t('bar${sitiosEntry != 1 ? "es" : ""}', 'bar${sitiosEntry != 1 ? "s" : ""}')
                          : esCerveza
                              ? t('cervecería${sitiosEntry != 1 ? "s" : ""}', 'brewer${sitiosEntry != 1 ? "ies" : "y"}')
                              : t('museo${sitiosEntry != 1 ? "s" : ""}', 'museum${sitiosEntry != 1 ? "s" : ""}');
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        Row(children: [
                          if (nivel != null) ...[
                            Text(nivel.emoji,
                              style: const TextStyle(fontSize: 11)),
                            const SizedBox(width: 3),
                            Text(nivel.nombreT,
                              style: TextStyle(
                                color: acento, fontSize: 10,
                                fontWeight: FontWeight.w600)),
                            const SizedBox(width: 6),
                          ],
                          Text(sitiosEntry > 0
                              ? '$sitiosEntry $unidad'
                              : esRock ? t('Sin bares visitados aún', 'No bars visited yet')
                                : esCerveza ? t('Sin cervecerías visitadas aún', 'No breweries visited yet')
                                : t('Sin visitas aún', 'No visits yet'),
                            style: const TextStyle(color: Colors.white38, fontSize: 10)),
                        ]),
                        if (nivel != null && nivel.descripcion.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(nivel.descripcionT,
                              maxLines: 2, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white38, fontSize: 9,
                                fontStyle: FontStyle.italic))),
                      ]);
                    }),
                  ])),
                  // Puntos
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('$pts',
                      style: TextStyle(color: acento,
                        fontSize: 18, fontWeight: FontWeight.w900,
                        fontFamily: 'SpaceGrotesk')),
                    Text('pts',
                      style: TextStyle(
                        color: Colors.white38, fontSize: 10,
                        fontFamily: c.tipo == 'musico' ? 'SpaceGrotesk' : null)),
                  ]),
                ]));
            },
            childCount: _ranking.length)),
        // ── Card "Cómo subir puntos" — siempre visible al pie ────────────────
        if (!_cargando)
          SliverToBoxAdapter(child: _RankingComoSubirCard(
            acento: acento, circuito: c)),
        // Pie — créditos
        SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
          child: Text(
            'DNDA 1-2025-110420 · Créame Alcaldía de Medellín · Participante BTIF 2026',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white24, fontSize: 10)))),
      ]));
  }
}

// ── Widget: card de posición y motivación personalizada ────────────────────────
class _RankingMotivacionCard extends StatelessWidget {
  final Color acento;
  final CircuitoFestival circuito;
  final int? posicion;      // null = no está en el ranking todavía
  final int ptsActuales;
  final int? ptsSiguiente; // null = ya es el #1
  final int? total;        // total de exploradores en el ranking (si se conoce)
  final int? ptsParaTop20; // puntos que faltan para entrar al top 20 (si está fuera)

  const _RankingMotivacionCard({
    required this.acento,
    required this.circuito,
    required this.posicion,
    required this.ptsActuales,
    required this.ptsSiguiente,
    this.total,
    this.ptsParaTop20,
  });

  @override
  Widget build(BuildContext context) {
    final esRock = circuito.tipo == 'musico';
    final esCerveza = circuito.esCerveza;
    final String unidad = esRock ? 'bar' : esCerveza ? 'cervecería' : 'museo';

    String titulo;
    String subtitulo;
    IconData icono;

    if (posicion == null) {
      // Sin check-ins aún
      titulo = t('¡Aún no estás en el ranking!', 'You\'re not on the leaderboard yet!');
      subtitulo = t(
        'Haz tu primer check-in en un $unidad para aparecer aquí.',
        'Do your first check-in at a $unidad to appear here.');
      icono = Icons.emoji_flags_rounded;
    } else if (ptsSiguiente == null) {
      // Es el #1
      titulo = t('🏆 Eres el #1 del ranking', '🏆 You\'re #1 on the leaderboard');
      subtitulo = t(
        '¡Mantén la cima! Sigue visitando $unidad${esRock || esCerveza ? "es" : "s"} y respondiendo trivias.',
        'Stay on top! Keep visiting ${unidad}s and answering trivia.');
      icono = Icons.military_tech_rounded;
    } else {
      // Está en el ranking pero no es el primero
      final diff = ptsSiguiente! - ptsActuales;
      final String deTotal = total != null && total! >= posicion!
          ? t(' de $total', ' of $total') : '';
      titulo = t('Tu posición: #$posicion$deTotal', 'Your position: #$posicion$deTotal');
      final String top20 = ptsParaTop20 != null
          ? t(' Te faltan $ptsParaTop20 pts para entrar al top 20.',
              ' You need $ptsParaTop20 more pts to reach the top 20.')
          : '';
      subtitulo = t(
        'Estás a $diff pts del puesto anterior.$top20 Visita otro $unidad (+50 pts) o responde una trivia (+30 pts) para subir.',
        'You\'re $diff pts away from the spot above.$top20 Visit another $unidad (+50 pts) or answer trivia (+30 pts) to climb.');
      icono = Icons.trending_up_rounded;
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: acento.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: acento.withOpacity(0.30))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icono, color: acento, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo,
            style: TextStyle(
              color: acento, fontSize: 12,
              fontWeight: FontWeight.w800,
              fontFamily: 'SpaceGrotesk')),
          const SizedBox(height: 4),
          Text(subtitulo,
            style: const TextStyle(
              color: Colors.white54, fontSize: 11, height: 1.4)),
          if (posicion != null && ptsActuales > 0) ...[
            const SizedBox(height: 6),
            Text(
              t('Tus puntos: $ptsActuales pts', 'Your points: $ptsActuales pts'),
              style: const TextStyle(
                color: Colors.white38, fontSize: 10,
                fontWeight: FontWeight.w600)),
          ],
        ])),
      ]));
  }
}

// ── Widget: card "Cómo subir puntos" — instrucciones al pie ────────────────────
class _RankingComoSubirCard extends StatelessWidget {
  final Color acento;
  final CircuitoFestival circuito;
  const _RankingComoSubirCard({required this.acento, required this.circuito});

  @override
  Widget build(BuildContext context) {
    final esRock = circuito.tipo == 'musico';
    final esCerveza = circuito.esCerveza;
    final String unidad = esRock ? 'bar' : esCerveza ? 'cervecería' : 'museo';
    final String unidadPl = esRock || esCerveza ? '${unidad}es' : '${unidad}s';

    final tips = [
      _RankingTip(
        emoji: '📍',
        texto: t(
          'Check-in en un $unidad → +50 pts',
          'Check-in at a $unidad → +50 pts')),
      _RankingTip(
        emoji: '🧠',
        texto: t(
          'Trivia correcta por parada → +30 pts',
          'Correct trivia per stop → +30 pts')),
      _RankingTip(
        emoji: '⚡',
        texto: t(
          'Más $unidadPl = más puntos acumulados',
          'More $unidadPl = more accumulated points')),
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1C2018),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.bolt_rounded, color: Colors.white38, size: 14),
          const SizedBox(width: 6),
          Text(
            t('CÓMO SUMAR PUNTOS', 'HOW TO EARN POINTS'),
            style: const TextStyle(
              color: Colors.white38,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.3)),
        ]),
        const SizedBox(height: 10),
        ...tips.map((tip) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            Text(tip.emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 8),
            Expanded(child: Text(tip.texto,
              style: const TextStyle(color: Colors.white60, fontSize: 11))),
          ]))),
      ]));
  }
}

class _RankingTip {
  final String emoji, texto;
  const _RankingTip({required this.emoji, required this.texto});
}

// ─────────────────────────────────────────────────────────────────────────────
//  PasaporteDetalleScreen
// ─────────────────────────────────────────────────────────────────────────────

class PasaporteDetalleScreen extends StatefulWidget {
  final CircuitoFestival circuito;
  const PasaporteDetalleScreen({super.key, required this.circuito});
  @override
  State<PasaporteDetalleScreen> createState() => _PasaporteDetalleScreenState();
}

class _PasaporteDetalleScreenState extends State<PasaporteDetalleScreen> {
  Map<String, bool> _progreso = {};
  List<NivelPasaporte> _nivelesRock = NivelPasaporte.nivelesRock;
  bool _cargando = true;
  String _filtroTab = 'todos';
  bool _instruccionesExpandido = false;
  bool _contextoExpandido = false;
  bool _listaPendientesExpandida = true;   // lista bares colapsable
  bool _listaVisitadosExpandida  = false;  // visitados colapsados por defecto
  String _filtroZona = 'todos';
  NivelPasaporte? _nivelPrevio;

  @override
  void initState() {
    super.initState();
    _cargarProgreso();
    PasaportesService.suscribirFCMCircuito(widget.circuito.id);
    unawaited(RuteroAnalytics.circuitoIniciado(
      circuitoId: widget.circuito.id,
      nombre: widget.circuito.nombre,
      tipo: widget.circuito.tipo,
    ));
  }

  Future<void> _cargarProgreso({bool verificarNivel = false}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) { setState(() => _cargando = false); return; }
    final bool esRock = widget.circuito.tipo == 'musico';
    // Cargar progreso y niveles en paralelo
    final results = await Future.wait([
      PasaportesService.progresoCircuito(uid, widget.circuito.id),
      if (esRock) PasaportesService.obtenerNivelesRock(),
    ]);
    if (!mounted) return;
    final p = results[0] as Map<String, bool>;
    final nivelesActuales = (esRock && results.length > 1)
        ? results[1] as List<NivelPasaporte>
        : _nivelesRock;
    final nuevoNivel = NivelPasaporte.actualConLista(p.length,
        esRock: esRock, totalSitios: widget.circuito.paradasTotal,
        listaRock: esRock ? nivelesActuales : null);
    if (verificarNivel && nuevoNivel != null && nuevoNivel.numero != (_nivelPrevio?.numero ?? 0)) {
      setState(() {
        _progreso = p; _cargando = false; _nivelPrevio = nuevoNivel;
        if (esRock) _nivelesRock = nivelesActuales;
      });
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) _mostrarCelebracionNivel(nuevoNivel);
    } else {
      setState(() {
        _progreso = p; _cargando = false; _nivelPrevio = nuevoNivel;
        if (esRock) _nivelesRock = nivelesActuales;
      });
    }
  }

  void _mostrarCelebracionNivel(NivelPasaporte nivel) {
    final tienePin = PasaportesService.nivelesConPin.contains(nivel.nombre);
    final infoPin  = tienePin ? PasaportesService.infoPines[nivel.nombre] : null;
    showRDSDialog(
      context: context,
      title: '${nivel.emoji} ${t('¡Nuevo nivel!', 'New level!')}',
      message: nivel.descripcion.isNotEmpty
          ? t('¡Ahora eres ${nivel.nombre}!\n\n"${nivel.descripcion}"', 'You are now ${nivel.nombreT}!\n\n"${nivel.descripcionT}"')
              + (tienePin ? t('\n\n🎖 ¡Desbloqueaste el ${infoPin!['pin']}!\nMuestra tu QR al bartender para reclamarlo.', '\n\n🎖 You unlocked the ${infoPin!['pin']}!\nShow your QR to the bartender to claim it.') : '')
          : t('Alcanzaste el nivel\n"${nivel.nombre}"\nSigues explorando Medellín 🎉', 'You reached level\n"${nivel.nombreT}"\nKeep exploring Medellín 🎉')
              + (tienePin ? t('\n\n🎖 ¡Desbloqueaste el ${infoPin!['pin']}!\nMuestra tu QR al bartender para reclamarlo.', '\n\n🎖 You unlocked the ${infoPin!['pin']}!\nShow your QR to the bartender to claim it.') : ''),
      actions: [
        if (tienePin)
          RDSDialogAction(
            label: t('🎖 Ver mi QR de pin', '🎖 View my pin QR'),
            isPrimary: true,
            onTap: () {
              Navigator.pop(context);
              RuteroNav.push(context, PinQRScreen(
                nivelNombre: nivel.nombre,
                circuitoId: widget.circuito.id,
                colorAccent: widget.circuito.colorGradienteA,
                totalBares: widget.circuito.paradasTotal,
                baresVisitados: _visitadas));
            }),
        RDSDialogAction(
          label: tienePin ? t('Después', 'Later') : t('¡A rockear!', 'Let\'s rock!'),
          isPrimary: !tienePin,
          onTap: () => Navigator.pop(context)),
      ]);
  }

  int get _visitadas => _progreso.length;
  int get _total => widget.circuito.paradasTotal;
  bool get _completado => _visitadas >= widget.circuito.paradasParaPremio;

  void _compartirCircuito() {
    final c = widget.circuito;
    final user = AuthService.currentUser;
    final nombreUsuario = user?.displayName ?? user?.email?.split('@').first ?? 'Rutero';
    final link = DeepLinkManager.linkCircuito(c.id);
    final tags = hashtagsPorContexto(c.nombre);
    final textoES = _completado
        ? '¡Completé el circuito "${c.nombre}" en Rutero MDE! 🏆\n'
          '${c.premioEmoji} ${c.premioNombre}\n'
          '${_visitadas}/${c.paradasParaPremio} paradas visitadas\n'
          '\n$tags\n'
          '🌿 Súmate al circuito: $link'
        : 'Estoy explorando "${c.nombre}" en Rutero MDE 🗺️\n'
          '${_visitadas}/${c.paradasParaPremio} paradas visitadas\n'
          '\n$tags\n'
          '🌿 Únete al circuito: $link';
    final textoEN = _completado
        ? 'I completed the "${c.nombre}" circuit on Rutero MDE! 🏆\n'
          '${c.premioEmoji} ${c.premioNombre}\n'
          '${_visitadas}/${c.paradasParaPremio} stops visited\n'
          '\n#RuteroMDE #Medellin #CircuitoMDE\n'
          '🌿 Join the circuit: $link'
        : 'Exploring the "${c.nombre}" circuit on Rutero MDE 🗺️\n'
          '${_visitadas}/${c.paradasParaPremio} stops visited\n'
          '\n#RuteroMDE #Medellin #CircuitoMDE\n'
          '🌿 Join the circuit: $link';
    final texto = kLang == 'en' ? textoEN : textoES;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: RDSColor.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(RDSRadius.xl)),
        title: Row(children: [
          Text(_completado ? '🏆' : '🗺️', style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Expanded(child: Text(
            t(_completado ? 'Compartir logro' : 'Compartir progreso',
              _completado ? 'Share achievement' : 'Share progress'),
            style: const TextStyle(color: RDSColor.textPrimary,
              fontSize: 16, fontWeight: FontWeight.w800))),
        ]),
        content: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: RDSColor.surface, borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.colorGradienteA.withOpacity(0.25))),
          child: Text(texto,
            style: const TextStyle(color: RDSColor.textPrimary,
              fontSize: 13, height: 1.5))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
            child: Text(t('Cerrar', 'Close'),
              style: const TextStyle(color: RDSColor.textMuted))),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Share.share(texto,
                subject: t(
                  _completado
                    ? 'Rutero MDE — Circuito completado'
                    : 'Rutero MDE — En el circuito',
                  _completado
                    ? 'Rutero MDE — Circuit completed'
                    : 'Rutero MDE — On the circuit'));
            },
            child: Text(t('¡COMPARTIR!', 'SHARE!'),
              style: TextStyle(color: c.colorGradienteA, fontWeight: FontWeight.w800))),
        ]));
  }

  List<ParadaCircuito> get _paradasFiltradas {
    var lista = widget.circuito.paradas;
    // Filtro por estado
    switch (_filtroTab) {
      case 'pendientes':
        lista = lista.where((p) => !(_progreso[p.id] ?? false)).toList();
        break;
      case 'visitados':
        lista = lista.where((p) => _progreso[p.id] ?? false).toList();
        break;
    }
    // Filtro por zona
    if (_filtroZona != 'todos') {
      lista = lista.where((p) => p.zona == _filtroZona).toList();
    }
    return lista;
  }

  /// Zonas únicas presentes en el circuito (en orden de aparición)
  List<String> get _zonasDisponibles {
    final seen = <String>{};
    return widget.circuito.paradas
        .map((p) => p.zona)
        .where((z) => z.isNotEmpty && seen.add(z))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.circuito;
    // ── Skin arcade sushi: delegar a screen especializada ─────────────────────
    if (c.esSushi) {
      return SushiArcadeScreen(circuito: c);
    }
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 230,
          pinned: true,
          backgroundColor: RDSColor.base,
          leading: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black54, borderRadius: BorderRadius.circular(20)),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 16))),
          actions: [
            GestureDetector(
              onTap: () => RuteroNav.push(context,
                _MapaPasaporteScreen(circuito: widget.circuito, progreso: _progreso)),
              child: Container(
                margin: const EdgeInsets.only(left: 6, top: 8, bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.map_rounded,
                    color: Color(0xFF5BAD6F), size: 16),
                  const SizedBox(width: 4),
                  Text(t('Mapa', 'Map'),
                    style: const TextStyle(color: Colors.white, fontSize: 11,
                      fontWeight: FontWeight.w700)),
                ]))),
            GestureDetector(
              onTap: () => RuteroNav.push(context,
                _RankingPasaporteScreen(circuito: widget.circuito)),
              child: Container(
                margin: const EdgeInsets.only(top: 8, bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.leaderboard_rounded,
                    color: c.colorGradienteA, size: 16),
                  const SizedBox(width: 4),
                  Text(t('Ranking', 'Ranking'),
                    style: const TextStyle(color: Colors.white, fontSize: 11,
                      fontWeight: FontWeight.w700)),
                ]))),
            if (_visitadas > 0)
              GestureDetector(
                onTap: _compartirCircuito,
                child: Container(
                  margin: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: _completado
                      ? c.colorGradienteA.withOpacity(0.25)
                      : Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                    border: _completado
                      ? Border.all(color: c.colorGradienteA.withOpacity(0.6))
                      : null),
                  child: Icon(
                    _completado
                      ? Icons.emoji_events_rounded
                      : Icons.share_outlined,
                    color: _completado ? c.colorGradienteA : Colors.white70,
                    size: 18))),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [c.colorGradienteA, c.colorGradienteB],
                  begin: Alignment.topLeft, end: Alignment.bottomRight)),
              child: Stack(children: [
                // Imagen hero si existe
                if (c.imagenAsset.isNotEmpty)
                  Positioned.fill(child: c.imagenAsset.startsWith('http')
                    ? Image(image: CachedNetworkImageProvider(c.imagenAsset), fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) {
                          debugPrint('❌ imagenAsset hero network falla: "${c.imagenAsset}" — $err');
                          return CustomPaint(painter: LeafPatternPainter());
                        })
                    : Image.asset(c.imagenAsset, fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) {
                          debugPrint('❌ imagenAsset hero falla: "${c.imagenAsset}" — $err');
                          return CustomPaint(painter: LeafPatternPainter());
                        }))
                else
                  Positioned.fill(child: CustomPaint(painter: LeafPatternPainter())),
                // Overlay oscuro para legibilidad (Rock/Cerveza: más oscuro)
                Positioned.fill(child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: c.tipo == 'musico'
                          ? [Colors.black.withOpacity(0.35), Colors.black.withOpacity(0.80)]
                          : c.esCerveza
                              ? [const Color(0xFF3D1C00).withOpacity(0.40), Colors.black.withOpacity(0.85)]
                              : [Colors.black.withOpacity(0.2), Colors.black.withOpacity(0.7)])))),
                Center(child: Padding(
                  padding: const EdgeInsets.only(top: 60, left: 20, right: 20),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(kLang == 'en' && c.nombreEN.isNotEmpty ? c.nombreEN : c.nombre,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: (c.tipo == 'musico' || c.esCerveza) ? 26 : 20,
                        fontWeight: FontWeight.w900,
                        fontFamily: (c.tipo == 'musico' || c.esCerveza) ? 'SpaceGrotesk' : null,
                        letterSpacing: (c.tipo == 'musico' || c.esCerveza) ? -0.5 : 0,
                        shadows: const [Shadow(color: Colors.black54, blurRadius: 8)])),
                    const SizedBox(height: 4),
                    Text(c.tipo == 'musico'
                        ? '${c.paradasTotal} ${t('bares', 'bars')} · ${c.etiquetaFecha}'
                        : c.esCerveza
                            ? '${c.paradasTotal} ${t('cervecerías', 'breweries')} · ${c.etiquetaFecha}'
                            : '${c.paradasTotal} ${t('paradas', 'stops')} · ${c.etiquetaFecha}',
                      style: TextStyle(
                        color: (c.tipo == 'musico' || c.esCerveza)
                            ? const Color(0xFFFFB347).withOpacity(0.90)
                            : Colors.white70,
                        fontSize: 13,
                        fontFamily: (c.tipo == 'musico' || c.esCerveza) ? 'SpaceGrotesk' : null)),
                  ]))),
              ])))),
        SliverToBoxAdapter(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Tarjeta progreso
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: RDSColor.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _completado
                    ? c.colorGradienteA
                    : c.colorGradienteA.withOpacity(0.2))),
            child: _cargando
              ? LinearProgressIndicator(color: c.colorGradienteA)
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Builder(builder: (_) {
                      final bool esRock2 = c.tipo == 'musico';
                      final bool esCerveza2 = c.esCerveza;
                      return Text(
                        '$_visitadas / $_total ${esRock2 ? t("bares", "bars") : esCerveza2 ? t("cervecerías", "breweries") : t("paradas", "stops")}',
                        style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14,
                          fontWeight: FontWeight.w700));
                    }),
                    const Spacer(),
                    if (_completado)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: c.colorGradienteA,
                          borderRadius: BorderRadius.circular(12)),
                        child: Text('${c.premioEmoji} ${t('¡Completo!', 'Complete!')}',
                          style: const TextStyle(color: Colors.black, fontSize: 11,
                            fontWeight: FontWeight.w800))),
                  ]),
                  const SizedBox(height: 8),
                  // ── Barra de progreso con marcadores 40%/80% para Rock ──
                  if (c.tipo == 'musico')
                    _BarraProgresoRock(
                      visitadas: _visitadas,
                      total: _total,
                      colorAccento: c.colorGradienteA,
                    )
                  else
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _total > 0 ? _visitadas / _total : 0,
                        backgroundColor: RDSColor.surface,
                        color: c.colorGradienteA,
                        minHeight: 6)),
                  const SizedBox(height: 12),
                  // ── Widget de nivel (oculto para Rock: los hitos ya están en _BarraProgresoRock) ──
                  if (c.tipo != 'musico')
                  Builder(builder: (_) {
                    final bool esRock = c.tipo == 'musico';
                    final nivelActual = NivelPasaporte.actualConLista(_visitadas,
                        esRock: esRock, totalSitios: c.paradasTotal,
                        listaRock: esRock ? _nivelesRock : null);
                    final proximo = NivelPasaporte.proximoConLista(_visitadas,
                        esRock: esRock, totalSitios: c.paradasTotal,
                        listaRock: esRock ? _nivelesRock : null);
                    // Nivel 1 (Poser) ya tiene minMuseos=0, así que siempre habrá nivelActual
                    final String primerUnidad = esRock ? 'bar' : 'museo';
                    if (nivelActual == null && proximo == null) return const SizedBox.shrink();
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: RDSColor.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: nivelActual != null
                              ? c.colorGradienteA.withOpacity(0.35)
                              : Colors.white12)),
                      child: nivelActual == null
                        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              const Text('🎸', style: TextStyle(fontSize: 22)),
                              const SizedBox(width: 10),
                                      Expanded(child: Text(t('¡Empieza tu recorrido!', 'Start your journey!'),
                                style: TextStyle(color: c.colorGradienteA,
                                  fontSize: 13, fontWeight: FontWeight.w800))),
                            ]),
                            const SizedBox(height: 6),
                            Text(
                              t('Visita tu primer $primerUnidad para desbloquear tu nivel rockero y aparecer en el ranking.',
                                'Visit your first ${esRock ? 'bar' : 'stop'} to unlock your rock level and appear in the ranking.'),
                              style: const TextStyle(color: RDSColor.textMuted,
                                fontSize: 11, height: 1.4)),
                          ])
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                            // ── Fila: emoji + nombre del nivel ──
                            Row(children: [
                              Text(nivelActual.emoji,
                                style: const TextStyle(fontSize: 22)),
                              const SizedBox(width: 10),
                              Expanded(child: Text(nivelActual.nombreT,
                                style: TextStyle(color: c.colorGradienteA,
                                  fontSize: 13, fontWeight: FontWeight.w800))),
                              if (proximo == null)
                                const Text('🎊', style: TextStyle(fontSize: 18)),
                            ]),
                            // ── Barra de progreso (ancho completo del card) ──
                            if (proximo != null) ...[
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: ((_visitadas - nivelActual.minMuseos) /
                                          (proximo.minMuseos - nivelActual.minMuseos))
                                      .clamp(0.0, 1.0),
                                  backgroundColor: Colors.white10,
                                  color: c.colorGradienteA,
                                  minHeight: 5)),
                              const SizedBox(height: 4),
                              Builder(builder: (_) {
                                final int falta = proximo.minMuseos - _visitadas;
                                final String unidad = esRock
                                    ? (falta != 1 ? 'bares' : 'bar')
                                    : c.esCerveza
                                        ? (falta != 1 ? 'cervecerías' : 'cervecería')
                                        : (falta != 1 ? 'museos' : 'museo');
                                return Text(
                                  t('Faltan $falta $unidad para ${proximo.emoji} ${proximo.nombre}',
                                    '$falta ${esRock ? (falta != 1 ? 'bars' : 'bar') : c.esCerveza ? (falta != 1 ? 'breweries' : 'brewery') : (falta != 1 ? 'stops' : 'stop')} to go for ${proximo.emoji} ${proximo.nombreT}'),
                                  style: const TextStyle(
                                    color: RDSColor.textMuted, fontSize: 10));
                              }),
                            ] else ...[
                              const SizedBox(height: 4),
                              Text(t('¡Nivel máximo alcanzado! 🎊', 'Max level reached! 🎊'),
                                style: const TextStyle(color: RDSColor.green,
                                  fontSize: 11, fontWeight: FontWeight.w600)),
                            ],
                            // ── Descripción / leyenda del nivel ──
                            if (nivelActual.descripcion.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 7),
                                decoration: BoxDecoration(
                                  color: c.colorGradienteA.withOpacity(0.07),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: c.colorGradienteA.withOpacity(0.18),
                                    width: 0.8)),
                                child: Text(nivelActual.descripcionT,
                                  style: TextStyle(
                                    color: c.colorGradienteA.withOpacity(0.85),
                                    fontSize: 11,
                                    fontStyle: FontStyle.italic,
                                    height: 1.5))),
                            ],
                            // ── Botón "Reclamar pin" si el nivel tiene pin físico ──
                            if (PasaportesService.nivelesConPin.contains(nivelActual.nombre)) ...[
                              const SizedBox(height: 10),
                              GestureDetector(
                                onTap: () => RuteroNav.push(context, PinQRScreen(
                                  nivelNombre: nivelActual.nombre,
                                  circuitoId: c.id,
                                  colorAccent: c.colorGradienteA,
                                  totalBares: c.paradasTotal,
                                  baresVisitados: _visitadas)),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 9),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [c.colorGradienteA, c.colorGradienteB]),
                                    borderRadius: BorderRadius.circular(10)),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Text('🎖', style: TextStyle(fontSize: 15)),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Reclamar ${PasaportesService.infoPines[nivelActual.nombre]!['pin']!}',
                                        style: const TextStyle(
                                          color: Colors.black,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800)),
                                    ]))),
                            ],
                          ]));
                  }),
                  // Card premio: solo visible cuando el usuario ya inició el circuito
                  if (_visitadas > 0) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: RDSColor.surface,
                      borderRadius: BorderRadius.circular(10)),
                    child: Row(children: [
                      Text(c.premioEmoji, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        Text(c.premioTexto,
                          style: const TextStyle(color: RDSColor.textPrimary,
                            fontSize: 13, fontWeight: FontWeight.w700)),
                        Text(t('Visita ${c.paradasParaPremio} paradas para ganar',
                          'Visit ${c.paradasParaPremio} stops to earn it'),
                          style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
                      ])),
                      if (!_completado)
                        Text(t('Faltan ${c.paradasParaPremio - _visitadas}',
                          '${c.paradasParaPremio - _visitadas} to go'),
                          style: TextStyle(color: c.colorGradienteA, fontSize: 11,
                            fontWeight: FontWeight.w700)),
                    ])),
                  ],
                ])),
          // ── Vaso de cerveza (solo circuito cerveza) ──────────────────────
          if (c.esCerveza && !_cargando)
            VasoCerveza(
              visitadas: _visitadas,
              total: _total,
              colorAccent: c.colorGradienteA,
            ),
          // ── Contexto del circuito (colapsable) ──────────────────────────
          if (c.contexto.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: _CardInfoCircuito(
                acento: c.colorGradienteA,
                titulo: t('Sobre este circuito', 'About this circuit'),
                icono: Icons.local_fire_department_rounded,
                contenido: kLang == 'en' && c.contextoEN.isNotEmpty
                    ? c.contextoEN : c.contexto,
                expandido: _contextoExpandido,
                onTap: () => setState(() => _contextoExpandido = !_contextoExpandido),
                esRock: c.tipo == 'musico',
                modoInstrucciones: false,
              )),

          // ── Instrucciones del circuito ───────────────────────────────────
          if (c.instrucciones.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: _CardInfoCircuito(
                acento: c.colorGradienteA,
                titulo: t('Cómo participar', 'How to participate'),
                icono: Icons.route_rounded,
                contenido: kLang == 'en' && c.instruccionesEN.isNotEmpty
                    ? c.instruccionesEN : c.instrucciones,
                expandido: _instruccionesExpandido,
                onTap: () => setState(() => _instruccionesExpandido = !_instruccionesExpandido),
                esRock: c.tipo == 'musico',
                modoInstrucciones: true,
              )),

          // Tabs estado
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              _PasTabFiltro(t('Todos', 'All'), 'todos', _filtroTab,
                () => setState(() => _filtroTab = 'todos'),
                esRock: c.tipo == 'musico', acento: c.colorGradienteA),
              const SizedBox(width: 8),
              _PasTabFiltro(t('Pendientes', 'Pending'), 'pendientes', _filtroTab,
                () => setState(() => _filtroTab = 'pendientes'),
                esRock: c.tipo == 'musico', acento: c.colorGradienteA),
              const SizedBox(width: 8),
              _PasTabFiltro(t('Visitados ✓', 'Visited ✓'), 'visitados', _filtroTab,
                () => setState(() => _filtroTab = 'visitados'),
                esRock: c.tipo == 'musico', acento: c.colorGradienteA),
            ])),
          // Filtro zona — solo si hay más de una zona en el circuito
          if (_zonasDisponibles.length > 1) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _buildZonaChip(t('📍 Todas', '📍 All'), 'todos'),
                  ..._zonasDisponibles.map((z) => _buildZonaChip(z, z)),
                ])),
          ],
          const SizedBox(height: 12),
          // Lista paradas — Rock: con separadores de sección y cards enriquecidas
          ...() {
            final esRock = c.tipo == 'musico';
            final paradas = _paradasFiltradas;
            // Índice del primer bar pendiente (para marcar "SIGUIENTE PARADA")
            final primerPendienteIdx = paradas.indexWhere(
                (p) => !(_progreso[p.id] ?? false));
            final widgets = <Widget>[];

            // ── Separador colapsable estilo grunge-rock ───────────────────
            Widget _separadorRockColapsable({
              required String label,
              required int count,
              required bool expandido,
              required VoidCallback onTap,
            }) => GestureDetector(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(children: [
                  Text('//', style: TextStyle(
                    color: c.colorGradienteA.withOpacity(0.45),
                    fontSize: 11, fontWeight: FontWeight.w900,
                    fontFamily: 'SpaceGrotesk', letterSpacing: 1.5)),
                  const SizedBox(width: 6),
                  Text(label.toUpperCase(), style: TextStyle(
                    color: RDSColor.textMuted.withOpacity(0.65),
                    fontSize: 10, fontWeight: FontWeight.w800,
                    fontFamily: 'SpaceGrotesk', letterSpacing: 2.0)),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: c.colorGradienteA.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10)),
                    child: Text('$count', style: TextStyle(
                      color: c.colorGradienteA,
                      fontSize: 9, fontWeight: FontWeight.w800))),
                  const SizedBox(width: 6),
                  Expanded(child: Container(
                    height: 1,
                    color: c.colorGradienteA.withOpacity(0.10))),
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: expandido ? 0 : -0.5,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: c.colorGradienteA.withOpacity(0.55))),
                ])));

            // Contar pendientes y visitados para el badge del header
            final totalPendientes = paradas.where(
                (p) => !(_progreso[p.id] ?? false)).length;
            final totalVisitados = paradas.where(
                (p) => _progreso[p.id] ?? false).length;

            // Si es modo Todos, agregar separadores colapsables entre pendientes y visitados
            bool sepVisitadosAdded = false;
            bool sepPendientesAdded = false;

            for (int i = 0; i < paradas.length; i++) {
              final parada = paradas[i];
              final visitada = _progreso[parada.id] ?? false;
              final esSiguiente = esRock && !visitada && i == primerPendienteIdx;

              // Separadores colapsables (solo en tab "todos" para Rock)
              if (esRock && _filtroTab == 'todos') {
                if (!visitada && !sepPendientesAdded) {
                  sepPendientesAdded = true;
                  if (primerPendienteIdx > 0 || totalVisitados > 0)
                    widgets.add(_separadorRockColapsable(
                      label: 'Pendientes',
                      count: totalPendientes,
                      expandido: _listaPendientesExpandida,
                      onTap: () => setState(
                          () => _listaPendientesExpandida = !_listaPendientesExpandida),
                    ));
                }
                if (visitada && !sepVisitadosAdded) {
                  sepVisitadosAdded = true;
                  widgets.add(_separadorRockColapsable(
                    label: 'Conquistados',
                    count: totalVisitados,
                    expandido: _listaVisitadosExpandida,
                    onTap: () => setState(
                        () => _listaVisitadosExpandida = !_listaVisitadosExpandida),
                  ));
                }
              }
              // Si la sección está colapsada, no agregar la parada
              if (esRock && _filtroTab == 'todos') {
                if (!visitada && !_listaPendientesExpandida) continue;
                if (visitada && !_listaVisitadosExpandida) continue;
              }

              // Línea informativa secundaria — teaser del bar
              String? _teaserText;
              if (!visitada && esRock) {
                if (parada.eventoActivo && parada.eventoNombre.isNotEmpty) {
                  _teaserText = '⚡ ${parada.eventoNombreT}';
                } else if (parada.misionEpica.isNotEmpty) {
                  final mision = parada.misionEpicaT.length > 55
                      ? '${parada.misionEpicaT.substring(0, 52)}…'
                      : parada.misionEpicaT;
                  _teaserText = '🎯 $mision';
                } else if (parada.beneficioPasaporteT.isNotEmpty) {
                  final beneficio = parada.beneficioPasaporteT.length > 55
                      ? '${parada.beneficioPasaporteT.substring(0, 52)}…'
                      : parada.beneficioPasaporteT;
                  _teaserText = '🎁 $beneficio';
                } else if (parada.barrio.isNotEmpty) {
                  _teaserText = '📍 ${parada.barrio}';
                }
              }

              // ── Card compacta para visitados (Rock) ──────────────────────
              if (esRock && visitada) {
                widgets.add(GestureDetector(
                  onTap: () async {
                    await RuteroNav.push(context, PasaporteParadaScreen(
                      circuito: c, parada: parada, visitada: visitada));
                    _cargarProgreso(verificarNivel: true);
                  },
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E110E),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: RDSColor.green.withOpacity(0.18))),
                    child: Row(children: [
                      Text(parada.emoji,
                        style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 10),
                      Expanded(child: Text(parada.nombre,
                        style: const TextStyle(
                          color: RDSColor.textMuted,
                          fontSize: 12, fontWeight: FontWeight.w600))),
                      const Icon(Icons.check_circle_rounded,
                        color: RDSColor.green, size: 15),
                    ]))));
                continue;
              }

              // ── Card completa para pendientes ─────────────────────────────
              widgets.add(GestureDetector(
                onTap: () async {
                  await RuteroNav.push(context, PasaporteParadaScreen(
                    circuito: c, parada: parada, visitada: visitada));
                  _cargarProgreso(verificarNivel: true);
                },
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  decoration: BoxDecoration(
                    color: esRock
                        ? (visitada ? RDSColor.card : const Color(0xFF111410))
                        : RDSColor.card,
                    borderRadius: BorderRadius.circular(14),
                    // Rock "siguiente": borde acento más pronunciado
                    border: Border.all(
                      color: esSiguiente
                          ? c.colorGradienteA.withOpacity(0.55)
                          : visitada
                              ? RDSColor.green.withOpacity(0.4)
                              : (esRock
                                  ? c.colorGradienteA.withOpacity(0.18)
                                  : RDSColor.card.withOpacity(0.3))),
                    // Brillo sutil en "siguiente parada"
                    boxShadow: esSiguiente
                        ? [BoxShadow(
                            color: c.colorGradienteA.withOpacity(0.08),
                            blurRadius: 12, offset: const Offset(0, 2))]
                        : null),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Badge "SIGUIENTE PARADA" — solo primer pendiente en rock
                      if (esSiguiente)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            color: c.colorGradienteA.withOpacity(0.1),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(13))),
                          child: Row(children: [
                            Icon(Icons.my_location_rounded,
                              size: 10, color: c.colorGradienteA.withOpacity(0.8)),
                            const SizedBox(width: 5),
                            Text(t('SIGUIENTE PARADA', 'NEXT STOP'), style: TextStyle(
                              color: c.colorGradienteA,
                              fontSize: 9, fontWeight: FontWeight.w900,
                              fontFamily: 'SpaceGrotesk', letterSpacing: 2.0)),
                          ])),
                      // Fila principal
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(children: [
                          Stack(clipBehavior: Clip.none, children: [
                            Container(
                              width: 44, height: 44,
                              decoration: BoxDecoration(
                                color: RDSColor.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: esRock && !visitada
                                    ? Border.all(color: c.colorGradienteA.withOpacity(
                                        esSiguiente ? 0.45 : 0.25))
                                    : null),
                              child: Center(child: Text(parada.emoji,
                                style: const TextStyle(fontSize: 22)))),
                            if (visitada)
                              Positioned(bottom: -3, right: -3,
                                child: Container(
                                  width: 18, height: 18,
                                  decoration: const BoxDecoration(
                                    color: RDSColor.green, shape: BoxShape.circle),
                                  child: const Icon(Icons.check_rounded,
                                    color: Colors.white, size: 11))),
                          ]),
                          const SizedBox(width: 12),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                            Text(parada.nombre,
                              style: TextStyle(
                                color: visitada ? RDSColor.textMuted : RDSColor.textPrimary,
                                fontSize: 13, fontWeight: FontWeight.w700,
                                fontFamily: esRock ? 'SpaceGrotesk' : null,
                                decoration: (visitada && !esRock)
                                    ? TextDecoration.lineThrough : null,
                                decorationColor: RDSColor.textMuted)),
                            const SizedBox(height: 4),
                            // Fila de chips: zona/barrio + rating si tiene votos
                            Row(children: [
                              if (visitada)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: RDSColor.green.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(20)),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    const Icon(Icons.check_circle_rounded,
                                      color: RDSColor.green, size: 10),
                                    const SizedBox(width: 3),
                                    const Text('Visitado', style: TextStyle(
                                      color: RDSColor.green,
                                      fontSize: 10, fontWeight: FontWeight.w700)),
                                  ]))
                              else if (esRock && parada.zona.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: RDSColor.surface,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: c.colorGradienteA.withOpacity(0.2))),
                                  child: Text(parada.zona.toUpperCase(),
                                    style: TextStyle(
                                      color: c.colorGradienteA.withOpacity(0.75),
                                      fontSize: 9, fontWeight: FontWeight.w700,
                                      fontFamily: 'SpaceGrotesk', letterSpacing: 1.0)))
                              else
                                _PasBadgeModo(parada.modoValidacion),
                              // Rating si tiene votos
                              if (parada.totalVotos > 0) ...[
                                const SizedBox(width: 6),
                                Row(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(Icons.star_rounded,
                                    size: 10,
                                    color: c.colorGradienteA.withOpacity(0.7)),
                                  const SizedBox(width: 2),
                                  Text(parada.rating.toStringAsFixed(1),
                                    style: TextStyle(
                                      color: RDSColor.textMuted,
                                      fontSize: 10, fontWeight: FontWeight.w600,
                                      fontFamily: esRock ? 'SpaceGrotesk' : null)),
                                ]),
                              ],
                              // Evento activo badge
                              if (!visitada && parada.eventoActivo) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: c.colorGradienteA.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(6)),
                                  child: Text(t('EN VIVO', 'LIVE'), style: TextStyle(
                                    color: c.colorGradienteA,
                                    fontSize: 8, fontWeight: FontWeight.w900,
                                    fontFamily: 'SpaceGrotesk', letterSpacing: 1.5))),
                              ],
                            ]),
                            // Teaser segunda línea — misión, evento o beneficio
                            if (_teaserText != null) ...[
                              const SizedBox(height: 5),
                              Text(_teaserText!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: RDSColor.textMuted.withOpacity(0.65),
                                  fontSize: 11, fontWeight: FontWeight.w500,
                                  fontFamily: esRock ? 'SpaceGrotesk' : null,
                                  height: 1.3)),
                            ],
                          ])),
                          const SizedBox(width: 10),
                          if (visitada)
                            const Icon(Icons.check_circle_rounded,
                              color: RDSColor.green, size: 18)
                          else
                            Icon(
                              esRock
                                  ? Icons.arrow_forward_ios_rounded
                                  : Icons.chevron_right_rounded,
                              color: esRock
                                  ? c.colorGradienteA.withOpacity(
                                      esSiguiente ? 0.7 : 0.5)
                                  : RDSColor.textMuted.withOpacity(0.5),
                              size: esRock ? 14 : 20),
                        ])),
                    ]))));
            }
            return widgets;
          }(),
          const SizedBox(height: 24),
        ])),
      ]));
  }

  Widget _buildZonaChip(String label, String value) {
    final sel = _filtroZona == value;
    final c = widget.circuito;
    return GestureDetector(
      onTap: () => setState(() => _filtroZona = value),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? c.colorGradienteA.withOpacity(0.18) : RDSColor.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: sel ? c.colorGradienteA.withOpacity(0.6) : RDSColor.borderSubtle)),
        child: Text(label,
          style: TextStyle(
            color: sel ? c.colorGradienteA : RDSColor.textMuted,
            fontSize: 11, fontWeight: sel ? FontWeight.w800 : FontWeight.w500))));
  }
}


// ─────────────────────────────────────────────────────────────────────────────
//  Bloque Sushi MDE extraído → lib/features/sushi/sushi_arcade_screen.dart
//  Clases: ArcC, pxS, _SushiFighter, _SushiArcadeScreen,
//          _SushiInfoCard, _ScanlinesPainter, _SushiFighterDetalleScreen
// ─────────────────────────────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────────────────────────────
//  _MapaPasaporteScreen — mapa de pines del pasaporte (gris=pendiente / color=visitado)
// ─────────────────────────────────────────────────────────────────────────────

class _MapaPasaporteScreen extends StatefulWidget {
  final CircuitoFestival circuito;
  final Map<String, bool> progreso;
  const _MapaPasaporteScreen({required this.circuito, required this.progreso});
  @override
  State<_MapaPasaporteScreen> createState() => _MapaPasaporteScreenState();
}

class _MapaPasaporteScreenState extends State<_MapaPasaporteScreen> {
  final Map<String, BitmapDescriptor> _pinCache = {};
  Set<Marker> _markers = {};
  bool _cargando = true;
  ParadaCircuito? _paradaSeleccionada;
  GoogleMapController? _mapaCtrl;
  bool _ubicOk = false; // permiso de ubicación concedido → punto azul del comensal

  // ── Sponsor del circuito — viene de Firestore, nulo = no mostrar ──
  Map<String, dynamic>? _sponsor;

  // ── Carrusel Sushi: lista de fighters con imagenUrl para el strip inferior ──
  List<SushiFighter> _fightersCarrusel = [];
  // ── Lista completa de fighters (para navegar al detalle desde el mapa) ──
  List<SushiFighter> _fightersTodos = [];

  /// Foto del plato de una sede: si no tiene, usa la de cualquier otra sede de la misma marca.
  String _fotoDe(SushiFighter f) {
    if (f.imagenUrl.isNotEmpty || f.marca.isEmpty) return f.imagenUrl;
    for (final x in _fightersTodos) {
      if (x.marca == f.marca && x.imagenUrl.isNotEmpty) return x.imagenUrl;
    }
    return '';
  }

  /// Nombre del plato de una sede: si no tiene, usa el de otra sede de la misma marca.
  String _platoDe(SushiFighter f) {
    bool vacio(String n) => n.trim().isEmpty || n.trim() == '???';
    if (!vacio(f.nombre) || f.marca.isEmpty) return f.nombre;
    for (final x in _fightersTodos) {
      if (x.marca == f.marca && !vacio(x.nombre)) return x.nombre;
    }
    return f.nombre;
  }
  final PageController _carruselCtrl = PageController(viewportFraction: 0.72);
  int _carruselIdx = 0;

  // ── Carrusel Rock: paradas con fotoFachada ──────────────────────────────
  List<ParadaCircuito> _baresConFoto = [];
  final PageController _baresCarruselCtrl = PageController(viewportFraction: 0.75);
  int _baresCarruselIdx = 0;

  @override
  void initState() {
    super.initState();
    _pedirPermisoUbicacion();
    _inicializar();
    _cargarSponsor();
  }

  @override
  void dispose() {
    _carruselCtrl.dispose();
    _baresCarruselCtrl.dispose();
    super.dispose();
  }

  /// Carga el sponsor desde Firestore.
  /// Doc: circuitos/{circuitoId}/config/sponsor
  /// Campos esperados: nombre (String), tagline (String), logoUrl (String, opcional),
  ///                   urlExterna (String, opcional), activo (bool)
  Future<void> _cargarSponsor() async {
    try {
      final coleccion = widget.circuito.esSushi ? 'circuitos_festivales' : 'circuitos';
      final doc = await FirebaseFirestore.instance
          .collection(coleccion).doc(widget.circuito.id)
          .collection('config').doc('sponsor')
          .get();
      if (!mounted) return;
      final data = doc.data();
      if (data != null && data['activo'] == true) {
        setState(() => _sponsor = data);
        // Reaplicar estilo tras el setState — el rebuild del GoogleMap puede borrar el estilo
        Future.microtask(() { if (mounted) _reaplicarEstilo(); });
      }
    } catch (_) {} // falla silenciosamente — el mapa sigue funcionando
  }

  Future<void> _reaplicarEstilo() async {
    final ctrl = _mapaCtrl;
    if (ctrl == null) return;
    try {
      await ctrl.setMapStyle(kRuteroMapStyle);
    } catch (e) {
      debugPrint('⚠️ setMapStyle (pasaporte) falló: $e');
    }
  }

  Future<void> _pedirPermisoUbicacion() async {
    try {
      var status = await Geolocator.checkPermission();
      if (status == LocationPermission.denied) {
        status = await Geolocator.requestPermission();
      }
      final ok = status == LocationPermission.whileInUse ||
          status == LocationPermission.always;
      // Al conceder el permiso se reconstruye el mapa para que aparezca el punto azul del comensal
      if (mounted && ok != _ubicOk) setState(() => _ubicOk = ok);
    } catch (_) {}
  }

  /// Genera un BitmapDescriptor en forma de pin con icono de museo dibujado en Canvas.
  /// Para circuitos de tipo 'museo' o 'museos': dibuja una fachada neoclásica (frontón + columnas).
  /// Para otros circuitos: usa el emoji de la parada (comportamiento original).
  static Future<BitmapDescriptor> _crearPinMuseo({
    required String emoji,
    required bool visitado,
    required bool esMuseo,  // true → icono arquitectónico; false → emoji
    Color colorVisitado = const Color(0xFFC9A84C),
  }) async {
    const double w = 76.0, h = 92.0, r = 30.0;
    final Offset center = Offset(w / 2, r + 7);

    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);

    // ── Sombra exterior ──
    canvas.drawCircle(
      Offset(center.dx, center.dy + 4), r + 2,
      Paint()
        ..color = Colors.black.withOpacity(0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    // ── Borde blanco exterior ──
    canvas.drawCircle(center, r + 3, Paint()..color = Colors.white);

    // ── Fondo del pin ──
    final Color fondo = visitado ? colorVisitado : const Color(0xFF3A3A3A);
    canvas.drawCircle(center, r, Paint()..color = fondo);

    // ── Anillo interior si visitado ──
    if (visitado) {
      canvas.drawCircle(center, r - 3,
        Paint()
          ..color = const Color(0xFF5BAD6F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0);
    }

    if (esMuseo) {
      // ── Icono arquitectónico: fachada neoclásica ──
      final iconColor = visitado ? Colors.white : const Color(0xFFBBBBBB);
      final paintIcon = Paint()
        ..color = iconColor
        ..style = PaintingStyle.fill;
      final paintStroke = Paint()
        ..color = iconColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round;

      final double cx = center.dx;
      final double cy = center.dy;

      // Escala relativa al radio
      const double sc = 0.72; // factor de escala visual
      final double bw = r * sc * 1.6;  // ancho base del edificio
      final double bh = r * sc * 1.1;  // alto del cuerpo
      final double th = r * sc * 0.35; // alto del frontón (triángulo)
      final double roofH = r * sc * 0.18; // banda del tejado
      final double baseH = r * sc * 0.2;  // escalón base

      final double left  = cx - bw / 2;
      final double right = cx + bw / 2;
      final double bodyTop = cy - bh / 2 + 1;
      final double bodyBot = cy + bh / 2;

      // Escalón base
      canvas.drawRect(
        Rect.fromLTWH(left - 2, bodyBot - baseH, bw + 4, baseH),
        paintIcon);

      // Cuerpo central
      canvas.drawRect(
        Rect.fromLTWH(left, bodyTop + th + roofH, bw, bh - th - roofH - baseH),
        paintIcon);

      // Banda horizontal sobre columnas (entablamento)
      canvas.drawRect(
        Rect.fromLTWH(left, bodyTop + th, bw, roofH),
        paintIcon);

      // Frontón triangular
      final fronton = Path()
        ..moveTo(cx, bodyTop)
        ..lineTo(right + 2, bodyTop + th)
        ..lineTo(left - 2, bodyTop + th)
        ..close();
      canvas.drawPath(fronton, paintIcon);

      // Columnas (5 columnas)
      const int nCols = 5;
      final double colW   = bw * 0.085;
      final double colH   = bh - th - roofH - baseH;
      final double colTop = bodyTop + th + roofH;
      final double gap    = (bw - nCols * colW) / (nCols + 1);
      for (int i = 0; i < nCols; i++) {
        final double colX = left + gap + i * (colW + gap);
        canvas.drawRect(
          Rect.fromLTWH(colX, colTop, colW, colH),
          paintIcon);
      }

      // Puerta central pequeña
      final double doorW = bw * 0.18;
      final double doorH = colH * 0.55;
      final double doorX = cx - doorW / 2;
      final double doorY = bodyBot - baseH - doorH;
      final doorPath = Path()
        ..addRRect(RRect.fromRectAndCorners(
          Rect.fromLTWH(doorX, doorY, doorW, doorH),
          topLeft: const Radius.circular(2),
          topRight: const Radius.circular(2)));
      canvas.drawPath(doorPath,
        Paint()..color = fondo); // recorte del fondo = "hueco" de la puerta
      canvas.drawPath(doorPath, paintStroke);

    } else {
      // ── Emoji centrado (circuitos no-museo) ──
      final tp = TextPainter(
        text: TextSpan(text: emoji, style: const TextStyle(fontSize: 24)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas,
        Offset(center.dx - tp.width / 2, center.dy - tp.height / 2 - 1));
    }

    // ── Badge de check (esquina inferior derecha) si visitado ──
    if (visitado) {
      final badgeCenter = Offset(center.dx + r * 0.52, center.dy + r * 0.52);
      canvas.drawCircle(badgeCenter, 9.5, Paint()..color = const Color(0xFF5BAD6F));
      canvas.drawCircle(badgeCenter, 9.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
      final check = TextPainter(
        text: const TextSpan(text: '✓',
          style: TextStyle(fontSize: 11, color: Colors.white,
            fontWeight: FontWeight.w900)),
        textDirection: TextDirection.ltr,
      )..layout();
      check.paint(canvas,
        Offset(badgeCenter.dx - check.width / 2,
               badgeCenter.dy - check.height / 2));
    }

    // ── Punta del pin ──
    final tri = Path()
      ..moveTo(w / 2 - 9, center.dy + r - 1)
      ..lineTo(w / 2, h - 4)
      ..lineTo(w / 2 + 9, center.dy + r - 1)
      ..close();
    canvas.drawPath(tri, Paint()..color = fondo);
    canvas.drawPath(tri,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);

    final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  Future<void> _inicializar() async {
    // Pre-generar los dos tipos de pins (visitado / pendiente)
    // con un emoji genérico de museo; luego se usa por parada
    final markers = <Marker>{};

    // ── Sushi: usar fighters como pines del mapa ──────────────────────────────
    if (widget.circuito.esSushi) {
      List<SushiFighter> fighters;
      try {
        final snap = await FirebaseFirestore.instance
            .collection('circuitos_festivales').doc(widget.circuito.id)
            .collection('paradas').orderBy('powerScore', descending: true)
            .get();
        final list = snap.docs
            .map((d) => SushiFighter.fromFirestore(d.id, d.data()))
            .where((f) => f.lat != 0 && f.lng != 0)
            .toList();
        fighters = list.isNotEmpty ? list : SushiFighter.demo;
      } catch (_) {
        fighters = SushiFighter.demo;
      }

      for (int idx = 0; idx < fighters.length; idx++) {
        final f = fighters[idx];
        // Visitado = el comensal ya hizo check-in/votó (la parada del pasaporte es la de la marca)
        final String llaveVisita = f.marcaId.isNotEmpty ? f.marcaId : f.id;
        final bool visitadoSushi = widget.progreso[llaveVisita] ?? false;
        final String cacheKey = 'sushi_${f.emoji}_${visitadoSushi ? 1 : 0}';
        if (!_pinCache.containsKey(cacheKey)) {
          try {
            _pinCache[cacheKey] = await _crearPinMuseo(
              emoji: f.emoji,
              visitado: visitadoSushi,
              esMuseo: false,
              colorVisitado: const Color(0xFFFFD700),
            );
          } catch (_) {
            _pinCache[cacheKey] = visitadoSushi
                ? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen)
                : BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
          }
        }
        final localIdx = idx;
        markers.add(Marker(
          markerId: MarkerId(f.id),
          position: LatLng(f.lat, f.lng),
          icon: _pinCache[cacheKey]!,
          infoWindow: InfoWindow(
            title: '${f.emoji} ${f.restaurante}',
            snippet: '${f.nombre} · ${f.barrio} · ⚡${f.powerScore.toStringAsFixed(1)}',
          ),
          onTap: () {
            final parada = ParadaCircuito(
              id: llaveVisita,
              sitioId: f.id,
              nombre: f.restaurante,
              descripcion: f.nombre,
              emoji: f.emoji,
              lat: f.lat, lng: f.lng,
              barrio: f.barrio,
              zona: 'sushi',
              puntosCheckin: 150,
            );
            setState(() => _paradaSeleccionada = parada);
          },
        ));
      }

      // ── Carrusel: fighters con imagenUrl (foto del plato), cualquiera sirve ──
      // Todos los restaurantes con coordenadas; los que aún no tienen foto
      // muestran su emoji en la tarjeta (se pueden ir validando mientras llegan las fotos).
      final conFoto = fighters.where((f) => !(f.lat == 0 && f.lng == 0)).toList();

      // Centro: centroide de los fighters con coords reales (lat != 0)
      final conCoords = fighters.where((f) => f.lat != 0).toList();
      final LatLng centroSushi;
      if (conCoords.isNotEmpty) {
        final double sumLat = conCoords.map((f) => f.lat).reduce((a, b) => a + b);
        final double sumLng = conCoords.map((f) => f.lng).reduce((a, b) => a + b);
        centroSushi = LatLng(sumLat / conCoords.length, sumLng / conCoords.length);
      } else {
        centroSushi = const LatLng(6.2200, -75.5750);
      }

      if (mounted) {
        setState(() {
          _markers = markers;
          _cargando = false;
          _fightersCarrusel = conFoto;
          _fightersTodos = fighters;
        });
        await Future.delayed(const Duration(milliseconds: 400));
        _mapaCtrl?.animateCamera(CameraUpdate.newLatLngZoom(centroSushi, 12.5));
      }
      return;
    }
    // ── Fin bloque Sushi ──────────────────────────────────────────────────────

    // Circuitos de museos usan el ícono arquitectónico; los demás usan el emoji
    final bool esCircuitoMuseo = widget.circuito.tipo == 'museo' ||
        widget.circuito.tipo == 'museos' ||
        widget.circuito.id.contains('museo');
    final bool esCircuitoCerveza = widget.circuito.esCerveza;

    for (final parada in widget.circuito.paradas) {
      // Sin coordenadas válidas no hay pin (evita marcadores en 0,0)
      if (parada.lat == 0 && parada.lng == 0) continue;
      final visitado = widget.progreso[parada.id] ?? false;
      // Cerveza: forzar emoji 🍺 en todos los pines
      final String pinEmoji = esCircuitoCerveza ? '🍺' : parada.emoji;
      // Incluir tipo en cacheKey para diferenciar museo vs rock vs cerveza
      final cacheKey = '${esCircuitoMuseo ? 'museo' : pinEmoji}_${visitado ? 'v' : 'p'}';

      if (!_pinCache.containsKey(cacheKey)) {
        try {
          _pinCache[cacheKey] = await _crearPinMuseo(
            emoji: pinEmoji,
            visitado: visitado,
            esMuseo: esCircuitoMuseo,
            colorVisitado: widget.circuito.colorGradienteA);
        } catch (_) {
          _pinCache[cacheKey] = visitado
              ? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow)
              : BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure);
        }
      }

      markers.add(Marker(
        markerId: MarkerId(parada.id),
        position: LatLng(parada.lat, parada.lng),
        icon: _pinCache[cacheKey]!,
        infoWindow: InfoWindow(
          title: parada.nombre,
          snippet: visitado ? t('✓ Visitado', '✓ Visited') : t('Sin visitar', 'Not visited'),
        ),
        onTap: () => setState(() => _paradaSeleccionada = parada),
      ));
    }

    // ── Carrusel Rock: paradas con fotoFachada ───────────────────────────────
    // Todos los bares con coordenadas; los que aún no tienen foto muestran emoji.
    final conFotoRock = widget.circuito.paradas
        .where((p) => !(p.lat == 0 && p.lng == 0))
        .toList();

    if (mounted) {
      setState(() {
        _markers = markers;
        _cargando = false;
        _baresConFoto = conFotoRock;
      });
      // El GoogleMap aparece por primera vez aquí (_cargando false → widget visible).
      // Dar tiempo al SDK para inicializarse y luego aplicar el estilo.
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) _reaplicarEstilo();
      });
    }
  }

  /// Centro del mapa = centroide de todas las paradas (o Medellín para Sushi)
  LatLng get _centroMapa {
    if (widget.circuito.esSushi) return const LatLng(6.2200, -75.5750); // centroide MDE
    if (widget.circuito.paradas.isEmpty) return const LatLng(6.2442, -75.5812);
    final validas = widget.circuito.paradas
        .where((p) => !(p.lat == 0 && p.lng == 0)).toList();
    if (validas.isEmpty) return const LatLng(6.2442, -75.5812);
    double sumLat = 0, sumLng = 0;
    for (final p in validas) {
      sumLat += p.lat; sumLng += p.lng;
    }
    return LatLng(sumLat / validas.length, sumLng / validas.length);
  }

  int get _visitadas => widget.progreso.values.where((v) => v).length;

  @override
  Widget build(BuildContext context) {
    final c = widget.circuito;
    final Color acento = c.colorGradienteA;
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Stack(children: [
        // Mapa
        _cargando
          ? Center(child: CircularProgressIndicator(color: acento))
          : GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _centroMapa, zoom: 13.5),
              markers: _markers,
              mapType: MapType.normal,
              myLocationEnabled: _ubicOk,
              myLocationButtonEnabled: false,   // ← desactivado: botón nativo queda bajo batería
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              style: kRuteroMapStyle,
              onMapCreated: (ctrl) {
                _mapaCtrl = ctrl;
                Future.delayed(const Duration(milliseconds: 400), () {
                  if (mounted) _reaplicarEstilo();
                });
                Future.delayed(const Duration(milliseconds: 1200), () {
                  if (mounted) _reaplicarEstilo();
                });
              },
              onCameraIdle: () { if (_mapaCtrl != null) _reaplicarEstilo(); },
              onTap: (_) => setState(() => _paradaSeleccionada = null),
            ),

        // AppBar flotante
        Positioned(
          top: 0, left: 0, right: 0,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [RDSColor.base, RDSColor.base.withOpacity(0)],
                begin: Alignment.topCenter, end: Alignment.bottomCenter)),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: RDSColor.card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: acento.withOpacity(0.3))),
                      child: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white, size: 15))),
                  const SizedBox(width: 10),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(c.nombre,
                        style: TextStyle(
                          color: RDSColor.textPrimary,
                          fontSize: 14, fontWeight: FontWeight.w800,
                          fontFamily: (c.tipo == 'musico' || c.esCerveza) ? 'SpaceGrotesk' : null)),
                      Text(t('$_visitadas / ${c.paradasTotal} ${c.tipo == "musico" ? "bares" : c.esCerveza ? "cervecerías" : "paradas"} visitados',
                            '$_visitadas / ${c.paradasTotal} ${c.tipo == "musico" ? "bars" : c.esCerveza ? "breweries" : "stops"} visited'),
                        style: TextStyle(
                          color: (c.tipo == 'musico' || c.esCerveza)
                              ? acento.withOpacity(0.65)
                              : RDSColor.textMuted,
                          fontSize: 11,
                          fontFamily: c.tipo == 'musico' ? 'SpaceGrotesk' : null)),
                    ])),
                  // Leyenda mini
                  Row(children: [
                    _LeyendaPin(color: acento, label: 'Visitado'),
                    const SizedBox(width: 8),
                    _LeyendaPin(color: const Color(0xFF4A4A4A), label: 'Pendiente'),
                  ]),
                ])))),
        ),

        // ── Banner sponsor del circuito — aparece solo si está activo en Firestore ──
        if (_sponsor != null)
          Positioned(
            top: 0, left: 0, right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 68), // deja espacio al AppBar flotante
                child: _BannerSponsorCircuito(
                  sponsor: _sponsor!,
                  acento: acento,
                ),
              ),
            ),
          ),

        // ── Botón "Mi ubicación" — esquina inferior IZQUIERDA (SOS ocupa la derecha) ──
        Positioned(
          bottom: _paradaSeleccionada != null
              ? 190
              : (c.esSushi && _fightersCarrusel.isNotEmpty ? 160
                  : (c.tipo == 'musico' && _baresConFoto.isNotEmpty ? 160 : 32)),
          left: 16,
          child: GestureDetector(
            onTap: () async {
              try {
                final pos = await Geolocator.getCurrentPosition(
                  desiredAccuracy: LocationAccuracy.high);
                _mapaCtrl?.animateCamera(CameraUpdate.newLatLngZoom(
                  LatLng(pos.latitude, pos.longitude), 15.5));
              } catch (_) {}
            },
            child: Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: RDSColor.card,
                shape: BoxShape.circle,
                border: Border.all(color: acento.withOpacity(0.35)),
                boxShadow: [BoxShadow(
                  color: Colors.black.withOpacity(0.35),
                  blurRadius: 8, offset: const Offset(0, 3))]),
              child: Icon(Icons.my_location_rounded,
                color: acento, size: 20)),
          ),
        ),

        // ── Carrusel de fotos de restaurantes Sushi (parte inferior del mapa) ──
        if (c.esSushi && _fightersCarrusel.isNotEmpty)
          Positioned(
            bottom: _paradaSeleccionada != null ? 180 : 24,
            left: 0, right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 118,
                  child: PageView.builder(
                    controller: _carruselCtrl,
                    itemCount: _fightersCarrusel.length,
                    onPageChanged: (i) => setState(() => _carruselIdx = i),
                    itemBuilder: (ctx, i) {
                      final f = _fightersCarrusel[i];
                      return GestureDetector(
                        onTap: () {
                          // Centrar mapa en el restaurante seleccionado
                          if (f.lat != 0) {
                            _mapaCtrl?.animateCamera(
                              CameraUpdate.newLatLngZoom(LatLng(f.lat, f.lng), 15.5));
                          }
                          setState(() => _paradaSeleccionada = ParadaCircuito(
                            id: f.id, sitioId: f.id,
                            nombre: f.restaurante,
                            descripcion: _platoDe(f),
                            emoji: f.emoji,
                            lat: f.lat, lng: f.lng,
                            barrio: f.barrio, zona: 'sushi',
                            puntosCheckin: 150,
                          ));
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: _carruselIdx == i ? 0 : 8),
                          decoration: BoxDecoration(
                            color: RDSColor.card,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _carruselIdx == i
                                  ? acento.withOpacity(0.7)
                                  : RDSColor.surface,
                              width: _carruselIdx == i ? 1.5 : 1),
                            boxShadow: [BoxShadow(
                              color: Colors.black.withOpacity(0.4),
                              blurRadius: 10, offset: const Offset(0, 4))]),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Stack(children: [
                              // Foto del plato
                              Positioned.fill(
                                child: _fotoDe(f).isEmpty
                                  ? Container(
                                      color: RDSColor.surface,
                                      child: Center(child: Text(f.emoji,
                                        style: const TextStyle(fontSize: 36))))
                                  : Image(image: CachedNetworkImageProvider(_fotoDe(f)),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: RDSColor.surface,
                                    child: Center(child: Text(f.emoji,
                                      style: const TextStyle(fontSize: 36)))),
                                )),
                              // Gradiente + info en la parte inferior
                              Positioned(
                                bottom: 0, left: 0, right: 0,
                                child: Container(
                                  padding: const EdgeInsets.fromLTRB(10, 20, 10, 8),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        Colors.black.withOpacity(0.78)],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter)),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(f.restaurante,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800),
                                        maxLines: 1, overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 2),
                                      Row(children: [
                                        Text('${f.emoji} ',
                                          style: const TextStyle(fontSize: 10)),
                                        Expanded(child: Text(_platoDe(f),
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 10),
                                          maxLines: 1, overflow: TextOverflow.ellipsis)),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFD700).withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(
                                              color: const Color(0xFFFFD700).withOpacity(0.5))),
                                          child: Text('⚡${f.powerScore.toStringAsFixed(1)}',
                                            style: const TextStyle(
                                              color: Color(0xFFFFD700),
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700))),
                                      ]),
                                    ]))),
                              // Badge barrio top-right
                              Positioned(
                                top: 8, right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.55),
                                    borderRadius: BorderRadius.circular(8)),
                                  child: Text(f.barrio,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600)))),
                            ]))),
                      );
                    },
                  ),
                ),
                // Indicadores de página (dots)
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_fightersCarrusel.length, (i) =>
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      width: _carruselIdx == i ? 16 : 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: _carruselIdx == i
                            ? acento
                            : Colors.white.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(3)))),
                ),
              ],
            ),
          ),

        // ── Carrusel de fachadas de bares Rock (parte inferior del mapa) ──────
        if (c.tipo == 'musico' && _baresConFoto.isNotEmpty)
          Positioned(
            bottom: _paradaSeleccionada != null ? 180 : 24,
            left: 0, right: 0,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                height: 118,
                child: PageView.builder(
                  controller: _baresCarruselCtrl,
                  itemCount: _baresConFoto.length,
                  onPageChanged: (i) => setState(() => _baresCarruselIdx = i),
                  itemBuilder: (ctx, i) {
                    final bar = _baresConFoto[i];
                    final visitado = widget.progreso[bar.id] ?? false;
                    return GestureDetector(
                      onTap: () {
                        if (bar.lat != 0) {
                          _mapaCtrl?.animateCamera(
                            CameraUpdate.newLatLngZoom(LatLng(bar.lat, bar.lng), 15.5));
                        }
                        setState(() => _paradaSeleccionada = bar);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: _baresCarruselIdx == i ? 0 : 8),
                        decoration: BoxDecoration(
                          color: RDSColor.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _baresCarruselIdx == i
                                ? acento.withOpacity(0.7)
                                : RDSColor.surface,
                            width: _baresCarruselIdx == i ? 1.5 : 1),
                          boxShadow: [BoxShadow(
                            color: Colors.black.withOpacity(0.4),
                            blurRadius: 10, offset: const Offset(0, 4))]),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Stack(children: [
                            // Foto de fachada
                            Positioned.fill(child: bar.fotoFachada.isEmpty
                              ? Container(
                                  color: RDSColor.surface,
                                  child: Center(child: Text(bar.emoji,
                                    style: const TextStyle(fontSize: 36))))
                              : Image(image: CachedNetworkImageProvider(bar.fotoFachada),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: RDSColor.surface,
                                    child: Center(child: Text(bar.emoji,
                                      style: const TextStyle(fontSize: 36)))),
                                )),
                            // Gradiente + info inferior
                            Positioned(
                              bottom: 0, left: 0, right: 0,
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(10, 20, 10, 8),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withOpacity(0.80)],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter)),
                                child: Row(children: [
                                  Expanded(child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(bar.nombre,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12, fontWeight: FontWeight.w800,
                                          fontFamily: 'SpaceGrotesk'),
                                        maxLines: 1, overflow: TextOverflow.ellipsis),
                                      if (bar.barrio.isNotEmpty)
                                        Text(bar.barrio,
                                          style: const TextStyle(
                                            color: Colors.white60, fontSize: 10)),
                                    ])),
                                  if (visitado)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: acento.withOpacity(0.25),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: acento.withOpacity(0.6))),
                                      child: Text('✓',
                                        style: TextStyle(
                                          color: acento, fontSize: 11,
                                          fontWeight: FontWeight.w900))),
                                ]))),
                            // Badge emoji top-right
                            Positioned(
                              top: 8, right: 8,
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.55),
                                  borderRadius: BorderRadius.circular(8)),
                                child: Text(bar.emoji,
                                  style: const TextStyle(fontSize: 16)))),
                          ]))));
                  }),
              ),
              const SizedBox(height: 6),
              // Dots indicadores
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_baresConFoto.length, (i) =>
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    width: _baresCarruselIdx == i ? 16 : 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: _baresCarruselIdx == i
                          ? acento
                          : Colors.white.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(3))))),
            ])),

        // Tarjeta info parada seleccionada — toca para abrir detalle, X para cerrar
        if (_paradaSeleccionada != null)
          Positioned(
            bottom: 24, left: 16, right: 16,
            child: GestureDetector(
              onTap: () async {
                final parada   = _paradaSeleccionada!;
                final visitada = widget.progreso[parada.id] ?? false;
                // Sushi: ir directo a la pantalla de detalle del fighter
                if (widget.circuito.esSushi) {
                  final idx = _fightersTodos.indexWhere((f) => f.id == parada.id || (f.marcaId.isNotEmpty && f.marcaId == parada.id));
                  if (idx >= 0) {
                    await RuteroNav.push(
                      context,
                      SushiFighterDetalleScreen(
                        // Varias sedes de una marca = un solo participante (todas sus sedes juntas)
                        fighter: (() {
                          final tocado = _fightersTodos[idx];
                          if (tocado.marca.isEmpty) return tocado;
                          final unido = SushiFighter.agruparPorMarca(_fightersTodos)
                              .where((x) => x.marca == tocado.marca);
                          return unido.isNotEmpty ? unido.first : tocado;
                        })(),
                        rank: idx + 1,
                        circuito: widget.circuito,
                      ),
                    );
                    return;
                  }
                }
                await RuteroNav.push(
                  context,
                  PasaporteParadaScreen(
                    circuito: widget.circuito,
                    parada:   parada,
                    visitada: visitada,
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: RDSColor.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: (widget.progreso[_paradaSeleccionada!.id] ?? false)
                        ? acento.withOpacity(0.5)
                        : RDSColor.surface)),
                child: Row(children: [
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      color: (widget.progreso[_paradaSeleccionada!.id] ?? false)
                          ? RDSColor.gold.withOpacity(0.15)
                          : RDSColor.surface,
                      borderRadius: BorderRadius.circular(12)),
                    child: Center(child: Text(_paradaSeleccionada!.emoji,
                      style: const TextStyle(fontSize: 26)))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_paradaSeleccionada!.nombre,
                        style: TextStyle(
                          color: RDSColor.textPrimary,
                          fontSize: 14, fontWeight: FontWeight.w700,
                          fontFamily: c.tipo == 'musico' ? 'SpaceGrotesk' : null)),
                      const SizedBox(height: 4),
                      Row(children: [
                        if (widget.progreso[_paradaSeleccionada!.id] ?? false) ...[
                          const Icon(Icons.check_circle_rounded,
                            color: RDSColor.green, size: 13),
                          const SizedBox(width: 4),
                          const Text('Visitado',
                            style: TextStyle(color: RDSColor.green, fontSize: 11,
                              fontWeight: FontWeight.w600)),
                        ] else ...[
                          const Icon(Icons.radio_button_unchecked_rounded,
                            color: RDSColor.textMuted, size: 13),
                          const SizedBox(width: 4),
                          Text(t('Sin visitar', 'Not visited'),
                            style: TextStyle(color: RDSColor.textMuted, fontSize: 11)),
                        ],
                      ]),
                    ])),
                  // Chevron → indica que se puede abrir el detalle
                  const Icon(Icons.chevron_right_rounded,
                    color: RDSColor.textMuted, size: 20),
                  const SizedBox(width: 4),
                  // X para cerrar sin navegar
                  GestureDetector(
                    onTap: () => setState(() => _paradaSeleccionada = null),
                    child: const Icon(Icons.close_rounded,
                      color: RDSColor.textMuted, size: 18)),
                ]))),
          ),
      ]),
    );
  }
}

Widget _LeyendaPin({required Color color, required String label}) =>
  Row(mainAxisSize: MainAxisSize.min, children: [
    Container(
      width: 10, height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(color: RDSColor.textMuted, fontSize: 10)),
  ]);

// ─────────────────────────────────────────────────────────────────────────────
//  _BannerSponsorCircuito
//  Strip horizontal con el sponsor del circuito.
//  Se muestra SOLO si el doc circuitos/{id}/config/sponsor existe y activo=true.
//  Campos Firestore: nombre, tagline, logoUrl (opcional), urlExterna (opcional)
// ─────────────────────────────────────────────────────────────────────────────
class _BannerSponsorCircuito extends StatelessWidget {
  final Map<String, dynamic> sponsor;
  final Color acento;
  const _BannerSponsorCircuito({required this.sponsor, required this.acento});

  @override
  Widget build(BuildContext context) {
    final nombre    = sponsor['nombre']    as String? ?? '';
    final tagline   = sponsor['tagline']   as String? ?? '';
    final logoUrl   = sponsor['logoUrl']   as String? ?? '';
    final urlExt    = sponsor['urlExterna'] as String? ?? '';

    Widget inner = Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: RDSColor.card.withOpacity(0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: acento.withOpacity(0.35)),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(0.25),
          blurRadius: 8, offset: const Offset(0, 2))]),
      child: Row(children: [
        // Logo o marca placeholder
        if (logoUrl.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image(image: CachedNetworkImageProvider(logoUrl),
              width: 32, height: 32, fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                const Text('🍺', style: TextStyle(fontSize: 22))))
        else if (nombre.isNotEmpty)
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: acento.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: acento.withOpacity(0.3))),
            child: const Center(
              child: Text('🍺', style: TextStyle(fontSize: 20))))
        else
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: acento.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: acento.withOpacity(0.3))),
            child: const Center(
              child: Text('🍺', style: TextStyle(fontSize: 20)))),
        const SizedBox(width: 10),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              nombre.isNotEmpty ? nombre : 'Perno Lager',
              style: const TextStyle(color: RDSColor.textPrimary,
                fontSize: 12, fontWeight: FontWeight.w800,
                fontFamily: 'SpaceGrotesk', letterSpacing: -0.3)),
            Text(
              tagline.isNotEmpty ? tagline : t('La cerveza del rock medellinense 🤘', 'The beer of Medellín rock 🤘'),
              style: TextStyle(color: acento.withOpacity(0.75),
                fontSize: 10, fontFamily: 'SpaceGrotesk')),
          ])),
        // Badge "Patrocinador Oficial"
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: acento.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: acento.withOpacity(0.45))),
          child: Text('Patrocinador\nOficial',
            textAlign: TextAlign.center,
            style: TextStyle(color: acento,
              fontSize: 8, fontWeight: FontWeight.w800,
              fontFamily: 'SpaceGrotesk', letterSpacing: 0.3,
              height: 1.3))),
      ]));

    // Si tiene URL externa, hacerlo tappable
    if (urlExt.isNotEmpty) {
      return GestureDetector(
        onTap: () async {
          final uri = Uri.tryParse(urlExt);
          if (uri != null && await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
        child: inner);
    }
    return inner;
  }
}

// ─────────────────────────────────────────────────────────────────────────────

Widget _PasTabFiltro(String label, String valor, String activo, VoidCallback onTap,
    {bool esRock = false, Color acento = RDSColor.gold}) {
  final sel = valor == activo;
  // Rock: tab activo usa acento del circuito (rojo) con borde; inactivo es superficie oscura
  return GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: esRock
            ? (sel ? acento.withOpacity(0.18) : RDSColor.surface)
            : (sel ? RDSColor.gold : RDSColor.surface),
        borderRadius: BorderRadius.circular(20),
        border: esRock
            ? Border.all(
                color: sel ? acento.withOpacity(0.65) : Colors.transparent,
                width: 1.2)
            : null),
      child: Text(label,
        style: TextStyle(
          color: esRock
              ? (sel ? acento : RDSColor.textMuted)
              : (sel ? Colors.black : RDSColor.textMuted),
          fontSize: 12, fontWeight: FontWeight.w700,
          fontFamily: esRock ? 'SpaceGrotesk' : null))));
}

Widget _PasBadgeModo(ModoValidacion modo) {
  switch (modo) {
    case ModoValidacion.gpsQr:      return _PasBadgeChip('QR', Icons.qr_code_rounded);
    case ModoValidacion.gpsKeyword: return _PasBadgeChip('Keyword', Icons.key_rounded);
    default:                        return _PasBadgeChip('GPS', Icons.location_on_rounded);
  }
}

Widget _PasBadgeChip(String label, IconData icon) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
  decoration: BoxDecoration(
    color: RDSColor.surface, borderRadius: BorderRadius.circular(8)),
  child: Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 10, color: RDSColor.textMuted),
    const SizedBox(width: 3),
    Text(label, style: TextStyle(color: RDSColor.textMuted, fontSize: 10,
      fontWeight: FontWeight.w600)),
  ]));

// Ícono circular compacto para la fila de redes sociales en PasaporteParadaScreen
class _RedSocialIcono extends StatelessWidget {
  final IconData icono;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;
  const _RedSocialIcono({
    required this.icono, required this.color,
    required this.tooltip, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Tooltip(
      message: tooltip,
      child: Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          shape: BoxShape.circle,
          border: Border.all(color: color.withOpacity(0.35))),
        child: Icon(icono, size: 18, color: color))));
}

class _RedSocialBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color colorBg;
  final Color colorBorder;
  final Color colorText;
  final VoidCallback onTap;
  const _RedSocialBtn({
    required this.icon, required this.label,
    required this.colorBg, required this.colorBorder,
    required this.colorText, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorBorder)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: colorText),
        const SizedBox(width: 6),
        Text(label,
          style: TextStyle(color: colorText, fontSize: 12,
            fontWeight: FontWeight.w700, fontFamily: 'SpaceGrotesk')),
      ])));
}

// ─────────────────────────────────────────────────────────────────────────────
//  PasaporteParadaScreen — Detalle + check-in GPS / QR / Keyword
// ─────────────────────────────────────────────────────────────────────────────

class PasaporteParadaScreen extends StatefulWidget {
  final CircuitoFestival circuito;
  final ParadaCircuito parada;
  final bool visitada;
  const PasaporteParadaScreen({
    super.key, required this.circuito,
    required this.parada, required this.visitada});
  @override
  State<PasaporteParadaScreen> createState() => _PasaporteParadaScreenState();
}

/// Días de vigencia de la clave semanal de un bar (Rock). Pasado ese tiempo hay que generar otra.
const int kClaveDiasValidez = 7;

class _PasaporteParadaScreenState extends State<PasaporteParadaScreen> {
  bool _checkinHecho = false;
  bool _procesando = false;
  bool _dentroDelRadio = false;
  String? _gpsErrorMsg; // mensaje de error GPS para Rock (null = sin intento)
  Position? _posActual;
  // Fallback por código cuando el GPS falla
  bool _fallbackIntentado = false; // true → mostrar enlace "¿Problemas con GPS?"
  final _fallbackCodigoCtrl = TextEditingController();
  final _keywordCtrl = TextEditingController();
  String? _errorKeyword;
  // Keyword semanal dinámica — cargada desde Firestore
  // Si Firestore no tiene el doc, se usa keywordHash del seed como fallback
  String? _keywordSemana;
  // p11: la clave del bar vence a los kClaveDiasValidez días de generada
  bool _keywordVencida = false;
  // Carrusel de fotos
  final _pageCtrl = PageController();
  int _fotoActual = 0;
  // Misión épica
  final _pickerMision = ImagePicker();
  bool _generandoMision = false;
  bool _misionCumplida = false;

  // Trivia
  bool _triviaDisponible = false;
  bool _triviaCompletada = false;
  bool _triviaAcertada = false;

  // Votación sushi (solo circuitos con esSushi == true)
  bool _votoSushiDisponible = false;
  bool _votoSushiCompletado = false;
  Map<String, int>? _votoSushiDimensiones; // {presentacion, sabor, originalidad}

  // Parada local — se recarga desde Firestore al volver de gestión
  ParadaCircuito? _paradaLocal;
  ParadaCircuito get p => _paradaLocal ?? widget.parada;

  Future<void> _recargarParada() async {
    try {
      final snap = await FirebaseFirestore.instance
        .collection('circuitos_festivales')
        .doc(widget.circuito.id)
        .collection('paradas')
        .doc(widget.parada.id)
        .get();
      if (snap.exists && mounted) {
        setState(() {
          _paradaLocal = ParadaCircuito.fromFirestore(snap.id, snap.data()!);
        });
      }
    } catch (e) {
      debugPrint('⚠️ _recargarParada error: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _checkinHecho = widget.visitada;
    unawaited(RuteroAnalytics.pantallaVista('parada_${widget.parada.id}'));
    _verificarGPS();
    _cargarKeywordSemana();
    if (_checkinHecho) _verificarTrivia();
    _verificarMisionCumplida();
    if ((_checkinHecho || kModoDemo) && widget.circuito.esSushi) _verificarVotoSushi();
  }

  /// Verifica si el usuario ya cumplió la misión épica de esta parada.
  Future<void> _verificarMisionCumplida() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('usuarios').doc(uid)
          .collection('pasaportes').doc(widget.circuito.id)
          .collection('paradas').doc(widget.parada.id)
          .get();
      final cumplida = doc.data()?['misionEpicaCumplida'] == true;
      if (mounted && cumplida) setState(() => _misionCumplida = true);
    } catch (_) {}
  }

  /// Registra la misión épica en Firestore (una sola vez) y suma 75 puntos.
  Future<void> _registrarMisionFirestore() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;
    const puntosMision = 75;
    try {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      // Marcar misión cumplida en la parada del usuario
      final paradaRef = db.collection('usuarios').doc(uid)
          .collection('pasaportes').doc(widget.circuito.id)
          .collection('paradas').doc(widget.parada.id);
      batch.set(paradaRef, {
        'misionEpicaCumplida': true,
        'misionEpicaTimestamp': FieldValue.serverTimestamp(),
        'puntosMision': puntosMision,
      }, SetOptions(merge: true));
      // Acumular puntos en el doc del circuito
      final circuitoRef = db.collection('usuarios').doc(uid)
          .collection('pasaportes').doc(widget.circuito.id);
      batch.set(circuitoRef, {
        'puntosTotal': FieldValue.increment(puntosMision),
        'ultimaActividad': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      // Sumar al perfil global
      batch.set(db.collection('usuarios').doc(uid), {
        'puntosTotal': FieldValue.increment(puntosMision),
      }, SetOptions(merge: true));
      await batch.commit();
      if (mounted) setState(() => _misionCumplida = true);
    } catch (e) {
      debugPrint('Error registrando misión épica: $e');
    }
  }

  /// Widget de horario visual para Rock: ilumina el día actual con acento rojo.
  /// Mismo comportamiento que _buildHorariosGrid del Sushi, con acento configurable.
  /// Formatea una franja de horario: primera letra en mayúscula y, en inglés,
  /// traduce días ("lunes: cerrado" → "Monday: Closed").
  String _fmtFranja(String f) {
    var x = f.trim();
    if (kLang == 'en') {
      const dias = {
        'lunes': 'Monday', 'martes': 'Tuesday', 'miércoles': 'Wednesday', 'miercoles': 'Wednesday',
        'jueves': 'Thursday', 'viernes': 'Friday', 'sábado': 'Saturday', 'sabado': 'Saturday',
        'domingo': 'Sunday', 'lun': 'Mon', 'mar': 'Tue', 'mié': 'Wed', 'mie': 'Wed',
        'jue': 'Thu', 'vie': 'Fri', 'sáb': 'Sat', 'sab': 'Sat', 'dom': 'Sun',
        'cerrado': 'Closed', 'todos los días': 'Every day',
      };
      dias.forEach((es, en) {
        x = x.replaceAllMapped(
          RegExp('(?<![A-Za-zÁÉÍÓÚáéíóúñ])' + es + r'(?![A-Za-zÁÉÍÓÚáéíóúñ])', caseSensitive: false),
          (_) => en);
      });
    }
    if (x.isNotEmpty) x = x[0].toUpperCase() + x.substring(1);
    return x.replaceAllMapped(RegExp(r'(:\s+)(cerrado)', caseSensitive: false), (m) => '${m[1]}${kLang == 'en' ? 'Closed' : 'Cerrado'}');
  }

  Widget _buildHorarioRock(String horarioRaw, Color acento) {
    final franjas = horarioRaw
        .split(RegExp(r'[,;\n|]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final diasSemana = ['', 'lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
    final hoy = diasSemana[DateTime.now().weekday];

    bool esHoyFn(String franja) {
      final f = franja.toLowerCase();
      return f.contains(hoy) ||
          (hoy == 'sáb' && (f.contains('sab') || f.contains('sáb'))) ||
          (hoy == 'mié' && (f.contains('mie') || f.contains('mié')));
    }

    if (franjas.length == 1) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: acento.withOpacity(0.07),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: acento.withOpacity(0.3))),
        child: Row(children: [
          Icon(Icons.access_time_rounded, color: acento, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(_fmtFranja(franjas.first),
            style: TextStyle(fontSize: 14, color: RDSColor.textPrimary,
              fontWeight: FontWeight.w600))),
        ]));
    }

    return Column(children: franjas.asMap().entries.map((entry) {
      final i = entry.key;
      final franjaOrig = entry.value;
      final esHoy = esHoyFn(franjaOrig);
      final franja = _fmtFranja(franjaOrig);

      String diasParte = '';
      String horaParte = franja;
      final sepIdx = franja.indexOf(RegExp(r'\d'));
      if (sepIdx > 1) {
        diasParte = franja.substring(0, sepIdx).trim().replaceAll(RegExp(r'[-–:]+$'), '').trim();
        horaParte = franja.substring(sepIdx).trim();
      }

      return Container(
        margin: EdgeInsets.only(bottom: i < franjas.length - 1 ? 5 : 0),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: esHoy ? acento.withOpacity(0.12) : acento.withOpacity(0.04),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: esHoy ? acento.withOpacity(0.7) : acento.withOpacity(0.18),
            width: esHoy ? 1.5 : 1.0)),
        child: Row(children: [
          Icon(
            esHoy ? Icons.today_rounded : Icons.access_time_outlined,
            color: esHoy ? acento : RDSColor.textMuted,
            size: 17),
          const SizedBox(width: 10),
          Expanded(child: diasParte.isNotEmpty
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(diasParte.toUpperCase(),
                  style: TextStyle(fontSize: 10, color: RDSColor.textMuted,
                    fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                const SizedBox(height: 2),
                Text(horaParte,
                  style: TextStyle(fontSize: 13,
                    color: esHoy ? acento : RDSColor.textPrimary,
                    fontWeight: esHoy ? FontWeight.w700 : FontWeight.w500)),
              ])
            : Text(franja,
                style: TextStyle(fontSize: 13,
                  color: esHoy ? acento : RDSColor.textPrimary,
                  fontWeight: esHoy ? FontWeight.w700 : FontWeight.w500))),
          if (esHoy)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: acento, borderRadius: BorderRadius.circular(3)),
              child: const Text('HOY',
                style: TextStyle(fontSize: 9, color: Colors.white,
                  fontWeight: FontWeight.w900))),
        ]));
    }).toList());
  }

  /// Convierte el texto de horario a un formato legible para mostrar en pantalla.
  ///
  /// Formato pipe → muestra sólo los días que NO son cerrado, en columnas compactas.
  /// Ej: "lunes: cerrado | viernes: 18:00–02:00 | sabado: 18:00–03:00"
  ///   → "Vie  18:00 – 02:00\nSáb  18:00 – 03:00"
  ///
  /// Formato rango → retorna el texto tal cual (ya es legible).
  String _formatearHorario(String horario) {
    if (!horario.contains('|')) return horario; // formato rango → sin cambio

    const abrevDia = {
      'lunes': 'Lun', 'martes': 'Mar', 'miercoles': 'Mié', 'miércoles': 'Mié',
      'jueves': 'Jue', 'viernes': 'Vie', 'sabado': 'Sáb', 'sábado': 'Sáb',
      'domingo': 'Dom',
    };
    const ordenDias = [
      'lunes', 'martes', 'miercoles', 'miércoles',
      'jueves', 'viernes', 'sabado', 'sábado', 'domingo',
    ];
    const diaWeekday = {
      'lunes': 1, 'martes': 2, 'miercoles': 3, 'miércoles': 3,
      'jueves': 4, 'viernes': 5, 'sabado': 6, 'sábado': 6, 'domingo': 7,
    };

    final hoy = DateTime.now().weekday;
    final mapa = <String, String>{};
    for (final parte in horario.split('|')) {
      final seg = parte.trim().toLowerCase();
      final idx = seg.indexOf(':');
      if (idx < 0) continue;
      final dia   = seg.substring(0, idx).trim();
      final valor = seg.substring(idx + 1).trim();
      mapa[dia] = valor;
    }

    final lineas = <String>[];
    for (final dia in ordenDias) {
      if (!mapa.containsKey(dia)) continue;
      // evitar duplicados (miercoles / miércoles)
      if (dia == 'miercoles' && mapa.containsKey('miércoles')) continue;
      if (dia == 'sabado'    && mapa.containsKey('sábado'))    continue;
      final valor  = mapa[dia]!;
      final abrev  = abrevDia[dia] ?? dia;
      final esHoy  = (diaWeekday[dia] ?? -1) == hoy;
      final sufijo = esHoy ? ' ◀' : '';
      if (valor == 'cerrado' || valor.isEmpty) {
        lineas.add('$abrev  Cerrado$sufijo');
      } else {
        lineas.add('$abrev  $valor$sufijo');
      }
    }

    if (lineas.isEmpty) return horario;
    return lineas.join('\n');
  }

  /// Verifica si el bar está abierto según su campo `horario`.
  ///
  /// Soporta dos formatos:
  ///   A) Formato seed (rango de días):  "Mar–Dom: 4pm – 2am" / "Lun–Dom: 5pm – 3am"
  ///   B) Formato form (pipe-separado):  "lunes: cerrado | martes: 18:00–02:00 | ..."
  ///
  /// Retorna true si la hora actual cae dentro del rango del día de hoy,
  /// o si el formato no se puede parsear (evita bloquear por error de parsing).
  bool _dentroDeHorario() {
    final horario = widget.parada.horario;
    if (horario.isEmpty) return true;

    try {
      // ── Formato B: pipe-separado ───────────────────────────────────────────
      if (horario.contains('|')) {
        return _dentroDeHorarioPipe(horario);
      }

      // ── Formato A: rango de días + horas 12h ──────────────────────────────
      return _dentroDeHorarioRango(horario);
    } catch (_) {
      return true; // ante cualquier error → no bloquear
    }
  }

  /// Parsea formato "lunes: cerrado | martes: cerrado | viernes: 18:00–02:00 | ..."
  bool _dentroDeHorarioPipe(String horario) {
    // Mapa de nombre de día (es) → índice weekday (1=lun … 7=dom)
    const diaNombre = {
      'lunes': 1, 'martes': 2, 'miercoles': 3, 'miércoles': 3,
      'jueves': 4, 'viernes': 5, 'sabado': 6, 'sábado': 6, 'domingo': 7,
    };

    final ahora = DateTime.now();
    final hoy = ahora.weekday; // 1=lun … 7=dom
    final ayer = hoy == 1 ? 7 : hoy - 1;
    final minutos = ahora.hour * 60 + ahora.minute;

    // Texto del horario de un día (null si el día no aparece)
    String? valorDe(int dia) {
      for (final parte in horario.split('|')) {
        final seg = parte.trim().toLowerCase();
        final c = seg.indexOf(':');
        if (c < 0) continue;
        if (diaNombre[seg.substring(0, c).trim()] == dia) {
          return seg.substring(c + 1).trim();
        }
      }
      return null;
    }

    final valorHoy = valorDe(hoy);
    // El día de hoy no aparece en la lista → no bloquear
    if (valorHoy == null) return true;

    // 1) Turno de hoy
    if (valorHoy != 'cerrado' && valorHoy.isNotEmpty && _rangoAbierto(valorHoy)) {
      return true;
    }

    // 2) Turno de ayer que cruza la medianoche (ej. sábado 14:00–03:00
    //    sigue abierto el domingo a la 01:00)
    final valorAyer = valorDe(ayer);
    if (valorAyer != null && valorAyer != 'cerrado' && valorAyer.isNotEmpty) {
      final m = RegExp(r'(\d{1,2}):(\d{2})\s*[–\-]\s*(\d{1,2}):(\d{2})')
          .firstMatch(valorAyer);
      if (m != null) {
        final apertura = int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
        final cierre = int.parse(m.group(3)!) * 60 + int.parse(m.group(4)!);
        if (apertura > cierre && minutos < cierre) return true;
      }
    }
    return false;
  }

  /// Parsea formato "Mar–Dom: 4pm – 2am"
  bool _dentroDeHorarioRango(String horario) {
    final regexHora = RegExp(r'(\d{1,2})(am|pm)\s*[–\-]\s*(\d{1,2})(am|pm)',
        caseSensitive: false);
    final match = regexHora.firstMatch(horario);
    if (match == null) return true;

    int parseAmPm(String h, String periodo) {
      int hora = int.parse(h);
      final p = periodo.toLowerCase();
      if (p == 'pm' && hora != 12) hora += 12;
      if (p == 'am' && hora == 12) hora = 0;
      return hora;
    }

    final aperturaH = parseAmPm(match.group(1)!, match.group(2)!);
    final cierreH   = parseAmPm(match.group(3)!, match.group(4)!);
    final ahora     = TimeOfDay.now();
    final minutos   = ahora.hour * 60 + ahora.minute;
    final apertura  = aperturaH * 60;
    final cierre    = cierreH * 60;

    if (apertura <= cierre) {
      return minutos >= apertura && minutos < cierre;
    } else {
      // Cruza medianoche: ej 7pm (1140) – 3am (180)
      return minutos >= apertura || minutos < cierre;
    }
  }

  /// Recibe un rango como "18:00–02:00" o "6pm–2am" y retorna true si
  /// la hora actual cae dentro.
  bool _rangoAbierto(String rango) {
    // Intentar formato 24h: "18:00–02:00"
    final regex24 = RegExp(r'(\d{1,2}):(\d{2})\s*[–\-]\s*(\d{1,2}):(\d{2})');
    final m24 = regex24.firstMatch(rango);
    if (m24 != null) {
      final apertura = int.parse(m24.group(1)!) * 60 + int.parse(m24.group(2)!);
      final cierre   = int.parse(m24.group(3)!) * 60 + int.parse(m24.group(4)!);
      final ahora    = TimeOfDay.now();
      final minutos  = ahora.hour * 60 + ahora.minute;
      if (apertura <= cierre) {
        return minutos >= apertura && minutos < cierre;
      } else {
        return minutos >= apertura || minutos < cierre;
      }
    }

    // Intentar formato 12h: "6pm–2am"
    final regex12 = RegExp(r'(\d{1,2})(am|pm)\s*[–\-]\s*(\d{1,2})(am|pm)',
        caseSensitive: false);
    final m12 = regex12.firstMatch(rango);
    if (m12 != null) {
      int parseAmPm(String h, String p) {
        int hora = int.parse(h);
        if (p.toLowerCase() == 'pm' && hora != 12) hora += 12;
        if (p.toLowerCase() == 'am' && hora == 12) hora = 0;
        return hora;
      }
      final apertura = parseAmPm(m12.group(1)!, m12.group(2)!) * 60;
      final cierre   = parseAmPm(m12.group(3)!, m12.group(4)!) * 60;
      final ahora    = TimeOfDay.now();
      final minutos  = ahora.hour * 60 + ahora.minute;
      if (apertura <= cierre) {
        return minutos >= apertura && minutos < cierre;
      } else {
        return minutos >= apertura || minutos < cierre;
      }
    }

    return true; // formato no reconocido → no bloquear
  }

  /// Carga la keyword activa de este bar/parada desde Firestore.
  ///
  /// Rock (tipo == 'musico'):
  ///   Lee `palabraActual` del doc de la parada — mismo campo que usa el Sushi.
  ///   El bartender la genera desde el engrane ⚙ (admin screen).
  ///   Al generar una nueva, la anterior queda inválida automáticamente.
  ///   Doc: circuitos_festivales/{circuitoId}/paradas/{paradaId}
  ///
  /// Otros circuitos:
  ///   Lee el map `keywords` del doc semanal.
  ///   Doc: configuracion/keywords_semana/{circuitoId}/actual
  ///
  /// Si Firestore falla, _keywordSemana queda null → fallback al keywordHash del seed.
  Future<void> _cargarKeywordSemana() async {
    try {
      if (widget.circuito.tipo == 'musico') {
        // Rock: misma fuente que el Sushi — palabraActual por parada
        final doc = await FirebaseFirestore.instance
            .collection('circuitos_festivales')
            .doc(widget.circuito.id)
            .collection('paradas')
            .doc(widget.parada.id)
            .get();
        if (doc.exists) {
          final kw = (doc.data()?['palabraActual'] as String?)?.trim().toUpperCase();
          final generada = (doc.data()?['palabraActualUpdatedAt'] as Timestamp?)?.toDate();
          // Sin fecha (claves antiguas) no se puede saber: se considera vigente
          final vencida = generada != null &&
              DateTime.now().difference(generada).inDays >= kClaveDiasValidez;
          if (kw != null && kw.isNotEmpty && mounted) {
            setState(() {
              _keywordVencida = vencida;
              _keywordSemana = vencida ? null : kw.toLowerCase();
            });
          }
        }
      } else {
        // Otros circuitos: map semanal
        final doc = await FirebaseFirestore.instance
            .collection('configuracion')
            .doc('keywords_semana')
            .collection(widget.circuito.id)
            .doc('actual')
            .get();
        if (doc.exists) {
          final keywords = doc.data()?['keywords'] as Map<String, dynamic>?;
          if (keywords != null) {
            final kw = keywords[widget.parada.id]?.toString();
            if (kw != null && kw.isNotEmpty && mounted) {
              setState(() => _keywordSemana = kw.trim().toLowerCase());
            }
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ _cargarKeywordSemana error: $e');
    }
  }

  @override
  void dispose() {
    _keywordCtrl.dispose();
    _fallbackCodigoCtrl.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<void> _verificarTrivia() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;
    // Solo si la parada tiene trivia
    if (widget.parada.trivia == null) return;
    // Verificar si ya respondió
    try {
      final doc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(uid)
          .collection('pasaportes')
          .doc(widget.circuito.id)
          .collection('paradas')
          .doc(widget.parada.id)
          .get();
      final data = doc.data();
      if (data == null) return;
      final triviaData = data['trivia'] as Map<String, dynamic>?;
      if (triviaData != null) {
        if (mounted) setState(() {
          _triviaCompletada = true;
          _triviaAcertada = triviaData['acertada'] == true;
          _triviaDisponible = false;
        });
      } else {
        if (mounted) setState(() => _triviaDisponible = true);
      }
    } catch (_) {}
  }

  Future<void> _verificarGPS() async {
    final esRock = widget.circuito.tipo == 'musico';
    if (esRock) setState(() => _procesando = true);
    try {
      bool servicioActivo = await Geolocator.isLocationServiceEnabled();
      if (!servicioActivo) {
        unawaited(RuteroAnalytics.checkinFallido(
          circuitoId: widget.circuito.id,
          paradaId: widget.parada.id,
          motivo: 'servicio_inactivo',
        ));
        if (mounted) setState(() {
          _procesando = false;
          if (esRock) _gpsErrorMsg = t(
            '📍 GPS desactivado · Activa la ubicación en Ajustes',
            '📍 GPS disabled · Enable location in Settings');
        });
        return;
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        unawaited(RuteroAnalytics.checkinFallido(
          circuitoId: widget.circuito.id,
          paradaId: widget.parada.id,
          motivo: 'permiso_denegado',
        ));
        if (mounted) setState(() {
          _procesando = false;
          if (esRock) _gpsErrorMsg = t(
            '🔒 Permiso de ubicación denegado · Revisa los ajustes de la app',
            '🔒 Location permission denied · Check app settings');
        });
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      final dist = Geolocator.distanceBetween(
          pos.latitude, pos.longitude,
          widget.parada.lat, widget.parada.lng);
      final dentro = kModoDemo || dist <= widget.parada.radioMetros;
      if (!dentro) {
        unawaited(RuteroAnalytics.checkinFallido(
          circuitoId: widget.circuito.id,
          paradaId: widget.parada.id,
          motivo: 'distancia',
        ));
      }
      if (mounted) setState(() {
        _posActual = pos;
        _procesando = false;
        _dentroDelRadio = dentro;
        if (esRock) {
          if (dentro) {
            _gpsErrorMsg = null; // limpia error al confirmar
            _fallbackIntentado = false; // ya no se necesita fallback
          } else {
            final distTxt = dist >= 1000
                ? '${(dist / 1000).toStringAsFixed(1)} km'
                : '${dist.toStringAsFixed(0)} m';
            _gpsErrorMsg = t(
              '📡 Estás a $distTxt del bar · Acércate más',
              '📡 You are $distTxt away · Get closer');
            // Después de 1+ intento fallido, mostrar opción de fallback
            if (p.codigoFallback.isNotEmpty) _fallbackIntentado = true;
          }
        }
      });
    } catch (e) {
      unawaited(RuteroAnalytics.checkinFallido(
        circuitoId: widget.circuito.id,
        paradaId: widget.parada.id,
        motivo: 'gps_error',
      ));
      if (mounted) setState(() {
        _procesando = false;
        if (esRock) {
          _gpsErrorMsg = t(
            '⚠️ Error al obtener ubicación · Intenta de nuevo',
            '⚠️ Location error · Try again');
          // Después de un fallo técnico, mostrar opción de fallback
          if (p.codigoFallback.isNotEmpty) _fallbackIntentado = true;
        } else {
          // Circuito clásico (Sushi, Museos, etc.)
          if (p.codigoFallback.isNotEmpty) _fallbackIntentado = true;
        }
      });
    }
  }

  Future<void> _checkInGPS() async {
    if (!_dentroDelRadio || _procesando || _checkinHecho) return;
    if (!kModoDemo && !_dentroDeHorario()) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t('El bar está cerrado en este momento. Vuelve en horario de apertura.', 'The bar is closed right now. Come back during opening hours.')),
        backgroundColor: Colors.deepOrange));
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;
    setState(() => _procesando = true);
    // En modo demo puede no haber GPS real — usamos coords del museo como fallback
    final lat = _posActual?.latitude ?? widget.parada.lat;
    final lng = _posActual?.longitude ?? widget.parada.lng;
    final ok = await PasaportesService.registrarCheckIn(
      uid: uid, circuitoId: widget.circuito.id, paradaId: widget.parada.id,
      esConsumo: false,
      latUsuario: lat, lngUsuario: lng,
      metodo: kModoDemo ? 'demo' : 'gps');
    if (mounted) setState(() { _procesando = false; if (ok) { _checkinHecho = true; _onCheckinExitoso(); } });
  }

  /// Muestra un bottom-sheet para validar el código de fallback (4 dígitos).
  /// El operador del lugar conoce el código desde Firebase Console.
  /// Se usa solo cuando el GPS falla y la parada tiene `codigoFallback` configurado.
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
                  t('Pídele al staff el código de 4 dígitos y escríbelo abajo.',
                    'Ask the staff for the 4-digit code and enter it below.'),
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
                        setLocal(() => errorLocal =
                          t('Ingresa los 4 dígitos', 'Enter 4 digits'));
                        return;
                      }
                      if (codigo != p.codigoFallback) {
                        setLocal(() => errorLocal =
                          t('Código incorrecto · Pídelo de nuevo al staff',
                            'Wrong code · Ask staff again'));
                        return;
                      }
                      setLocal(() { errorLocal = null; procesandoLocal = true; });
                      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
                      if (uid.isEmpty) { Navigator.pop(ctx2); return; }
                      final ok = await PasaportesService.registrarCheckIn(
                        uid: uid,
                        circuitoId: widget.circuito.id,
                        paradaId: widget.parada.id,
                        esConsumo: false,
                        latUsuario: p.lat, // coords del lugar como referencia
                        lngUsuario: p.lng,
                        metodo: 'fallback_codigo');
                      if (mounted) {
                        Navigator.pop(ctx2);
                        setState(() {
                          procesandoLocal = false;
                          if (ok) { _checkinHecho = true; _onCheckinExitoso(); }
                        });
                        if (!ok) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(t(
                              '⚠️ No se pudo registrar el check-in. Intenta de nuevo.',
                              '⚠️ Could not register check-in. Try again.')),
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
                      : Text(t('Validar código', 'Validate code'),
                          style: const TextStyle(fontSize: 16,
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

  Future<void> _abrirQRScanner() async {
    if (!_dentroDelRadio || _procesando || _checkinHecho) return;
    if (!kModoDemo && !_dentroDeHorario()) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t('El bar está cerrado en este momento. Vuelve en horario de apertura.', 'The bar is closed right now. Come back during opening hours.')),
        backgroundColor: Colors.deepOrange));
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;

    final resultado = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => QRScannerScreen(
        nombreParada: widget.parada.nombre,
        paradaId: widget.parada.id,
        tipoCircuito: widget.circuito.tipo,
      )),
    );

    if (resultado == null || !mounted) return;

    // El QR válido debe contener el ID de la parada
    if (resultado != widget.parada.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t('QR no corresponde a ${widget.circuito.tipo == "musico" ? "este bar" : "este museo"}. Intenta de nuevo.', 'This QR does not match ${widget.circuito.tipo == "musico" ? "this bar" : "this museum"}. Try again.')),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _procesando = true);
    final lat = _posActual?.latitude ?? widget.parada.lat;
    final lng = _posActual?.longitude ?? widget.parada.lng;
    final ok = await PasaportesService.registrarCheckIn(
      uid: uid,
      circuitoId: widget.circuito.id,
      paradaId: widget.parada.id,
      esConsumo: false,
      latUsuario: lat,
      lngUsuario: lng,
      metodo: kModoDemo ? 'demo_qr' : 'gps_qr',
    );
    if (mounted) setState(() { _procesando = false; if (ok) { _checkinHecho = true; _onCheckinExitoso(); } });
  }

  Future<void> _checkInKeyword() async {
    if (!_dentroDelRadio || _procesando || _checkinHecho) return;
    if (!kModoDemo && !_dentroDeHorario()) {
      setState(() => _errorKeyword = t('El bar está cerrado ahora. Vuelve en horario de apertura.', 'The bar is closed now. Come back during opening hours.'));
      return;
    }
    final keyword = _keywordCtrl.text.trim().toLowerCase();
    if (keyword.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;
    if (_keywordVencida && !kModoDemo) {
      setState(() => _errorKeyword = t(
        'El código de este bar venció. Pídele al encargado que genere uno nuevo.',
        'This bar\'s code has expired. Ask the manager to generate a new one.'));
      return;
    }

    // ── Validación de keyword ─────────────────────────────────────────────────
    // Mismo sistema que el Sushi: palabraActual en Firestore por parada.
    // Rock y otros circuitos usan el mismo mecanismo:
    // 1. Prioridad: _keywordSemana cargada desde Firestore al abrir la pantalla
    //    (para Rock lee palabraActual del doc de la parada, igual que el Sushi)
    // 2. Fallback: keywordHash estático del seed si Firestore no responde
    final keywordDinamica = _keywordSemana;
    final keywordFallback = widget.parada.keywordHash?.toLowerCase();
    final esValida = (keywordDinamica != null && keyword == keywordDinamica)
        || (keywordDinamica == null && keywordFallback != null && keyword == keywordFallback);

    if (!esValida) {
      setState(() => _errorKeyword = widget.circuito.tipo == 'musico'
          ? t('Código incorrecto · Pídeselo al bartender después de consumir', 'Wrong code · Ask the bartender after your purchase')
          : t('Palabra clave incorrecta. Consume en el bar y pídesela al bartender.', 'Wrong keyword. Order at the bar and ask the bartender for it.'));
      return;
    }
    // ─────────────────────────────────────────────────────────────────────────

    setState(() { _procesando = true; _errorKeyword = null; });
    // Usar coordenadas reales del GPS si están disponibles; de lo contrario,
    // usar las coordenadas del bar registrado en Firestore como fallback seguro.
    final lat = _posActual?.latitude ?? widget.parada.lat;
    final lng = _posActual?.longitude ?? widget.parada.lng;
    final ok = await PasaportesService.registrarCheckIn(
      uid: uid, circuitoId: widget.circuito.id, paradaId: widget.parada.id,
      esConsumo: true,
      latUsuario: lat, lngUsuario: lng,
      metodo: 'gps_keyword');
    if (mounted) setState(() { _procesando = false; if (ok) { _checkinHecho = true; _onCheckinExitoso(); } });
  }

  void _onCheckinExitoso() {
    // p10: si la red estaba lenta, avisar que el registro quedó guardado y se sincroniza solo
    if (PasaportesService.ultimaEscrituraPendienteRed) {
      PasaportesService.ultimaEscrituraPendienteRed = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          duration: const Duration(seconds: 6),
          content: Text(t(
            'Conexión lenta: tu visita quedó guardada y se sincronizará sola cuando vuelva la red.',
            'Slow connection: your visit is saved and will sync automatically when the network is back.'))));
      }
    }
    if (widget.parada.trivia != null) {
      setState(() => _triviaDisponible = true);
    }
    // Habilitar votación sushi si aplica
    if (widget.circuito.esSushi) {
      setState(() => _votoSushiDisponible = true);
    }
    // Verificar si el usuario acaba de completar el circuito
    _verificarCircuitoCompletado();
  }

  // ── Votación Sushi ──────────────────────────────────────────────────────────

  /// Verifica si el usuario ya votó esta parada (para no mostrar el botón dos veces).
  Future<void> _verificarVotoSushi() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('usuarios').doc(uid)
          .collection('pasaportes').doc(widget.circuito.id)
          .collection('paradas').doc(widget.parada.id)
          .get();
      final yaVoto = doc.data()?['votoSushi'] != null;
      if (mounted && yaVoto) {
        final dims = Map<String, dynamic>.from(
            doc.data()?['votoSushi'] as Map? ?? {});
        setState(() {
          _votoSushiCompletado = true;
          _votoSushiDisponible = false;
          _votoSushiDimensiones = {
            'presentacion': (dims['presentacion'] as num?)?.toInt() ?? 0,
            'sabor':        (dims['sabor']        as num?)?.toInt() ?? 0,
            'originalidad': (dims['originalidad'] as num?)?.toInt() ?? 0,
          };
        });
      } else if (mounted && !_votoSushiDisponible) {
        // ya hizo check-in pero aún no votó → habilitar
        setState(() => _votoSushiDisponible = true);
      }
    } catch (e) {
      debugPrint('⚠️ _verificarVotoSushi: $e');
    }
  }

  /// Dialog de votación con 3 dimensiones + guardado en Firestore.
  Future<void> _mostrarVotacionSushi() async {
    // ── Guard GPS — solo en versión real ──────────────────────────────────────
    if (!kModoDemo && !_dentroDelRadio) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t('📍 Debes verificar tu ubicación GPS antes de votar (Paso 1).', '📍 You must verify your GPS location before voting (Step 1).')),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3)));
      }
      return;
    }

    final c = widget.circuito;
    final Color acento = c.colorGradienteA;

    // Valores iniciales de los sliders
    int presentacion = 5;
    int sabor        = 5;
    int originalidad = 5;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDlg) {
        final powerScore = ((presentacion + sabor + originalidad) / 3).round();
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [c.colorGradienteA, c.colorGradienteB],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(24)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('⚔️', style: TextStyle(fontSize: 42)),
              const SizedBox(height: 8),
              Text(t('Califica el plato', 'Rate the dish'),
                style: TextStyle(color: Colors.white, fontSize: 20,
                  fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(widget.parada.nombre,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13,
                  fontWeight: FontWeight.w600)),
              const SizedBox(height: 20),

              // ── Slider Presentación ──────────────────────────────────────
              SushiSlider(
                label: t('🍱 Presentación', '🍱 Presentation'),
                valor: presentacion,
                acento: acento,
                onChange: (v) => setDlg(() => presentacion = v),
              ),
              const SizedBox(height: 14),

              // ── Slider Sabor ─────────────────────────────────────────────
              SushiSlider(
                label: t('🌊 Sabor', '🌊 Taste'),
                valor: sabor,
                acento: acento,
                onChange: (v) => setDlg(() => sabor = v),
              ),
              const SizedBox(height: 14),

              // ── Slider Originalidad ──────────────────────────────────────
              SushiSlider(
                label: t('✨ Originalidad', '✨ Originality'),
                valor: originalidad,
                acento: acento,
                onChange: (v) => setDlg(() => originalidad = v),
              ),
              const SizedBox(height: 20),

              // ── PowerScore preview ───────────────────────────────────────
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(14)),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Text('⚡', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Text('PowerScore: $powerScore / 10',
                    style: const TextStyle(color: Colors.white,
                      fontSize: 15, fontWeight: FontWeight.w800)),
                ])),
              const SizedBox(height: 20),

              // ── Botones ──────────────────────────────────────────────────
              Row(children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(12)),
                      child: const Center(
                        child: Text('Cancelar',
                          style: TextStyle(color: Colors.white70,
                            fontSize: 14, fontWeight: FontWeight.w600)))))),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      Navigator.pop(ctx);
                      await _registrarVotoSushi(
                        presentacion: presentacion,
                        sabor: sabor,
                        originalidad: originalidad,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12)),
                      child: Center(
                        child: Text('Votar +100 XP',
                          style: TextStyle(
                            color: c.colorGradienteA,
                            fontSize: 14, fontWeight: FontWeight.w900)))))),
              ]),
            ])));
      }),
    );
  }

  /// Guarda el voto en Firestore y suma 100 XP al usuario.
  Future<void> _registrarVotoSushi({
    required int presentacion,
    required int sabor,
    required int originalidad,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;
    final db = FirebaseFirestore.instance;
    final powerScore = ((presentacion + sabor + originalidad) / 3).round();
    const xpVoto = 100;

    try {
      // ── Guard idempotencia — verificar que no haya votado ya esta parada ──
      final paradaCheck = await db
          .collection('usuarios').doc(uid)
          .collection('pasaportes').doc(widget.circuito.id)
          .collection('paradas').doc(widget.parada.id)
          .get();
      if (paradaCheck.data()?['votoSushi'] != null) {
        // Ya existe voto — actualizar estado local y salir sin escribir
        final dims = Map<String, dynamic>.from(
            paradaCheck.data()?['votoSushi'] as Map? ?? {});
        if (mounted) {
          setState(() {
            _votoSushiCompletado = true;
            _votoSushiDisponible = false;
            _votoSushiDimensiones = {
              'presentacion': (dims['presentacion'] as num?)?.toInt() ?? 0,
              'sabor':        (dims['sabor']        as num?)?.toInt() ?? 0,
              'originalidad': (dims['originalidad'] as num?)?.toInt() ?? 0,
            };
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(t('⚠️ Ya votaste este restaurante anteriormente.', '⚠️ You already rated this restaurant.')),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3)));
        }
        return;
      }

      final batch = db.batch();

      // 1. Guardar voto en la subcolección del usuario
      final paradaRef = db.collection('usuarios').doc(uid)
          .collection('pasaportes').doc(widget.circuito.id)
          .collection('paradas').doc(widget.parada.id);
      batch.set(paradaRef, {
        'votoSushi': {
          'presentacion': presentacion,
          'sabor':        sabor,
          'originalidad': originalidad,
          'powerScore':   powerScore,
          'timestamp':    FieldValue.serverTimestamp(),
        },
        'xpVoto': xpVoto,
      }, SetOptions(merge: true));

      // 2. Acumular puntos en el doc del circuito del usuario
      final circRef = db.collection('usuarios').doc(uid)
          .collection('pasaportes').doc(widget.circuito.id);
      batch.set(circRef, {
        'puntosTotal':    FieldValue.increment(xpVoto),
        'ultimaActividad': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 3. Sumar al perfil global
      batch.set(db.collection('usuarios').doc(uid), {
        'puntosTotal': FieldValue.increment(xpVoto),
      }, SetOptions(merge: true));

      // 4. Acumular powerScore en la parada del circuito (para ranking público)
      final paradaCircRef = db.collection('circuitos_festivales')
          .doc(widget.circuito.id)
          .collection('paradas').doc(widget.parada.id);
      batch.set(paradaCircRef, {
        'votosCount':       FieldValue.increment(1),
        'powerScoreTotal':  FieldValue.increment(powerScore),
        'presentacionTotal':FieldValue.increment(presentacion),
        'saborTotal':       FieldValue.increment(sabor),
        'originalidadTotal':FieldValue.increment(originalidad),
      }, SetOptions(merge: true));

      await batch.commit();

      if (mounted) {
        setState(() {
          _votoSushiDisponible  = false;
          _votoSushiCompletado  = true;
          _votoSushiDimensiones = {
            'presentacion': presentacion,
            'sabor':        sabor,
            'originalidad': originalidad,
          };
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t('⚡ ¡Voto registrado! +$xpVoto XP — PowerScore: $powerScore/10', '⚡ Vote registered! +$xpVoto XP — PowerScore: $powerScore/10')),
            backgroundColor: widget.circuito.colorGradienteA,
            duration: const Duration(seconds: 3)));
      }
    } catch (e) {
      debugPrint('⚠️ _registrarVotoSushi error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t('Error al registrar el voto. Inténtalo de nuevo.', 'Error registering the vote. Try again.')),
            backgroundColor: Colors.redAccent));
      }
    }
  }

  Future<void> _verificarCircuitoCompletado() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;
    final c = widget.circuito;
    if (c.paradasParaPremio <= 0) return;

    try {
      final db = FirebaseFirestore.instance;
      // Contar paradas visitadas hasta ahora
      final snap = await db
          .collection('usuarios').doc(uid)
          .collection('pasaportes').doc(c.id)
          .collection('paradas')
          .get();
      final visitadas = snap.docs
          .where((d) => (d['visitado'] == true || d['consumo'] == true))
          .length;

      if (visitadas >= c.paradasParaPremio) {
        // Verificar que no se haya otorgado el premio antes
        final premioDoc = await db
            .collection('usuarios').doc(uid)
            .collection('premios').doc('pin_${c.id}')
            .get();
        if (premioDoc.exists) return; // ya fue otorgado

        // ¡Completado! Otorgar insignia + bono global + premio físico
        await PasaportesService.completarCircuito(
          uid: uid,
          circuitoId: c.id,
          nombreCircuito: c.nombre,
          emojiCircuito: c.premioEmoji,
        );

        // Guardar premio (pin físico) — mismo flujo que rutas clásicas
        final img = kInsigniaPorRuta[c.id] ?? '';
        await AuthService.guardarPremio('pin_${c.id}', {
          'nombre':      c.nombre,
          'premio':      'Pin oficial ${c.nombre} — retíralo en Rutero',
          'insignia':    '${c.premioEmoji} ${c.nombre}',
          'insigniaImg': img,
          'emoji':       c.premioEmoji,
        });

        if (!mounted) return;
        // Analytics: circuito completado
        unawaited(RuteroAnalytics.circuitoCompletado(
          circuitoId: c.id,
          nombre: c.nombre,
          paradasTotal: visitadas,
          diasTranscurridos: 0, // no calculamos días aquí; 0 = desconocido
        ));
        _mostrarCelebracionCircuito();
      }
    } catch (e) {
      debugPrint('⚠️ _verificarCircuitoCompletado error: $e');
    }
  }

  void _mostrarCelebracionCircuito() {
    final c = widget.circuito;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [c.colorGradienteA, c.colorGradienteB],
              begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('🏆', style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            Text(t('¡Circuito Completado!', 'Circuit Completed!'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white, fontSize: 22,
                fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(c.nombre,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70, fontSize: 15,
                fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            Text(
              t('¡Desbloqueaste la insignia ${c.premioEmoji} y ganaste un pin físico!\n'
              '+350 pts + bono de 50 pts añadidos a tu perfil.',
              'You unlocked the ${c.premioEmoji} badge and won a physical pin!\n'
              '+350 pts + 50 pts bonus added to your profile.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5)),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14)),
                child: Text(t('¡Increíble!', 'Awesome!'),
                  style: TextStyle(
                    color: c.colorGradienteA,
                    fontWeight: FontWeight.w800,
                    fontSize: 15)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _abrirTrivia() async {
    if (widget.parada.trivia == null) return;
    final resultado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TriviaMuseoScreen(
        circuitoId: widget.circuito.id,
        parada: widget.parada,
      )),
    );
    if (!mounted) return;
    setState(() {
      _triviaDisponible = false;
      _triviaCompletada = true;
      _triviaAcertada = resultado == true;
    });
  }

  @override
  Widget build(BuildContext context) {
    // p es el getter — usa _paradaLocal si ya se recargó, sino widget.parada
    final c = widget.circuito;
    // Acento viene del gradiente configurado en Firestore para cada circuito
    // Rock: rojo (#E53935), Museos: gold — pero el gradiente es la fuente de verdad
    final Color acento = c.colorGradienteA;

    return Scaffold(
      backgroundColor: RDSColor.base,
      appBar: AppBar(
        backgroundColor: RDSColor.base,
        elevation: 0,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarBrightness: Brightness.dark,
          statusBarIconBrightness: Brightness.light),
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.arrow_back_ios_new_rounded,
            color: RDSColor.textPrimary, size: 18)),
        title: Text(kLang == 'en' && c.nombreEN.isNotEmpty ? c.nombreEN : c.nombre,
          style: TextStyle(
            color: acento, fontSize: 13, fontWeight: FontWeight.w700,
            fontFamily: c.tipo == 'musico' ? 'SpaceGrotesk' : null)),
        centerTitle: true,
        actions: [
          // ── Engrane admin Rock: generar clave secreta del bar ─────────────
          if ((esAdmin || p.adminUids.contains(FirebaseAuth.instance.currentUser?.uid))
              && c.tipo == 'musico')
            IconButton(
              icon: const Text('⚙', style: TextStyle(fontSize: 18)),
              tooltip: t('Generar clave del bar', 'Generate bar code'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SushiAdminParadaScreen(
                  paradaId: p.id,
                  restauranteNombre: p.nombre,
                  circuitoId: c.id,
                  venceEnDias: kClaveDiasValidez,
                ))).then((_) => _cargarKeywordSemana()), // recarga la clave al volver
            ),
          // ── Engrane admin otros circuitos: gestionar evento ───────────────
          if (esAdmin && c.tipo != 'musico')
            IconButton(
              icon: Icon(
                p.eventoActivo
                  ? Icons.local_fire_department_rounded
                  : Icons.edit_calendar_rounded,
                color: p.eventoActivo ? RDSColor.gold : RDSColor.textMuted,
                size: 20),
              tooltip: t('Gestionar evento', 'Manage event'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => GestionEventoScreen(
                  circuitoId: c.id,
                  parada: p,
                ))).then((_) => _recargarParada()),
            ),
        ]),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // ── HERO parada — carrusel de fotos ─────────────────────────────────
          _buildCarruselHero(p, acento),

          // ── BANNER EVENTO ESPECIAL ────────────────────────────────────────────
          if (p.eventoActivo) ...[
            const SizedBox(height: 10),
            _buildBannerEvento(p, acento),
          ],

          const SizedBox(height: 12),

          // ── DESCRIPCIÓN ──────────────────────────────────────────────────────
          if (p.descripcion.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: RDSColor.card, borderRadius: BorderRadius.circular(14)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.emoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(child: Text(p.descripcionT,
                  style: const TextStyle(color: RDSColor.textMuted,
                    fontSize: 13, height: 1.6))),
              ])),

          // ── DETALLES PRÁCTICOS ───────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: RDSColor.card, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (p.horario.isNotEmpty) ...[
                // ── Horario visual: ilumina el día actual (estilo Rock) ──
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    Icon(Icons.access_time_rounded, color: acento, size: 16),
                    const SizedBox(width: 8),
                    Text(t('Horario', 'Hours'), style: TextStyle(
                      color: acento, fontSize: 11, fontWeight: FontWeight.w700,
                      letterSpacing: 0.5)),
                  ])),
                _buildHorarioRock(p.horario, acento),
                const SizedBox(height: 10),
              ],
              if (p.entradaBase.isNotEmpty) ...[
                _InfoFila(icon: Icons.confirmation_number_outlined, label: t('Entrada', 'Entry'), valor: p.entradaBase),
                const SizedBox(height: 10),
              ],
              if (p.direccion.isNotEmpty) ...[
                _InfoFila(icon: Icons.location_on_outlined, label: t('Dirección', 'Address'),
                  valor: p.barrio.isNotEmpty ? '${p.direccion} · ${p.barrio}' : p.direccion),
                const SizedBox(height: 10),
              ],
              if (p.metroEstacion.isNotEmpty) ...[
                _InfoFila(icon: Icons.train_rounded, label: t('Metro / Bus', 'Metro / Bus'), valor: p.metroEstacion),
                const SizedBox(height: 10),
              ],
              // ── Botón Cómo llegar — acento del circuito ──────────────────
              GestureDetector(
                onTap: () async {
                  final uri = Uri.parse(
                    'https://www.google.com/maps/dir/?api=1'
                    '&destination=${p.lat},${p.lng}&travelmode=transit');
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                  decoration: BoxDecoration(
                    color: acento.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: acento.withOpacity(0.35))),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.directions_rounded, color: acento, size: 16),
                    const SizedBox(width: 8),
                    Text(t('Cómo llegar', 'Get directions'),
                      style: TextStyle(color: acento, fontSize: 13,
                        fontWeight: FontWeight.w700)),
                  ]))),
            ])),

          // ── REDES SOCIALES — fila de íconos compacta ────────────────────────
          if (p.instagram.isNotEmpty || p.tiktok.isNotEmpty || p.whatsappBar.isNotEmpty || p.sitioWeb.isNotEmpty) ...[
            const SizedBox(height: 4),
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: RDSColor.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: acento.withOpacity(0.18))),
              child: Row(children: [
                // Label izquierdo
                Icon(Icons.link_rounded, size: 14, color: acento.withOpacity(0.6)),
                const SizedBox(width: 8),
                Text(t('Síguenos', 'Follow us'), style: TextStyle(
                  color: RDSColor.textMuted,
                  fontSize: 11, fontWeight: FontWeight.w600)),
                const SizedBox(width: 12),
                const Spacer(),
                // Íconos circulares de redes
                if (p.instagram.isNotEmpty)
                  _RedSocialIcono(
                    icono: Icons.photo_camera_rounded,
                    color: const Color(0xFFE1306C),
                    tooltip: p.instagram.startsWith('@') ? p.instagram : '@${p.instagram}',
                    onTap: () async {
                      final handle = p.instagram.startsWith('@')
                          ? p.instagram.substring(1) : p.instagram;
                      final uri = Uri.parse('https://www.instagram.com/$handle');
                      await _abrirRedSocial(uri);
                    }),
                if (p.tiktok.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  _RedSocialIcono(
                    icono: Icons.music_note_rounded,
                    color: Colors.white,
                    tooltip: p.tiktok.startsWith('@') ? p.tiktok : '@${p.tiktok}',
                    onTap: () async {
                      final handle = p.tiktok.startsWith('@')
                          ? p.tiktok.substring(1) : p.tiktok;
                      final uri = Uri.parse('https://www.tiktok.com/@$handle');
                      await _abrirRedSocial(uri);
                    }),
                ],
                if (p.whatsappBar.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  _RedSocialIcono(
                    icono: Icons.chat_rounded,
                    color: const Color(0xFF25D366),
                    tooltip: 'WhatsApp',
                    onTap: () async {
                      final num = p.whatsappBar.replaceAll(RegExp(r'[^0-9]'), '');
                      final msg = Uri.encodeComponent(t(
                        'Hola 👋 vengo de Rutero MDE y me gustaría más info sobre ${p.nombre}.',
                        'Hi 👋 I\'m coming from Rutero MDE and I\'d like more info about ${p.nombre}.'));
                      final uri = Uri.parse('https://wa.me/57$num?text=$msg');
                      if (await canLaunchUrl(uri)) launchUrl(uri, mode: LaunchMode.externalApplication);
                    }),
                ],
                if (p.sitioWeb.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  _RedSocialIcono(
                    icono: Icons.language_rounded,
                    color: acento,
                    tooltip: t('Sitio web', 'Website'),
                    onTap: () async {
                      final uri = Uri.parse(p.sitioWeb.startsWith('http')
                          ? p.sitioWeb : 'https://${p.sitioWeb}');
                      if (await canLaunchUrl(uri)) launchUrl(uri, mode: LaunchMode.inAppWebView);
                    }),
                ],
              ])),
          ],

          // ── ANTES DE SALIR / RECOMENDACIONES ─────────────────────────────────
          if (p.antesDeSalir.isNotEmpty) ...[
            const SizedBox(height: 4),
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: RDSColor.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: acento.withOpacity(0.18))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Header — Rock: acento e ícono
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                  child: Row(children: [
                    Container(
                      width: 3, height: 14,
                      decoration: BoxDecoration(
                        color: acento, borderRadius: BorderRadius.circular(2))),
                    const SizedBox(width: 8),
                    if (c.tipo == 'musico') ...[
                      Icon(Icons.bolt_rounded,
                        size: 12, color: acento.withOpacity(0.7)),
                      const SizedBox(width: 5),
                    ],
                    Text(t('ANTES DE SALIR', 'BEFORE YOU GO'),
                      style: TextStyle(
                        color: c.tipo == 'musico' ? acento : RDSColor.textPrimary,
                        fontSize: 10, fontWeight: FontWeight.w900,
                        letterSpacing: 1.5, fontFamily: 'SpaceGrotesk')),
                  ])),
                const Divider(height: 1, color: Color(0xFF1E1E1E)),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: p.antesDeSalirT.asMap().entries.map((e) => Padding(
                      padding: EdgeInsets.only(
                        bottom: e.key < p.antesDeSalirT.length - 1 ? 10 : 0),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(
                          width: 22, height: 22,
                          decoration: BoxDecoration(
                            color: acento.withOpacity(0.15),
                            shape: BoxShape.circle),
                          child: Center(
                            child: Text('${e.key + 1}',
                              style: TextStyle(color: acento, fontSize: 11,
                                fontWeight: FontWeight.w800)))),
                        const SizedBox(width: 10),
                        Expanded(child: Text(e.value,
                          style: const TextStyle(color: RDSColor.textMuted,
                            fontSize: 12, height: 1.5))),
                      ]))).toList())),
              ])),
          ],

          // ── MISIÓN ÉPICA ─────────────────────────────────────────────────────
          if (p.misionEpica.isNotEmpty) ...[
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [acento.withOpacity(0.18), acento.withOpacity(0.06)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: acento.withOpacity(0.45))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('⚡', style: TextStyle(fontSize: 26)),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('Misión épica', 'Epic mission'),
                      style: TextStyle(color: acento, fontSize: 13,
                        fontWeight: FontWeight.w800, letterSpacing: 0.3)),
                    const SizedBox(height: 4),
                    Text(p.misionEpicaT,
                      style: const TextStyle(color: RDSColor.textPrimary,
                        fontSize: 13, height: 1.5)),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: (_generandoMision || _misionCumplida)
                          ? null
                          : () {
                              // La misión solo se habilita tras validar la visita (GPS + código)
                              if (!_checkinHecho && !kModoDemo) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                  content: Text(t(
                                    '📍 Primero valida tu visita en el bar (GPS y código) para habilitar la misión.',
                                    '📍 First validate your visit at the bar (GPS and code) to unlock the mission.')),
                                  backgroundColor: Colors.orange,
                                  duration: const Duration(seconds: 3)));
                                return;
                              }
                              _cumplirMision(p, acento);
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          gradient: (_misionCumplida || (!_checkinHecho && !kModoDemo))
                              ? null
                              : LinearGradient(
                                  colors: [acento, acento.withOpacity(0.75)]),
                          color: (_misionCumplida || (!_checkinHecho && !kModoDemo))
                              ? RDSColor.surface
                              : null,
                          borderRadius: BorderRadius.circular(10),
                          border: _misionCumplida
                              ? Border.all(color: RDSColor.green.withOpacity(0.4))
                              : null,
                          boxShadow: _misionCumplida ? null : [BoxShadow(
                            color: acento.withOpacity(0.35),
                            blurRadius: 8, offset: const Offset(0, 3))]),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center,
                          children: _generandoMision
                              ? [SizedBox(width: 16, height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))]
                              : _misionCumplida
                                  ? [
                                      const Icon(Icons.check_circle_rounded,
                                        color: RDSColor.green, size: 16),
                                      const SizedBox(width: 6),
                                      Text(t('Misión cumplida +75pts', 'Mission complete +75pts'),
                                        style: TextStyle(
                                          color: RDSColor.green, fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          fontFamily: 'SpaceGrotesk')),
                                    ]
                                  : [
                                      Icon(
                                        (!_checkinHecho && !kModoDemo)
                                            ? Icons.lock_rounded
                                            : Icons.camera_alt_rounded,
                                        color: (!_checkinHecho && !kModoDemo)
                                            ? RDSColor.textMuted : Colors.white,
                                        size: 16),
                                      const SizedBox(width: 6),
                                      Text((!_checkinHecho && !kModoDemo)
                                            ? t('Valida tu visita para desbloquear', 'Validate your visit to unlock')
                                            : t('Cumplir misión', 'Complete mission'),
                                        style: TextStyle(
                                          color: (!_checkinHecho && !kModoDemo)
                                              ? RDSColor.textMuted : Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          fontFamily: 'SpaceGrotesk')),
                                    ]))),
                  ])),
              ])),
          ],

          // ── INDICADOR GPS ────────────────────────────────────────────────────
          // Rock: botón bloqueante con estética Rock cuando no hay GPS
          // Museos/otros: chip informativo clásico
          if (c.tipo == 'musico' && !_checkinHecho) ...[
            if (!_dentroDelRadio) ...[
              // ── Botón grande ESTOY EN EL BAR ──────────────────────────────
              GestureDetector(
                onTap: _procesando ? null : _verificarGPS,
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A0505),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: acento, width: 2)),
                  child: _procesando
                    ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        SizedBox(width: 16, height: 16,
                          child: CircularProgressIndicator(color: acento, strokeWidth: 2)),
                        const SizedBox(width: 10),
                        Text(t('VERIFICANDO UBICACIÓN...', 'CHECKING LOCATION...'),
                          style: TextStyle(color: acento, fontSize: 13,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'SpaceGrotesk')),
                      ])
                    : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Text('🎸', style: TextStyle(fontSize: 20)),
                        const SizedBox(width: 10),
                        Text(t('ESTOY EN EL BAR', 'I\'M AT THE BAR'),
                          style: TextStyle(color: acento, fontSize: 15,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'SpaceGrotesk',
                            letterSpacing: 1)),
                      ]))),
              // Mensaje de error GPS si hubo intento fallido
              if (_gpsErrorMsg != null) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withOpacity(0.4))),
                  child: Text(_gpsErrorMsg!,
                    style: const TextStyle(color: Colors.redAccent,
                      fontSize: 12, fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center)),
                // Fallback por código: aparece si la parada tiene código configurado
                if (_fallbackIntentado && p.codigoFallback.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Center(
                      child: TextButton(
                        onPressed: _mostrarFallbackCodigo,
                        child: Text(
                          t('¿Problemas con el GPS? Usa el código del lugar',
                            'GPS not working? Use the venue code'),
                          style: TextStyle(
                            color: RDSColor.gold,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                            decorationColor: RDSColor.gold)),
                      ),
                    ),
                  ),
              ],
              // Pasos siguientes bloqueados visualmente
              Opacity(
                opacity: 0.25,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: double.infinity, height: 50,
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: RDSColor.surface,
                      borderRadius: BorderRadius.circular(10)),
                    child: Center(child: Text(
                      p.modoValidacion == ModoValidacion.gpsKeyword
                        ? t('🔑 PALABRA CLAVE DEL BARTENDER', '🔑 BARTENDER KEYWORD')
                        : p.modoValidacion == ModoValidacion.gpsQr
                          ? t('📷 ESCANEAR QR DEL BAR', '📷 SCAN BAR QR')
                          : t('✅ VALIDAR VISITA', '✅ VALIDATE VISIT'),
                      style: TextStyle(color: RDSColor.textMuted, fontSize: 12,
                        fontWeight: FontWeight.w700, fontFamily: 'SpaceGrotesk')))),
                  if (p.misionEpica.isNotEmpty)
                    Container(
                      width: double.infinity, height: 50,
                      decoration: BoxDecoration(
                        color: RDSColor.surface,
                        borderRadius: BorderRadius.circular(10)),
                      child: Center(child: Text(
                        t('🎯 MISIÓN ÉPICA', '🎯 EPIC MISSION'),
                        style: TextStyle(color: RDSColor.textMuted, fontSize: 12,
                          fontWeight: FontWeight.w700, fontFamily: 'SpaceGrotesk')))),
                ])),
            ] else ...[
              // ── GPS confirmado — badge verde Rock ─────────────────────────
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: RDSColor.green.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: RDSColor.green, width: 1.5)),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.gps_fixed_rounded, color: RDSColor.green, size: 16),
                  const SizedBox(width: 8),
                  Text(t('✅ UBICACIÓN CONFIRMADA · ¡A ROCKEAR!', '✅ LOCATION CONFIRMED · ROCK ON!'),
                    style: const TextStyle(color: RDSColor.green, fontSize: 12,
                      fontWeight: FontWeight.w800, fontFamily: 'SpaceGrotesk')),
                ])),
            ],
          ] else if (c.tipo != 'musico') ...[
            // ── Chip informativo clásico para Museos y otros ─────────────────
            GestureDetector(
              onTap: _verificarGPS,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: _dentroDelRadio
                      ? RDSColor.green.withOpacity(0.1) : RDSColor.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _dentroDelRadio
                        ? RDSColor.green.withOpacity(0.4)
                        : RDSColor.textMuted.withOpacity(0.2))),
                child: Row(children: [
                  Icon(
                    _dentroDelRadio
                        ? Icons.location_on_rounded
                        : Icons.location_searching_rounded,
                    color: _dentroDelRadio ? RDSColor.green : RDSColor.textMuted,
                    size: 20),
                  const SizedBox(width: 10),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _dentroDelRadio
                            ? t('📍 Estás en el lugar', '📍 You\'re here')
                            : t('Debes estar aquí para validar', 'You must be here to check in'),
                        style: TextStyle(
                          color: _dentroDelRadio ? RDSColor.green : RDSColor.textPrimary,
                          fontSize: 13, fontWeight: FontWeight.w700)),
                      Text(
                        _dentroDelRadio
                            ? t('Check-in disponible — ¡valida tu visita!', 'Check-in available — confirm your visit!')
                            : t('Radio: ${p.radioMetros}m · Toca para actualizar', 'Radius: ${p.radioMetros}m · Tap to refresh'),
                        style: TextStyle(
                          color: _dentroDelRadio
                              ? RDSColor.green.withOpacity(0.7)
                              : RDSColor.textMuted,
                          fontSize: 11)),
                    ])),
                  if (!_dentroDelRadio)
                    Icon(Icons.refresh_rounded, color: RDSColor.textMuted, size: 18),
                ]))),
          ],

          // ── ADVERTENCIA HORARIO (bar cerrado) ───────────────────────────────
          if (!_checkinHecho && widget.parada.horario.isNotEmpty
              && !kModoDemo && !_dentroDeHorario()) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.deepOrange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.deepOrange.withOpacity(0.4))),
              child: Row(children: [
                const Text('🕐', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('Bar cerrado en este momento', 'Bar closed right now'),
                      style: TextStyle(color: Colors.deepOrange, fontSize: 13,
                        fontWeight: FontWeight.w700)),
                  ])),
              ])),
          ],

          // ── VALIDACIÓN — check-in hecho ──────────────────────────────────────
          if (_checkinHecho) ...[
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: RDSColor.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: RDSColor.green.withOpacity(0.4))),
              child: Row(children: [
                const Text('✅', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.tipo == 'musico'
                        ? t('Bar visitado — ¡sigue el circuito!', 'Bar visited — keep going on the circuit!')
                        : t('Visita completada — ¡sigue explorando!', 'Visit completed — keep exploring!'),
                      style: const TextStyle(color: RDSColor.green, fontSize: 15,
                        fontWeight: FontWeight.w800, fontFamily: 'SpaceGrotesk')),
                    const SizedBox(height: 2),
                    Text('+${widget.parada.puntosCheckin} ${t('puntos', 'points')} · ${c.tipo == "musico" ? t("Este bar ya está completo 🤘", "This bar is already complete 🤘") : t("Esta parada ya está completa ✓", "This stop is already complete ✓")}',
                      style: TextStyle(color: RDSColor.green.withOpacity(0.7),
                        fontSize: 12, fontWeight: FontWeight.w600)),
                  ])),
              ])),
            // Botón "Siguiente bar" — lleva de regreso al listado del pasaporte
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [acento, acento.withOpacity(0.75)],
                    begin: Alignment.centerLeft, end: Alignment.centerRight),
                  borderRadius: BorderRadius.circular(14)),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(c.tipo == 'musico' ? t('Ir al siguiente bar', 'Go to the next bar') : t('Ir a la siguiente parada', 'Go to the next stop'),
                    style: const TextStyle(color: Colors.white, fontSize: 15,
                      fontWeight: FontWeight.w800, fontFamily: 'SpaceGrotesk')),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                ]))),
          ],
          // ── TRIVIA (post check-in) ────────────────────────────────────────────
          if (_checkinHecho && widget.parada.trivia != null) ...[
            const SizedBox(height: 4),
            if (_triviaDisponible)
              GestureDetector(
                onTap: _abrirTrivia,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [acento.withOpacity(0.15), acento.withOpacity(0.05)]),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: acento.withOpacity(0.5))),
                  child: Row(children: [
                    const Text('🧠', style: TextStyle(fontSize: 28)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.tipo == 'musico'
                            ? t('Trivia del bar', 'Bar trivia')
                            : t('Trivia del museo', 'Museum trivia'),
                          style: TextStyle(color: acento, fontSize: 15,
                            fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(t('Respondé y gana +30 pts extra · 1 oportunidad',
                          'Answer and earn +30 extra pts · 1 chance'),
                          style: const TextStyle(color: RDSColor.textMuted, fontSize: 12)),
                      ])),
                    Icon(Icons.arrow_forward_ios_rounded, color: acento, size: 16),
                  ]))),
            if (_triviaCompletada)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: (_triviaAcertada
                      ? RDSColor.green : Colors.redAccent).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: (_triviaAcertada
                        ? RDSColor.green : Colors.redAccent).withOpacity(0.4))),
                child: Row(children: [
                  Text(_triviaAcertada ? '🎯' : '📖',
                    style: const TextStyle(fontSize: 26)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_triviaAcertada ? t('¡Correcto! Trivia completada', 'Correct! Trivia completed') : t('Trivia respondida', 'Trivia answered'),
                        style: TextStyle(
                          color: _triviaAcertada ? RDSColor.green : Colors.redAccent,
                          fontSize: 14, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(_triviaAcertada
                          ? t('+30 pts bonus ganados 🎉', '+30 bonus pts earned 🎉')
                          : c.tipo == 'musico'
                              ? t('¡Sigue conociendo el bar!', 'Keep getting to know the bar!')
                              : t('¡Sigue aprendiendo del museo!', 'Keep learning about the museum!'),
                        style: TextStyle(
                          color: (_triviaAcertada
                              ? RDSColor.green : Colors.redAccent).withOpacity(0.7),
                          fontSize: 12)),
                    ])),
                ])),
          ],  // ← cierre bloque if(checkinHecho && trivia != null)

          // ── VOTACIÓN SUSHI (solo circuitos esSushi) ───────────────────────────
          if (_checkinHecho && c.esSushi) ...[
            const SizedBox(height: 10),
            if (_votoSushiDisponible && !_votoSushiCompletado)
              GestureDetector(
                onTap: _mostrarVotacionSushi,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [acento.withOpacity(0.18), acento.withOpacity(0.06)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: acento.withOpacity(0.5))),
                  child: Row(children: [
                    const Text('⚔️', style: TextStyle(fontSize: 28)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t('¡Califica el plato!', 'Rate the dish!'),
                        style: TextStyle(color: Colors.white, fontSize: 15,
                          fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(t('Presentación · Sabor · Originalidad  •  +100 XP', 'Presentation · Taste · Originality  •  +100 XP'),
                        style: TextStyle(color: acento.withOpacity(0.8),
                          fontSize: 12, fontWeight: FontWeight.w600)),
                    ])),
                    Icon(Icons.chevron_right_rounded, color: acento, size: 22),
                  ]))),
            if (_votoSushiCompletado && _votoSushiDimensiones != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: RDSColor.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: acento.withOpacity(0.3))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('⚡', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Text(t('Voto registrado', 'Vote registered'),
                      style: TextStyle(color: acento, fontSize: 14,
                        fontWeight: FontWeight.w800)),
                    const Spacer(),
                    Text(
                      'PowerScore: ${((_votoSushiDimensiones!['presentacion']! + _votoSushiDimensiones!['sabor']! + _votoSushiDimensiones!['originalidad']!) / 3).round()}/10',
                      style: const TextStyle(color: Colors.white70, fontSize: 12,
                        fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 10),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    SushiVotoBadge('🍱', t('Presentación', 'Presentation'), _votoSushiDimensiones!['presentacion']!),
                    SushiVotoBadge('🌊', t('Sabor', 'Flavor'),        _votoSushiDimensiones!['sabor']!),
                    SushiVotoBadge('✨', t('Originalidad', 'Originality'), _votoSushiDimensiones!['originalidad']!),
                  ]),
                ])),
          ],

          // ── Botones de validación (solo cuando aún no hay check-in) ─────────────
          if (!_checkinHecho) ...[
            // ── Botones de validación ──────────────────────────────────────────
            if (p.modoValidacion == ModoValidacion.gps)
              _PasBtnCheckIn(
                activo: _dentroDelRadio && !_procesando,
                cargando: _procesando,
                label: c.tipo == 'musico'
                    ? t('Validar visita al bar', 'Validate bar visit')
                    : t('📍 Validar visita', '📍 Validate visit'),
                acento: acento,
                esRock: c.tipo == 'musico',
                onTap: _checkInGPS),
            if (p.modoValidacion == ModoValidacion.gpsQr)
              _PasBtnCheckIn(
                activo: _dentroDelRadio && !_procesando,
                cargando: _procesando,
                label: c.tipo == 'musico'
                    ? t('Escanear QR del bar', 'Scan bar QR')
                    : t('📷 Escanear QR del museo', '📷 Scan museum QR'),
                acento: acento,
                esRock: c.tipo == 'musico',
                onTap: _abrirQRScanner),
            if (p.modoValidacion == ModoValidacion.gpsKeyword) ...[
              TextField(
                controller: _keywordCtrl,
                enabled: _dentroDelRadio && !_procesando,
                style: RDSType.bodyLg,
                textCapitalization: TextCapitalization.none,
                decoration: InputDecoration(
                  hintText: c.tipo == 'musico'
                      ? t('Código del bartender...', 'Bartender code...')
                      : t('Código de visita...', 'Visit code...'),
                  hintStyle: RDSType.bodyMd,
                  filled: true, fillColor: RDSColor.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
                  errorText: _errorKeyword,
                  prefixIcon: Icon(Icons.key_rounded,
                    color: _dentroDelRadio ? acento : RDSColor.textMuted,
                    size: 18))),
              const SizedBox(height: 10),
              _PasBtnCheckIn(
                activo: _dentroDelRadio && !_procesando,
                cargando: _procesando,
                label: c.tipo == 'musico'
                    ? t('Confirmar visita al bar', 'Confirm bar visit')
                    : t('🔑 Confirmar consumo', '🔑 Confirm visit'),
                acento: acento,
                esRock: c.tipo == 'musico',
                onTap: _checkInKeyword),
            ],
          ],

          // ── HINT código de visita ─────────────────────────────────────────────
          if (!_checkinHecho && p.modoValidacion != ModoValidacion.gps) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: acento.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: acento.withOpacity(0.2))),
              child: Row(children: [
                Text(c.tipo == 'musico' ? '🎸' : '🎟️',
                  style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(child: Text(
                  c.tipo == 'musico'
                      ? t('1. Consume en el bar  ·  2. Pide la palabra clave al bartender  ·  3. Ingrésala aquí para validar tu visita 🤘', '1. Order at the bar  ·  2. Ask the bartender for the weekly keyword  ·  3. Enter it here to validate your visit 🤘')
                      : t('Solicita el código de visita en la recepción del museo.', 'Ask for the visit code at the museum reception.'),
                  style: TextStyle(
                    color: RDSColor.textMuted, fontSize: 12,
                    fontFamily: c.tipo == 'musico' ? 'SpaceGrotesk' : null))),
              ])),
          ],

          const SizedBox(height: 32),
        ])));
  }

  /// Fallback hero con gradiente y emoji cuando no hay imagen
  Widget _heroFallback(String emoji, Color acento) {
    return Container(
      height: 160,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            acento.withOpacity(0.25),
            acento.withOpacity(0.08),
          ])),
      child: Center(child: Text(emoji,
        style: const TextStyle(fontSize: 72))));
  }

  /// Carrusel de fotos del bar + nombre + barrio + badge beneficio
  Widget _buildCarruselHero(ParadaCircuito p, Color acento) {
    // Construir lista de URLs disponibles (prioridad: fachada, ambiente, temática, imagenUrl legacy)
    final fotos = <String>[
      if (p.fotoFachada.isNotEmpty) p.fotoFachada,
      if (p.fotoAmbiente.isNotEmpty) p.fotoAmbiente,
      if (p.fotoTematica.isNotEmpty) p.fotoTematica,
      if (p.fotoFachada.isEmpty && p.fotoAmbiente.isEmpty && p.fotoTematica.isEmpty && p.imagenUrl.isNotEmpty)
        p.imagenUrl,
    ];
    final tieneFotos = fotos.isNotEmpty;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: RDSColor.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: acento.withOpacity(0.2))),
      child: Column(children: [
        // ── Área de imagen / carrusel ──────────────────────────────────────
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          child: tieneFotos
              ? Stack(children: [
                  SizedBox(
                    height: 200,
                    child: PageView.builder(
                      controller: _pageCtrl,
                      itemCount: fotos.length,
                      onPageChanged: (i) => setState(() => _fotoActual = i),
                      itemBuilder: (_, i) => Image(image: CachedNetworkImageProvider(fotos[i]),
                        width: double.infinity,
                        height: 200,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _heroFallback(p.emoji, acento),
                      ),
                    ),
                  ),
                  // Indicadores de punto (dots) — solo si hay más de 1 foto
                  if (fotos.length > 1)
                    Positioned(
                      bottom: 10,
                      left: 0, right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(fotos.length, (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: _fotoActual == i ? 18 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: _fotoActual == i
                                ? acento
                                : Colors.white.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(3)),
                        )),
                      ),
                    ),
                  // Etiqueta de la foto actual
                  if (fotos.length > 1)
                    Positioned(
                      top: 10, right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(10)),
                        child: Text(
                          _labelFoto(_fotoActual, p),
                          style: const TextStyle(
                            color: Colors.white, fontSize: 10,
                            fontWeight: FontWeight.w600)),
                      ),
                    ),
                ])
              : _heroFallback(p.emoji, acento)),
        // ── Info del bar ──────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(children: [
            Text(p.nombre, textAlign: TextAlign.center,
              style: const TextStyle(color: RDSColor.textPrimary, fontSize: 20,
                fontWeight: FontWeight.w900, fontFamily: 'SpaceGrotesk')),
            const SizedBox(height: 4),
            if (p.barrio.isNotEmpty)
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.location_on_rounded, size: 11, color: acento),
                const SizedBox(width: 3),
                Text(p.barrio.toUpperCase(),
                  style: TextStyle(color: acento, fontSize: 10,
                    fontWeight: FontWeight.w800, letterSpacing: 1.5,
                    fontFamily: 'SpaceGrotesk')),
              ]),
            if (p.beneficioPasaporte.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: _colorBeneficio(p.beneficioPasaporte).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _colorBeneficio(p.beneficioPasaporte).withOpacity(0.5))),
                child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(Icons.local_offer_rounded,
                      size: 11, color: _colorBeneficio(p.beneficioPasaporte))),
                  const SizedBox(width: 5),
                  Flexible(child: Text(_labelBeneficio(p.beneficioPasaporte, en: p.beneficioPasaporteEN),
                    softWrap: true,
                    style: TextStyle(color: _colorBeneficio(p.beneficioPasaporte),
                      fontSize: 12, fontWeight: FontWeight.w700,
                      fontFamily: 'SpaceGrotesk'))),
                ])),
            ],
          ])),
      ]));
  }

  /// Etiqueta descriptiva para cada slide del carrusel
  String _labelFoto(int index, ParadaCircuito p) {
    final fotos = [
      if (p.fotoFachada.isNotEmpty) 'Fachada',
      if (p.fotoAmbiente.isNotEmpty) 'Ambiente',
      if (p.fotoTematica.isNotEmpty) 'Temática',
    ];
    if (index < fotos.length) return fotos[index];
    return '${index + 1}';
  }

  Widget _buildBannerEvento(ParadaCircuito p, Color acento) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [acento.withOpacity(0.18), acento.withOpacity(0.06)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: acento.withOpacity(0.45))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: acento.withOpacity(0.18),
            shape: BoxShape.circle),
          child: Icon(Icons.local_fire_department_rounded, color: acento, size: 18)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            p.eventoNombreT.isNotEmpty ? p.eventoNombreT : t('¡Evento especial esta noche!', 'Special event tonight!'),
            style: TextStyle(
              color: acento, fontSize: 13,
              fontWeight: FontWeight.w800, fontFamily: 'SpaceGrotesk')),
          if (p.descripcionEvento.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(p.descripcionEventoT,
              style: const TextStyle(
                color: RDSColor.textMuted, fontSize: 12, height: 1.4)),
          ],
          if (p.eventoHora.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(children: [
              Icon(Icons.access_time_rounded, color: acento.withOpacity(0.7), size: 12),
              const SizedBox(width: 4),
              Text(p.eventoHora,
                style: TextStyle(
                  color: acento.withOpacity(0.85), fontSize: 11,
                  fontWeight: FontWeight.w600)),
            ]),
          ],
        ])),
      ]));
  }

  // ── Misión épica: cámara → watermark → preview → compartir ───────────────
  Future<void> _cumplirMision(ParadaCircuito p, Color acento) async {
    // Guard: sin visita validada (GPS) no se puede tomar la foto
    if (!_checkinHecho && !kModoDemo) return;
    // Bloquear orientación
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    try {
      final XFile? foto = await _pickerMision.pickImage(
        source: ImageSource.camera,
        imageQuality: 85, maxWidth: 1080, maxHeight: 1920,
        preferredCameraDevice: CameraDevice.rear,
      );
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      if (foto == null || !mounted) return;

      setState(() => _generandoMision = true);
      final archivoFinal = await _componerFotoMision(File(foto.path), p);
      if (!mounted) return;
      setState(() => _generandoMision = false);

      if (archivoFinal == null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('No se pudo procesar la foto. Inténtalo de nuevo.', 'Could not process the photo. Try again.')),
          backgroundColor: Colors.red));
        return;
      }

      // Preview + compartir (el registro en Firestore ocurre solo al compartir)
      await _mostrarPreviewMision(archivoFinal, p);
    } catch (e) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      if (mounted) setState(() => _generandoMision = false);
      debugPrint('Error misión épica: $e');
    }
  }

  Future<File?> _componerFotoMision(File foto, ParadaCircuito p) async {
    try {
      final fotoBytes = await foto.readAsBytes();
      final fotoImg = await decodeImageFromList(fotoBytes);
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
      // Gradiente sobre la foto antes del marco
      final gradPaint = Paint()..shader = const LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Colors.transparent, Color(0xF00A0F08)],
      ).createShader(Rect.fromLTWH(0, h - marcoH - 60, w, 60));
      canvas.drawRect(Rect.fromLTWH(0, h - marcoH - 60, w, 60), gradPaint);
      // Fondo sólido del marco
      canvas.drawRect(
        Rect.fromLTWH(0, h - marcoH, w, marcoH),
        Paint()..color = const Color(0xF00A0F08));

      // Logo — esquina inferior izquierda
      final logoH = marcoH * 0.65;
      final logoW = logoImg.width * (logoH / logoImg.height);
      final logoY = h - marcoH + (marcoH - logoH) / 2;
      canvas.drawImageRect(
        logoImg,
        Rect.fromLTWH(0, 0, logoImg.width.toDouble(), logoImg.height.toDouble()),
        Rect.fromLTWH(20, logoY, logoW, logoH),
        Paint());

      // Separador vertical
      canvas.drawLine(
        Offset(logoW + 30, h - marcoH + 14),
        Offset(logoW + 30, h - 14),
        Paint()..color = const Color(0xFFD4AF7A).withOpacity(0.4)..strokeWidth = 1);

      final textX = logoW + 44;

      // Nombre del bar (línea 1)
      final tpBar = TextPainter(
        text: TextSpan(text: p.nombre,
          style: TextStyle(color: Colors.white, fontSize: 52 * escala,
            fontWeight: FontWeight.w800)),
        textDirection: TextDirection.ltr, maxLines: 1, ellipsis: '...');
      tpBar.layout(maxWidth: w - textX - 20);
      tpBar.paint(canvas, Offset(textX, h - marcoH + marcoH * 0.10));

      // Nombre del circuito (línea 2 — color dorado)
      final nombreCircuito = widget.circuito.nombre;
      final tpCircuito = TextPainter(
        text: TextSpan(text: nombreCircuito,
          style: TextStyle(color: const Color(0xFFD4AF7A).withOpacity(0.9),
            fontSize: 34 * escala, fontWeight: FontWeight.w600)),
        textDirection: TextDirection.ltr, maxLines: 1, ellipsis: '...');
      tpCircuito.layout(maxWidth: w - textX - 20);
      tpCircuito.paint(canvas, Offset(textX, h - marcoH + marcoH * 0.47));

      // Fecha (línea 3 — tenue)
      final hoy = DateTime.now();
      final fecha = '${hoy.day}/${hoy.month}/${hoy.year}';
      final tpFecha = TextPainter(
        text: TextSpan(text: fecha,
          style: TextStyle(color: Colors.white.withOpacity(0.55),
            fontSize: 26 * escala)),
        textDirection: TextDirection.ltr);
      tpFecha.layout();
      tpFecha.paint(canvas, Offset(textX, h - marcoH + marcoH * 0.73));

      // Exportar
      final img = await recorder.endRecording().toImage(fotoImg.width, fotoImg.height);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      final composedBytes = byteData!.buffer.asUint8List();

      final dir = await getApplicationDocumentsDirectory();
      final ruteroDir = Directory('${dir.path}/RuteroMDE');
      if (!await ruteroDir.exists()) await ruteroDir.create(recursive: true);
      final ts = DateTime.now().millisecondsSinceEpoch;
      final archivo = File('${ruteroDir.path}/mision_$ts.png');
      await archivo.writeAsBytes(composedBytes);

      // Guardar en galería del sistema
      try {
        // Android 14+ requiere solicitar acceso antes de escribir en galería
        final tieneAcceso = await Gal.hasAccess(toAlbum: true);
        if (!tieneAcceso) await Gal.requestAccess(toAlbum: true);
        await Gal.putImage(archivo.path, album: 'Rutero MDE');
        debugPrint('✅ Foto misión guardada en galería: ${archivo.path}');
      } catch (galError) {
        debugPrint('⚠️ Gal.putImage misión falló (foto igual disponible localmente): $galError');
      }
      return archivo;
    } catch (e) {
      debugPrint('❌ Error componiendo foto misión: $e');
      return null;
    }
  }

  Future<void> _mostrarPreviewMision(File archivo, ParadaCircuito p) async {
    if (!mounted) return;
    final nombreCircuito = widget.circuito.nombre;
    // Texto sugerido para compartir (hashtags aquí, no en la imagen)
    final tags = hashtagsPorContexto(nombreCircuito);
    final textoCompartir =
        '¡Cumplí la misión épica en ${p.nombre}! 🤘\n'
        '$nombreCircuito · Rutero MDE\n'
        '\n$tags\n'
        '📲 rutero-mde.web.app';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.88,
        decoration: const BoxDecoration(
          color: Color(0xFF0D0D0D),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        child: Column(children: [
          // Handle
          Center(child: Container(
            margin: const EdgeInsets.only(top: 12),
            width: 36, height: 3,
            decoration: BoxDecoration(
              color: RDSColor.textMuted.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 10),
          Text(t('MISIÓN CUMPLIDA 🤘', 'MISSION COMPLETE 🤘'),
            style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 11,
              fontWeight: FontWeight.w700, letterSpacing: 2.0,
              color: RDSColor.textMuted)),
          const SizedBox(height: 10),
          // Preview foto
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(archivo, fit: BoxFit.cover,
                  width: double.infinity)))),
          const SizedBox(height: 12),
          // Texto para copiar y pegar en TikTok / Instagram
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: Builder(builder: (ctx) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: RDSColor.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: RDSColor.borderSubtle)),
              child: Row(children: [
                Expanded(child: Text(textoCompartir,
                  style: const TextStyle(
                    color: RDSColor.textMuted, fontSize: 11,
                    fontFamily: 'SpaceGrotesk', height: 1.4))),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: textoCompartir));
                    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                      content: Text(t('Texto copiado 📋', 'Text copied 📋')),
                      duration: Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating));
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: RDSColor.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.copy_rounded,
                      color: RDSColor.green, size: 18))),
              ])))),
          const SizedBox(height: 12),
          // Botones
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            child: Row(children: [
              // Guardar solo
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: RDSColor.surface,
                    border: Border.all(color: RDSColor.borderSubtle)),
                  child: const Icon(Icons.download_done_rounded,
                    color: RDSColor.textMuted, size: 22))),
              const SizedBox(width: 12),
              // Compartir — CTA principal (aquí se registran los puntos)
              Expanded(child: GestureDetector(
                onTap: () async {
                  Navigator.pop(context);
                  // Registrar misión en Firestore solo al compartir (una sola vez)
                  if (!_misionCumplida) await _registrarMisionFirestore();
                  await Share.shareXFiles(
                    [XFile(archivo.path)],
                    text: textoCompartir,
                    subject: 'Misión épica — $nombreCircuito');
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: RDSColor.gradientPrimary),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: RDSElevation.glow(
                      color: RDSColor.green, opacity: 0.4)),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.share_rounded, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Text('Compartir',
                        style: TextStyle(
                          color: Colors.white, fontSize: 14,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'SpaceGrotesk')),
                    ])))),
            ])),
        ])));
  }
}

Color _colorBeneficio(String b) {
  switch (b) {
    case 'gratuito':           return RDSColor.green;
    case 'ingreso_2x1':        return RDSColor.gold;
    case 'tarifa_preferencial': return RDSColor.orchid;
    case 'aporte_voluntario':  return Colors.lightBlue;
    case 'mixto':              return Colors.orange;
    default:                   return RDSColor.textMuted;
  }
}

String _labelBeneficio(String b, {String en = ''}) {
  switch (b) {
    case 'gratuito':           return t('🎫 Entrada gratuita', '🎫 Free admission');
    case 'ingreso_2x1':        return t('🎟️ 2x1 con pasaporte', '🎟️ 2x1 with passport');
    case 'tarifa_preferencial': return t('💰 Tarifa especial', '💰 Special rate');
    case 'aporte_voluntario':  return t('🤝 Aporte voluntario', '🤝 Voluntary donation');
    case 'mixto':              return t('🎁 Beneficio mixto', '🎁 Mixed benefit');
    default:                   return kLang == 'en' && en.isNotEmpty ? en : b;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  _Top3RockerosPreview
//  Card que muestra el top 3 exploradores del Circuito Rock como preview.
//  Al pulsar navega al ranking completo.
// ─────────────────────────────────────────────────────────────────────────────
class _Top3RockerosPreview extends StatefulWidget {
  final CircuitoFestival circuito;
  final List<NivelPasaporte> nivelesRock;
  const _Top3RockerosPreview({required this.circuito, required this.nivelesRock});
  @override
  State<_Top3RockerosPreview> createState() => _Top3RockerosPreviewState();
}

class _Top3RockerosPreviewState extends State<_Top3RockerosPreview> {
  List<Map<String, dynamic>> _top3 = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final ranking = await PasaportesService.rankingCircuito(widget.circuito.id);
      if (!mounted) return;
      setState(() {
        _top3 = ranking.take(3).toList();
        _cargando = false;
      });
    } catch (_) {
      if (mounted) setState(() { _top3 = []; _cargando = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color acento = widget.circuito.colorGradienteA;
    if (_cargando) return const SizedBox.shrink();
    if (_top3.isEmpty) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () => RuteroNav.push(context, _RankingPasaporteScreen(circuito: widget.circuito)),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: RDSColor.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: acento.withOpacity(0.25))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Cabecera
          Row(children: [
            Text('🏆', style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 6),
            Text('Top Rockeros', style: TextStyle(
              color: acento, fontSize: 11,
              fontWeight: FontWeight.w800, letterSpacing: 0.5,
              fontFamily: 'SpaceGrotesk')),
            const Spacer(),
            Text(t('Ver todo', 'See all'), style: TextStyle(
              color: acento.withOpacity(0.7), fontSize: 10,
              fontWeight: FontWeight.w600)),
            const SizedBox(width: 2),
            Icon(Icons.chevron_right_rounded, color: acento.withOpacity(0.7), size: 14),
          ]),
          const SizedBox(height: 10),
          // Filas top 3
          ..._top3.asMap().entries.map((e) {
            final i = e.key;
            final entry = e.value;
            final pos = i + 1;
            final String medalla = pos == 1 ? '🥇' : pos == 2 ? '🥈' : '🥉';
            final String nombre = entry['nombre'] ?? 'Rutero';
            final int pts = entry['puntosTotal'] ?? 0;
            final String foto = entry['foto'] ?? '';
            final int bars = pts ~/ 30;
            final nivel = NivelPasaporte.actualConLista(bars,
                esRock: true, totalSitios: widget.circuito.paradasTotal,
                listaRock: widget.nivelesRock);

            return Padding(
              padding: EdgeInsets.only(bottom: i < 2 ? 8 : 0),
              child: Row(children: [
                Text(medalla, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 15,
                  backgroundColor: RDSColor.surface,
                  backgroundImage: foto.isNotEmpty ? CachedNetworkImageProvider(foto) : null,
                  child: foto.isEmpty
                      ? Text(nombre.isNotEmpty ? nombre[0].toUpperCase() : 'R',
                          style: TextStyle(color: acento, fontSize: 11,
                            fontWeight: FontWeight.w900))
                      : null),
                const SizedBox(width: 8),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(nombre, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: RDSColor.textPrimary,
                      fontSize: 12, fontWeight: FontWeight.w700,
                      fontFamily: 'SpaceGrotesk')),
                  if (nivel != null)
                    Text('${nivel.emoji} ${nivel.nombreT} · $bars bars',
                      style: const TextStyle(color: RDSColor.textMuted, fontSize: 10)),
                ])),
                Text('$pts',
                  style: TextStyle(color: acento, fontSize: 15,
                    fontWeight: FontWeight.w900, fontFamily: 'SpaceGrotesk')),
                const SizedBox(width: 2),
                const Text('pts', style: TextStyle(color: RDSColor.textMuted, fontSize: 9)),
              ]));
          }),
        ])));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────
//  _CardInfoCircuito
//  Card visual para "Sobre este circuito" y "Cómo participar" en pasaporte Rock.
//  modoInstrucciones=true  → parsea el texto como pasos numerados
//  modoInstrucciones=false → texto de contexto con diseño enriquecido
// ─────────────────────────────────────────────────────────────────────────────
class _CardInfoCircuito extends StatelessWidget {
  final Color acento;
  final String titulo;
  final IconData icono;
  final String contenido;
  final bool expandido;
  final VoidCallback onTap;
  final bool esRock;
  final bool modoInstrucciones;

  const _CardInfoCircuito({
    required this.acento,
    required this.titulo,
    required this.icono,
    required this.contenido,
    required this.expandido,
    required this.onTap,
    this.esRock = false,
    this.modoInstrucciones = false,
  });

  // Parsea texto en pasos: líneas que empiezan con "1." "2." o emoji al inicio
  List<String> _parsearPasos(String texto) {
    return texto.split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
  }

  // Detecta si una línea es un paso numerado (empieza con dígito + punto/paréntesis)
  bool _esPasoNumerado(String linea) =>
      RegExp(r'^\d+[\.\)]').hasMatch(linea);

  @override
  Widget build(BuildContext context) {
    final pasos = _parsearPasos(contenido);
    final colorBg = esRock
        ? const Color(0xFF0F1210)
        : RDSColor.card;
    final colorBorde = acento.withOpacity(expandido ? 0.35 : 0.15);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: colorBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colorBorde, width: 1.2),
          boxShadow: expandido ? [BoxShadow(
            color: acento.withOpacity(0.06),
            blurRadius: 14, offset: const Offset(0, 3))] : null,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // ── Header siempre visible ──────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: acento.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10)),
                child: Icon(icono, size: 16, color: acento)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(titulo, style: TextStyle(
                  color: Colors.white.withOpacity(0.92),
                  fontSize: 13, fontWeight: FontWeight.w700,
                  fontFamily: 'SpaceGrotesk'))),
              AnimatedRotation(
                turns: expandido ? 0.5 : 0,
                duration: const Duration(milliseconds: 220),
                child: Icon(Icons.keyboard_arrow_down_rounded,
                  size: 20, color: acento.withOpacity(0.7))),
            ])),
          // ── Contenido expandible ────────────────────────────────────────
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: expandido
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Divider(height: 1, color: acento.withOpacity(0.12)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                  child: modoInstrucciones
                      ? _buildPasos(pasos)
                      : _buildContexto(pasos)),
              ])),
        ])));
  }

  // ── Modo instrucciones: pasos numerados con íconos ──────────────────────
  Widget _buildPasos(List<String> pasos) {
    final iconosPasos = [
      Icons.looks_one_rounded, Icons.looks_two_rounded,
      Icons.looks_3_rounded, Icons.looks_4_rounded,
      Icons.looks_5_rounded, Icons.looks_6_rounded,
    ];
    int contador = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: pasos.asMap().entries.map((e) {
        final idx = e.key;
        final linea = e.value;
        final esNumerado = _esPasoNumerado(linea);
        // Limpiar el número del inicio si existe
        final textoLimpio = esNumerado
            ? linea.replaceFirst(RegExp(r'^\d+[\.\)]\s*'), '')
            : linea;
        // Si empieza con emoji grande — separador de sección
        final esHeader = RegExp(r'^[\u{1F300}-\u{1FFFF}]', unicode: true)
            .hasMatch(linea) && !esNumerado;

        if (esNumerado) contador++;

        if (esHeader) {
          return Padding(
            padding: EdgeInsets.only(top: idx > 0 ? 10 : 0, bottom: 4),
            child: Text(linea, style: TextStyle(
              color: acento,
              fontSize: 12, fontWeight: FontWeight.w700,
              fontFamily: 'SpaceGrotesk')));
        }

        if (esNumerado) {
          final numIdx = contador - 1;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 26, height: 26,
                decoration: BoxDecoration(
                  color: acento.withOpacity(0.15),
                  shape: BoxShape.circle),
                child: Icon(
                  numIdx < iconosPasos.length
                      ? iconosPasos[numIdx]
                      : Icons.check_circle_outline_rounded,
                  size: 15, color: acento)),
              const SizedBox(width: 8),
              Expanded(child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(textoLimpio, style: const TextStyle(
                  color: RDSColor.textMuted,
                  fontSize: 12, height: 1.45)))),
            ]));
        }

        // Línea de texto normal (guión, punto, etc.)
        return Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Container(
                width: 4, height: 4,
                decoration: BoxDecoration(
                  color: acento.withOpacity(0.5),
                  shape: BoxShape.circle))),
            const SizedBox(width: 8),
            Expanded(child: Text(textoLimpio, style: const TextStyle(
              color: RDSColor.textMuted,
              fontSize: 12, height: 1.45))),
          ]));
      }).toList());
  }

  // ── Modo contexto: texto enriquecido ────────────────────────────────────
  Widget _buildContexto(List<String> lineas) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lineas.asMap().entries.map((e) {
        final idx = e.key;
        final linea = e.value;
        final esHeader = idx == 0; // Primera línea como destacado
        return Padding(
          padding: EdgeInsets.only(bottom: esHeader ? 8 : 5),
          child: Text(linea, style: TextStyle(
            color: esHeader
                ? Colors.white.withOpacity(0.88)
                : RDSColor.textMuted,
            fontSize: esHeader ? 13 : 12,
            fontWeight: esHeader ? FontWeight.w600 : FontWeight.w400,
            height: 1.5)));
      }).toList());
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  _BarraProgresoRock
//  Barra de progreso única con hitos 40%/80%/100% como chips visuales.
//  Los porcentajes son fijos visualmente; internamente se calculan sobre total.
// ─────────────────────────────────────────────────────────────────────────────
class _BarraProgresoRock extends StatelessWidget {
  final int visitadas;
  final int total;
  final Color colorAccento;

  const _BarraProgresoRock({
    required this.visitadas,
    required this.total,
    required this.colorAccento,
  });

  @override
  Widget build(BuildContext context) {
    final double progreso = total > 0 ? (visitadas / total).clamp(0.0, 1.0) : 0.0;
    final bool rock40 = progreso >= 0.40;
    final bool rock80 = progreso >= 0.80;
    final bool rock100 = visitadas >= total && total > 0;

    // Umbrales calculados dinámicamente sobre el total actual
    final int umbral40  = total > 0 ? (total * 0.40).ceil() : 1;
    final int umbral80  = total > 0 ? (total * 0.80).ceil() : 1;
    final int umbral100 = total;

    // Porcentaje textual del usuario
    final int pct = total > 0 ? ((visitadas / total) * 100).round() : 0;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // ── Encabezado: progreso en texto ─────────────────────────────────
      Row(children: [
        Text('$visitadas / $total bares', style: TextStyle(
          color: colorAccento,
          fontSize: 12, fontWeight: FontWeight.w700,
          fontFamily: 'SpaceGrotesk')),
        const Spacer(),
        Text('$pct%', style: TextStyle(
          color: Colors.white.withOpacity(0.55),
          fontSize: 11, fontWeight: FontWeight.w600)),
      ]),
      const SizedBox(height: 6),
      // ── Barra única con marcadores ────────────────────────────────────
      SizedBox(
        height: 14,
        child: LayoutBuilder(builder: (ctx, constraints) {
          final double w = constraints.maxWidth;
          return Stack(children: [
            // Fondo
            Positioned.fill(child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(7)))),
            // Relleno degradé rojo → naranja → amarillo
            if (progreso > 0)
              Positioned(
                left: 0, top: 0, bottom: 0,
                width: (w * progreso).clamp(0.0, w),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    gradient: LinearGradient(
                      colors: [
                        colorAccento,
                        const Color(0xFFFF6B35),
                        const Color(0xFFFFB347),
                      ])))),
            // Línea marcadora 40%
            Positioned(
              left: w * 0.40 - 1,
              top: 0, bottom: 0, width: 2,
              child: Container(
                decoration: BoxDecoration(
                  color: rock40
                      ? Colors.white.withOpacity(0.85)
                      : Colors.white.withOpacity(0.20),
                  borderRadius: BorderRadius.circular(1)))),
            // Línea marcadora 80%
            Positioned(
              left: w * 0.80 - 1,
              top: 0, bottom: 0, width: 2,
              child: Container(
                decoration: BoxDecoration(
                  color: rock80
                      ? Colors.white.withOpacity(0.85)
                      : Colors.white.withOpacity(0.20),
                  borderRadius: BorderRadius.circular(1)))),
          ]);
        })),
      const SizedBox(height: 10),
      // ── Chips de hitos ────────────────────────────────────────────────
      Row(children: [
        _HitoPin(
          emoji: '🎸', nivel: 'Rockero',
          etiqueta: '40% · $umbral40 bares',
          alcanzado: rock40, acento: colorAccento),
        const SizedBox(width: 6),
        _HitoPin(
          emoji: '🤟', nivel: 'Referente',
          etiqueta: '80% · $umbral80 bares',
          alcanzado: rock80, acento: colorAccento),
        const SizedBox(width: 6),
        _HitoPin(
          emoji: '💀', nivel: 'Leyenda',
          etiqueta: '100% · $umbral100 bares',
          alcanzado: rock100, acento: colorAccento),
      ]),
    ]);
  }
}

class _HitoPin extends StatelessWidget {
  final String emoji;
  final String nivel;
  final String etiqueta;
  final bool alcanzado;
  final Color acento;
  const _HitoPin({
    required this.emoji, required this.nivel, required this.etiqueta,
    required this.alcanzado, required this.acento});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: alcanzado
              ? acento.withOpacity(0.14)
              : const Color(0xFF161616),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: alcanzado
                ? acento.withOpacity(0.45)
                : Colors.white.withOpacity(0.07),
            width: 1)),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(emoji, style: TextStyle(
              fontSize: 13,
              color: alcanzado ? null : const Color(0xFF444444))),
            const SizedBox(width: 4),
            if (alcanzado)
              Icon(Icons.check_circle_rounded,
                size: 11, color: acento.withOpacity(0.9)),
          ]),
          const SizedBox(height: 3),
          Text(nivel, style: TextStyle(
            color: alcanzado ? acento : RDSColor.textMuted,
            fontSize: 9, fontWeight: FontWeight.w800,
            fontFamily: 'SpaceGrotesk')),
          const SizedBox(height: 1),
          Text(etiqueta, style: TextStyle(
            color: alcanzado
                ? Colors.white.withOpacity(0.55)
                : RDSColor.textMuted.withOpacity(0.5),
            fontSize: 8, fontWeight: FontWeight.w500)),
        ])));
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _InfoFila extends StatelessWidget {
  final IconData icon;
  final String label;
  final String valor;
  const _InfoFila({required this.icon, required this.label, required this.valor});
  @override
  Widget build(BuildContext context) {
    final esMultilinea = valor.contains('\n');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: RDSColor.textMuted),
        const SizedBox(width: 8),
        Expanded(child: esMultilinea
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$label:',
                style: const TextStyle(color: RDSColor.textMuted, fontSize: 12,
                  fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(valor,
                style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12,
                  fontWeight: FontWeight.w500, fontFamily: 'monospace', height: 1.6)),
            ])
          : RichText(text: TextSpan(children: [
              TextSpan(text: '$label: ',
                style: const TextStyle(color: RDSColor.textMuted, fontSize: 12,
                  fontWeight: FontWeight.w700)),
              TextSpan(text: valor,
                style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12,
                  fontWeight: FontWeight.w500)),
            ]))),
      ]);
  }
}

class _PasBtnCheckIn extends StatelessWidget {
  final bool activo;
  final bool cargando;
  final String label;
  final VoidCallback onTap;
  final Color acento;
  final bool esRock;
  const _PasBtnCheckIn({
    required this.activo, required this.cargando,
    required this.label, required this.onTap,
    this.acento = RDSColor.gold,
    this.esRock = false,
  });
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: activo ? onTap : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          // Rock activo: gradient rojo / Rock inactivo: superficie oscura borde dorado
          // Otros: color sólido acento
          gradient: (esRock && activo)
              ? LinearGradient(
                  colors: [acento, acento.withOpacity(0.75)],
                  begin: Alignment.centerLeft, end: Alignment.centerRight)
              : null,
          color: (esRock && activo) ? null
              : (activo ? acento : RDSColor.surface),
          borderRadius: BorderRadius.circular(14),
          border: (esRock && !activo)
              ? Border.all(color: RDSColor.gold.withOpacity(0.3))
              : null),
        child: cargando
            ? Center(child: SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(
                  color: activo ? Colors.white : RDSColor.textMuted,
                  strokeWidth: 2)))
            : Text(label, textAlign: TextAlign.center,
                style: TextStyle(
                  // Rock activo: texto blanco; otros: negro sobre color claro
                  color: activo
                      ? (esRock ? Colors.white : Colors.black)
                      : RDSColor.textMuted,
                  fontSize: 14, fontWeight: FontWeight.w800,
                  fontFamily: esRock ? 'SpaceGrotesk' : null))));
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
