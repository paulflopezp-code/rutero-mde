// lib/features/rutas/route_detail_screen.dart
// RouteDetailScreen — Extraído de main.dart Fase 7d (4-dic-2026)

// ignore_for_file: use_build_context_synchronously
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../design_system_rutero.dart'
    show RDSColor, RDSRadius, RDSType, RDSSpace, RDSIcons, RDSElevation, RDSDuration;
import '../../core/constants.dart'
    show t, kLang, kModoDemo, esAdmin, hashtagsPorContexto, kRutaColor,
         SesionManager, parseSitiosList, tipsService, kTipsPorRuta, kTipsPorRutaEN,
         kModoLanzamiento, kWompiActivo, rNombre, rSubtitulo, normCiudad,
         tSitiosDeRuta, parseSitiosDetalle, precioMostrado,
         kWompiPublicKey, kWompiIntegrityKey, kWompiRedirectUrl, kWompiSandbox,
         kWhatsappAlianza, tDificultad,
         tComprarRutaTitle, tPrecioRuta, tAccesoCompleto, tMetodoPagoTitle,
         tCompraExitosaTitle, tHacerDespues, tPremioAlCompletar, tPagoSeguro;
import '../../services/rutas_service.dart' show AliadosService, kComoLlegarPorRuta, RutasService;
import '../hotels/hotels_screen.dart' show kRutasMobiplab;
import '../../core/navigation.dart' show RuteroNav;
import '../../models/sitio_mapa.dart' show SitioMapa, kSitiosMapa;
import 'sitio_info_screen.dart' show SitioInfoScreen;
import '../../core/dialogs.dart' show showRDSDialog, RDSDialogAction;
import '../../services/auth_service.dart' show AuthService;

// ── SitioEstado ────────────────────────────────────────────────────────────
enum SitioEstado { completado, proximo, bloqueado }

// ── SitioCard ──────────────────────────────────────────────────────────────
class SitioCard extends StatelessWidget {
  final int numero;
  final String nombre;
  final String emoji;
  final SitioEstado estado;
  final String? distancia;
  final String? descripcionBreve;
  final VoidCallback? onTap;

  const SitioCard({
    super.key,
    required this.numero,
    required this.nombre,
    required this.emoji,
    required this.estado,
    this.distancia,
    this.descripcionBreve,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color acento;
    final String etiqueta;
    final IconData icono;
    switch (estado) {
      case SitioEstado.completado:
        acento = RDSColor.green;
        etiqueta = t('Visitado', 'Visited');
        icono = Icons.check_circle_rounded;
        break;
      case SitioEstado.proximo:
        acento = RDSColor.accent;
        etiqueta = t('Próximo', 'Next');
        icono = Icons.radio_button_checked_rounded;
        break;
      case SitioEstado.bloqueado:
        acento = RDSColor.textMuted;
        etiqueta = t('Pendiente', 'Pending');
        icono = Icons.lock_rounded;
        break;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: RDSColor.card,
          borderRadius: RDSRadius.bMd,
          border: Border.all(
            color: estado == SitioEstado.completado
                ? acento.withOpacity(0.4)
                : estado == SitioEstado.proximo
                    ? acento.withOpacity(0.5)
                    : RDSColor.borderSubtle,
            width: estado == SitioEstado.proximo ? 1.5 : 1.0,
          ),
        ),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: acento.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: estado == SitioEstado.completado
                  ? Icon(Icons.check_rounded, color: acento, size: 20)
                  : Text(emoji, style: const TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('$numero. ', style: TextStyle(
                color: acento, fontSize: 11, fontWeight: FontWeight.w700)),
              Expanded(child: Text(nombre, style: TextStyle(
                color: estado == SitioEstado.bloqueado
                    ? RDSColor.textMuted
                    : RDSColor.textPrimary,
                fontSize: 13, fontWeight: FontWeight.w700),
                maxLines: 1, overflow: TextOverflow.ellipsis)),
            ]),
            if (descripcionBreve != null && descripcionBreve!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(descripcionBreve!,
                  style: const TextStyle(color: RDSColor.textMuted, fontSize: 11),
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
          ])),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: acento.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icono, size: 10, color: acento),
                const SizedBox(width: 3),
                Text(etiqueta, style: TextStyle(
                  color: acento, fontSize: 9, fontWeight: FontWeight.w700)),
              ])),
            if (distancia != null && distancia!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(distancia!, style: const TextStyle(
                color: RDSColor.textMuted, fontSize: 10)),
            ],
          ]),
        ]),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  RouteDetailScreen
// ════════════════════════════════════════════════════════════════════════════
class RouteDetailScreen extends StatefulWidget {
  final Map<String, dynamic> ruta;
  final int progresoInicial;
  const RouteDetailScreen({super.key, required this.ruta, this.progresoInicial = 0});
  @override
  State<RouteDetailScreen> createState() => _RouteDetailScreenState();
}

class _RouteDetailScreenState extends State<RouteDetailScreen> {
  late int _completados;
  final Set<String> _sitiosValidadosSet = {};
  bool _rutaComprada = false;   // true si el turista ya pagó esta ruta
  bool _verificandoCompra = false; // false por defecto — se actualiza async
  bool _mostrarTipAvatar = true;
  double? _distanciaAlSitioActivo;
  final Set<int> _sitiosFeriaCompletados = {};
  String _tipActual = '';
  String _poseActual = 'señalando';
  bool _avatarVisible = false;
  String _avatarMensaje = '';
  String _avatarPose = 'normal';

