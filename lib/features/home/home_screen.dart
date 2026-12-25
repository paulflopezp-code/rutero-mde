// ════════════════════════════════════════════════════════════════════════════
//  HOME SCREEN — Pantalla principal de Rutero MDE
//  Extraído de main.dart — Fase 7d (4-dic-2026)
// ════════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../design_system_rutero.dart' show RDSColor, RDSElevation, RDSRadius, RDSType, RDSIcons, RDSSpace, RDSDuration;
import '../../core/constants.dart'
    show t, kLang, kModoDemo, esAdmin, kInsigniaPorRuta, kCiudadesRegistradas,
         CiudadRegistrada, hashtagsPorContexto, kCiudadZonaOverride,
         kRutaColor, tTaglineHome, tabNotifier, tRutasDisponibles, tVerMapa,
         kSeccionAlrededores, kSeccionPasaporte, tProbarOtroNombre, kImagenPorRuta,
         kModoLanzamiento, tipsService, SesionManager, parseSitiosList, kTipsPorRutaEN,
         normCiudad, kTipsPorRuta, detectarCiudadActual, mesNombre, rNombre;
import '../../core/navigation.dart' show RuteroNav;
import '../../models/circuito.dart' show CircuitoFestival;
import '../../services/pasaportes_service.dart' show PasaportesService;
import '../../services/rutas_service.dart' show RutasService, kRutasData, kComoLlegarPorRuta;
import '../../services/auth_service.dart' show AuthService;
import '../circuitos/circuitos_screen.dart' show PasaportesSection, PasaporteDetalleScreen;
import 'colaboradores_screen.dart'
    show ColaboradoresScreen, FeedbackBetaScreen, Colaborador, kColaboradores,
         MonedaYJergaScreen;
import '../../core/shared_widgets.dart' show SectionHeader;
import '../rutas/route_detail_screen.dart' show RouteDetailScreen;
import '../hotels/hotels_screen.dart' show HotelPartner, HotelPartnerService, HotelBienvenidaScreen;

// ─────────────────────────────────────────
//  HOME SCREEN
// ─────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────
//  CategoryChip — Chip de filtro de categoría (RDS 3.0)
// ─────────────────────────────────────────────────────────────────────────────
class CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool activo;        // alias de selected — compatible con llamadas legacy
  final IconData? icon;     // opcional — se muestra antes del texto si se pasa
  final VoidCallback onTap;
  const CategoryChip({
    super.key,
    required this.label,
    required this.onTap,
    bool? selected,
    bool? activo,
    this.icon,
  })  : selected = selected ?? activo ?? false,
        activo   = activo   ?? selected ?? false;

  @override
  Widget build(BuildContext context) {
    final bool isActive = selected || activo;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isActive ? RDSColor.accent : RDSColor.surface,
          borderRadius: BorderRadius.circular(RDSRadius.full),
          border: Border.all(
            color: isActive ? RDSColor.accent : RDSColor.borderSubtle,
            width: 1.5,
          ),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 13,
              color: isActive ? Colors.white : RDSColor.textPrimary),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: RDSType.labelMd.copyWith(
              color: isActive ? Colors.white : RDSColor.textPrimary,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ]),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => const HomeBody();
}

// ─────────────────────────────────────────────────────────────────────────
//  BANNER SUPERIOR — Imagen panorámica + Banner aliados rotativos
//  23/05/2026 — Aparece en la zona del status bar (área superior)
// ─────────────────────────────────────────────────────────────────────────

/// Banner panorámico para pantallas Explorar y Mapa
/// Muestra imagen de la ciudad con fade hacia abajo
class _HerramientaViaje extends StatelessWidget {
  final String emoji, titulo, subtitulo;
  final Color color;
  final VoidCallback onTap;
  const _HerramientaViaje({required this.emoji, required this.titulo,
    required this.subtitulo, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: RDSColor.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3))),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(subtitulo, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: RDSColor.textMuted.withOpacity(0.8), fontSize: 10, height: 1.2)),
        ])),
      ])));
}

class _BannerPanoramico extends StatelessWidget {
  final String imagePath;
  final double altura;
  const _BannerPanoramico({required this.imagePath, this.altura = 72});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: altura,
      child: Stack(fit: StackFit.expand, children: [
        Image.asset(imagePath, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(color: RDSColor.overlay)),
        // Fade oscuro en los bordes
        Container(decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            stops: [0.0, 0.5, 1.0],
            colors: [Color(0x99000000), Color(0x33000000), Color(0xFF0D0D0D)]))),
        // Fade lateral izquierdo
        Container(decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft, end: Alignment.centerRight,
            colors: [Color(0x88000000), Colors.transparent]))),
      ]));
  }
}

/// Banner rotativo de aliados para pantallas Logros y Perfil
class _BannerAliados extends StatefulWidget {
  const _BannerAliados();
  @override
  State<_BannerAliados> createState() => _BannerAliadosState();
}

class _BannerAliadosState extends State<_BannerAliados> {
  int _indice = 0;

  // Lista de aliados para el banner — actualizar cuando haya más aliados
  static const List<Map<String, String>> _aliados = [
    {'emoji': '🛍️', 'nombre': 'Artesanías de mi Pueblo', 'desc': 'Cultura colombiana en tus manos', 'tag': 'Guatapé & Centro'},
    {'emoji': '🍽️', 'nombre': 'Villa Zócalo', 'desc': 'El cierre perfecto de tu ruta', 'tag': 'Guatapé'},
    {'emoji': '🏙️', 'nombre': 'Rooftop La Piedra', 'desc': 'Mirador gratis + consumo', 'tag': 'El Peñol'},
    {'emoji': '🚌', 'nombre': 'Alianza Local Tours', 'desc': 'Tu transporte hacia la aventura', 'tag': 'Antioquia'},
    {'emoji': '🌿', 'nombre': 'Rutero MDE', 'desc': 'Explora · Valida · Gana', 'tag': 'Tu próxima ruta te espera'},
  ];

  @override
  void initState() {
    super.initState();
    // Rotar cada 3 segundos
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 3));
      if (!mounted) return false;
      setState(() => _indice = (_indice + 1) % _aliados.length);
      return true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final aliado = _aliados[_indice];
    final h = MediaQuery.of(context).size.height / 4;
    return AnimatedSwitcher(
      duration: RDSDuration.normal,
      transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
      child: Container(
        key: ValueKey(_indice),
        height: h,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [RDSColor.card, RDSColor.overlay])),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(aliado['emoji']!, style: const TextStyle(fontSize: 36)),
          const SizedBox(height: 8),
          Text(aliado['nombre']!,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
              color: RDSColor.textPrimary, letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Text(aliado['desc']!,
            style: const TextStyle(fontSize: 12, color: RDSColor.textMuted)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: RDSColor.green.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: RDSColor.green.withOpacity(0.3))),
            child: Text(aliado['tag']!,
              style: const TextStyle(fontSize: 10, color: RDSColor.green, fontWeight: FontWeight.w500))),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_aliados.length, (i) =>
              Container(
                width: i == _indice ? 16 : 5,
                height: 5,
                margin: EdgeInsets.only(right: i < _aliados.length - 1 ? 4 : 0),
                decoration: BoxDecoration(
                  color: i == _indice ? RDSColor.gold : RDSColor.gold.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(3))))),
        ])));
  }
}
// ─────────────────────────────────────────────────────────────────────────

// ═══════════════════════════════════════════════════════════════════════════
//  _HotelBanner — Banner reutilizable para hotel activo
//  Aparece en Home, Perfil y RewardScreen cuando hay hotel activado
// ═══════════════════════════════════════════════════════════════════════════
class HotelBanner extends StatefulWidget {
  final EdgeInsetsGeometry? margin;
  const HotelBanner({this.margin});
  @override
  State<HotelBanner> createState() => HotelBannerState();
}

class HotelBannerState extends State<HotelBanner> {
  HotelPartner? _hotel;

  @override
  void initState() {
    super.initState();
    HotelPartnerService.getHotelActivo().timeout(
      const Duration(seconds: 5),
      onTimeout: () => null,
    ).then((h) {
      if (mounted) setState(() => _hotel = h);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    if (_hotel == null) return const SizedBox.shrink();
    return Container(
      margin: widget.margin ?? const EdgeInsets.only(bottom: RDSSpace.lg),
      padding: const EdgeInsets.all(RDSSpace.md),
      decoration: BoxDecoration(
        color: _hotel!.colorPrimario.withOpacity(0.08),
        borderRadius: RDSRadius.bLg,
        border: Border.all(color: _hotel!.colorPrimario.withOpacity(0.3))),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: _hotel!.colorPrimario.withOpacity(0.15),
            borderRadius: RDSRadius.bMd),
          child: Icon(Icons.hotel_rounded,
            color: _hotel!.colorPrimario, size: 18)),
        const SizedBox(width: RDSSpace.md),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kLang == 'en' ? 'Hotel Guest' : 'Huésped',
              style: const TextStyle(
                fontFamily: 'SpaceGrotesk', fontSize: 9,
                fontWeight: FontWeight.w700, letterSpacing: 2.0,
                color: RDSColor.textMuted)),
            const SizedBox(height: 2),
            Text(_hotel!.nombre,
              style: RDSType.headlineMd.copyWith(
                color: _hotel!.colorPrimario)),
          ])),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: RDSSpace.sm, vertical: 4),
          decoration: BoxDecoration(
            color: _hotel!.colorPrimario.withOpacity(0.15),
            borderRadius: RDSRadius.bFull),
          child: Text(_hotel!.zona,
            style: TextStyle(
              fontFamily: 'SpaceGrotesk', fontSize: 9,
              fontWeight: FontWeight.w700,
              color: _hotel!.colorPrimario,
              letterSpacing: 1.0))),
      ]));
  }
}

