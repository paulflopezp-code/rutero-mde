// ════════════════════════════════════════════════════════════════════════════
//  SITIO INFO SCREEN
//  Extraído de main.dart — Fase 7d (4-dic-2026)
//  Fase 8 — stubs reemplazados con imports reales (4-dic-2026)
// ════════════════════════════════════════════════════════════════════════════

// ignore_for_file: use_build_context_synchronously
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../design_system_rutero.dart' show RDSColor, RDSIcons, RDSRadius, RDSSpace, RDSType;
import '../../core/constants.dart'
    show t, kModoDemo, kRutaColor, tComoLlegar, tVerificandoUbic,
         rNombre, parseSitiosDetalle, tipsService;
import '../../services/auth_service.dart' show AuthService;
import '../../models/sitio_mapa.dart' show kSitiosMapa;
import '../../services/rutas_service.dart' show AliadosService;
import 'route_detail_screen.dart' show AvatarTip, AliadoRutaCardProxy;
// ── Fase 8 — imports reales ──────────────────────────────────────────────────
import 'camera_screen.dart' show CameraScreen;
import '../auth/auth_screens.dart'
    show RegisterScreen, LoginScreen, mostrarBottomSheetConversion;
import '../home/gamification_cards.dart'
    show CuriosidadCard, TipSensorialCard, RetoCard, TriviaCard;

/// GpsRangeIndicator — local (pendiente extraer a shared_widgets)
class GpsRangeIndicator extends StatelessWidget {
  final double? distanciaMetros;
  final double radioMetros;
  final bool errorGps;
  const GpsRangeIndicator({super.key,
    this.distanciaMetros, required this.radioMetros, this.errorGps = false});
  @override
  Widget build(BuildContext context) {
    if (errorGps) {
      return Container(
        padding: const EdgeInsets.all(RDSSpace.md),
        decoration: BoxDecoration(
          color: RDSColor.surface,
          borderRadius: RDSRadius.bLg,
          border: Border.all(color: RDSColor.borderSubtle)),
        child: Row(children: [
          const Icon(Icons.location_off_rounded, color: RDSColor.textMuted, size: 20),
          const SizedBox(width: RDSSpace.sm),
          Expanded(child: Text(t('No se pudo obtener tu ubicación', 'Could not get your location'),
            style: RDSType.bodyMd)),
        ]));
    }
    final dist = distanciaMetros;
    final dentroDelRango = dist != null && dist <= radioMetros;
    return Container(
      padding: const EdgeInsets.all(RDSSpace.md),
      decoration: BoxDecoration(
        color: dentroDelRango ? RDSColor.green.withValues(alpha: 0.08) : RDSColor.surface,
        borderRadius: RDSRadius.bLg,
        border: Border.all(
          color: dentroDelRango ? RDSColor.green.withValues(alpha: 0.4) : RDSColor.borderSubtle)),
      child: Row(children: [
        Icon(dentroDelRango ? Icons.location_on_rounded : Icons.location_searching_rounded,
          color: dentroDelRango ? RDSColor.green : RDSColor.textMuted, size: 20),
        const SizedBox(width: RDSSpace.sm),
        Expanded(child: Text(
          dist != null
            ? '${dist.toInt()} m · ${dentroDelRango ? t("¡Estás aquí!", "You're here!") : t("Acércate al sitio", "Get closer to the site")}'
            : t('Calculando distancia...', 'Calculating distance...'),
          style: RDSType.bodyMd.copyWith(
            color: dentroDelRango ? RDSColor.green : RDSColor.textPrimary))),
      ]));
  }
}

// CuriosidadCard, TipSensorialCard, RetoCard, TriviaCard — importadas de gamification_cards.dart
// CameraScreen — importada de camera_screen.dart
// RegisterScreen, LoginScreen, mostrarBottomSheetConversion — importadas de auth_screens.dart

// ── SCREEN PRINCIPAL ──────────────────────────────────────────────────────────

class SitioInfoScreen extends StatefulWidget {
  final String sitioNombre;
  final String sitioEmoji;
  final int sitioNumero;
  final int totalSitios;
  final Map<String, dynamic> ruta;
  final double latitud;
  final double longitud;
  const SitioInfoScreen({super.key, required this.sitioNombre, required this.sitioEmoji,
    required this.sitioNumero, required this.totalSitios, required this.ruta,
    this.latitud = 0, this.longitud = 0});
  @override
  State<SitioInfoScreen> createState() => _SitioInfoScreenState();
}