  @override
  void initState() {
    super.initState();
    _completados = widget.progresoInicial;
    final nombre = widget.ruta['nombre'] ?? '';
    final tipRuta = (kLang == 'en' ? kTipsPorRutaEN[nombre] : null) ?? kTipsPorRuta[nombre] ??
      t('¡Bienvenido a esta ruta! Explora cada sitio y gana puntos. 🗺️',
        'Welcome to this route! Explore each spot and earn points. 🗺️');
    _tipActual = tipRuta;
    _poseActual = 'señalando';
    // Guardar ruta activa localmente
    if (nombre.toString().isNotEmpty) {
      SesionManager().setRutaActiva(nombre);
    }
    // Firebase en background — no bloquean el render
    Future.microtask(() async {
      await _verificarCompra();
      await _calcularDistanciaAlSitioActivo();
      await _cargarProgresoFirebase();
      // Si la ruta no tiene sitios cargados, buscar directo en Firestore
      final sitiosActuales = parseSitiosList(widget.ruta);
      if (sitiosActuales.isEmpty && nombre.isNotEmpty) {
        await _cargarSitiosDesdeFirestore(nombre.toString());
      }
    });
    // Tip especial Feria
    if (['FERIA CLÁSICA'].contains(nombre)) {
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) setState(() {
          _mostrarTipAvatar = true;
          _tipActual = t(
            '🌺 ¡Bienvenido a la Feria de las Flores! Puedes hacer los sitios en cualquier orden. Toca cualquiera, valida con GPS y tomá tu foto. Al completar todos ganás tu insignia. ¡A explorar!',
            '🌺 Welcome to the Flower Festival! You can visit the sites in any order. Tap any one, validate with GPS and take your photo. Complete them all to earn your badge. Let\'s explore!');
          _poseActual = 'señalando';
        });
      });
    }
  }

  /// Carga sitiosDetalle directo de Firestore cuando la ruta llegó sin ellos
  Future<void> _cargarSitiosDesdeFirestore(String nombre) async {
    try {
      // Buscar por nombre en la colección rutas
      final snap = await FirebaseFirestore.instance
          .collection('rutas')
          .where('nombre', isEqualTo: nombre)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return;
      final data = snap.docs.first.data();
      final sitiosDetalle = data['sitiosDetalle'];
      if (sitiosDetalle == null) return;
      // Actualizar widget.ruta con los sitios encontrados
      widget.ruta['sitiosDetalle'] = sitiosDetalle;
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('RouteDetail: error cargando sitios — $e');
    }
  }

  Future<void> _irAValidarSitio() async {
    final sitiosList = parseSitiosList(widget.ruta);
    final completados = _completados;
    final totalSitios = sitiosList.length;
    if (completados >= totalSitios) return;
    final sitioActivo = sitiosList[completados];
    final rutaNombre = widget.ruta['nombre']?.toString() ?? '';
    var _sm = kSitiosMapa.where((s) => s.nombre == sitioActivo && s.ruta == rutaNombre).firstOrNull;
    _sm ??= kSitiosMapa.where((s) => s.nombre == sitioActivo).firstOrNull;
    if (_sm == null) {
      final clave = sitioActivo.toLowerCase().split('(')[0].trim();
      _sm = kSitiosMapa.where((s) =>
        s.ruta == rutaNombre &&
        (s.nombre.toLowerCase().contains(clave) ||
         clave.contains(s.nombre.toLowerCase().split('(')[0].trim()))
      ).firstOrNull;
    }
    double latSitio = _sm?.posicion.latitude ?? 0;
    double lngSitio = _sm?.posicion.longitude ?? 0;
    if (latSitio == 0) {
      final detalles = RutasService.parseSitiosDetalle(widget.ruta['sitiosDetalle']);
      for (final d in detalles) {
        if (d is! Map) continue;  // saltar strings sueltos
        final dm = Map<String, dynamic>.from(d as Map);
        final nombre = dm['nombre']?.toString() ?? '';
        if (nombre == sitioActivo ||
            nombre.toLowerCase().contains(sitioActivo.toLowerCase().split('(')[0].trim()) ||
            sitioActivo.toLowerCase().contains(nombre.toLowerCase().split('(')[0].trim())) {
          latSitio = (dm['lat'] as num?)?.toDouble() ?? 0;
          lngSitio = (dm['lng'] as num?)?.toDouble() ?? 0;
          break;
        }
      }
    }
    if (latSitio == 0) {
      final gpsList = widget.ruta['gpsSitios'];
      final gpsListParsed = gpsList is List ? gpsList : <dynamic>[];
      for (final g in gpsListParsed) {
        if (g is! Map) continue;
        final gm = Map<String, dynamic>.from(g as Map);
        if ((gm['nombre']?.toString() ?? '') == sitioActivo) {
          latSitio = (gm['lat'] as num?)?.toDouble() ?? 0;
          lngSitio = (gm['lng'] as num?)?.toDouble() ?? 0;
          break;
        }
      }
    }
    final validado = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => SitioInfoScreen(
        sitioNombre: sitioActivo,
        sitioEmoji: _emojiParaSitio(sitioActivo),
        sitioNumero: completados + 1,
        totalSitios: totalSitios,
        ruta: widget.ruta,
        latitud: latSitio,
        longitud: lngSitio,
      )));
    if (validado == true && mounted) {
      debugPrint('✅ Sitio validado: $sitioActivo — guardando progreso...');
      setState(() {
        _completados++;
        final sitios = parseSitiosList(widget.ruta);
        SesionManager().setUltimoSitio(_completados);
        if (_completados >= sitios.length) {
          SesionManager().limpiarRutaActiva();
        }
        if (_completados < sitios.length) {
          final proximoSitio = sitios[_completados];
          final tipProximo = tipsService.getTip(proximoSitio);
          _mostrarTipAvatar = true;
          _poseActual = 'señalando';
          _tipActual = tipProximo.isNotEmpty
            ? '📍 ${t("Próximo","Next")}: $proximoSitio\n\n$tipProximo'
            : t('¡Perfecto! Siguiente parada: $proximoSitio 👉', 'Perfect! Next stop: $proximoSitio 👉');
        } else {
          _mostrarTipAvatar = true;
          _tipActual = t('🎉 ¡INCREÍBLE! Completaste todos los sitios. ¡Eres un verdadero Rutero MDE! 🏆',
            '🎉 AMAZING! You completed all spots. You are a true Rutero MDE! 🏆');
          _poseActual = 'celebracion';
        }
      });
      AuthService.guardarProgreso(widget.ruta['nombre'], _completados, totalSitios, sitioNombre: sitioActivo);
    }
  }

  Future<void> _irAValidarSitioFeria(int indice) async {
    final sitiosList = parseSitiosList(widget.ruta);
    if (indice >= sitiosList.length) return;
    final sitioActivo = sitiosList[indice];
    final rutaNombre = widget.ruta['nombre']?.toString() ?? '';
    var sm = kSitiosMapa.where((s) => s.nombre == sitioActivo && s.ruta == rutaNombre).firstOrNull;
    sm ??= kSitiosMapa.where((s) => s.nombre == sitioActivo).firstOrNull;
    if (sm == null) {
      final clave = sitioActivo.toLowerCase().split('(')[0].trim();
      sm = kSitiosMapa.where((s) =>
        s.ruta == rutaNombre &&
        (s.nombre.toLowerCase().contains(clave) ||
         clave.contains(s.nombre.toLowerCase().split('(')[0].trim()))
      ).firstOrNull;
    }
    double latSitio = sm?.posicion.latitude ?? 0;
    double lngSitio = sm?.posicion.longitude ?? 0;
    if (latSitio == 0) {
      final detalles = RutasService.parseSitiosDetalle(widget.ruta['sitiosDetalle']);
      for (final d in detalles) {
        if (d is! Map) continue;
        final dm = Map<String, dynamic>.from(d as Map);
        final nombre = dm['nombre']?.toString() ?? '';
        if (nombre == sitioActivo ||
            nombre.toLowerCase().contains(sitioActivo.toLowerCase().split('(')[0].trim()) ||
            sitioActivo.toLowerCase().contains(nombre.toLowerCase().split('(')[0].trim())) {
          latSitio = (dm['lat'] as num?)?.toDouble() ?? 0;
          lngSitio = (dm['lng'] as num?)?.toDouble() ?? 0;
          break;
        }
      }
    }
    final validado = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => SitioInfoScreen(
        sitioNombre: sitioActivo,
        sitioEmoji: _emojiParaSitio(sitioActivo),
        sitioNumero: indice + 1,
        totalSitios: sitiosList.length,
        ruta: widget.ruta,
        latitud: latSitio,
        longitud: lngSitio,
      )));
    if (validado == true && mounted) {
      setState(() {
        _sitiosFeriaCompletados.add(indice);
        _completados = _sitiosFeriaCompletados.length;
        SesionManager().setUltimoSitio(_completados);
        if (_sitiosFeriaCompletados.length >= sitiosList.length) {
          SesionManager().limpiarRutaActiva();
          _mostrarTipAvatar = true;
          _tipActual = t(
            '🎉 ¡INCREÍBLE! Completaste todos los sitios de la Feria. ¡Eres un verdadero Rutero MDE! 🏆',
            '🎉 AMAZING! You completed all Festival spots. You are a true Rutero MDE! 🏆');
          _poseActual = 'celebracion';
        } else {
          _mostrarTipAvatar = true;
          _tipActual = t(
            '¡Excelente! Completaste este sitio de la Feria. Seguí explorando en cualquier orden. 🌹',
            'Excellent! You completed this Festival spot. Keep exploring in any order. 🌹');
          _poseActual = 'señalando';
        }
      });
      AuthService.guardarProgreso(widget.ruta['nombre'], _sitiosFeriaCompletados.length, sitiosList.length);
    }
  }

  String _obtenerTip(String sitio) {
    final tip = tipsService.getTip(sitio);
    if (tip.isNotEmpty) return tip;
    return t('¡Estás explorando Medellín como un verdadero Rutero! Cada sitio tiene su historia. 🌟',
      "You're exploring Medellín like a true Rutero! Every spot has its story. 🌟");
  }

  /// 📍 Calcula la distancia GPS al sitio activo para mostrarla en la card
  Future<void> _calcularDistanciaAlSitioActivo() async {
    try {
      final sitiosList = parseSitiosList(widget.ruta);
      if (_completados >= sitiosList.length) return;
      final sitioActivo = sitiosList[_completados];
      // FIX (junio 2026): filtrar por nombre + ruta para evitar colisión de nombres
      final rutaNombreActual = widget.ruta['nombre']?.toString() ?? '';
      final sitioMapa = kSitiosMapa.firstWhere(
        (s) => s.nombre == sitioActivo && s.ruta == rutaNombreActual,
        orElse: () => kSitiosMapa.firstWhere(
          (s) => s.nombre == sitioActivo, orElse: () => kSitiosMapa.first));
      final p = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium);
      final dist = Geolocator.distanceBetween(
        p.latitude, p.longitude,
        sitioMapa.posicion.latitude, sitioMapa.posicion.longitude);
      if (mounted) setState(() => _distanciaAlSitioActivo = dist);
    } catch (_) {}
  }

  /// 🔐 Verifica en Firebase si el turista ya compró esta ruta.
  /// Si el precio es 0 o null → acceso libre (no requiere compra).
  /// Si kModoDemo está activo → acceso libre para pruebas del admin.
  Future<void> _verificarCompra() async {
    final precioRaw = widget.ruta['precio'];
    // Limpiar formato COP: '\$21.900' → '21900' → 21900.0
    final precioStr = precioRaw?.toString()
        .replaceAll('\$', '').replaceAll(',', '').replaceAll('.', '')
        .trim() ?? '0';
    final precio = precioRaw is num
        ? precioRaw.toDouble()
        : double.tryParse(precioStr) ?? 0.0;

    // 🚀 Modo lanzamiento o Wompi inactivo → acceso libre para todos
    if (kModoLanzamiento || !kWompiActivo) {
      if (mounted) setState(() { _rutaComprada = true; _verificandoCompra = false; });
      return;
    }

    // Rutas gratuitas o modo demo → acceso inmediato
    if (precio <= 0 || kModoDemo) {
      if (mounted) setState(() { _rutaComprada = true; _verificandoCompra = false; });
      return;
    }

    // Verificar en Firebase
    try {
      final uid = AuthService.currentUser?.uid;
      if (uid == null) {
        if (mounted) setState(() { _rutaComprada = false; _verificandoCompra = false; });
        return;
      }
      final doc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(uid)
          .collection('rutasCompradas')
          .doc(widget.ruta['nombre']?.toString() ?? '')
          .get()
          .timeout(const Duration(seconds: 5));
      if (mounted) {
        setState(() {
          _rutaComprada = doc.exists;
          _verificandoCompra = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _rutaComprada = false; _verificandoCompra = false; });
    }
  }

  /// 🔐 Cargar progreso desde Firebase.
  /// Si el usuario ya validó algunos sitios de esta ruta en sesiones anteriores,
  /// se recuperan y la app continúa desde donde quedó.
  Future<void> _cargarProgresoFirebase() async {
    final nombreRuta = widget.ruta['nombre']?.toString() ?? '';
    if (nombreRuta.isEmpty) return;
    try {
      final results = await Future.wait([
        AuthService.obtenerProgreso(nombreRuta),
        AuthService.obtenerSitiosValidados(nombreRuta),
      ]).timeout(const Duration(seconds: 5));
      final progresoGuardado = results[0] as int;
      final sitiosGuardados = results[1] as List<String>;
      if (mounted && (progresoGuardado > _completados || sitiosGuardados.isNotEmpty)) {
        setState(() {
          if (sitiosGuardados.isNotEmpty) _sitiosValidadosSet.addAll(sitiosGuardados);
          if (_sitiosValidadosSet.length > _completados) _completados = _sitiosValidadosSet.length;
          if (progresoGuardado > _completados) _completados = progresoGuardado;
          final esFeria = ['FERIA CLÁSICA']
            .contains(widget.ruta['nombre']?.toString() ?? '');
          if (esFeria && progresoGuardado > 0) {
            _sitiosFeriaCompletados.addAll(
              List.generate(progresoGuardado, (i) => i));
          }
          final sitios = parseSitiosList(widget.ruta);
          if (_completados < sitios.length) {
            final proximoSitio = sitios[_completados];
            final tipProximo = _obtenerTip(proximoSitio);
            _mostrarTipAvatar = true;
            _poseActual = 'señalando';
            _tipActual = '📍 ${t("Continuando desde tu última visita","Continuing from your last visit")}.\n\n${t("Próximo","Next")}: $proximoSitio\n\n$tipProximo';
          }
        });
      }
    } catch (e) {
      debugPrint('⚠️ Error cargando progreso: $e');
      if (mounted) setState(() { _verificandoCompra = false; });
    }
  }

  // Emojis por tipo de sitio
  String _emojiParaSitio(String nombre) {
    final n = nombre.toLowerCase();
    if (n.contains('metro') || n.contains('estación')) return '🚇';
    if (n.contains('cable') || n.contains('teleférico')) return '🚡';
    if (n.contains('biblioteca')) return '📚';
    if (n.contains('museo')) return '🖼️';
    if (n.contains('parque') && n.contains('arví')) return '🌿';
    if (n.contains('parque') || n.contains('plaza')) return '🏙️';
    if (n.contains('jardín') || n.contains('botánico')) return '🌺';
    if (n.contains('mural') || n.contains('graffiti') || n.contains('arte')) return '🎨';
    if (n.contains('escalera')) return '🛗';
    if (n.contains('cerro') || n.contains('mirador') || n.contains('piedra') || n.contains('peñol')) return '⛰️';
    if (n.contains('café') || n.contains('coffee') || n.contains('pergamino')) return '☕';
    if (n.contains('restaurant') || n.contains('almuerzo') || n.contains('menú')) return '🍽️';
    if (n.contains('mercado')) return '🛒';
    if (n.contains('iglesia') || n.contains('basílica') || n.contains('catedral')) return '⛪';
    if (n.contains('teatro')) return '🎭';
    if (n.contains('bar') || n.contains('copa') || n.contains('música en vivo')) return '🎵';
    if (n.contains('finca') || n.contains('cafeter')) return '🏡';
    if (n.contains('bus') || n.contains('terminal')) return '🚌';
    if (n.contains('lancha') || n.contains('charco') || n.contains('río') || n.contains('quebrada')) return '🌊';
    if (n.contains('sendero') || n.contains('bosque')) return '🌲';
    if (n.contains('puente')) return '🌉';
    if (n.contains('alumbrado') || n.contains('luces') || n.contains('navide')) return '✨';
    if (n.contains('foto') || n.contains('punto fotográfico')) return '📸';
    if (n.contains('tienda') || n.contains('artesano') || n.contains('galería')) return '🛍️';
    if (n.contains('rappel') || n.contains('salto')) return '🧗';
    if (n.contains('arepa') || n.contains('chócolo')) return '🌽';
    if (n.contains('empanada')) return '🥟';
    if (n.contains('perro') || n.contains('caliente')) return '🌭';
    if (n.contains('chorizo') || n.contains('parrilla')) return '🍖';
    if (n.contains('mango') || n.contains('biche')) return '🥭';
    if (n.contains('mazorca')) return '🌽';
    if (n.contains('buñuelo') || n.contains('pandebono')) return '🧆';
    if (n.contains('jugo') || n.contains('lulada')) return '🥤';
    if (n.contains('inicio') || n.contains('cierre')) return '📍';
    return '📍';
  }

  @override
  Widget build(BuildContext context) {
    final Color acento = kRutaColor(widget.ruta['acento'], RDSColor.gold);
    final List<String> sitiosList = parseSitiosList(widget.ruta);
    final int totalSitios = sitiosList.length;
    final int completados = _completados;
    final String premio = widget.ruta['premio'] ?? '';
    final bool rutaCompleta = completados >= totalSitios;

    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Column(children: [
        // ── HERO CINEMATOGRÁFICO 3.0 ────────────────────────────────────────
        Stack(children: [
          // Foto protagonista — altura adaptativa
          AspectRatio(
            aspectRatio: 16 / 9,
            child: widget.ruta['imagen'] != null
              ? Image.asset(widget.ruta['imagen'],
                  fit: BoxFit.cover, cacheWidth: 900,
                  frameBuilder: (ctx, child, frame, sync) =>
                    frame != null ? child : Container(color: RDSColor.surface),
                  errorBuilder: (_, __, ___) => Container(
                    decoration: BoxDecoration(gradient: LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: [kRutaColor(widget.ruta['color1'], RDSColor.surface),
                               kRutaColor(widget.ruta['color2'], RDSColor.base)]))))
              : Container(decoration: BoxDecoration(gradient: LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [kRutaColor(widget.ruta['color1'], RDSColor.surface),
                           kRutaColor(widget.ruta['color2'], RDSColor.base)]))),
          ),
          // Scrim cinematográfico
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: RDSColor.gradientScrim)))),
          // Degradado inferior al color base — fusión perfecta con el body
          Positioned(left: 0, right: 0, bottom: 0, height: 120,
            child: DecoratedBox(decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Colors.transparent, RDSColor.base])))),
          // Botón atrás — limpio con RDSIcons
          SafeArea(child: Padding(
            padding: const EdgeInsets.all(RDSSpace.md),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.15))),
                  child: Icon(RDSIcons.back,
                    color: RDSColor.textPrimary, size: 20))),
              // Badge puntos — glassmorphism
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: RDSSpace.md, vertical: RDSSpace.xs + 2),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.45),
                  borderRadius: RDSRadius.bFull,
                  border: Border.all(
                    color: RDSColor.gold.withOpacity(0.4))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(RDSIcons.metricPoints,
                    color: RDSColor.gold, size: 13),
                  const SizedBox(width: RDSSpace.xs),
                  Text('+${totalSitios * 30} pts',
                    style: RDSType.labelSm.copyWith(
                      color: RDSColor.gold,
                      fontWeight: FontWeight.w800)),
                ])),
            ]))),
          // Info inferior del hero — editorial
          Positioned(left: RDSSpace.lg, right: RDSSpace.lg, bottom: RDSSpace.md,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Tag zona — linea dorada + uppercase
                if ((widget.ruta['tag'] ?? '').toString().isNotEmpty)
                  Row(children: [
                    Container(width: 14, height: 1.5,
                      color: acento.withOpacity(0.8)),
                    const SizedBox(width: RDSSpace.sm),
                    Text((widget.ruta['tag'] ?? '').toString().toUpperCase(),
                      style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2.0, color: RDSColor.textMuted).copyWith(
                        color: acento, letterSpacing: 2.0)),
                  ]),
                const SizedBox(height: RDSSpace.sm),
                // Título — DisplayXl editorial
                Text(rNombre(widget.ruta),
                  style: RDSType.headlineLg.copyWith(height: 1.05),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: RDSSpace.xs),
                Text(rSubtitulo(widget.ruta),
                  style: RDSType.bodyMd.copyWith(
                    color: RDSColor.textPrimary.withOpacity(0.7)),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: RDSSpace.md),
                // Progreso — integrado en el hero, sutil
                Row(children: [
                  Expanded(child: ClipRRect(
                    borderRadius: RDSRadius.bFull,
                    child: LinearProgressIndicator(
                      value: totalSitios > 0 ? completados / totalSitios : 0,
                      backgroundColor: Colors.white.withOpacity(0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(acento),
                      minHeight: 3))),
                  const SizedBox(width: RDSSpace.md),
                  Text('$completados/$totalSitios',
                    style: RDSType.labelSm.copyWith(
                      color: Colors.white.withOpacity(0.6))),
                ]),
              ])),
        ]),

          // Avatar tip de bienvenida a la ruta
          if (_mostrarTipAvatar)
            AvatarTip(
              mensaje: _tipActual.isNotEmpty ? _tipActual
                : t('¡Hola! Soy tu guía Rutero. Esta ruta tiene ${widget.ruta["sitios"] ?? 0} sitios increíbles. ¡Vamos a explorar! 🗺️', 'Hi! I am your Rutero guide. This route has ${widget.ruta["sitios"] ?? 0} amazing spots. Let\'s explore! 🗺️'),
              pose: _poseActual,
              onCerrar: () => setState(() => _mostrarTipAvatar = false),
            ),

        Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // ── Hook emocional — ficha editorial ──────────────────────────
          if ((kLang == 'en' ? widget.ruta['hookEN'] : widget.ruta['hook']) != null) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(
                RDSSpace.md, RDSSpace.md, RDSSpace.md, RDSSpace.md),
              decoration: BoxDecoration(
                color: RDSColor.surface,
                borderRadius: RDSRadius.bLg,
                border: Border(left: BorderSide(
                  color: acento, width: 3))),
              child: Text(
                (kLang == 'en' ? widget.ruta['hookEN'] : widget.ruta['hook']) ?? '',
                style: RDSType.displaySm.copyWith(
                  color: RDSColor.textPrimary,
                  fontStyle: FontStyle.italic,
                  height: 1.45))),
            const SizedBox(height: RDSSpace.lg),
          ],

          // ── Meta info — chips con iconos ─────────────────────────────
          Wrap(spacing: RDSSpace.xs, runSpacing: RDSSpace.xs, children: [
            if ((widget.ruta['tiempo'] ?? '').toString().isNotEmpty)
              _MetaChip(icon: RDSIcons.timer,
                label: widget.ruta['tiempo']?.toString() ?? ''),
            _MetaChip(icon: RDSIcons.metricSpots,
              label: '$totalSitios ${t("sitios","spots")}'),
            if ((widget.ruta['transporte'] ?? '').toString().isNotEmpty)
              _MetaChip(icon: RDSIcons.transport,
                label: widget.ruta['transporte']?.toString() ?? ''),
            if (widget.ruta['tipoExperiencia'] != null)
              _MetaChip(icon: RDSIcons.catArte,
                label: (kLang == 'en'
                  ? widget.ruta['tipoExperienciaEN']
                  : widget.ruta['tipoExperiencia'])?.toString() ?? ''),
            if (widget.ruta['mejorHora'] != null)
              _MetaChip(icon: Icons.wb_sunny_outlined,
                label: widget.ruta['mejorHora']?.toString() ?? ''),
          ]),
          const SizedBox(height: RDSSpace.md),

          // ── Descripción — limpia, muted, sin card ──────────────────────
          if ((kLang == 'en' ? widget.ruta['descripcionEN'] : widget.ruta['descripcion']) != null) ...[
            Text((kLang == 'en' ? widget.ruta['descripcionEN'] : widget.ruta['descripcion']) ?? '',
              style: RDSType.bodyMd.copyWith(height: 1.65)),
            const SizedBox(height: RDSSpace.lg),
          ],

          // ── CÓMO LLEGAR ──────────────────────────────────────────────────
          _ComoLlegarCard(ruta: widget.ruta),

          // Progreso detallado — complementa la barra del hero
          Container(padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: RDSColor.card, borderRadius: BorderRadius.circular(14),
              border: Border.all(color: acento.withOpacity(0.2))),
            child: Row(children: [
              // Círculo de progreso visual
              Stack(alignment: Alignment.center, children: [
                SizedBox(width: 52, height: 52,
                  child: CircularProgressIndicator(
                    value: totalSitios > 0 ? completados / totalSitios : 0,
                    backgroundColor: Colors.white.withOpacity(0.06),
                    valueColor: AlwaysStoppedAnimation<Color>(acento),
                    strokeWidth: 4)),
                Text('$completados/$totalSitios',
                  style: TextStyle(
                    fontFamily: 'SpaceGrotesk',
                    color: acento, fontSize: 10, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('Tu progreso', 'Your progress'),
                  style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(completados == 0
                  ? t('Aún no has comenzado', 'Not started yet')
                  : completados == totalSitios
                    ? t('¡Ruta completada! 🎉', 'Route completed! 🎉')
                    : t('$completados sitios visitados', '$completados spots visited'),
                  style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
              ])),
              // Puntos al completar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: RDSColor.gold.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: RDSColor.gold.withOpacity(0.3))),
                child: Column(children: [
                  Text('+${totalSitios * 30}',
                    style: const TextStyle(
                      fontFamily: 'SpaceGrotesk',
                      color: RDSColor.gold, fontSize: 13, fontWeight: FontWeight.w700)),
                  Text('pts', style: const TextStyle(color: RDSColor.textMuted, fontSize: 9)),
                ])),
            ])),

          // Avatar con tip de ruta
          if (_avatarVisible)
            Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: _AvatarRutero(
                mensaje: _avatarMensaje,
                pose: _avatarPose,
                visible: _avatarVisible,
                onCerrar: () => setState(() => _avatarVisible = false))),

          const SizedBox(height: 16),
          _AntesDeSalirCard(ruta: widget.ruta),
          _ConsejosCard(ruta: widget.ruta),
          MisionEpicaCard(rutaNombre: widget.ruta['nombre']?.toString() ?? ''),
          const SizedBox(height: 4),

          // Premio — con insignia ilustrada
          Container(padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: RDSColor.card, borderRadius: BorderRadius.circular(14),
              border: Border.all(color: RDSColor.gold.withOpacity(0.25))),
            child: Row(children: [
              Container(width: 56, height: 56,
                decoration: BoxDecoration(shape: BoxShape.circle,
                  color: RDSColor.gold.withOpacity(0.1), border: Border.all(color: RDSColor.gold.withOpacity(0.4))),
                child: widget.ruta['insigniaImg'] != null
                  ? Padding(
                      padding: const EdgeInsets.all(4),
                      child: Image.asset(widget.ruta['insigniaImg'],
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Center(child: Text('🏆', style: TextStyle(fontSize: 22)))))
                  : const Center(child: Text('🏆', style: TextStyle(fontSize: 22)))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text((widget.ruta['insignia'] ?? widget.ruta['premio'] ?? t('Premio al completar','Reward on completion')).toString(),
                  style: TextStyle(color: RDSColor.gold, fontSize: 11, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(premio, style: const TextStyle(color: RDSColor.textMuted, fontSize: 11, height: 1.4)),
                // ── Premio Mobiplab — si la ruta lo activa ───────────────
                if (kRutasMobiplab.contains(widget.ruta['nombre']?.toString() ?? '')) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A2E1A),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: RDSColor.green.withOpacity(0.4))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.local_offer_rounded,
                        size: 11, color: RDSColor.green),
                      const SizedBox(width: 5),
                      Flexible(child: Text(
                        t('🎁 20% dcto. mano de obra en Mobiplab',
                          '🎁 20% off labor at Mobiplab'),
                        style: const TextStyle(
                          color: RDSColor.green, fontSize: 10,
                          fontWeight: FontWeight.w700))),
                    ])),
                ],
              ])),
            ])),

          // ── ALIADO ASOCIADO A LA RUTA ──
          Builder(builder: (_) {
            final aliado = AliadosService().aliadoParaRuta(widget.ruta['nombre']?.toString() ?? '');
            if (aliado == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 16),
              child: _AliadoRutaCard(aliado: aliado, nombreRuta: widget.ruta['nombre']?.toString()));
          }),

          // ── ALIANZA LOCAL TOURS — Card de transporte (16/05/2026) ──
          // Solo se muestra si la ruta tiene 'aliadoTransporte' definido.
          // El campo apunta al ID de un aliado (ej: 'alianza-local').
          // En el futuro vendrá de Firestore — por ahora se evalúa por ID de ruta.
          // Modelo: turista contacta por WhatsApp, Rutero MDE cobra comisión por referido.
          if (_tieneAliadoTransporte(widget.ruta))
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: _TransporteAliadoCard(ruta: widget.ruta),
            ),

          // ── MUSEO DE PABLO ESCOBAR — Card de agenda + comisión (29/06/2026) ──
          // Turista contacta directo por WhatsApp para programar su visita.
          // Rutero MDE referencia con código único para cruce de comisión (10%) con Laura/el museo.
          if (_tieneAliadoMuseoEscobar(widget.ruta))
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: _MuseoEscobarCard(ruta: widget.ruta),
            ),

          const SizedBox(height: 20),

          Text(tSitiosDeRuta,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: RDSColor.textMuted, letterSpacing: 2)),
          const SizedBox(height: 12),

          // Mensaje si la ruta no tiene sitios cargados aún
          if (sitiosList.isEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: RDSColor.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: RDSColor.gold.withOpacity(0.2))),
              child: Column(children: [
                const Text('🗺️', style: TextStyle(fontSize: 36)),
                const SizedBox(height: 12),
                Text(t('Ruta en preparación',
                       'Route being prepared'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800,
                    color: RDSColor.textPrimary), textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(t('Los sitios de esta ruta estarán disponibles muy pronto. '
                       'Mientras tanto, explora el mapa y la descripción.',
                       'The spots for this route will be available soon. '
                       'In the meantime, explore the map and description.'),
                  style: const TextStyle(fontSize: 13, color: RDSColor.textMuted, height: 1.5),
                  textAlign: TextAlign.center),
              ])),

          // ── Lista de sitios — SitioCard RDS 3.0 ──────────────────────
          // Orden secuencial: bloqueado → próximo → en progreso → completado
          ...sitiosList.asMap().entries.map((e) {
            final int idx = e.key;
            final String nombre = e.value;
            final bool esFeria = ['FERIA CLÁSICA']
              .contains(widget.ruta['nombre']?.toString() ?? '');
            final bool esDev = esAdmin;

            // Determinar estado visual
            SitioEstado estadoCard;
            String estadoLegacy; // Para compatibilidad con lógica existente
            if (esFeria || esDev) {
              estadoLegacy = _sitiosFeriaCompletados.contains(idx) ? 'done' : 'active';
              estadoCard = _sitiosFeriaCompletados.contains(idx)
                ? SitioEstado.completado : SitioEstado.proximo;
            } else {
              estadoLegacy = 'locked';
              if (idx < completados) estadoLegacy = 'done';
              if (idx == completados) estadoLegacy = 'active';
              estadoCard = idx < completados
                ? SitioEstado.completado
                : idx == completados
                  ? SitioEstado.proximo
                  : SitioEstado.bloqueado;
            }

            // Distancia solo para el sitio activo
            final double? dist = estadoLegacy == 'active'
              ? _distanciaAlSitioActivo : null;
            final String? distLabel = dist != null
              ? (dist >= 1000
                  ? '${(dist / 1000).toStringAsFixed(1)} km'
                  : '${dist.toStringAsFixed(0)} m')
              : null;

            // Descripción breve del sitio desde sitiosDetalle
            String? descBreve;
            final detalles = RutasService.parseSitiosDetalle(widget.ruta['sitiosDetalle']);
            for (final d in detalles) {
              if (d is Map && d['nombre']?.toString() == nombre) {
                descBreve = (kLang == 'en'
                  ? d['descripcionEN'] : d['descripcion'])?.toString();
                if (descBreve != null && descBreve.length > 60)
                  descBreve = descBreve.substring(0, 60) + '…';
                break;
              }
            }

            return SitioCard(
              numero: idx + 1,
              nombre: nombre,
              emoji: _emojiParaSitio(nombre),
              estado: estadoCard,
              distancia: distLabel,
              descripcionBreve: descBreve,
              onTap: estadoLegacy == 'active' && _rutaComprada
                ? (esFeria || esDev
                    ? () => _irAValidarSitioFeria(idx)
                    : _irAValidarSitio)
                : null,
            );
          }),

          const SizedBox(height: 20),

          // Banner: ruta no comprada — invita a comprar
          if (!_rutaComprada && !_verificandoCompra) ...{
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: RDSColor.gold.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: RDSColor.gold.withOpacity(0.3))),
              child: Row(children: [
                const Text('🔒', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(child: Text(
                  t('Compra esta ruta para activar la navegación GPS y validar cada sitio.',
                    'Buy this route to activate GPS navigation and validate each spot.'),
                  style: const TextStyle(color: RDSColor.textMuted, fontSize: 12))),
              ])),
          }.toList(),

          // Botón COMPRAR (solo si no está comprada)
          if (!_rutaComprada && !_verificandoCompra)
          GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => CompraScreen(ruta: widget.ruta))),
            child: Container(width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: RDSColor.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: (kRutaColor(widget.ruta['acento'], RDSColor.green)).withOpacity(0.4))),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('🛒', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Text('${t("COMPRAR RUTA","BUY ROUTE")} · ${precioMostrado(widget.ruta["precio"])}',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                    color: kRutaColor(widget.ruta['acento'], RDSColor.green), letterSpacing: 1)),
              ]))),

          // Botón principal — validar o ver premio
          if (rutaCompleta) ...[
            // RUTA COMPLETA — mostrar código de premio
            _PremioCard(ruta: widget.ruta, totalSitios: totalSitios),
          ] else ...[
            const SizedBox.shrink(),

          // ── Botón saltar terminal — solo si sitio 0 es opcional ──
          if (completados == 0 && (widget.ruta['sitioOpcional'] == true))
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: GestureDetector(
                onTap: () {
                  showRDSDialog(
                    context: context,
                    title: t('¿Ya estás en el destino?', 'Already at the destination?'),
                    message: t(
                      'Si ya estás en ${sitiosList[1]}, puedes saltar la terminal y empezar directo desde allí.',
                      'If you are already at ${sitiosList[1]}, you can skip the terminal and start directly from there.'),
                    actions: [
                      RDSDialogAction(
                        label: t('Cancelar', 'Cancel'),
                        onTap: () => Navigator.pop(context)),
                      RDSDialogAction(
                        label: t('Sí, saltar inicio', 'Yes, skip start'),
                        isPrimary: true,
                        onTap: () {
                          Navigator.pop(context);
                          setState(() {
                            _completados = 1;
                            _mostrarTipAvatar = true;
                            _poseActual = 'señalando';
                            final tipSitio2Raw = tipsService.getTip(sitiosList[1]);
                            final tipSitio2 = tipSitio2Raw.isNotEmpty ? tipSitio2Raw : null;
                            _tipActual = tipSitio2 != null
                              ? '📍 ${t("Dirígete a", "Head to")}: ${sitiosList[1]}\n\n$tipSitio2'
                              : t('¡Perfecto! Empezamos desde ${sitiosList[1]} 👉',
                                  'Perfect! Starting from ${sitiosList[1]} 👉');
                          });
                          AuthService.guardarProgreso(widget.ruta['nombre'], 1, totalSitios);
                        }),
                    ]);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: RDSColor.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: acento.withOpacity(0.35))),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('🗺️', style: const TextStyle(fontSize: 15)),
                    const SizedBox(width: 8),
                    Text(
                      t('Ya estoy en el destino → Saltar terminal',
                        'Already at destination → Skip terminal'),
                      style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700,
                        color: acento, letterSpacing: 0.5)),
                  ])))),
        ],
        const SizedBox(height: 80),
        ]))),
      ]),
    );
  }
}