class HomeBody extends StatefulWidget {
  final Function(int)? onTabChange;
  const HomeBody({super.key, this.onTabChange});
  @override
  State<HomeBody> createState() => _HomeBodyState();
}

// ═══════════════════════════════════════════════════════════════
//  ALIADOS COMERCIALES — SPRINT 1: ALIADO FINAL POR RUTA
// ═══════════════════════════════════════════════════════════════
//
//  Este es el sistema de monetización Modelo 1 (código manual).
//  Cuando un turista completa todos los sitios de una ruta,
//  desbloquea automáticamente el "Aliado Final" (premio épico)
//  con un código único que muestra al aliado para obtener su
//  beneficio (descuento, regalo, etc.) y nosotros recibimos
//  comisión variable según el aliado.
//
//  Sprint 2 (próxima semana): añadiremos "Aliados Mientras"
//  en sitios intermedios para capturar revenue de turistas que
//  no completan la ruta.
//
//  Estructura indexada por NOMBRE DE SITIO (los sitios marcados
//  con "(Aliado)" en kRutasData se vinculan aquí).
// ═══════════════════════════════════════════════════════════════

// ─────────────────────────────────────────────────────────────────────────
//  EXTRAÍDO → lib/models/aliado_comercial.dart (Fase 7b)
//  AliadoComercial
// ─────────────────────────────────────────────────────────────────────────

/// Mapeo: nombre del sitio en kRutasData → datos del aliado real
/// Cuando un sitio tiene "(Aliado)" en su nombre, buscamos aquí
/// la info real del aliado comercial.
// ─────────────────────────────────────────────────────────────────────────
//  EXTRAÍDO → lib/features/hotels/hotels_screen.dart (Fase 7c)
//  HotelPartner, kHotelesPartner
// ─────────────────────────────────────────────────────────────────────────

// ═══════════════════════════════════════════════════════════════════════════
//  SERVICIO DE HOTEL PARTNER
// ═══════════════════════════════════════════════════════════════════════════

// ── _HotelCodigoField — widget separado para evitar que el ctrl se recree ──
class HotelCodigoField extends StatefulWidget {
  final VoidCallback onActivado;
  const HotelCodigoField({required this.onActivado});
  @override
  State<HotelCodigoField> createState() => HotelCodigoFieldState();
}

class HotelCodigoFieldState extends State<HotelCodigoField> {
  final _ctrl = TextEditingController();
  HotelPartner? _hotelActivo;
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    HotelPartnerService.getHotelActivo().timeout(
      const Duration(seconds: 5),
      onTimeout: () => null,
    ).then((h) {
      if (mounted) setState(() => _hotelActivo = h);
    }).catchError((_) {});
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (_hotelActivo != null) {
      return Container(
        padding: const EdgeInsets.all(RDSSpace.md),
        decoration: BoxDecoration(
          color: _hotelActivo!.colorPrimario.withOpacity(0.1),
          borderRadius: RDSRadius.bMd,
          border: Border.all(
            color: _hotelActivo!.colorPrimario.withOpacity(0.3))),
        child: Row(children: [
          Icon(Icons.hotel_rounded,
            color: _hotelActivo!.colorPrimario, size: 16),
          const SizedBox(width: RDSSpace.sm),
          Expanded(child: Text(_hotelActivo!.nombre,
            style: RDSType.headlineMd.copyWith(
              color: _hotelActivo!.colorPrimario))),
          GestureDetector(
            onTap: () async {
              await HotelPartnerService.limpiar();
              if (mounted) setState(() => _hotelActivo = null);
              widget.onActivado();
            },
            child: Icon(RDSIcons.close,
              color: RDSColor.textMuted, size: 16)),
        ]));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
      _InputField(
        ctrl: _ctrl,
        hint: t('Código de hotel (opcional)', 'Hotel code (optional)'),
        icon: Icons.hotel_rounded),
      const SizedBox(height: 4),
      GestureDetector(
        onTap: _cargando ? null : () async {
          final codigo = _ctrl.text.trim();
          if (codigo.isEmpty) return;
          setState(() => _cargando = true);
          final ok = await HotelPartnerService.activarCodigo(codigo);
          if (mounted) {
            setState(() => _cargando = false);
            if (ok) {
              final hotel = await HotelPartnerService.getHotelActivo();
              if (mounted && hotel != null) {
                await Navigator.of(context).push(
                  PageRouteBuilder(
                    pageBuilder: (_, __, ___) => HotelBienvenidaScreen(
                      hotel: hotel,
                      onContinuar: () => Navigator.of(context).pop(),
                    ),
                    transitionsBuilder: (_, anim, __, child) =>
                        FadeTransition(opacity: anim, child: child),
                    transitionDuration: const Duration(milliseconds: 500),
                  ),
                );
              }
              if (mounted) widget.onActivado();
            } else {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(t('❌ Código no válido', '❌ Invalid code')),
                backgroundColor: RDSColor.stateError));
            }
          }
        },
        child: _cargando
          ? const SizedBox(width: 16, height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: RDSColor.gold))
          : Text(t('Activar código →', 'Activate code →'),
              style: RDSType.labelSm.copyWith(color: RDSColor.gold))),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────
//  EXTRAÍDO → lib/features/hotels/hotels_screen.dart (Fase 7c)
//  HotelPartnerService, HotelBienvenidaScreen, HotelesPartnerScreen,
//  _HotelDetalleSheet, kRutasMobiplab, kAliadosFinales, kAliadosReales,
//  registrarCodigoAliado
// ─────────────────────────────────────────────────────────────────────────


// kRutaColor → ver lib/core/constants.dart

// ─────────────────────────────────────────────────────────────────────────
//  EXTRAÍDO → lib/services/rutas_service.dart (Fase 7a)
//  kTemporadaPorRuta, kRutasPausadas, kComoLlegarPorRuta,
//  kFeriaRutasCompletas, RutasService, AliadosService, kRutasData
// ─────────────────────────────────────────────────────────────────────────

class _HomeBodyState extends State<HomeBody> {
  String _filtroActivo = 'Ciudad';
  String _busqueda = '';
  final TextEditingController _searchCtrl = TextEditingController();

  // ── Detección de ciudad por GPS (23/05/2026) ──
  CiudadRegistrada? _ciudadDetectada;
  bool _cargandoCiudad = true;

  @override
  void initState() {
    super.initState();
    _detectarCiudad();
    // Escuchar cuando RutasService termina de cargar de Firestore
    RutasService().addListener(_onRutasCargadas);
  }

  void _onRutasCargadas() {
    if (mounted) setState(() {}); // Refrescar UI con rutas de Firestore
  }

  Future<void> _detectarCiudad() async {
    final ciudad = await detectarCiudadActual();
    if (mounted) setState(() { _ciudadDetectada = ciudad ?? kCiudadesRegistradas[0]; _cargandoCiudad = false; });
  }

  // Rutas filtradas por ciudad detectada + filtro de zona activo
  // Mientras GPS carga (_ciudadDetectada == null), se usa Medellín como default
  // para que el usuario nunca vea rutas mezcladas de todas las ciudades.
  List<Map<String, dynamic>> get _rutas {
    final ciudadParaFiltro = _ciudadDetectada ?? kCiudadesRegistradas[0];
    final porCiudad = filtrarRutasPorCiudad(ciudadParaFiltro);
    return porCiudad;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    RutasService().removeListener(_onRutasCargadas);
    super.dispose();
  }
  void _onTabTap(int index) {
    tabNotifier.value = index;
  }

  String _saludoHora() {
    final h = DateTime.now().hour;
    if (h < 12) return t('BUENOS DÍAS', 'GOOD MORNING');
    if (h < 18) return t('BUENAS TARDES', 'GOOD AFTERNOON');
    return t('BUENAS NOCHES', 'GOOD EVENING');
  }

  bool _rutaActivaEvento(Map<String, dynamic> ruta) {
    final recurrente = ruta['eventoRecurrente'];
    if (recurrente == 'fines_semana') {
      final dia = DateTime.now().weekday;
      return dia == DateTime.friday || dia == DateTime.saturday || dia == DateTime.sunday;
    }
    return _rutaActiva(ruta);
  }