class _SitioInfoScreenState extends State<SitioInfoScreen> {
  double? _distanciaMetros;
  bool _cargandoGps = true;
  bool _dentroDelRango = false;
  bool _errorGps = false;
  // Radio dinámico: 1° busca override del sitio específico, 2° radio de la ruta, 3° 50m default
  double get _radio {
    final rutaNombre = widget.ruta['nombre']?.toString() ?? '';
    try {
      final sitio = kSitiosMapa.firstWhere(
        (s) => s.nombre == widget.sitioNombre && s.ruta == rutaNombre);
      if (sitio.radioGps != null) return sitio.radioGps!;
    } catch (_) {
      try {
        final sitio = kSitiosMapa.firstWhere((s) => s.nombre == widget.sitioNombre);
        if (sitio.radioGps != null) return sitio.radioGps!;
      } catch (_) {}
    }
    return (widget.ruta['radioGps'] as num?)?.toDouble() ?? 50.0;
  }

  @override
  void initState() { super.initState(); _verificarUbicacion(); }

  Future<void> _verificarUbicacion() async {
    if (kModoDemo) {
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) setState(() {
        _distanciaMetros = 18;
        _dentroDelRango = true;
        _cargandoGps = false;
      });
      return;
    }
    if (widget.latitud == 0 && widget.longitud == 0) {
      if (mounted) setState(() {
        _cargandoGps = false;
        _dentroDelRango = false;
        _errorGps = true;
      });
      return;
    }
    try {
      LocationPermission p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.deniedForever) {
        if (mounted) setState(() { _cargandoGps = false; _dentroDelRango = false; });
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
      final dist = Geolocator.distanceBetween(
        pos.latitude, pos.longitude, widget.latitud, widget.longitud);
      if (mounted) setState(() {
        _distanciaMetros = dist;
        _dentroDelRango = dist <= _radio;
        _cargandoGps = false;
        _errorGps = false;
      });
    } catch (e) {
      debugPrint('⚠️ Error GPS al verificar ubicación: $e');
      if (mounted) setState(() {
        _cargandoGps = false;
        _dentroDelRango = false;
        _errorGps = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color acento = kRutaColor(widget.ruta['acento'], RDSColor.green);
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Column(children: [
        // ── Header compacto con botón de regreso y contador ──
        Container(
          decoration: BoxDecoration(
            color: RDSColor.base,
            border: Border(bottom: BorderSide(color: acento.withValues(alpha: 0.15)))),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 12),
              child: Column(children: [
                Row(children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(width: 38, height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                        border: Border.all(color: acento.withValues(alpha: 0.3))),
                      child: const Center(child: Text('←',
                        style: TextStyle(color: RDSColor.textPrimary, fontSize: 16, fontWeight: FontWeight.w700))))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(rNombre(widget.ruta),
                      style: TextStyle(
                        fontFamily: 'PlayfairDisplay',
                        fontSize: 13, color: acento,
                        fontWeight: FontWeight.w700),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text('${t("Sitio","Spot")} ${widget.sitioNumero} ${t("de","of")} ${widget.totalSitios}',
                      style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
                  ])),
                  // Badge sitio
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: acento.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: acento.withValues(alpha: 0.4))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(widget.sitioEmoji, style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 4),
                      Text('${widget.sitioNumero}/${widget.totalSitios}',
                        style: TextStyle(
                          fontFamily: 'SpaceGrotesk',
                          fontSize: 11, color: acento, fontWeight: FontWeight.w700)),
                    ])),
                ]),
                const SizedBox(height: 10),
                // Barra de progreso de sitios
                ClipRRect(borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: widget.totalSitios > 0 ? (widget.sitioNumero - 1) / widget.totalSitios : 0,
                    backgroundColor: Colors.white.withValues(alpha: 0.06),
                    valueColor: AlwaysStoppedAnimation<Color>(acento),
                    minHeight: 3)),
              ])))),
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Imagen del sitio desde sitiosDetalle ─────────────────
            Builder(builder: (_) {
              final detalles = parseSitiosDetalle(widget.ruta['sitiosDetalle']);
              String? imagenPath;
              for (final d in detalles) {
                if (d is Map && d['nombre']?.toString() == widget.sitioNombre) {
                  imagenPath = d['imagenAsset']?.toString();
                  break;
                }
              }
              if (imagenPath == null || imagenPath.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    imagenPath,
                    width: double.infinity,
                    height: 200,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  )));
            }),
            // ── Nombre del sitio ──────────────────────────────────────
            Text(widget.sitioNombre,
              style: RDSType.headlineLg.copyWith(height: 1.05)),
            const SizedBox(height: RDSSpace.sm),
            Text(widget.sitioEmoji,
              style: const TextStyle(fontSize: 28)),
            const SizedBox(height: RDSSpace.lg),

            // ── Avatar con narración del sitio ────────────────────────
            if (tipsService.containsKey(widget.sitioNombre))
              AvatarTip(
                mensaje: tipsService.getTip(widget.sitioNombre),
                pose: 'tip',
                autoClose: false,
                onCerrar: null),
            if (!tipsService.containsKey(widget.sitioNombre))
              AvatarTip(
                mensaje: t('¡Llegaste a ${widget.sitioNombre}! Explora el lugar y toma la foto para validar tu visita. 📸', 'You made it to ${widget.sitioNombre}! Explore and take a photo to validate your visit. 📸'),
                pose: 'señalando',
                autoClose: false,
                onCerrar: null),

            const SizedBox(height: 16),

            // ── 🎮 GAMIFICACIÓN (stubs hasta Fase 8+) ─────────────────
            CuriosidadCard(sitioNombre: widget.sitioNombre),
            TipSensorialCard(sitioNombre: widget.sitioNombre),
            RetoCard(sitioNombre: widget.sitioNombre),
            TriviaCard(sitioNombre: widget.sitioNombre),

            // ── ALIADOS DE ESTE SITIO ─────────────────────────────────
            Builder(builder: (_) {
              final aliados = AliadosService().aliadosParaSitio(
                widget.ruta['nombre']?.toString() ?? '',
                widget.sitioNombre);
              if (aliados.isEmpty) return const SizedBox.shrink();
              return Column(children: [
                const SizedBox(height: 16),
                ...aliados.map((a) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AliadoRutaCardProxy(
                    aliado: a,
                    nombreRuta: widget.ruta['nombre']?.toString()))),
              ]);
            }),

            const SizedBox(height: RDSSpace.md),
            // ── Cómo llegar ───────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(RDSSpace.md),
              decoration: BoxDecoration(
                color: RDSColor.surface,
                borderRadius: RDSRadius.bLg,
                border: Border.all(color: RDSColor.borderSubtle)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Row(children: [
                  Icon(RDSIcons.walk, color: acento, size: 16),
                  const SizedBox(width: RDSSpace.sm),
                  Text(tComoLlegar,
                    style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2.0, color: RDSColor.textMuted).copyWith(
                      color: acento, letterSpacing: 2.0)),
                ]),
                const SizedBox(height: RDSSpace.sm),
                Text(
                  t('Dirígete a ${widget.sitioNombre}. Una vez estés en el lugar, activá la validación GPS.',
                    'Head to ${widget.sitioNombre}. Once you are there, activate GPS validation.'),
                  style: RDSType.bodyMd.copyWith(height: 1.6)),
                if ((widget.ruta['transporte'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: RDSSpace.sm),
                  Row(children: [
                    Icon(RDSIcons.transport, color: RDSColor.textMuted, size: 14),
                    const SizedBox(width: RDSSpace.xs),
                    Expanded(child: Text(
                      widget.ruta['transporte']?.toString() ?? '',
                      style: RDSType.bodySm)),
                  ]),
                ],
                // ── Botón Google Maps ─────────────────────────────────
                if (widget.latitud != 0 && widget.longitud != 0) ...[
                  const SizedBox(height: RDSSpace.md),
                  GestureDetector(
                    onTap: () async {
                      final uri = Uri.parse(
                        'https://www.google.com/maps/dir/?api=1'
                        '&destination=${widget.latitud},${widget.longitud}'
                        '&travelmode=walking');
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: RDSSpace.sm + 2),
                      decoration: BoxDecoration(
                        color: acento.withValues(alpha: 0.1),
                        borderRadius: RDSRadius.bMd,
                        border: Border.all(color: acento.withValues(alpha: 0.35))),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                        Icon(Icons.map_rounded, color: acento, size: 16),
                        const SizedBox(width: RDSSpace.sm),
                        Text(t('Abrir en Google Maps', 'Open in Google Maps'),
                          style: RDSType.labelSm.copyWith(
                            color: acento,
                            fontWeight: FontWeight.w700)),
                      ])),
                  ),
                ],
              ])),
            const SizedBox(height: RDSSpace.md),
            // ── Indicador GPS ─────────────────────────────────────────
            _cargandoGps
              ? Container(
                  padding: const EdgeInsets.all(RDSSpace.md),
                  decoration: BoxDecoration(
                    color: RDSColor.surface,
                    borderRadius: RDSRadius.bLg,
                    border: Border.all(color: RDSColor.borderSubtle)),
                  child: Row(children: [
                    SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2, color: acento)),
                    const SizedBox(width: RDSSpace.md),
                    Text(tVerificandoUbic, style: RDSType.bodyMd),
                  ]))
              : GpsRangeIndicator(
                  distanciaMetros: _distanciaMetros,
                  radioMetros: _radio,
                  errorGps: _errorGps),
            // Botón reintentar GPS
            if (!_cargandoGps && !_dentroDelRango)
              Padding(
                padding: const EdgeInsets.only(top: RDSSpace.sm),
                child: GestureDetector(
                  onTap: () {
                    setState(() { _cargandoGps = true; _errorGps = false; });
                    _verificarUbicacion();
                  },
                  child: Row(mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                    Icon(Icons.refresh_rounded, color: RDSColor.textMuted, size: 14),
                    const SizedBox(width: RDSSpace.xs),
                    Text(t('Actualizar ubicación', 'Update location'),
                      style: RDSType.caption.copyWith(color: RDSColor.textMuted)),
                  ]))),
            const SizedBox(height: RDSSpace.lg),

            // ── Botón CTA principal ───────────────────────────────────
            GestureDetector(
              onTap: (!_cargandoGps && _dentroDelRango) ? () async {
                if (AuthService.currentUser == null) {
                  final decision = await mostrarBottomSheetConversion(context);
                  if (!context.mounted) return;
                  if (decision == true) {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RegisterScreen()));
                    return;
                  } else if (decision == false) {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LoginScreen()));
                    return;
                  }
                }
                if (!kModoDemo) {
                  setState(() { _cargandoGps = true; });
                  await _verificarUbicacion();
                  if (!_dentroDelRango && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(_errorGps
                        ? t('📍 No pudimos verificar tu ubicación. Activa GPS y reintenta.',
                            "📍 We couldn't verify your location. Enable GPS and retry.")
                        : t('📍 No estás en el lugar exacto. Acércate al sitio.',
                            "📍 You're not at the exact location. Get closer to the site.")),
                      backgroundColor: const Color(0xFFE24B4A),
                      duration: const Duration(seconds: 4)));
                    return;
                  }
                }
                if (!context.mounted) return;
                final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
                  builder: (_) => CameraScreen(
                    sitioNombre: widget.sitioNombre,
                    sitioEmoji: widget.sitioEmoji,
                    sitioNumero: widget.sitioNumero,
                    totalSitios: widget.totalSitios,
                    ruta: widget.ruta)));
                if (ok == true && context.mounted) Navigator.of(context).pop(true);
              } : null,
              child: AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    vertical: _dentroDelRango ? 22 : 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _dentroDelRango
                        ? [acento, acento.withValues(alpha: 0.75)]
                        : [RDSColor.textMuted.withValues(alpha: 0.35),
                           RDSColor.textMuted.withValues(alpha: 0.25)]),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: _dentroDelRango ? [
                      BoxShadow(
                        color: acento.withValues(alpha: 0.5),
                        blurRadius: 28,
                        offset: const Offset(0, 6)),
                      BoxShadow(
                        color: acento.withValues(alpha: 0.15),
                        blurRadius: 50),
                    ] : []),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(
                      _cargandoGps
                        ? Icons.location_searching_rounded
                        : _dentroDelRango
                          ? Icons.camera_alt_rounded
                          : _errorGps
                            ? Icons.location_off_rounded
                            : Icons.directions_walk_rounded,
                      color: Colors.white,
                      size: _dentroDelRango ? 32 : 24),
                    const SizedBox(height: 6),
                    Text(
                      _cargandoGps
                        ? t('VERIFICANDO UBICACIÓN...', 'VERIFYING LOCATION...')
                        : _dentroDelRango
                          ? t('TOMAR FOTO Y VALIDAR', 'TAKE PHOTO & VALIDATE')
                          : _errorGps
                            ? t('REINTENTAR GPS', 'RETRY GPS')
                            : t('ACÉRCATE AL SITIO', 'HEAD TO THE SPOT'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'SpaceGrotesk',
                        fontSize: _dentroDelRango ? 15 : 13,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 1.5)),
                  ]))),
            const SizedBox(height: 80),
          ]),
        )),
      ]),
    );
  }
}