// ── textoConWhoosh ─────────────────────────────────────────────────────────
// Pública para ser importada desde feria_screen.dart y map_screen.dart
Widget textoConWhoosh(
  String texto, {
  double fontSize = 12,
  Color? baseColor,
  FontWeight fontWeight = FontWeight.w500,
}) {
  return Text(
    texto,
    style: TextStyle(
      fontSize: fontSize,
      color: baseColor ?? RDSColor.textMuted,
      fontWeight: fontWeight,
    ),
  );
}

// ── _InfoPill ──────────────────────────────────────────────────────────────
class _InfoPill extends StatelessWidget {
  final String icon, text;
  const _InfoPill({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.05),
      borderRadius: BorderRadius.circular(10)),
    child: Text('$icon $text',
      style: const TextStyle(color: RDSColor.textMuted, fontSize: 10)));
}

// ── _MetaChip ──────────────────────────────────────────────────────────────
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

// ── _ComoLlegarCard ────────────────────────────────────────────────────────
class _ComoLlegarCard extends StatelessWidget {
  final Map<String, dynamic> ruta;
  const _ComoLlegarCard({required this.ruta});

  @override
  Widget build(BuildContext context) {
    final nombre = ruta['nombre']?.toString() ?? '';
    String comoLlegar = '';
    final rawComoLlegar = ruta['comoLlegar'];
    if (rawComoLlegar is String && rawComoLlegar.isNotEmpty) {
      comoLlegar = rawComoLlegar;
    } else if (rawComoLlegar is List) {
      comoLlegar = rawComoLlegar.map((e) => e.toString()).join('\n');
    } else if (rawComoLlegar is Map) {
      final val = rawComoLlegar[kLang == 'en' ? 'en' : 'es'];
      if (val is String) comoLlegar = val;
      else if (val is List) comoLlegar = val.map((e) => e.toString()).join('\n');
    }
    if (comoLlegar.isEmpty) comoLlegar = kComoLlegarPorRuta[nombre] ?? '';
    final transporte = ruta['transporte']?.toString() ?? '';
    if (comoLlegar.isEmpty && transporte.isEmpty) return const SizedBox.shrink();

    final Color acento = kRutaColor(ruta['acento'], RDSColor.green);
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

// ── _AntesDeSalirCard ──────────────────────────────────────────────────────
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
          colors: [RDSColor.gold.withOpacity(0.08), RDSColor.green.withOpacity(0.05)],
          begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: RDSColor.gold.withOpacity(0.35))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('✅', style: TextStyle(fontSize: 20)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('Antes de salir', 'Before you go'),
            style: const TextStyle(
              color: RDSColor.gold, fontSize: 11,
              fontWeight: FontWeight.w800, letterSpacing: 0.8)),
          const SizedBox(height: 5),
          Text(antesDeSalir,
            style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12, height: 1.5)),
        ])),
      ]));
  }
}