  bool _rutaActiva(Map<String, dynamic> ruta) {
    // 🧪 Modo demo — admin ve todas las rutas de temporada activas
    if (kModoDemo) return true;
    final ahora = DateTime.now();
    final List? inicio = ruta['temporadaInicio'] as List?;
    final List? fin = ruta['temporadaFin'] as List?;

    // Si tiene rango exacto → usar rango (+7 días antes para promocionar)
    if (inicio != null && fin != null && inicio.length == 2 && fin.length == 2) {
      final int mI = inicio[0] as int, dI = inicio[1] as int;
      final int mF = fin[0] as int, dF = fin[1] as int;
      DateTime dtInicio = DateTime(ahora.year, mI, dI);
      DateTime dtFin = DateTime(ahora.year, mF, dF, 23, 59);
      // Rango que cruza año (ej: 1 dic → 15 ene)
      if (mF < mI) {
        // Si estamos antes del fin del próximo año, ajusta
        if (ahora.month <= mF) {
          dtInicio = DateTime(ahora.year - 1, mI, dI);
        } else {
          dtFin = DateTime(ahora.year + 1, mF, dF, 23, 59);
        }
      }
      // 7 días antes se puede ver (preview)
      final dtPreview = dtInicio.subtract(const Duration(days: 7));
      return ahora.isAfter(dtPreview) && ahora.isBefore(dtFin);
    }

    // Fallback al sistema viejo por meses
    final List<int> meses = List<int>.from(ruta['temporadaMeses'] ?? []);
    if (meses.isEmpty) return false; // Sin fechas de temporada → mostrar como próximamente
    return meses.contains(ahora.month);
  }

  String _proximaActivacion(Map<String, dynamic> ruta) {
    final List? inicio = ruta['temporadaInicio'] as List?;
    if (inicio != null && inicio.length == 2) {
      final int m = inicio[0] as int, d = inicio[1] as int;
      return '$d de ${mesNombre(m)}';
    }
    final List<int> meses = List<int>.from(ruta['temporadaMeses'] ?? []);
    if (meses.isEmpty) return '';
    return meses.map((m) => mesNombre(m)).join(' · ');
  }

  int _diasParaActivacion(Map<String, dynamic> ruta) {
    final ahora = DateTime.now();
    final List? inicio = ruta['temporadaInicio'] as List?;

    if (inicio != null && inicio.length == 2) {
      final int m = inicio[0] as int, d = inicio[1] as int;
      DateTime prox = DateTime(ahora.year, m, d);
      if (prox.isBefore(ahora)) prox = DateTime(ahora.year + 1, m, d);
      return prox.difference(ahora).inDays;
    }

    final List<int> meses = List<int>.from(ruta['temporadaMeses'] ?? []);
    if (meses.isEmpty) return 0;
    int min = 999;
    for (final m in meses) {
      DateTime prox = DateTime(ahora.year, m, 1);
      if (prox.isBefore(ahora)) prox = DateTime(ahora.year + 1, m, 1);
      final d = prox.difference(ahora).inDays;
      if (d < min) min = d;
    }
    return min;
  }

  // ── Orden fijo para rutas Ciudad (actualizado 25 jul 2026) ──────────────
  static const List<String> _ordenCiudad = [
    'RUTA TRANSFORMACIÓN URBANA',
    'RUTA VERDE DEL NORTE',
    'RUTA DEL METROCABLE & ARVÍ',
    'CENTRO ALTERNATIVO',
    'DEL ORIGEN PAISA A LA MEDELLÍN MODERNA',
    // Las demás se ordenan después en el orden que lleguen de Firestore
  ];

  List<Map<String, dynamic>> get _rutasFiltradas {
    // Si hay búsqueda activa → buscar en TODAS las rutas (sin filtro de ciudad)
    final base = _busqueda.isNotEmpty ? RutasService().rutas : _rutas;
    final filtered = base.where((r) {
      if (_busqueda.isNotEmpty) {
        final q = _busqueda.toLowerCase();
        final nombre = r['nombre'].toString().toLowerCase();
        final sub = r['subtitulo'].toString().toLowerCase();
        final sitios = ((r['sitiosList'] as List?)?.map((s) => s.toString()).toList() ?? []).join(' ').toLowerCase();
        final ciudad = r['ciudad'].toString().toLowerCase();
        if (!nombre.contains(q) && !sub.contains(q) &&
            !sitios.contains(q) && !ciudad.contains(q)) return false;
      }
      final _zonaR = r['zona']?.toString().toLowerCase().trim() ?? '';
      if (_filtroActivo == 'Ciudad' && _zonaR != 'ciudad') return false;
      if (_filtroActivo == 'Alrededores' && _zonaR != 'alrededores') return false;
      if (_filtroActivo == 'Creadores') return false; // Creadores tiene su propia sección, no filtra rutas
      if (_filtroActivo == 'Comida Urbana' && r['zona'] != 'Comida Urbana') return false;
      if (_filtroActivo == 'Eventos' && r['zona'] != 'Eventos') return false;
      if (_filtroActivo == 'Servicios') return false; // Servicios navega directo, nunca filtra rutas
      return true;
    }).toList();

    // Aplicar orden fijo para rutas Ciudad
    if (_filtroActivo == 'Ciudad' && _busqueda.isEmpty) {
      filtered.sort((a, b) {
        final ia = _ordenCiudad.indexOf(a['nombre']?.toString() ?? '');
        final ib = _ordenCiudad.indexOf(b['nombre']?.toString() ?? '');
        if (ia == -1 && ib == -1) return 0;
        if (ia == -1) return 1;
        if (ib == -1) return -1;
        return ia.compareTo(ib);
      });
    }
    return filtered;
  }