// ── _ConsejosCard ──────────────────────────────────────────────────────────
class _ConsejosCard extends StatefulWidget {
  final Map<String, dynamic> ruta;
  const _ConsejosCard({required this.ruta});
  @override
  State<_ConsejosCard> createState() => _ConsejosCardState();
}

class _ConsejosCardState extends State<_ConsejosCard> {
  bool _expandido = false;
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

// ── MisionEpicaCard ────────────────────────────────────────────────────────
class MisionEpicaCard extends StatelessWidget {
  final String rutaNombre;
  const MisionEpicaCard({super.key, required this.rutaNombre});

  @override
  Widget build(BuildContext context) {
    final data = RutasService().getMisionEpica(rutaNombre);
    if (data == null) return const SizedBox();
    final nombre = kLang == 'en' ? data['nombre_en'] : data['nombre_es'];
    final descripcion = kLang == 'en' ? data['descripcion_en'] : data['descripcion_es'];
    final recompensa = kLang == 'en' ? data['recompensa_en'] : data['recompensa_es'];
    final objetivo = data['objetivo'];
    final puntos = data['puntos'];
    final emoji = data['emoji'] ?? '🏆';

    return Container(
      margin: const EdgeInsets.only(top: 16, bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [RDSColor.gold.withOpacity(0.25), RDSColor.orchid.withOpacity(0.15)],
          begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RDSColor.gold.withOpacity(0.6), width: 2),
        boxShadow: [BoxShadow(color: RDSColor.gold.withOpacity(0.15), blurRadius: 16)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('MISIÓN ÉPICA', 'EPIC MISSION'),
              style: const TextStyle(color: RDSColor.gold, fontSize: 11,
                fontWeight: FontWeight.w800, letterSpacing: 1.5)),
            Text(nombre, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: RDSColor.textPrimary, fontSize: 16,
                fontWeight: FontWeight.w900)),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: RDSColor.gold.withOpacity(0.25),
              borderRadius: BorderRadius.circular(12)),
            child: Text('+$puntos ${t('pts', 'pts')}',
              style: const TextStyle(color: RDSColor.gold, fontSize: 12, fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 12),
        Text(descripcion, style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13, height: 1.5)),
        const SizedBox(height: 10),
        Row(children: [
          const Text('🎯', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(t('Objetivo:', 'Target:'),
            style: const TextStyle(color: RDSColor.textMuted, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(width: 4),
          Text('$objetivo', style: const TextStyle(color: RDSColor.gold, fontSize: 12, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          const Text('🏅', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(t('Recompensa:', 'Reward:'),
            style: const TextStyle(color: RDSColor.textMuted, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(width: 4),
          Expanded(child: Text(recompensa,
            style: const TextStyle(color: RDSColor.textPrimary, fontSize: 11, fontStyle: FontStyle.italic))),
        ]),
      ]),
    );
  }
}

// ── _AvatarRutero ──────────────────────────────────────────────────────────
class _AvatarRutero extends StatefulWidget {
  final String mensaje;
  final String pose;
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

// ── AvatarTip ──────────────────────────────────────────────────────────────
class AvatarTip extends StatefulWidget {
  final String mensaje;
  final String pose;
  final VoidCallback? onCerrar;
  final bool autoClose;
  const AvatarTip({super.key, required this.mensaje, this.pose = 'tip',
    this.onCerrar, this.autoClose = true});
  @override State<AvatarTip> createState() => _AvatarTipState();
}

class _AvatarTipState extends State<AvatarTip> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<Offset> _slideAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
      .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
    _fadeAnim = Tween<double>(begin: 0, end: 1)
      .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
    if (widget.autoClose) {
      Future.delayed(const Duration(seconds: 12), () {
        if (mounted) _ctrl.reverse().then((_) => widget.onCerrar?.call());
      });
    }
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  String get _imagenPose {
    switch (widget.pose) {
      case 'celebracion': return 'assets/images/avatar/avatar_celebracion.png';
      case 'camara':      return 'assets/images/avatar/avatar_camara.png';
      case 'señalando':   return 'assets/images/avatar/avatar_señalando.png';
      case 'mochila':     return 'assets/images/avatar/avatar_mochila.png';
      case 'normal':      return 'assets/images/avatar/avatar_normal.png';
      default:            return 'assets/images/avatar/avatar_tip.png';
    }
  }

  @override
  Widget build(BuildContext context) => SlideTransition(
    position: _slideAnim,
    child: FadeTransition(
      opacity: _fadeAnim,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Image.asset(_imagenPose, height: 120,
            errorBuilder: (_, __, ___) => const Text('🧑', style: TextStyle(fontSize: 60))),
          const SizedBox(width: 8),
          Expanded(child: Stack(children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 36, 12),
              decoration: BoxDecoration(
                color: RDSColor.card,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                  bottomLeft: Radius.circular(4)),
                border: Border.all(color: RDSColor.green.withOpacity(0.4), width: 1.5),
                boxShadow: [
                  BoxShadow(color: RDSColor.green.withOpacity(0.1), blurRadius: 12),
                  BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 8),
                ]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 6, height: 6,
                    decoration: const BoxDecoration(color: RDSColor.green, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  const Text('RUTERO', style: TextStyle(
                    color: RDSColor.green, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2)),
                ]),
                const SizedBox(height: 6),
                Text(widget.mensaje,
                  style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12, height: 1.5)),
              ])),
            if (widget.onCerrar != null)
              Positioned(top: 6, right: 6,
                child: GestureDetector(
                  onTap: () => _ctrl.reverse().then((_) => widget.onCerrar?.call()),
                  child: Container(
                    width: 22, height: 22,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      shape: BoxShape.circle),
                    child: const Center(
                      child: Text('✕',
                        style: TextStyle(color: RDSColor.textMuted, fontSize: 10)))))),
          ])),
        ]))));
}