  int get _rutasActivas => _rutas.where((r) => _rutaActiva(r) || r['zona'] == 'Comida Urbana' || r['zona'] == 'Eventos').length;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: RDSColor.base,
      child: Column(children: [
        // Header paisa con imagen de fondo integrada
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF080C06), Color(0xFF0F1A08), Color(0xFF080C06)])),
          child: Stack(children: [
            // ── Hero foto de ciudad — protagonista visual ──
            Positioned.fill(child: ClipRect(child: Image.asset(
              'assets/images/splash_bg.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              frameBuilder: (ctx, child, frame, sync) =>
                frame != null ? child : const SizedBox(),
              errorBuilder: (_, __, ___) => const SizedBox()))),
            // ── Scrim cinematográfico — texto legible sin perder la foto ──
            Positioned.fill(child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  stops: const [0.0, 0.25, 0.75, 1.0],
                  colors: [
                    Colors.black.withOpacity(0.55),
                    Colors.black.withOpacity(0.25),
                    Colors.black.withOpacity(0.55),
                    const Color(0xFF111410),
                  ])))),
            // ── Patrón sutil de identidad ──
            Positioned.fill(child: CustomPaint(painter: LeafPatternPainter())),
            SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Header editorial — saludo + ciudad + avatar
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: GestureDetector(
                    onTap: () => showModalBottomSheet(
                      context: context,
                      backgroundColor: RDSColor.card,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(RDSRadius.xl))),
                      builder: (_) => Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(t('¿Dónde estás?', 'Where are you?'),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: RDSColor.textPrimary)),
                          const SizedBox(height: 16),
                          ...kCiudadesRegistradas.map((c) => ListTile(
                            leading: Text(c.pais == 'Colombia' ? '🇨🇴' : '🌎',
                              style: const TextStyle(fontSize: 20)),
                            title: Text('${c.ciudad}, ${c.pais}',
                              style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14)),
                            trailing: _ciudadDetectada?.ciudad == c.ciudad
                              ? const Icon(Icons.check_circle, color: RDSColor.green, size: 20)
                              : null,
                            onTap: () {
                              setState(() { _ciudadDetectada = c; _filtroActivo = 'Ciudad'; });
                              Navigator.pop(context);
                            })),
                          ListTile(
                            leading: const Text('🌍', style: TextStyle(fontSize: 20)),
                            title: Text(t('Todas las ciudades', 'All cities'),
                              style: const TextStyle(color: RDSColor.textMuted, fontSize: 14)),
                            onTap: () {
                              setState(() { _ciudadDetectada = null; _filtroActivo = 'Ciudad'; });
                              Navigator.pop(context);
                            }),
                        ]))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      // Tag de saludo — sutil, uppercase, dorado
                      Row(children: [
                        Container(width: 16, height: 1,
                          color: RDSColor.gold.withOpacity(0.5)),
                        const SizedBox(width: 6),
                        Text(_saludoHora(),
                          style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2.0, color: RDSColor.textMuted).copyWith(
                            color: RDSColor.gold.withOpacity(0.9),
                            letterSpacing: 2.0)),
                      ]),
                      const SizedBox(height: 6),
                      // Ciudad — protagonista tipográfico
                      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                        Flexible(child: Text(
                          (_ciudadDetectada?.ciudad ?? 'MEDELLÍN').toUpperCase(),
                          style: const TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: 34, fontWeight: FontWeight.w900,
                            color: RDSColor.textPrimary,
                            letterSpacing: 0.5, height: 1),
                          overflow: TextOverflow.ellipsis)),
                        const SizedBox(width: 8),
                        Icon(RDSIcons.back,
                          color: RDSColor.gold.withOpacity(0.6),
                          size: 14),
                      ]),
                      const SizedBox(height: 4),
                      // Tagline — muted, pequeño
                      Text(
                        kLang == 'en'
                          ? (_ciudadDetectada?.taglineEN ?? tTaglineHome)
                          : (_ciudadDetectada?.taglineES ?? tTaglineHome),
                        style: RDSType.caption.copyWith(letterSpacing: 0.5)),
                    ]))),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () => tabNotifier.value = 3,
                    child: const HomeAvatarNivel()),
                ]),
                const SizedBox(height: 14),
                HomeStatsRow(rutasCount: _rutas.length),
              ]))),
          ])),

        // ── Ciudad detectada — solo visible en header, sin banner ──
        // La detección es automática y silenciosa.
        // El turista puede cambiar manualmente tocando el nombre
        // de la ciudad en el header de la pantalla.

        // Lista rutas
        Expanded(child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── ValentINA vive en el Mapa — sin banner aquí ──────────────
            // Banner de hotel activo: solo en el Perfil (aquí quitaba continuidad a las rutas)
            // ── Herramientas del viaje — lo que el turista busca sin pensar ──
            Row(children: [
              Expanded(child: _HerramientaViaje(
                emoji: '💱',
                titulo: t('Cambio de moneda', 'Currency exchange'),
                subtitulo: t('TRM de hoy y jerga paisa', "Today's rate & paisa slang"),
                color: RDSColor.gold,
                onTap: () => RuteroNav.push(context, const MonedaYJergaScreen()))),
            ]),
            const SizedBox(height: 16),
            // ─────────────────────────────────────────────────────────
            // ── Header sección rutas — limpio y editorial ────────────────
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center, children: [
              Text(tRutasDisponibles,
                style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2.0, color: RDSColor.textMuted).copyWith(
                  color: RDSColor.textMuted, letterSpacing: 2.5)),
              GestureDetector(
                onTap: () => tabNotifier.value = 0,
                child: Row(children: [
                  Text(tVerMapa,
                    style: RDSType.labelSm.copyWith(
                      color: RDSColor.gold, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 4),
                  const Icon(RDSIcons.navMap,
                    color: RDSColor.gold, size: 14),
                ])),
            ]),
            const SizedBox(height: RDSSpace.md),

            // ── Buscador — limpio, tokens RDS ───────────────────────────
            Container(
              height: 44,
              decoration: BoxDecoration(
                color: RDSColor.surface,
                borderRadius: RDSRadius.bMd,
                border: Border.all(
                  color: RDSColor.borderSubtle, width: 1.0)),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _busqueda = v),
                style: RDSType.bodyLg,
                decoration: InputDecoration(
                  hintText: t('Buscar ruta o sitio...','Search route or spot...'),
                  hintStyle: RDSType.bodyMd,
                  prefixIcon: Icon(Icons.search_rounded,
                    color: RDSColor.textMuted, size: 18),
                  suffixIcon: _busqueda.isNotEmpty
                    ? GestureDetector(
                        onTap: () {
                          _searchCtrl.clear();
                          setState(() => _busqueda = '');
                        },
                        child: Icon(RDSIcons.close,
                          color: RDSColor.textMuted, size: 16))
                    : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 13)))),
            const SizedBox(height: RDSSpace.sm),

            // ── Chips de filtro — CategoryChip RDS 3.0 ──────────────────
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                CategoryChip(
                  label: _ciudadDetectada?.ciudad ?? t('Medellín','Medellín'),
                  icon: RDSIcons.navExplore,
                  activo: _filtroActivo == 'Ciudad',
                  onTap: () => setState(() => _filtroActivo = 'Ciudad')),
                const SizedBox(width: RDSSpace.sm),
                if (kSeccionAlrededores) ...[
                  CategoryChip(
                    label: t('Alrededores','Surroundings'),
                    icon: RDSIcons.catNaturaleza,
                    activo: _filtroActivo == 'Alrededores',
                    onTap: () => setState(() => _filtroActivo = 'Alrededores')),
                  const SizedBox(width: RDSSpace.sm),
                ],
                if (kSeccionPasaporte) ...[
                  CategoryChip(
                    label: t('Pasaportes','Passports'),
                    icon: Icons.card_travel_rounded,
                    activo: _filtroActivo == 'Pasaportes',
                    onTap: () => setState(() => _filtroActivo = 'Pasaportes')),
                  const SizedBox(width: RDSSpace.sm),
                ],
                // kSeccionGastronomia — chip Gastronomía pendiente: activar en kSeccionGastronomia = true (línea 67)
                // kSeccionServicios   — chip Servicios pendiente: activar cuando el filtro por categoría esté 100% validado en producción

              ])),
            const SizedBox(height: 16),

            // 4 categorías — sin Todas
            if (_busqueda.isNotEmpty) ...[
              if (_rutasFiltradas.isEmpty)
                Container(margin: const EdgeInsets.only(top: 40),
                  child: Column(children: [
                    const Text('🔍', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 12),
                    Text(t('Sin resultados para "$_busqueda"', 'No results for "$_busqueda"'),
                      style: const TextStyle(color: RDSColor.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(tProbarOtroNombre,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: RDSColor.textMuted, fontSize: 13)),
                  ]))
              else
                ..._rutasFiltradas.map((r) { final esPausada = r['pausada'] == true; final esTemporada = r['zona'] == 'Temporada' || r['zona'] == 'Eventos'; final activa = !esPausada && (!esTemporada || _rutaActiva(r)); return HomeRouteCard(
                  ruta: r, activa: activa,
                  proximaActivacion: esPausada ? (r['tagPausada'] ?? '🚧 Próximamente') : _proximaActivacion(r),
                  diasParaActivacion: _diasParaActivacion(r),
                  onTap: activa ? () => RuteroNav.push(context, RouteDetailScreen(ruta: r)) : null); }),
            ] else if (_filtroActivo == 'Ciudad') ...[
              if (!RutasService().cargado)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 56),
                  child: Center(child: CircularProgressIndicator(
                    color: RDSColor.gold, strokeWidth: 2)))
              else ...[
              // ── Banner motivacional usuario nuevo ─────────────────────────
              _HomeNuevoUsuarioBanner(
                onExplorar: () => RuteroNav.push(context,
                  RouteDetailScreen(ruta: _rutasFiltradas.isNotEmpty
                    ? _rutasFiltradas.first
                    : (_rutas.isNotEmpty ? _rutas.first : <String,dynamic>{})))),
              // ── Card progreso circuito en curso ───────────────────────────
              const _HomeCircuitoEnCursoCard(),
              HomeSectionHeader(
                titulo: t('🏙️ EN ${(_ciudadDetectada?.ciudad ?? "MEDELLÍN").toUpperCase()}','🏙️ IN ${(_ciudadDetectada?.ciudad ?? "MEDELLÍN").toUpperCase()}'),
                subtitulo: '${_rutas.where((r) => r["zona"]?.toString().toLowerCase().trim() == "ciudad").length} ${t("rutas disponibles","routes available")}'),
              const SizedBox(height: 10),
              // ── Agrupar por sectores ──
              ...(() {
                final rutasCiudad = _rutas.where((r) {
                  final zona = r['zona']?.toString().toLowerCase().trim() ?? '';
                  if (zona != 'ciudad') return false;
                  // Admin ve todas las ciudades sin filtro adicional
                  if (esAdmin) return true;
                  // _rutas ya viene filtrado por ciudad desde filtrarRutasPorCiudad,
                  // pero re-filtramos con normCiudad por si acaso Firestore tiene
                  // variantes de escritura (sin tilde, mayúsculas distintas, etc.)
                  final _ciudadFiltro = _ciudadDetectada ?? kCiudadesRegistradas[0];
                  final rutaCiudad = (r['ciudad']?.toString() ?? 'Medellín').trim();
                  return normCiudad(rutaCiudad) == normCiudad(_ciudadFiltro.ciudad);
                }).toList();

                // Detectar sector por nombre de ruta
                String _sector(Map<String, dynamic> r) {
                  final n = r['nombre']?.toString() ?? '';
                  final ciudad = r['ciudad']?.toString() ?? 'Medellín';
                  if (n.contains('POBLADO') || n.contains('HUELLAS VIVAS')) return '📍 El Poblado';
                  if (n.contains('LAURELES') || n.contains('LA 70')) return '🌿 Laureles';
                  if (n.contains('CENTRO') || n.contains('PATRIMONIAL') || n.contains('REPUBLICANO') || n.contains('TRANVÍA') || n.contains('ORIGEN PAISA')) return '🏛️ Centro';
                  if (n.contains('MANRIQUE') || n.contains('TRANSFORMACIÓN')) return '🎨 Manrique & Norte';
                  return '🗺️ $ciudad';
                }

                // Orden fijo de sectores: primero las rutas urbanas históricas, Poblado y Laureles al final
                const ordenSectores = [
                  '🗺️ Medellín',
                  '🎨 Manrique & Norte',
                  '🏛️ Centro',
                  '📍 El Poblado',
                  '🌿 Laureles',
                ];

                final sectores = <String>[];
                final porSector = <String, List<Map<String, dynamic>>>{};
                for (final r in rutasCiudad) {
                  final s = _sector(r);
                  if (!sectores.contains(s)) sectores.add(s);
                  porSector.putIfAbsent(s, () => []).add(r);
                }
                // Aplicar orden fijo — Poblado y Laureles siempre al final
                final sectoresOrdenados = ordenSectores.where((s) => porSector.containsKey(s)).toList();
                // Agregar cualquier sector no contemplado en el orden
                for (final s in sectores) {
                  if (!sectoresOrdenados.contains(s)) sectoresOrdenados.add(s);
                }

                final widgets = <Widget>[];
                for (final sector in sectoresOrdenados) {
                  widgets.add(Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 6, left: 4),
                    child: Text(sector,
                      style: const TextStyle(color: RDSColor.gold, fontSize: 13,
                        fontWeight: FontWeight.w800, letterSpacing: 1.2))));
                  for (final r in porSector[sector]!) {
                    final pausada = r['pausada'] == true;
                    widgets.add(HomeRouteCard(
                      ruta: r, activa: !pausada,
                      proximaActivacion: pausada ? (r['tagPausada'] ?? '🚧 Próximamente') : '',
                      onTap: pausada ? null : () => RuteroNav.push(context, RouteDetailScreen(ruta: r))));
                  }
                }
                return widgets;
              })(),
              ], // end else (RutasService cargado)
            ] else if (_filtroActivo == 'Alrededores') ...[
              Builder(builder: (ctx) {
                final ciudadActual = (_ciudadDetectada ?? kCiudadesRegistradas[0]).ciudad;
                // Buscar en todas las rutas del servicio (merge Firestore + local)
                const ocultasAlrededores = {'SENDEROS EN FLOR', 'VEREDAS DE SANTA ELENA'};
                var alrededores = RutasService().rutas.where((r) {
                  if (ocultasAlrededores.contains((r['nombre'] ?? '').toString().trim().toUpperCase())) return false;
                  final zona = r['zona']?.toString().toLowerCase().trim() ?? '';
                  if (zona != 'alrededores') return false;
                  if (r['pausada'] == true) return false;
                  final activaVal = r['activa'];
                  if (activaVal == false || activaVal?.toString().toLowerCase() == 'false') return false;
                  // Admin ve todas las ciudades
                  if (esAdmin) return true;
                  final rutaCiudad = (r['ciudad']?.toString() ?? 'Medellín').trim();
                  return normCiudad(rutaCiudad) == normCiudad(ciudadActual);
                }).toList();
                // Fallback: si Firestore no trajo las rutas con zona correcta,
                // inyectar directamente desde kRutasData + kCiudadZonaOverride
                if (alrededores.isEmpty) {
                  final nombresFirestore = RutasService().rutas.map((r) => r['nombre']?.toString() ?? '').toSet();
                  alrededores = kRutasData.where((r) {
                    final nombre = r['nombre']?.toString() ?? '';
                    final override = kCiudadZonaOverride[nombre];
                    final zona = override?['zona'] ?? r['zona']?.toString() ?? '';
                    final ciudad = override?['ciudad'] ?? r['ciudad']?.toString() ?? 'Medellín';
                    return zona == 'Alrededores' &&
                        !ocultasAlrededores.contains(nombre.trim().toUpperCase()) &&
                        normCiudad(ciudad) == normCiudad(ciudadActual) &&
                        r['pausada'] != true &&
                        r['activa'] != false &&
                        !nombresFirestore.contains(nombre);
                  }).map((r) {
                    // Enriquecer con override de ciudad/zona
                    final nombre = r['nombre']?.toString() ?? '';
                    final override = kCiudadZonaOverride[nombre];
                    if (override != null) {
                      return <String, dynamic>{...r, 'ciudad': override['ciudad'], 'zona': override['zona']};
                    }
                    return r;
                  }).toList();
                  // Si sigue vacío, incluir las migradas con zona override
                  if (alrededores.isEmpty) {
                    alrededores = kCiudadZonaOverride.entries.where((e) {
                      return e.value['zona'] == 'Alrededores' &&
                          !ocultasAlrededores.contains(e.key.trim().toUpperCase()) &&
                          normCiudad(e.value['ciudad']!) == normCiudad(ciudadActual);
                    }).map((e) {
                      final nombre = e.key;
                      final base = kRutasData.firstWhere(
                        (r) => r['nombre']?.toString() == nombre, orElse: () => <String,dynamic>{});
                      return <String, dynamic>{...base, 'nombre': nombre,
                        'ciudad': e.value['ciudad'], 'zona': e.value['zona'],
                        'imagen': kImagenPorRuta[nombre] ?? '',
                        'insigniaImg': kInsigniaPorRuta[nombre] ?? '',
                        'comoLlegar': kComoLlegarPorRuta[nombre] ?? '',
                      };
                    }).where((r) => r['pausada'] != true).toList();
                  }
                }
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  HomeSectionHeader(
                    titulo: t('🗻 ALREDEDORES','🗻 SURROUNDINGS'),
                    subtitulo: '${alrededores.length} ${t("rutas disponibles","routes available")}'),
                  const SizedBox(height: 10),
                  if (alrededores.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
                      child: Center(child: Column(children: [
                        const Text('🗻', style: TextStyle(fontSize: 40)),
                        const SizedBox(height: 8),
                        Text(t('Próximamente más rutas de alrededores',
                               'More surroundings routes coming soon'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: RDSColor.textMuted, fontSize: 13)),
                      ])))
                  else
                    ...alrededores.map((r) {
                      final pausada = r['pausada'] == true;
                      return HomeRouteCard(
                        ruta: r, activa: !pausada,
                        proximaActivacion: pausada ? (r['tagPausada'] ?? '🚧 Próximamente') : '',
                        onTap: pausada ? null : () => RuteroNav.push(context, RouteDetailScreen(ruta: r)));
                    }),
                ]);
              }),
            ] else if (_filtroActivo == 'Pasaportes') ...[
              PasaportesSection(
                ciudadDetectada: (_ciudadDetectada ?? kCiudadesRegistradas[0]).ciudad),
            // TEMPORADA — desactivado oct 2026, reemplazado por Creadores.
            // Conservar para reactivar en 2027 (Feria de las Flores, festivales de temporada).
            // Para reactivar: cambiar chip Creadores→Temporada, restaurar filtro _rutasFiltradas
            // y descomentar este bloque.
            //
            // ] else if (_filtroActivo == 'Temporada') ...[
            //   HomeSectionHeader(
            //     titulo: t('🎆 TEMPORADA','🎆 SEASON'),
            //     subtitulo: '${_rutas.where((r) => r["zona"] == "Temporada").length} ${t("rutas · orden calendario","routes · calendar order")}'),
            //   const SizedBox(height: 10),
            //   ...(() {
            //     final rutasTemp = _rutas.where((r) => r['zona'] == 'Temporada'
            //       && (r['ciudad']?.toString() ?? 'Medellín') == (_ciudadDetectada ?? kCiudadesRegistradas[0]).ciudad
            //       && !(feriaModuloActivo && r['nombre'] == 'FERIA DE LAS FLORES')
            //       && r['nombre'] != 'FERIA DE LAS FLORES').toList();
            //     ... (lógica de ordenación calendario + _FeriaCountdownWidget) ...
            //   })(),
            //   const SizedBox(height: 20),

            ] else if (_filtroActivo == 'Comida Urbana') ...[
              HomeSectionHeader(
                titulo: t('🍟 COMIDA URBANA','🍟 STREET FOOD'),
                subtitulo: '${_rutas.where((r) => r["zona"] == "Comida Urbana").length} ${t("rutas · Street Food MDE","routes · Street Food MDE")}'),
              const SizedBox(height: 10),
              ..._rutas.where((r) => r['zona'] == 'Comida Urbana' && normCiudad(r['ciudad']?.toString() ?? 'Medellín') == normCiudad((_ciudadDetectada ?? kCiudadesRegistradas[0]).ciudad)).map((r) { final pausada = r['pausada'] == true; return HomeRouteCard(
                ruta: r, activa: !pausada,
                proximaActivacion: pausada ? (r['tagPausada'] ?? '🚧 Próximamente') : '',
                onTap: pausada ? null : () => RuteroNav.push(context, RouteDetailScreen(ruta: r))); }),
            ] else if (_filtroActivo == 'Servicios') ...[
              HomeSectionHeader(
                titulo: t('🛎️ SERVICIOS PARA VIAJEROS','🛎️ TRAVELER SERVICES'),
                subtitulo: t('Transporte, guías, hospedaje y más','Transport, guides, accommodation and more')),
              const SizedBox(height: 10),
              GestureDetector(
                // TODO: activar cuando exista ServiciosScreen — lib/features/servicios/servicios_screen.dart
                onTap: () {},
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: RDSColor.card, borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: RDSColor.gold.withOpacity(0.35)),
                    gradient: LinearGradient(
                      colors: [RDSColor.gold.withOpacity(0.06), RDSColor.card],
                      begin: Alignment.topLeft, end: Alignment.bottomRight)),
                  child: Row(children: [
                    const Text('🛎️', style: TextStyle(fontSize: 32)),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t('Servicios verificados por Rutero MDE', 'Services verified by Rutero MDE'),
                        style: const TextStyle(color: RDSColor.gold, fontSize: 14, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(t('Contacta directamente por WhatsApp', 'Contact directly via WhatsApp'),
                        style: TextStyle(color: RDSColor.textMuted.withOpacity(0.7), fontSize: 12)),
                    ])),
                    Icon(Icons.arrow_forward_ios, color: RDSColor.gold.withOpacity(0.5), size: 14),
                  ]))),
            ] else if (_filtroActivo == 'Eventos') ...[
              HomeSectionHeader(
                titulo: t('🎪 EVENTOS','🎪 EVENTS'),
                subtitulo: '${_rutas.where((r) => r["zona"] == "Eventos").length} ${t("eventos · activos por fecha","events · active by date")}'),
              const SizedBox(height: 10),
              ..._rutas.where((r) => r['zona'] == 'Eventos').map((r) => HomeRouteCard(
                ruta: r, activa: false,
                proximaActivacion: _proximaActivacion(r),
                diasParaActivacion: _diasParaActivacion(r),
                onTap: _rutaActivaEvento(r) ? () => RuteroNav.push(context, RouteDetailScreen(ruta: r)) : null)),
            ] else if (_filtroActivo == 'Creadores') ...[
              HomeSectionHeader(
                titulo: t('🎬 CREADORES','🎬 CREATORS'),
                subtitulo: t('Exploradores que muestran Medellín en terreno real','Explorers who show Medellín in the field')),
              const SizedBox(height: 10),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('colaboradores').where('activo', isEqualTo: true).snapshots(),
                builder: (ctx, snap) {
                  final lista = (snap.hasData && snap.data!.docs.isNotEmpty)
                    ? snap.data!.docs.map((d) {
                        final data = d.data() as Map<String, dynamic>;
                        Color color = RDSColor.green;
                        try { color = Color(int.parse((data['color']?.toString() ?? '#2D5A1B').replaceAll('#', '0xFF'))); } catch (_) {}
                        return Colaborador(
                          nombre: data['nombre']?.toString() ?? '',
                          handle: data['handle']?.toString() ?? '',
                          plataforma: data['plataforma']?.toString() ?? 'YouTube',
                          descripcion: data['descripcion']?.toString() ?? '',
                          descripcionEN: data['descripcionEN']?.toString() ?? '',
                          emoji: data['emoji']?.toString() ?? '🎬',
                          urlCanal: data['urlCanal']?.toString() ?? '',
                          rutaVinculada: data['rutaVinculada']?.toString() ?? '',
                          rutaVinculadaEN: data['rutaVinculadaEN']?.toString() ?? '',
                          color: color,
                        );
                      }).toList()
                    : kColaboradores;
                  return Column(children: [
                    ...lista.map((c) => GestureDetector(
                      onTap: () => RuteroNav.push(context, ColaboradoresScreen()),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: RDSColor.card, borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: c.color.withOpacity(0.3))),
                        child: Row(children: [
                          Container(width: 52, height: 52,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white,
                              border: Border.all(color: c.color.withOpacity(0.4), width: 2)),
                            child: ClipOval(child: c.logoAsset != null
                              ? Image.asset(c.logoAsset!, fit: BoxFit.cover)
                              : Center(child: Text(c.emoji, style: const TextStyle(fontSize: 24))))),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(c.nombre, style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14, fontWeight: FontWeight.w800)),
                            Text(c.handle, style: TextStyle(color: c.color, fontSize: 11, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text(c.plataforma, style: TextStyle(color: RDSColor.textMuted.withOpacity(0.6), fontSize: 10)),
                          ])),
                          Icon(Icons.arrow_forward_ios, color: c.color.withOpacity(0.5), size: 14),
                        ])))),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => RuteroNav.push(context, const ColaboradoresScreen()),
                      child: Text(t('Ver perfil completo →', 'See full profile →'),
                        style: const TextStyle(color: RDSColor.green, fontSize: 11, fontWeight: FontWeight.w700))),
                  ]);
                }),
            ],
            const SizedBox(height: 24),

            // ── Banner Feedback Beta — al final del scroll ──────────
            if (kModoLanzamiento)
              GestureDetector(
                onTap: () => Navigator.of(context, rootNavigator: false).push(
                  MaterialPageRoute(builder: (_) => const FeedbackBetaScreen())),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: RDSColor.orchid.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: RDSColor.orchid.withOpacity(0.25))),
                  child: Row(children: [
                    const Text('💬', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(
                      t('¿Qué te parece Rutero MDE? Cuéntanos', 'How do you like Rutero MDE? Tell us'),
                      style: const TextStyle(fontSize: 11, color: RDSColor.textMuted))),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: RDSColor.orchid.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(RDSRadius.xl)),
                      child: Text(t('Opinar', 'Share'),
                        style: const TextStyle(fontSize: 10, color: RDSColor.orchid, fontWeight: FontWeight.w700))),
                  ]))),

            const SizedBox(height: 80),
          ]))),
      ]),

    );
  }
}


class _HomeNuevoUsuarioBanner extends StatelessWidget {
  final VoidCallback onExplorar;
  const _HomeNuevoUsuarioBanner({required this.onExplorar});

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;

    // ── Sin sesión → invitar a registrarse ────────────────────────────────
    if (user == null) {
      return _buildBanner(
        context,
        emoji: '🗺️',
        titulo: t('Tu ciudad, en tus manos', 'Your city, in your hands'),
        subtitulo: t(
          'Crea tu cuenta gratis y empieza a explorar Medellín con rutas curadas, sellos y puntos.',
          'Create your free account and start exploring Medellín with curated routes, stamps and points.'),
        ctaLabel: t('CREAR CUENTA', 'CREATE ACCOUNT'),
        ctaColor: RDSColor.gold,
        onCta: () => tabNotifier.value = 3, // Tab perfil → flujo de registro
      );
    }

    // ── Con sesión → revisar si tiene check-ins ───────────────────────────
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
        .collection('usuarios').doc(user.uid).snapshots(),
      builder: (ctx, snap) {
        // Mientras carga o hay error → no mostrar nada (evita flicker)
        if (!snap.hasData || snap.data?.data() == null) return const SizedBox.shrink();
        final data = snap.data!.data() as Map<String, dynamic>;
        final int puntos = (data['puntosTotal'] ?? 0) as int;
        final int sitios = (data['sitiosVisitados'] ?? 0) as int;

        // Ya exploró algo → ocultar banner
        if (puntos > 0 || sitios > 0) return const SizedBox.shrink();

        // Usuario nuevo — mostrar banner motivacional
        final nombre = user.displayName?.split(' ').first ?? user.email?.split('@').first ?? '';
        final saludo = nombre.isNotEmpty
          ? t('¡Hola, $nombre!', 'Hey, $nombre!')
          : t('¡Bienvenido a Rutero!', 'Welcome to Rutero!');

        return _buildBanner(
          context,
          emoji: '🌿',
          titulo: saludo,
          subtitulo: t(
            'Medellín te espera. Elige una ruta, visita los sitios y gana puntos e insignias en el camino.',
            'Medellín is waiting. Pick a route, visit the spots and earn points and badges along the way.'),
          ctaLabel: t('EMPEZAR A EXPLORAR', 'START EXPLORING'),
          ctaColor: RDSColor.green,
          onCta: onExplorar,
        );
      });
  }

  Widget _buildBanner(
    BuildContext context, {
    required String emoji,
    required String titulo,
    required String subtitulo,
    required String ctaLabel,
    required Color ctaColor,
    required VoidCallback onCta,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: RDSColor.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ctaColor.withOpacity(0.30)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ctaColor.withOpacity(0.07),
            RDSColor.card,
            RDSColor.card,
          ])),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Emoji + título
        Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 10),
          Expanded(child: Text(titulo,
            style: TextStyle(
              color: ctaColor,
              fontSize: 15,
              fontWeight: FontWeight.w900,
              fontFamily: 'SpaceGrotesk',
              letterSpacing: 0.3))),
        ]),
        const SizedBox(height: 8),
        // Subtítulo descriptivo
        Text(subtitulo,
          style: const TextStyle(
            color: RDSColor.textMuted,
            fontSize: 12.5,
            height: 1.5)),
        const SizedBox(height: 14),
        // CTA botón
        GestureDetector(
          onTap: onCta,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              color: ctaColor.withOpacity(0.12),
              borderRadius: RDSRadius.bFull,
              border: Border.all(color: ctaColor.withOpacity(0.45))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.explore_rounded, color: ctaColor, size: 14),
              const SizedBox(width: 6),
              Text(ctaLabel,
                style: TextStyle(
                  color: ctaColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2)),
            ]))),
      ]));
  }
}