// ── _PremioCard ────────────────────────────────────────────────────────────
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
    final nombre = widget.ruta['nombre'].toString().replaceAll(' ', '').toUpperCase();
    final prefijo = nombre.substring(0, nombre.length > 4 ? 4 : nombre.length);
    final ahora = DateTime.now();
    final num = (ahora.day * 1000 + ahora.month * 100 + widget.totalSitios * 7) % 9000 + 1000;
    _codigo = 'RUT-$prefijo-$num';
    _qrData = 'RUTERO-MDE|CODIGO:$_codigo|RUTA:${widget.ruta['nombre'] ?? ''}|PREMIO:${widget.ruta['premio'] ?? ''}|SITIOS:${widget.totalSitios}';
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

// ── _AliadoRutaCard ────────────────────────────────────────────────────────
class _AliadoRutaCard extends StatelessWidget {
  final Map<String, dynamic> aliado;
  final String? nombreRuta;
  final String? codigoRuta;
  const _AliadoRutaCard({required this.aliado, this.nombreRuta, this.codigoRuta});

  @override
  Widget build(BuildContext context) {
    final String nombre    = aliado['nombre']?.toString() ?? '';
    final String emoji     = aliado['emoji']?.toString() ?? '🤝';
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
              style: const TextStyle(color: RDSColor.green, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
            const SizedBox(height: 2),
            Text(nombre, style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: RDSColor.green.withOpacity(0.12), borderRadius: BorderRadius.circular(RDSRadius.xl)),
            child: Text(t('Activo', 'Active'),
              style: const TextStyle(color: RDSColor.green, fontSize: 10, fontWeight: FontWeight.w600))),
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

// ── _tieneAliadoTransporte ─────────────────────────────────────────────────
bool _tieneAliadoTransporte(Map<String, dynamic> ruta) {
  // 🚫 PAUSADO — Alianza Local Tours pendiente de formalizar alianza
  return false;
}

/// Devuelve el prefijo del código según la ruta
String _prefijoCodigoTransporte(Map<String, dynamic> ruta) {
  final nombre = (ruta['nombre']?.toString() ?? '').toUpperCase();
  if (nombre.contains('GUATAP') || nombre.contains('PEÑOL') || nombre.contains('PENOL')) return 'RUT-GTP';
  if (nombre.contains('CONCEPCI')) return 'RUT-CON';
  if (nombre.contains('ALEJANDR')) return 'RUT-ALE';
  if (nombre.contains('SAN VICENTE')) return 'RUT-SVI';
  if (nombre.contains('CISNEROS')) return 'RUT-CIS';
  if (nombre.contains('SAN RAFAEL')) return 'RUT-SRF';
  if (nombre.contains('NECOCL')) return 'RUT-NEC';
  return 'RUT-GEN';
}

/// Devuelve el destino legible según la ruta
String _destinoLegibleTransporte(Map<String, dynamic> ruta) {
  final nombre = (ruta['nombre']?.toString() ?? '').toUpperCase();
  if (nombre.contains('GUATAP') || nombre.contains('PEÑOL') || nombre.contains('PENOL')) return 'Guatapé';
  if (nombre.contains('ALEJANDR')) return 'Alejandría';
  if (nombre.contains('SAN VICENTE')) return 'San Vicente Ferrer';
  if (nombre.contains('CISNEROS')) return 'Cisneros';
  if (nombre.contains('SAN RAFAEL')) return 'San Rafael';
  return 'destino';
}

// ── _TransporteAliadoCard ──────────────────────────────────────────────────
class _TransporteAliadoCard extends StatefulWidget {
  final Map<String, dynamic> ruta;
  const _TransporteAliadoCard({required this.ruta});

  @override
  State<_TransporteAliadoCard> createState() => _TransporteAliadoCardState();
}

class _TransporteAliadoCardState extends State<_TransporteAliadoCard> {
  late final String _codigo;
  late final String _destino;
  late final String _prefijo;

  @override
  void initState() {
    super.initState();
    _prefijo = _prefijoCodigoTransporte(widget.ruta);
    _destino = _destinoLegibleTransporte(widget.ruta);
    final rnd = math.Random();
    final numero = (1000 + rnd.nextInt(9000)).toString();
    _codigo = '$_prefijo-$numero';
  }

  Future<void> _abrirWhatsApp() async {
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
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: RDSColor.green.withOpacity(0.18),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: RDSColor.green.withOpacity(0.4))),
            child: Text(t('ALIADO OFICIAL', 'OFFICIAL PARTNER'),
              style: const TextStyle(color: RDSColor.green, fontSize: 9,
                fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          ),
          const Spacer(),
          const Text('🚌', style: TextStyle(fontSize: 22)),
        ]),
        const SizedBox(height: 10),
        const Text('Alianza Local Tours',
          style: TextStyle(color: RDSColor.textPrimary, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 0.3)),
        const SizedBox(height: 2),
        Text(t('Respaldados por Sotra San Vicente · 70 años',
              'Backed by Sotra San Vicente · 70 years'),
          style: const TextStyle(color: RDSColor.textMuted, fontSize: 11, fontStyle: FontStyle.italic)),
        const SizedBox(height: 14),
        Text(t('🚌 Hop On / Hop Off a $_destino', '🚌 Hop On / Hop Off to $_destino'),
          style: const TextStyle(color: RDSColor.gold, fontSize: 13, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(t(
            'Sube y baja del bus las veces que quieras durante el día. Frecuencia cada 15–20 minutos. Sin recargo por paradas extras.',
            'Get on and off the bus as many times as you want during the day. Frequency every 15–20 minutes. No extra charge for additional stops.'),
          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12, height: 1.4)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: RDSColor.base.withOpacity(0.3),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withOpacity(0.05))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('CÓMO FUNCIONA', 'HOW IT WORKS'),
              style: const TextStyle(color: RDSColor.textMuted, fontSize: 10,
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
              Text(t('CONTACTAR POR WHATSAPP', 'CONTACT VIA WHATSAPP'),
                style: const TextStyle(color: Colors.white, fontSize: 13,
                  fontWeight: FontWeight.w900, letterSpacing: 1.2)),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Text(t(
            '💡 El servicio se paga directamente a Alianza Local Tours',
            '💡 The service is paid directly to Alianza Local Tours'),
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
            style: const TextStyle(color: RDSColor.green, fontSize: 11, fontWeight: FontWeight.w900))),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(texto,
          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 11, height: 1.4))),
      ]),
    );
  }
}