// ── Card de circuito en curso para home ───────────────────────────────────────
// Aparece cuando el usuario tiene ≥1 check-in en algún circuito activo pero
// aún no lo ha completado. Usa FutureBuilder para no bloquear el render del home.
// Si el usuario tiene varios circuitos en curso, muestra solo el más avanzado.
class _HomeCircuitoEnCursoCard extends StatelessWidget {
  const _HomeCircuitoEnCursoCard();

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    if (user == null) return const SizedBox.shrink();

    return FutureBuilder<_ProgresoCircuito?>(
      future: _cargarCircuitoEnCurso(user.uid),
      builder: (ctx, snap) {
        if (!snap.hasData || snap.data == null) return const SizedBox.shrink();
        final prog = snap.data!;
        final porcentaje = prog.total > 0 ? prog.visitadas / prog.total : 0.0;
        // Derivar color de acento del primer valor del gradiente hero del circuito
        Color color = RDSColor.gold;
        if (prog.circuito.gradienteHero.isNotEmpty) {
          final hex = prog.circuito.gradienteHero.first.replaceFirst('#', '');
          final parsed = int.tryParse('FF$hex', radix: 16);
          if (parsed != null) color = Color(parsed);
        }

        return GestureDetector(
          onTap: () => RuteroNav.push(context, PasaporteDetalleScreen(circuito: prog.circuito)),
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: RDSColor.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.35))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Encabezado
              Row(children: [
                Text(prog.circuito.premioEmoji.isNotEmpty ? prog.circuito.premioEmoji : '🗺️',
                  style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    t('CIRCUITO EN CURSO', 'CIRCUIT IN PROGRESS'),
                    style: TextStyle(
                      color: color,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.3,
                      fontFamily: 'SpaceGrotesk')),
                  const SizedBox(height: 2),
                  Text(prog.circuito.nombre,
                    style: const TextStyle(
                      color: RDSColor.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'SpaceGrotesk'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                ])),
                const SizedBox(width: 8),
                // CTA compacto
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: RDSRadius.bFull,
                    border: Border.all(color: color.withOpacity(0.45))),
                  child: Text(
                    t('CONTINUAR', 'CONTINUE'),
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      fontFamily: 'SpaceGrotesk'))),
              ]),
              const SizedBox(height: 12),
              // Barra de progreso
              Row(children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: porcentaje,
                      minHeight: 5,
                      backgroundColor: color.withOpacity(0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(color)))),
                const SizedBox(width: 10),
                Text(
                  '${prog.visitadas}/${prog.total} ${t("paradas", "stops")}',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'SpaceGrotesk')),
              ]),
            ])));
      });
  }

  static Future<_ProgresoCircuito?> _cargarCircuitoEnCurso(String uid) async {
    try {
      final circuitos = await PasaportesService.obtenerPorCiudad('Medellín');
      final activos = circuitos.where((c) => c.visible || esAdmin).toList();

      _ProgresoCircuito? mejor;
      for (final c in activos) {
        final prog = await PasaportesService.progresoCircuito(uid, c.id);
        final visitadas = prog.length;
        if (visitadas == 0) continue;             // sin check-ins — omitir
        if (visitadas >= c.paradas.length && c.paradas.isNotEmpty) continue; // ya completó
        // Tomar el circuito con más paradas visitadas (más avanzado)
        if (mejor == null || visitadas > mejor.visitadas) {
          mejor = _ProgresoCircuito(
            circuito: c,
            visitadas: visitadas,
            total: c.paradas.isNotEmpty ? c.paradas.length : visitadas + 1);
        }
      }
      return mejor;
    } catch (_) { return null; }
  }
}

class _ProgresoCircuito {
  final CircuitoFestival circuito;
  final int visitadas;
  final int total;
  const _ProgresoCircuito({required this.circuito, required this.visitadas, required this.total});
}

// ════════════════════════════════════════════════════════════════════════════
//  WIDGETS Y FUNCIONES EXTRAÍDOS DE main.dart — Fase 7d
//  Necesarios para home_screen.dart y sus estados
// ════════════════════════════════════════════════════════════════════════════

// ─── filtrarRutasPorCiudad — helper de filtrado por ciudad ───────────────────
List<Map<String, dynamic>> filtrarRutasPorCiudad(CiudadRegistrada? ciudad) {
  // kRutasData está vacío (rutas migradas a Firestore) — usar RutasService().rutas
  final todasRutas = RutasService().rutas.isNotEmpty ? RutasService().rutas : kRutasData;
  if (ciudad == null) return todasRutas;
  final resultado = todasRutas.where((r) {
    final ciudades = r['ciudades'];
    if (ciudades is List && ciudades.isNotEmpty) {
      return ciudades.any((c) => normCiudad(c.toString()) == normCiudad(ciudad.ciudad));
    }
    final ciudadRuta = r['ciudad']?.toString() ?? '';
    return normCiudad(ciudadRuta) == normCiudad(ciudad.ciudad);
  }).toList();
  if (resultado.isEmpty) return todasRutas;
  return resultado;
}

// ─── HomeAvatarNivel — avatar + nivel del usuario ───────────────────────────
class HomeAvatarNivel extends StatelessWidget {
  const HomeAvatarNivel();

  static const _niveles = [
    {'min': 0,    'emoji': '🌱'},
    {'min': 300,  'emoji': '🌿'},
    {'min': 700,  'emoji': '⛰️'},
    {'min': 1200, 'emoji': '🦅'},
    {'min': 2000, 'emoji': '🏆'},
  ];

  @override
  Widget build(BuildContext context) {
    if (AuthService.currentUser == null) {
      return Container(width: 48, height: 48,
        decoration: BoxDecoration(shape: BoxShape.circle,
          color: Colors.transparent,
          border: Border.all(color: RDSColor.gold.withOpacity(0.4), width: 1.5)),
        child: const Center(child: Text('👤', style: TextStyle(fontSize: 22))));
    }
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
        .collection('usuarios').doc(AuthService.currentUser!.uid).snapshots(),
      builder: (ctx, snap) {
        final data = snap.data?.data() as Map<String, dynamic>? ?? {};
        final int puntos = (data['puntosTotal'] ?? 0) as int;
        final nivel = _niveles.lastWhere(
          (n) => puntos >= ((n['min'] as int?) ?? 0), orElse: () => _niveles.first);
        final int nivelIdx = _niveles.indexOf(nivel) + 1;
        return Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 48, height: 48,
            decoration: BoxDecoration(shape: BoxShape.circle,
              color: Colors.transparent,
              border: Border.all(color: RDSColor.gold.withOpacity(0.5), width: 1.5),
              boxShadow: [BoxShadow(color: RDSColor.gold.withOpacity(0.15), blurRadius: 8)]),
            child: ClipOval(child: AuthService.currentUser?.photoURL != null
              ? Image.network(AuthService.currentUser!.photoURL!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Center(
                    child: Text(nivel['emoji']?.toString() ?? '',
                      style: const TextStyle(fontSize: 24))))
              : Center(child: Text(nivel['emoji']?.toString() ?? '',
                  style: const TextStyle(fontSize: 24))))),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: RDSColor.gold.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: RDSColor.gold.withOpacity(0.4))),
            child: Text('Nv. $nivelIdx',
              style: const TextStyle(
                fontFamily: 'SpaceGrotesk',
                fontSize: 9, color: RDSColor.gold, fontWeight: FontWeight.w700))),
        ]);
      });
  }
}

// ─── HomeStatsRow — fila de estadísticas conectada a Firestore ───────────────
class HomeStatsRow extends StatelessWidget {
  final int rutasCount;
  const HomeStatsRow({required this.rutasCount});

  @override
  Widget build(BuildContext context) {
    if (AuthService.currentUser == null) {
      return Row(children: [
        _StatChip(icon: RDSIcons.metricRoutes,
          label: '$rutasCount ${t("rutas","routes")}',
          color: RDSColor.gold),
        const SizedBox(width: RDSSpace.sm),
        _StatChip(icon: RDSIcons.metricPoints,
          label: '0 pts', color: RDSColor.green),
        const SizedBox(width: RDSSpace.sm),
      ]);
    }
    final todasRutas = RutasService().rutas;
    int sitiosTotalesApp = 0;
    for (final r in todasRutas) {
      final det = r['sitiosDetalle'];
      final gps = r['gpsSitios'];
      final detL = det is List ? det.length : 0;
      final gpsL = gps is List ? gps.length : 0;
      sitiosTotalesApp += detL > 0 ? detL : gpsL > 0 ? gpsL : (r['sitios'] ?? 0) as int;
    }
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
        .collection('usuarios').doc(AuthService.currentUser!.uid).snapshots(),
      builder: (ctx, snap) {
        final data = snap.data?.data() as Map<String, dynamic>? ?? {};
        final int puntos = (data['puntosTotal'] ?? 0) as int;
        return Row(children: [
          _StatChip(icon: RDSIcons.metricRoutes,
            label: '$rutasCount ${t("rutas","routes")}',
            color: RDSColor.gold),
          const SizedBox(width: RDSSpace.sm),
          _StatChip(icon: RDSIcons.metricPoints,
            label: '$puntos pts', color: RDSColor.green),
          const SizedBox(width: RDSSpace.sm),
          _StatChip(icon: RDSIcons.metricSpots,
            label: '$sitiosTotalesApp ${t("sitios","spots")}',
            color: RDSColor.orchid),
        ]);
      });
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _StatChip({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: RDSSpace.sm + 4, vertical: RDSSpace.xs + 2),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: RDSRadius.bFull,
      border: Border.all(color: color.withOpacity(0.2))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 12, color: color),
      const SizedBox(width: RDSSpace.xs),
      Text(label,
        style: RDSType.labelSm.copyWith(
          color: color, fontWeight: FontWeight.w700)),
    ]));
}

// ─── HomeSectionHeader — encabezado de sección ───────────────────────────────
class HomeSectionHeader extends StatelessWidget {
  final String titulo, subtitulo;
  const HomeSectionHeader({required this.titulo, required this.subtitulo});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(child: Text(titulo,
        style: const TextStyle(
          fontFamily: 'PlayfairDisplay',
          fontSize: 18, fontWeight: FontWeight.w900,
          color: RDSColor.textPrimary, letterSpacing: 0.3),
        overflow: TextOverflow.ellipsis)),
      const SizedBox(width: 8),
      Text(subtitulo, style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 10, color: RDSColor.textMuted)),
    ]));
}

// ─── HomeRouteCard — tarjeta de ruta en la lista de home ─────────────────────
class HomeRouteCard extends StatelessWidget {
  final Map<String, dynamic> ruta;
  final VoidCallback? onTap;
  final bool activa;
  final String proximaActivacion;
  final int diasParaActivacion;
  const HomeRouteCard({required this.ruta, this.onTap, this.activa = true,
    this.proximaActivacion = '', this.diasParaActivacion = 0});