// ── _tieneAliadoMuseoEscobar ───────────────────────────────────────────────
bool _tieneAliadoMuseoEscobar(Map<String, dynamic> ruta) {
  final nombre = (ruta['nombre']?.toString() ?? '').toUpperCase();
  if (nombre.contains('DERECHOS')) return false;
  if (nombre.contains('TRANSFORMACI')) return false;
  return nombre.contains('MEMORIA') || nombre.contains('REFLEXI');
}

// ── _MuseoEscobarCard ──────────────────────────────────────────────────────
class _MuseoEscobarCard extends StatefulWidget {
  final Map<String, dynamic> ruta;
  const _MuseoEscobarCard({required this.ruta});

  @override
  State<_MuseoEscobarCard> createState() => _MuseoEscobarCardState();
}

class _MuseoEscobarCardState extends State<_MuseoEscobarCard> {
  static const String _whatsappMuseo = '573022449897';
  late final String _codigo;

  @override
  void initState() {
    super.initState();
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
              style: const TextStyle(color: RDSColor.gold, fontSize: 9,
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

// ── CompraScreen ───────────────────────────────────────────────────────────
class CompraScreen extends StatefulWidget {
  final Map<String, dynamic> ruta;
  const CompraScreen({super.key, required this.ruta});
  @override
  State<CompraScreen> createState() => _CompraScreenState();
}

class _CompraScreenState extends State<CompraScreen> {
  String _metodoPago = 'nequi';
  bool _procesando = false;

  String _generarFirmaWompi({
    required String referencia,
    required int montoEnCentavos,
    required String moneda,
  }) {
    final cadena = '$referencia${montoEnCentavos}${moneda}$kWompiIntegrityKey';
    final bytes = utf8.encode(cadena);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> _procesarPago() async {
    setState(() => _procesando = true);
    try {
      final uid = AuthService.currentUser?.uid ?? 'anonimo';
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final nombreRuta = widget.ruta['nombre']?.toString()
        .replaceAll(' ', '_').toUpperCase() ?? 'RUTA';
      final referencia = 'RUT-${nombreRuta.substring(0, nombreRuta.length.clamp(0, 8))}-$timestamp';

      final precioRaw = widget.ruta['precio'];
      final precioStr = precioRaw?.toString()
          .replaceAll('\$', '').replaceAll(',', '').replaceAll('.', '')
          .trim() ?? '10000';
      final precioCOP = precioRaw is num
          ? precioRaw.toDouble()
          : double.tryParse(precioStr) ?? 10000.0;
      final montoEnCentavos = (precioCOP * 100).toInt();
      const moneda = 'COP';

      final firma = _generarFirmaWompi(
        referencia: referencia,
        montoEnCentavos: montoEnCentavos,
        moneda: moneda,
      );

      final urlWompi = Uri.https('checkout.wompi.co', '/p/', {
        'public-key':          kWompiPublicKey,
        'currency':            moneda,
        'amount-in-cents':     montoEnCentavos.toString(),
        'reference':           referencia,
        'signature:integrity': firma,
        'redirect-url':        kWompiRedirectUrl,
      });

      if (AuthService.currentUser != null) {
        await FirebaseFirestore.instance
          .collection('pagos_pendientes')
          .doc(referencia)
          .set({
            'uid':        uid,
            'referencia': referencia,
            'rutaNombre': widget.ruta['nombre'],
            'emoji':      widget.ruta['emoji'],
            'precioUSD':  precioCOP,
            'moneda':     moneda,
            'estado':     'pendiente',
            'sandbox':    kWompiSandbox,
            'fechaInicio': FieldValue.serverTimestamp(),
          });
      }

      setState(() => _procesando = false);

      if (await canLaunchUrl(urlWompi)) {
        await launchUrl(urlWompi, mode: LaunchMode.externalApplication);
        if (mounted) _mostrarEsperandoPago(referencia);
      } else {
        throw Exception(t('No se pudo abrir Wompi', 'Could not open Wompi'));
      }
    } catch (e) {
      setState(() => _procesando = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al procesar pago: $e'),
            backgroundColor: RDSColor.accent));
      }
    }
  }

  void _mostrarEsperandoPago(String referencia) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: RDSColor.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(RDSRadius.xl)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('🔒', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(t('PAGO EN PROCESO', 'PAYMENT IN PROGRESS'),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900,
                color: RDSColor.gold, letterSpacing: 2)),
            const SizedBox(height: 8),
            Text(t('Completa el pago en el navegador y regresa aquí.',
                   'Complete the payment in the browser and return here.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: RDSColor.textMuted, fontSize: 13)),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () async {
                Navigator.pop(context);
                await _verificarPago(referencia);
              },
              child: Container(width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: RDSColor.green,
                  borderRadius: BorderRadius.circular(14)),
                child: Center(child: Text(
                  t('✅  YA PAGUÉ', '✅  I PAID'),
                  style: const TextStyle(color: Colors.white,
                    fontWeight: FontWeight.w800, fontSize: 14))))),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Text(t('Cancelar', 'Cancel'),
                style: const TextStyle(color: RDSColor.textMuted, fontSize: 13))),
          ]))));
  }

  Future<void> _verificarPago(String referencia) async {
    setState(() => _procesando = true);
    try {
      final doc = await FirebaseFirestore.instance
        .collection('pagos_pendientes')
        .doc(referencia)
        .get();

      final estado = doc.data()?['estado'] ?? 'pendiente';

      if (estado == 'aprobado') {
        if (AuthService.currentUser != null) {
          await FirebaseFirestore.instance
            .collection('usuarios')
            .doc(AuthService.currentUser!.uid)
            .collection('rutasCompradas')
            .doc(widget.ruta['nombre'])
            .set({
              'rutaNombre':  widget.ruta['nombre'],
              'emoji':       widget.ruta['emoji'],
              'precio':      widget.ruta['precio'],
              'fechaCompra': FieldValue.serverTimestamp(),
              'referencia':  referencia,
              'pagadoCon':   'wompi',
            });
        }
        setState(() => _procesando = false);
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => _DialogCompraExitosa(ruta: widget.ruta));
        }
      } else {
        setState(() => _procesando = false);
        if (mounted) {
          showRDSDialog(
            context: context,
            title: t('Pago pendiente', 'Payment pending'),
            message: t(
              'Tu pago está siendo procesado. Si ya pagaste, espera unos minutos y vuelve a intentar.',
              'Your payment is being processed. If you already paid, wait a few minutes and try again.'),
            actions: [
              RDSDialogAction(
                label: t('Entendido', 'Got it'),
                onTap: () => Navigator.pop(context)),
              RDSDialogAction(
                label: t('Reintentar', 'Retry'),
                isPrimary: true,
                onTap: () async {
                  Navigator.pop(context);
                  await _verificarPago(referencia);
                }),
            ]);
        }
      }
    } catch (e) {
      setState(() => _procesando = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error verificando pago: $e'),
            backgroundColor: RDSColor.accent));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color acento = kRutaColor(widget.ruta['acento'], RDSColor.green);
    final Color color1 = kRutaColor(widget.ruta['color1'], RDSColor.base);
    final Color color2 = kRutaColor(widget.ruta['color2'], const Color(0xFF050A04));
    final String emoji = widget.ruta['emoji']?.toString() ?? '🗺️';
    final String nombre = kLang == 'en'
      ? (widget.ruta['nombreEN']?.toString() ?? widget.ruta['nombre']?.toString() ?? '')
      : (widget.ruta['nombre']?.toString() ?? '');
    final String subtitulo = kLang == 'en'
      ? (widget.ruta['subtituloEN']?.toString() ?? widget.ruta['subtitulo']?.toString() ?? '')
      : (widget.ruta['subtitulo']?.toString() ?? '');
    final String precio = precioMostrado(widget.ruta['precio']);
    final String dificultad = widget.ruta['dificultad']?.toString() ?? 'FÁCIL';
    final String tiempo = widget.ruta['tiempo']?.toString() ?? '';
    final int sitios = (widget.ruta['sitios'] as int?) ?? 0;
    final String premio = widget.ruta['insignia']?.toString() ?? widget.ruta['premio']?.toString() ?? '';
    final String personaje = widget.ruta['personaje']?.toString() ?? emoji;

    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Column(children: [
        Builder(builder: (_) {
          final String? imgPath = widget.ruta['imagen']?.toString();
          return Container(height: 200,
            child: Stack(children: [
              Positioned.fill(
                child: imgPath != null && imgPath.isNotEmpty
                  ? Image.asset(imgPath, fit: BoxFit.cover,
                      cacheWidth: 600,
                      errorBuilder: (_, __, ___) => Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft, end: Alignment.bottomRight,
                            colors: [color1, color2]))))
                  : Container(decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [color1, color2])))),
              Positioned.fill(child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black87])))),
              SafeArea(child: Stack(children: [
                Positioned(top: 8, left: 12,
                  child: GestureDetector(onTap: () => Navigator.pop(context),
                    child: Container(width: 36, height: 36,
                      decoration: BoxDecoration(color: Colors.black.withOpacity(0.4), shape: BoxShape.circle),
                      child: const Center(child: Icon(RDSIcons.back, color: RDSColor.textPrimary, size: 18))))),
                Positioned(bottom: 20, left: 20, right: 20,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tComprarRutaTitle, style: TextStyle(
                      color: RDSColor.textPrimary.withOpacity(0.7), fontSize: 10, letterSpacing: 2)),
                    const SizedBox(height: 4),
                    Text(nombre, textAlign: TextAlign.left,
                      style: const TextStyle(color: RDSColor.textPrimary, fontSize: 18,
                        fontWeight: FontWeight.w900, letterSpacing: 0.5,
                        shadows: [Shadow(color: Colors.black87, blurRadius: 8)])),
                    if (subtitulo.isNotEmpty)
                      Text(subtitulo, style: TextStyle(
                        color: RDSColor.textPrimary.withOpacity(0.65), fontSize: 11)),
                  ])),
              ])),
            ]));
        }),
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: RDSColor.card, borderRadius: BorderRadius.circular(16),
                border: Border.all(color: acento.withOpacity(0.2))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(nombre,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: RDSColor.textPrimary)),
                if (subtitulo.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(subtitulo, style: const TextStyle(fontSize: 12, color: RDSColor.textMuted)),
                ],
                if (sitios > 0 || tiempo.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(children: [
                    if (sitios > 0) _InfoPill(icon: '📍', text: '$sitios ${t("sitios","spots")}'),
                    if (sitios > 0 && tiempo.isNotEmpty) const SizedBox(width: 6),
                    if (tiempo.isNotEmpty) _InfoPill(icon: '⏱', text: tiempo),
                    const SizedBox(width: 6),
                    _InfoPill(icon: '💪', text: tDificultad(dificultad)),
                  ]),
                ],
                if (premio.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(children: [
                    Text(personaje, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${t("Premio","Reward")}: $premio',
                      style: TextStyle(fontSize: 11, color: acento, fontWeight: FontWeight.w600))),
                  ]),
                ],
              ])),
            const SizedBox(height: 16),
            Container(padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: RDSColor.card, borderRadius: BorderRadius.circular(16),
                border: Border.all(color: RDSColor.gold.withOpacity(0.3))),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tPrecioRuta, style: const TextStyle(color: RDSColor.textMuted, fontSize: 10, letterSpacing: 2)),
                  const SizedBox(height: 4),
                  Text(tAccesoCompleto, style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
                ])),
                Text(precio,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: RDSColor.gold)),
              ])),
            const SizedBox(height: 16),
            Text(tMetodoPagoTitle,
              style: const TextStyle(color: RDSColor.textMuted, fontSize: 11, letterSpacing: 2)),
            const SizedBox(height: 10),
            ...[
              {'id': 'nequi', 'emoji': '📱', 'nombre': 'Nequi', 'sub': t('Pago inmediato desde tu app', 'Instant payment from your app')},
              {'id': 'daviplata', 'emoji': '💜', 'nombre': 'Daviplata', 'sub': t('Rápido y seguro', 'Fast and secure')},
              {'id': 'pse', 'emoji': '🏦', 'nombre': 'PSE', 'sub': t('Débito bancario en línea', 'Online bank debit')},
              {'id': 'tarjeta', 'emoji': '💳', 'nombre': t('Tarjeta débito/crédito', 'Debit/credit card'), 'sub': 'Visa, Mastercard, Amex'},
            ].map((m) => GestureDetector(
              onTap: () => setState(() => _metodoPago = m['id']!),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _metodoPago == m['id'] ? acento.withOpacity(0.1) : RDSColor.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _metodoPago == m['id'] ? acento : Colors.white.withOpacity(0.06),
                    width: _metodoPago == m['id'] ? 1.5 : 0.5)),
                child: Row(children: [
                  Text(m['emoji']!, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(m['nombre']!, style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                    Text(m['sub']!, style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
                  ])),
                  if (_metodoPago == m['id'])
                    Container(width: 20, height: 20,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: acento),
                      child: const Center(child: Text('✓', style: TextStyle(color: Colors.white, fontSize: 12)))),
                ])))),
            const SizedBox(height: 20),
            if (kWompiSandbox)
              Container(padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: RDSColor.gold.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: RDSColor.gold.withOpacity(0.25))),
                child: Row(children: [
                  const Text('🧪', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    t('Modo sandbox — usa tarjeta 4242 4242 4242 4242 para probar.',
                      'Sandbox mode — use card 4242 4242 4242 4242 to test.'),
                    style: TextStyle(color: RDSColor.gold.withOpacity(0.8), fontSize: 11))),
                ])),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _procesando ? null : _procesarPago,
              child: Container(width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [acento, acento.withOpacity(0.7)]),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: acento.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))]),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (_procesando)
                    const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  else
                    const Text('🔒', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 10),
                  Text(_procesando ? t('Procesando pago...','Processing payment...') : '${t("PAGAR","PAY")} ${precioMostrado(widget.ruta["precio"])}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800,
                      color: Colors.white, letterSpacing: 1)),
                ]))),
            const SizedBox(height: 12),
            Center(child: Text(tPagoSeguro,
              style: const TextStyle(color: RDSColor.textMuted, fontSize: 11))),
            const SizedBox(height: 40),
          ]),
        )),
      ]),
    );
  }
}