  @override
  Widget build(BuildContext context) {
    final Color acento    = activa ? kRutaColor(ruta['acento'], RDSColor.gold) : RDSColor.textMuted;
    final bool esImperdible = ruta['imperdible'] == true || ruta['zona'] == 'Ciudad';
    final _detPuntos = ruta['sitiosDetalle'];
    final _gpsPuntos = ruta['gpsSitios'];
    final _detListP = _detPuntos is List ? _detPuntos : [];
    final _gpsListP = _gpsPuntos is List ? _gpsPuntos : [];
    final int _sitiosCount = _detListP.isNotEmpty ? _detListP.length : _gpsListP.isNotEmpty ? _gpsListP.length : (ruta['sitios'] ?? 5) as int;
    final int puntos = _sitiosCount * 30;

    return RepaintBoundary(
      child: GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: RDSSpace.md),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: RDSRadius.bXl,
              boxShadow: activa
                  ? RDSElevation.mid(color: acento, opacity: 0.25)
                  : RDSElevation.low(color: acento, opacity: 0.08)),
            child: ClipRRect(
              borderRadius: RDSRadius.bXl,
              child: Stack(fit: StackFit.expand, children: [
                if (ruta['imagen'] != null)
                  Image.asset(ruta['imagen'], fit: BoxFit.cover,
                    cacheWidth: 600,
                    frameBuilder: (ctx, child, frame, wasSynchronouslyLoaded) {
                      if (wasSynchronouslyLoaded || frame != null) return child;
                      return _CardGradientFallback(ruta: ruta);
                    },
                    errorBuilder: (_, __, ___) => _CardGradientFallback(ruta: ruta))
                else
                  _CardGradientFallback(ruta: ruta),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 1.0],
                      colors: RDSColor.gradientScrim))),
                if (!activa) ...[
                  ColoredBox(color: Colors.black.withOpacity(0.72)),
                  Positioned(top: 0, left: 0, right: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter, end: Alignment.bottomCenter,
                          colors: [Colors.black.withOpacity(0.85), Colors.transparent])),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Icon(
                            proximaActivacion.isNotEmpty
                                ? RDSIcons.timer
                                : RDSIcons.actionLock,
                            size: 18, color: RDSColor.gold),
                          const SizedBox(width: 8),
                          Text(proximaActivacion.isNotEmpty
                            ? t('TEMPORADA ESPECIAL', 'SPECIAL SEASON')
                            : t('PRÓXIMAMENTE', 'COMING SOON'),
                            style: RDSType.labelSm.copyWith(
                              color: RDSColor.gold, letterSpacing: 2)),
                        ]),
                        if (proximaActivacion.isNotEmpty)
                          Padding(padding: const EdgeInsets.only(top: 3, left: 26),
                            child: Text(proximaActivacion,
                              style: RDSType.caption.copyWith(color: Colors.white70))),
                        if (diasParaActivacion > 0)
                          Padding(padding: const EdgeInsets.only(top: 6, left: 26),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: RDSColor.gold.withOpacity(0.20),
                                borderRadius: RDSRadius.bFull,
                                border: Border.all(color: RDSColor.gold.withOpacity(0.6), width: 1.5)),
                              child: Text('${t("Faltan","In")} $diasParaActivacion ${t("días","days")}',
                                style: RDSType.labelSm.copyWith(
                                  color: RDSColor.gold, letterSpacing: 0.5)))),
                        if (diasParaActivacion < 0)
                          Padding(padding: const EdgeInsets.only(top: 6, left: 26),
                            child: Text(t('Temporada finalizada', 'Season ended'),
                              style: RDSType.caption)),
                      ]))),
                ],
                if (activa && esImperdible)
                  Positioned(top: 12, left: 12,
                    child: RDSBadge(
                      label: t('IMPERDIBLE', 'MUST DO'),
                      color: RDSColor.accent,
                      textColor: Colors.white)),
                if (activa && !esImperdible)
                  Positioned(top: 12, left: 12,
                    child: RDSBadge(
                      label: ruta['tag'] ?? '',
                      color: Colors.black.withOpacity(0.5),
                      textColor: acento)),
                if (activa)
                  Positioned(top: 12, right: 12,
                    child: RDSBadge(
                      label: '+$puntos pts',
                      color: RDSColor.gold.withOpacity(0.15),
                      textColor: RDSColor.gold,
                      border: Border.all(color: RDSColor.gold.withOpacity(0.5)),
                      fontFamily: RDSType.familyData)),
                Positioned(left: 0, right: 0, bottom: 0,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(rNombre(ruta),
                          style: RDSType.displaySm.copyWith(
                            letterSpacing: 0.3, height: 1.1)),
                        const SizedBox(height: 4),
                        Builder(builder: (_) {
                          final rawSitios = ruta['sitiosList'];
                          final sitios = rawSitios is List
                              ? List<String>.from(rawSitios.map((e) => e.toString()))
                              : <String>[];
                          final preview = sitios.take(3).join(' · ');
                          if (preview.isEmpty) return const SizedBox.shrink();
                          return Text(preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: RDSType.caption.copyWith(
                              color: RDSColor.textPrimary.withOpacity(0.65)));
                        }),
                        const SizedBox(height: 8),
                        Row(children: [
                          _InfoPill(icon: '⏱', text: ruta['tiempo']?.toString() ?? ''),
                          const SizedBox(width: 6),
                          Builder(builder: (_) {
                            final det = ruta['sitiosDetalle'];
                            final gps = ruta['gpsSitios'];
                            final detList = det is List ? det : [];
                            final gpsList = gps is List ? gps : [];
                            final count = detList.isNotEmpty ? detList.length : gpsList.isNotEmpty ? gpsList.length : (ruta['sitios'] ?? 0) as int;
                            return _InfoPill(icon: '📍', text: '$count ${t("sitios","spots")}');
                          }),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: RDSColor.green,
                              borderRadius: RDSRadius.bFull,
                              boxShadow: RDSElevation.glow(color: RDSColor.green, opacity: 0.4)),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Text(t('Explorar', 'Explore'),
                                style: RDSType.labelSm.copyWith(
                                  color: Colors.white, letterSpacing: 0.5)),
                              const SizedBox(width: 4),
                              const Icon(RDSIcons.actionExplore,
                                size: 12, color: Colors.white),
                            ])),
                        ]),
                      ]))),
              ])),
          ),
        ),
      ),
    ));
  }
}

class _CardGradientFallback extends StatelessWidget {
  final Map<String, dynamic> ruta;
  const _CardGradientFallback({required this.ruta});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [
          kRutaColor(ruta['color1'], RDSColor.base),
          kRutaColor(ruta['color2'], RDSColor.surface),
        ])));
}

class RDSBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;
  final BoxBorder? border;
  final String? fontFamily;
  const RDSBadge({
    super.key,
    required this.label,
    required this.color,
    required this.textColor,
    this.border,
    this.fontFamily,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color,
      borderRadius: RDSRadius.bFull,
      border: border),
    child: Text(label,
      style: RDSType.labelSm.copyWith(
        color: textColor,
        fontFamily: fontFamily,
        letterSpacing: 1.5)));
}

class _InfoPill extends StatelessWidget {
  final String icon, text;
  const _InfoPill({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
    child: Text('$icon $text', style: const TextStyle(color: RDSColor.textMuted, fontSize: 10)));
}

// ─── _InputField — campo de texto reutilizable ───────────────────────────────
class _InputField extends StatelessWidget {
  final TextEditingController ctrl;
  final String hint;
  final String? emoji;
  final IconData? icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final Widget? suffix;
  const _InputField({
    required this.ctrl, required this.hint,
    this.emoji, this.icon,
    this.obscure = false, this.keyboardType, this.suffix});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: RDSColor.surface,
      borderRadius: RDSRadius.bMd,
      border: Border.all(color: RDSColor.borderSubtle)),
    child: TextField(
      controller: ctrl, obscureText: obscure, keyboardType: keyboardType,
      style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: RDSColor.textMuted, fontSize: 13),
        prefixIcon: icon != null
          ? Icon(icon, color: RDSColor.textMuted, size: 18)
          : Padding(padding: const EdgeInsets.all(12),
              child: Text(emoji ?? '', style: const TextStyle(fontSize: 16))),
        suffixIcon: suffix != null
          ? Padding(padding: const EdgeInsets.all(12), child: suffix)
          : null,
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: RDSSpace.md))));
}

// ─── _LeafPatternPainter — patrón decorativo de fondo ───────────────────────
class LeafPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = RDSColor.green.withOpacity(0.04)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const spacing = 32.0;
    for (double i = -size.height; i < size.width + size.height; i += spacing) {
      canvas.drawLine(Offset(i, 0), Offset(i + size.height, size.height), paint);
    }
    final dotPaint = Paint()
      ..color = RDSColor.gold.withOpacity(0.06)
      ..style = PaintingStyle.fill;
    for (double x = 0; x < size.width; x += 60) {
      for (double y = 0; y < size.height; y += 60) {
        canvas.drawCircle(Offset(x + 30, y + 30), 1.5, dotPaint);
      }
    }
  }
  @override
  bool shouldRepaint(_) => false;
}