// ── _DialogCompraExitosa ───────────────────────────────────────────────────
class _DialogCompraExitosa extends StatelessWidget {
  final Map<String, dynamic> ruta;
  const _DialogCompraExitosa({required this.ruta});

  @override
  Widget build(BuildContext context) {
    final Color acento = kRutaColor(ruta['acento'], RDSColor.green);
    return Dialog(
      backgroundColor: RDSColor.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(RDSRadius.xl)),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(ruta['emoji'], style: const TextStyle(fontSize: 52)),
          const SizedBox(height: 12),
          Text(tCompraExitosaTitle,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
              color: RDSColor.green, letterSpacing: 2)),
          const SizedBox(height: 8),
          Text('${t("Ya puedes empezar la","You can now start the")} ${rNombre(ruta)}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: RDSColor.textMuted, fontSize: 13)),
          const SizedBox(height: 20),
          Container(padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: RDSColor.surface, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Text(ruta['personaje'] ?? '🏅', style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tPremioAlCompletar, style: const TextStyle(color: RDSColor.textMuted, fontSize: 10)),
                Text(ruta['insignia'] ?? ruta['premio'],
                  style: TextStyle(color: acento, fontSize: 12, fontWeight: FontWeight.w600)),
              ])),
            ])),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => RouteDetailScreen(ruta: ruta)));
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: RDSColor.gradientPrimary),
                borderRadius: RDSRadius.bMd,
                boxShadow: RDSElevation.glow(color: RDSColor.green, opacity: 0.35)),
              child: Center(child: Text('🗺️  ${t("INICIAR RUTA AHORA", "START ROUTE NOW")}',
                style: RDSType.headlineMd.copyWith(color: Colors.white, letterSpacing: 1.2))))),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () { Navigator.of(context).pop(); Navigator.of(context).pop(); },
            child: Text(tHacerDespues, style: const TextStyle(color: RDSColor.textMuted, fontSize: 12))),
        ])));
  }
}

//  SITIO INFO SCREEN — GPS + Info del sitio
// ─────────────────────────────────────────

// ── PROXY PÚBLICO para _AliadoRutaCard ────────────────────────────────────
// Permite importar desde otros archivos (p.ej. sitio_info_screen.dart).
// Fase 8: cuando _AliadoRutaCard sea extraída a un archivo compartido, eliminar
// este proxy e importar la clase directamente.
class AliadoRutaCardProxy extends StatelessWidget {
  final Map<String, dynamic> aliado;
  final String? nombreRuta;
  final String? codigoRuta;
  const AliadoRutaCardProxy(
      {super.key, required this.aliado, this.nombreRuta, this.codigoRuta});

  @override
  Widget build(BuildContext context) => _AliadoRutaCard(
      aliado: aliado, nombreRuta: nombreRuta, codigoRuta: codigoRuta);
}
