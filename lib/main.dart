// ════════════════════════════════════════════════════════════════════════════
//  RUTERO MDE — Aplicación móvil de turismo gamificado
//  © 2025-2026 Paul Fernando López Prieto — Todos los derechos reservados
//
//  Autor:        Paul Fernando López Prieto
//  C.C.:         80.173.002
//  Contacto:     paulflopezp@gmail.com  ·  +57 319 484 0611
//  Inicio:       21 de octubre de 2025
//  Versión:      1.0.25+32 — Android & iOS
//
//  Este código fuente es obra original del autor y está protegido por las
//  leyes colombianas e internacionales de Derechos de Autor (Ley 23 de 1982,
//  Decisión Andina 351 de 1993 y Convenio de Berna).
//
//  Queda prohibida la reproducción, distribución, modificación o uso
//  comercial de este software sin autorización expresa y escrita del autor.
//
//  Registro DNDA: 1-2025-110420 — derechodeautor.gov.co
//  Programa Créame — Alcaldía de Medellín (2026)
//
//  🌿 Rutero MDE — Donde el viaje se vuelve aventura
// ════════════════════════════════════════════════════════════════════════════

import 'firebase_options.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'dart:async';
import 'dart:math' as math;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as cf;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'dart:ui' as ui;
import 'package:path_provider/path_provider.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gal/gal.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:share_plus/share_plus.dart';
import 'package:app_links/app_links.dart';
import 'package:url_launcher/url_launcher.dart';
import 'design_system_rutero.dart';
import 'core/constants.dart';
import 'models/aliado_comercial.dart';
import 'models/circuito.dart';
import 'models/nivel_pasaporte.dart';
import 'services/pasaportes_service.dart';
import 'services/auth_service.dart';
import 'services/rutas_service.dart';
import 'features/hotels/hotels_screen.dart';
import 'features/shared/public_screens.dart';
import 'core/deep_link_manager.dart';
import 'features/sushi/sushi_arcade_screen.dart';
import 'core/navigation.dart';
// core/dialogs.dart — showRDSDialog/showRDSSheet/RDSDialog/RDSDialogAction
// main.dart conserva sus versiones privadas _RDSDialog/_RDSDialogAction/showRDSDialog/showRDSSheet
// circuitos_screen.dart importa directamente desde core/dialogs.dart
import 'features/circuitos/circuitos_screen.dart';
import 'core/shared_widgets.dart';
import 'features/home/home_screen.dart' show HomeScreen, HomeBody, HotelBanner, HotelCodigoField, HomeAvatarNivel, HomeStatsRow, HomeSectionHeader, HomeRouteCard;
import 'features/home/colaboradores_screen.dart'
    show Colaborador, kColaboradores, ColaboradoresScreen, FeedbackBetaScreen,
         CapturasDeCampoScreen, EmergenciaScreen, MonedaYJergaScreen,
         SOSConfigScreen, ContactoEmergencia, CategoriaEmergencia,
         kDirectorioEmergencias, RDSButtonPrimary, GoldButton;
import 'models/sitio_mapa.dart' show SitioMapa, kSitiosMapa;
import 'features/rutas/route_detail_screen.dart';
// ── Fase 8 (5-dic-2026) ──────────────────────────────────────────────────────
import 'features/auth/auth_screens.dart'
    show LoginScreen, RegisterScreen, mostrarBottomSheetConversion, WelcomeStatChip;
import 'features/home/gamification_cards.dart'
    show CuriosidadCard, RetoCard, TriviaCard, TipSensorialCard, MisionEpicaCard;
import 'features/rutas/camera_screen.dart' show CameraScreen, RewardScreen;
// ── Fase 9 (5-dic-2026) ──────────────────────────────────────────────────────
import 'features/planner/planner_screen.dart' show PlannerScreen;
// ── Fase 10 (5-dic-2026) ──────────────────────────────────────────────────────
// main_shell.dart: pendiente extracción Fase 12b (MapScreen extraída en Fase 12)
// ignore: unused_import
import 'features/welcome/welcome_screen.dart' show WelcomeScreen; // extraída — flujo activo usa LoginScreen directamente
// ── Fase 11 (5-dic-2026) ──────────────────────────────────────────────────────
import 'features/profile/profile_screen.dart' show ProfileScreen, AchievementsScreen;
// ── Fase 12 (5-dic-2026) ──────────────────────────────────────────────────────
import 'features/map/map_screen.dart' show MapScreen, MisFotosScreen, BottomNav;
// ── Fase 12b (5-dic-2026) ──────────────────────────────────────────────────
import 'features/shell/main_shell.dart' show MainShell;
// ── Fase 13 (5-dic-2026) ──────────────────────────────────────────────────
import 'features/feria/feria_screen.dart' show FeriaScreen;
// ── Corrección imports post-build (5-dic-2026) ────────────────────────────
import 'features/profile/mis_premios_screen.dart' show MisPremiosScreen;

// ─────────────────────────────────────────────────────────────────────────────
//  Segmentación de main.dart (iniciada 4-dic-2026 — continúa en fases):
//    • lib/core/constants.dart             — Feature flags, i18n, colores extra, helpers
//    • lib/models/circuito.dart            — ModoValidacion, TriviaParada, ParadaCircuito,
//                                            CircuitoFestival
//    • lib/services/pasaportes_service.dart — PasaportesService
//    • lib/services/auth_service.dart        — AuthService
//    • lib/models/nivel_pasaporte.dart        — NivelPasaporte (niveles de circuitos)
//    • lib/features/shared/public_screens.dart — LogroPublicoScreen, PerfilPublicoScreen
//    • lib/core/deep_link_manager.dart         — DeepLinkManager
//    • lib/features/sushi/sushi_arcade_screen.dart — ArcC, pxS, SushiFighter,
//                                                    SushiArcadeScreen, _SushiInfoCard,
//                                                    _ScanlinesPainter, SushiFighterDetalleScreen,
//                                                    SushiSlider, SushiVotoBadge,
//                                                    _SushiAdminParadaScreen
//    • lib/core/navigation.dart                — RuteroNav
//    • lib/core/dialogs.dart                   — RDSDialog, RDSDialogAction, showRDSDialog,
//                                                showRDSSheet
//    • lib/features/circuitos/circuitos_screen.dart — PinQRScreen, PasaportesSection,
//                                                PasaporteDetalleScreen, PasaporteParadaScreen,
//                                                y 25 clases internas del bloque
//  Fase 8 (5-dic-2026):
//    • lib/features/auth/auth_screens.dart      — LoginScreen, RegisterScreen,
//                                                mostrarBottomSheetConversion, _InputField,
//                                                _WelcomeStatChip
//    • lib/features/home/gamification_cards.dart — CuriosidadCard, RetoCard, TriviaCard,
//                                                TipSensorialCard, MisionEpicaCard
//    • lib/features/rutas/camera_screen.dart    — CameraScreen, RewardScreen, _RewardStat,
//                                                _ConfettiParticle, _ConfettiPainter
//  Fase 10 (5-dic-2026):
//    • lib/features/welcome/welcome_screen.dart — WelcomeScreen, _WelcomeScreenState
//      (MainShell extraído en Fase 12b, FeriaScreen en Fase 13)
//  Fase 11 (5-dic-2026):
//    • lib/features/profile/profile_screen.dart — ProfileScreen, AchievementsScreen,
//                                                 _InsigniaCell, _InsigniaDetalleSheet
//  Fase 9 (5-dic-2026):
//    • lib/features/planner/planner_screen.dart — PlannerScreen, _PlannerScreenState,
//                                                _PlannerBloque, _PlannerDia,
//                                                _DateSelector, _PlannerLoadingScreen,
//                                                _PlannerResultScreen, _PlannerChip,
//                                                _ResumenStat, _OpcionBtn, _PantallaEnviada
//  Fase 12 (5-dic-2026):
//    • lib/features/map/map_screen.dart         — MapScreen, _MapScreenState, _FabOpcion,
//                                                _AvatarRutero, _AvatarRuteroState,
//                                                _BubbleTailPainter, MisFotosScreen,
//                                                _MisFotosScreenState, _PremioCard,
//                                                _PremioCardState, _AliadoRutaCard,
//                                                _WelcomeChip, _HeaderChip, _FiltroChip,
//                                                _FeriaCountdownWidget,
//                                                _FeriaCountdownWidgetState, _CountBox,
//                                                _Sep, _ComoLlegarCard, _AntesDeSalirCard,
//                                                _ConsejosCard, _ConsejosCardState,
//                                                _RuteroAppBar, _MetaChip,
//                                                _TransporteAliadoCard,
//                                                _TransporteAliadoCardState,
//                                                _MuseoEscobarCard, _MuseoEscobarCardState,
//                                                _PasoHopOn, _SiteItem, _RDSMetricChip,
//                                                _CardCodigoAliado, _MapStat, _ProfileStat,
//                                                _BadgeChip, _SwitchTile, _ProfileMenuItem,
//                                                _LogroCard, _LogroStat, _CamBtn,
//                                                BottomNav, NavItem (públicas — usadas por main_shell.dart),
//                                                kTipsZona, kRuteroMapStyle
//  Fase 12b (5-dic-2026):
//    • lib/features/shell/main_shell.dart     — MainShell, _MainShellState,
//                                                _AudioFloatingButton, _AudioFloatingButtonState,
//                                                _SOSFloatingButton, _MenuOpcion,
//                                                _RDSFab, _RDSMenuOpcion
//  Fase 13 (5-dic-2026):
//    • lib/features/feria/feria_screen.dart   — FeriaScreen, _FeriaScreenState,
//                                                _FeriaHeader, _FeriaContextCard,
//                                                _FeriaContextCardState, _ContextChip,
//                                                _FeriaGameStats, _GameStatCell,
//                                                _FeriaCountdownDias, _FeriaCountdownHoy,
//                                                _FeriaStatChip, _FeriaTabDelegate,
//                                                _FeriaAgendaTab, _FeriaAgendaTabState,
//                                                _FeriaRutasTab, _ColeccionDot,
//                                                _ColeccionLine, _FeriaRutaCard,
//                                                _RutaChip, _FeriaTableadosV2,
//                                                _TabladoCard, _FeriaTableadosTab,
//                                                _FeriaTableadosTabState, _FeriaGuiaTab,
//                                                FeriaRutaDetailScreen,
//                                                _FechaValidacionInfo,
//                                                _FeriaPatternPainter,
//                                                _VasoCervezaPainter, _VasoCerveza,
//                                                _VasoCervezaState, _LeafPatternPainter,
//                                                _QRScannerScreen, _QRScannerScreenState,
//                                                _QROverlayPainter,
//                                                _TriviaMuseoScreen, _TriviaMuseoScreenState
//                                                (excluida GestionEventoScreen — duplicado en shared_widgets.dart)
// ─────────────────────────────────────────────────────────────────────────────


List<Map<String, dynamic>> filtrarRutasPorCiudad(CiudadRegistrada? ciudad) {
  final todasRutas = RutasService().rutas;
  debugPrint('🔍 filtrarRutasPorCiudad: total=${todasRutas.length}, ciudad=${ciudad?.ciudad}');
  // Excluir rutas pausadas o inactivas (no visibles para el usuario)
  final rutasActivasRaw = todasRutas.where((r) {
    if (r['pausada'] == true) return false;
    // activa puede ser bool false o String "false"
    final activaVal = r['activa'];
    if (activaVal == false) return false;
    if (activaVal?.toString().toLowerCase() == 'false') return false;
    return true;
  }).toList();

  // Aplicar kCiudadZonaOverride: si Firestore no tiene ciudad/zona correcta
  // para una ruta (ej: La Candelaria en Bogotá), el override local lo corrige.
  // Esto permite que el filtro por ciudad funcione correctamente sin depender
  // de que cada doc de Firestore tenga el campo ciudad perfectamente configurado.
  final rutasActivas = rutasActivasRaw.map((r) {
    final nombre = r['nombre']?.toString() ?? '';
    final override = kCiudadZonaOverride[nombre];
    if (override == null) return r;
    return <String, dynamic>{...r, 'ciudad': override['ciudad'], 'zona': override['zona']};
  }).toList();

  debugPrint('🔍 rutasActivas (no pausadas, no inactivas): ${rutasActivas.length}');
  // En la app, SIEMPRE se filtra por ciudad — el admin ve la ciudad donde está,
  // igual que cualquier usuario. El panel web tiene su propio filtro independiente.
  if (ciudad == null) return rutasActivas.where((r) {
    final rutaCiudad = (r['ciudad']?.toString() ?? 'Medellín').trim();
    return normCiudad(rutaCiudad) == normCiudad(kCiudadesRegistradas[0].ciudad);
  }).toList();
  final resultado = rutasActivas.where((r) {
    final rutaCiudad = (r['ciudad']?.toString() ?? 'Medellín').trim();
    final rutaPais = r['pais']?.toString().trim();
    // Rutas de temporada de Feria (Santa Elena, corregimientos) → siempre en Medellín
    final tempMeses = r['temporadaMeses'];
    if (tempMeses is List && (tempMeses.contains(7) || tempMeses.contains(8))) {
      if ((rutaPais == null || rutaPais.isEmpty || rutaPais.toLowerCase() == 'colombia') &&
          (normCiudad(rutaCiudad) == 'medellin' || normCiudad(rutaCiudad) == 'santa elena')) {
        return normCiudad(ciudad.ciudad) == 'medellin';
      }
    }
    if (normCiudad(rutaCiudad) != normCiudad(ciudad.ciudad)) return false;
    if (rutaPais == null || rutaPais.isEmpty) return true;
    return rutaPais.toLowerCase() == ciudad.pais.toLowerCase();
  }).toList();

  // Fallback: si el GPS detectó una ciudad sin rutas (ej: ciudad extranjera),
  // mostrar las rutas de Medellín para que la app no quede vacía.
  // NOTA: Bogotá ya no llega aquí vacía gracias al override de kCiudadZonaOverride.
  if (resultado.isEmpty && normCiudad(ciudad.ciudad) != normCiudad(kCiudadesRegistradas[0].ciudad)) {
    debugPrint('⚠️ filtrarRutasPorCiudad: 0 rutas para ${ciudad.ciudad}, fallback a ${kCiudadesRegistradas[0].ciudad}');
    return rutasActivas.where((r) {
      final rutaCiudad = (r['ciudad']?.toString() ?? 'Medellín').trim();
      return normCiudad(rutaCiudad) == normCiudad(kCiudadesRegistradas[0].ciudad);
    }).toList();
  }

  debugPrint('🔍 filtrarRutasPorCiudad resultado: ${resultado.length} rutas para ${ciudad.ciudad}');
  return resultado;
}

Future<void> _inicializarFCM() async {
  final messaging = FirebaseMessaging.instance;
  final settings = await messaging.requestPermission(alert: true, badge: true, sound: true);
  if (settings.authorizationStatus == AuthorizationStatus.authorized ||
      settings.authorizationStatus == AuthorizationStatus.provisional) {
    final token = await messaging.getToken();
    if (token != null) await _guardarFCMToken(token);
    FirebaseMessaging.instance.onTokenRefresh.listen(_guardarFCMToken);
  }
}

Future<void> _guardarFCMToken(String token) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return;
  await FirebaseFirestore.instance.collection('usuarios').doc(uid).set(
    {'fcmToken': token, 'lastActive': FieldValue.serverTimestamp()},
    SetOptions(merge: true),
  );
}


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // FIX iOS: envolver toda la inicialización en try-catch
  // para garantizar que runApp() siempre se ejecute aunque algo falle
  try {
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    final country = locale.countryCode;
    final sysLang = locale.languageCode;
    final prefsTemp = await SharedPreferences.getInstance();
    final langGuardado = prefsTemp.getString('app_lang');
    if (langGuardado != null) {
      setLang(langGuardado);
    } else {
      setLang('en');
    }
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    // App Check: solo en release — timeout para evitar freeze en TestFlight/iOS
    // AppleProvider.deviceCheck bloqueaba indefinidamente en TestFlight (build 33).
    // appAttestWithDeviceCheckFallback usa App Attest (iOS 14+, funciona en TestFlight)
    // y cae a deviceCheck solo en dispositivos muy antiguos. El timeout de 8s garantiza
    // que runApp() siempre se ejecute aunque la attestation falle o tarde.
    debugPrint('🟡 main: iniciando AppCheck');
    if (!kDebugMode) {
      try {
        await FirebaseAppCheck.instance.activate(
          androidProvider: AndroidProvider.playIntegrity,
          appleProvider: AppleProvider.appAttestWithDeviceCheckFallback,
        ).timeout(
          const Duration(seconds: 8),
          onTimeout: () {
            debugPrint('⚠️ FirebaseAppCheck.activate timeout — continuando sin AppCheck');
          },
        );
      } catch (e) {
        debugPrint('⚠️ FirebaseAppCheck.activate falló: $e — continuando');
      }
    }
    debugPrint('🟡 main: AppCheck OK — iniciando cargarModoDemo');
    await cargarModoDemo()
        .timeout(const Duration(seconds: 5), onTimeout: () {
      debugPrint('⚠️ cargarModoDemo timeout');
    });
    debugPrint('🟡 main: cargarModoDemo OK — iniciando cargarIdiomaGuardado');
    await cargarIdiomaGuardado()
        .timeout(const Duration(seconds: 5), onTimeout: () {
      debugPrint('⚠️ cargarIdiomaGuardado timeout');
    });
    debugPrint('🟡 main: cargarIdiomaGuardado OK — iniciando AudioManager');
    await AudioManager().cargarPreferencias()
        .timeout(const Duration(seconds: 5), onTimeout: () {
      debugPrint('⚠️ AudioManager.cargarPreferencias timeout');
    });
    debugPrint('🟡 main: AudioManager OK — iniciando SesionManager');
    await SesionManager().cargarRutaActiva()
        .timeout(const Duration(seconds: 5), onTimeout: () {
      debugPrint('⚠️ SesionManager.cargarRutaActiva timeout');
    });
    debugPrint('🟡 main: SesionManager OK — lanzando background services');
    RutasService().cargarEnBackground();
    AliadosService().cargarEnBackground();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    debugPrint('🟡 main: iniciando NotificationManager');
    try {
      await NotificationManager().inicializar()
          .timeout(const Duration(seconds: 5), onTimeout: () {
        debugPrint('⚠️ NotificationManager.inicializar timeout');
      });
    } catch (e) {
      debugPrint('⚠️ NotificationManager init falló: $e');
    }
    debugPrint('🟢 main: inicialización completa — llamando runApp()');
  } catch (e) {
    debugPrint('🔴 Error crítico en main(): $e');
  }

  runApp(const RuteroApp());

  Future.microtask(() async {
    try { await tipsService.precargar(); } catch (_) {}
    try { await NotificationManager().programarFeria(); } catch (_) {}
    try {
      DeepLinkManager().registrarHandlers(
        onAbrirRuta: (ctx, rutaNombre) {
          final normalizado = rutaNombre.toUpperCase().replaceAll('_', ' ').replaceAll('-', ' ');
          final ruta = RutasService().rutas.firstWhere(
            (r) {
              final n = r['nombre'].toString().toUpperCase();
              return n == normalizado || n.contains(normalizado) || normalizado.contains(n);
            },
            orElse: () => <String, dynamic>{});
          if (ruta.isEmpty) return;
          Navigator.of(ctx, rootNavigator: true).push(MaterialPageRoute(
            builder: (_) => RouteDetailScreen(ruta: ruta)));
        },
        onActivarHotel: (ctx, codigo) async {
          final exito = await HotelPartnerService.activarCodigo(codigo);
          if (!exito) { debugPrint('🏨 Código hotel inválido: $codigo'); return; }
          final hotel = await HotelPartnerService.getHotelActivo();
          if (hotel == null || !ctx.mounted) return;
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('rutero_hotel_bienvenida_mostrada');
          Navigator.of(ctx, rootNavigator: true).push(MaterialPageRoute(
            builder: (_) => HotelBienvenidaScreen(
              hotel: hotel,
              onContinuar: () => Navigator.of(ctx, rootNavigator: true).pop(),
            )));
        },
        onAbrirCircuito: (ctx, circuito) {
          Navigator.of(ctx, rootNavigator: true).push(MaterialPageRoute(
            builder: (_) => PasaporteDetalleScreen(circuito: circuito)));
        },
      );
      await DeepLinkManager().inicializar();
    } catch (_) {}
    try { await _inicializarFCM(); } catch (e) {
      debugPrint('⚠️ FCM init falló: $e');
    }
    // ── Handlers FCM ─────────────────────────────────────────────────────────
    // 1) App en primer plano — mostrar snackbar con el mensaje
    FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
      final ctx = kNavKey.currentContext;
      if (ctx == null) return;
      final titulo = msg.notification?.title ?? '';
      final body   = msg.notification?.body  ?? '';
      if (titulo.isEmpty && body.isEmpty) return;
      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
        content: Row(children: [
          const Text('🔔', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 10),
          Expanded(child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (titulo.isNotEmpty)
                Text(titulo,
                  style: const TextStyle(fontWeight: FontWeight.w700,
                    color: Colors.white, fontSize: 13)),
              if (body.isNotEmpty)
                Text(body,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
            ])),
        ]),
        action: SnackBarAction(
          label: 'Ver',
          textColor: RDSColor.green,
          onPressed: () => _abrirDesdeNotificacion(msg.data)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1A1A1A),
        duration: const Duration(seconds: 6)));
    });
    // 2) App en background — tap en la notificación la trae al frente
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage msg) {
      Future.delayed(const Duration(milliseconds: 500), () {
        _abrirDesdeNotificacion(msg.data);
      });
    });
    // 3) App terminada — tap la abrió desde cero
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      Future.delayed(const Duration(milliseconds: 1500), () {
        _abrirDesdeNotificacion(initial.data);
      });
    }
  });
}

/// Navega al circuito correcto desde el payload de una notificación FCM.
///
/// Tipos soportados:
///   'evento_bar'           → abre PasaporteDetalleScreen del circuito
///   'recordatorio_progreso'→ igual que evento_bar (retomar circuito)
///   'primer_checkin'       → igual que evento_bar (volver a visitar)
///   'circuito_nuevo'       → abre PasaporteDetalleScreen del circuito nuevo
///
/// Payload mínimo para todos: { 'tipo': '...', 'circuitoId': '...' }
void _abrirDesdeNotificacion(Map<String, dynamic> data) {
  try {
    final tipo       = data['tipo']?.toString() ?? '';
    final circuitoId = data['circuitoId']?.toString() ?? '';

    // Tipos que navegan a un circuito específico
    const tiposCircuito = {
      'evento_bar',
      'recordatorio_progreso',
      'primer_checkin',
      'circuito_nuevo',
    };

    if (!tiposCircuito.contains(tipo)) {
      debugPrint('⚠️ _abrirDesdeNotificacion: tipo desconocido "$tipo"');
      return;
    }
    if (circuitoId.isEmpty) return;

    final ctx = kNavKey.currentContext;
    if (ctx == null) return;

    // Buscar el circuito en Firestore y navegar
    FirebaseFirestore.instance
      .collection('circuitos_festivales')
      .doc(circuitoId)
      .get()
      .then((snap) {
        if (!snap.exists) return;
        // Paradas vacías — PasaporteDetalleScreen las carga desde Firestore
        final circuito = CircuitoFestival.fromFirestore(
          snap.id, snap.data()!, []);
        Navigator.of(ctx, rootNavigator: true).push(
          MaterialPageRoute(
            builder: (_) => PasaporteDetalleScreen(circuito: circuito)));
      }).catchError((e) {
        debugPrint('⚠️ _abrirDesdeNotificacion error: $e');
      });
  } catch (e) {
    debugPrint('⚠️ _abrirDesdeNotificacion error: $e');
  }
}



class RuteroApp extends StatefulWidget {
  const RuteroApp({super.key});
  @override
  State<RuteroApp> createState() => _RuteroAppState();
}

class _RuteroAppState extends State<RuteroApp> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: langNotifier,
      builder: (context, lang, _) => MaterialApp(
        navigatorKey: kNavKey,
        title: 'Rutero MDE',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          scaffoldBackgroundColor: kDark2,
          fontFamily: 'Inter',
          textTheme: const TextTheme(
            displayLarge:  TextStyle(fontFamily: 'PlayfairDisplay', fontWeight: FontWeight.w900, color: RDSColor.textPrimary, fontSize: 36, letterSpacing: -0.5),
            displayMedium: TextStyle(fontFamily: 'PlayfairDisplay', fontWeight: FontWeight.w900, color: RDSColor.textPrimary, fontSize: 28, letterSpacing: -0.3),
            displaySmall:  TextStyle(fontFamily: 'PlayfairDisplay', fontWeight: FontWeight.w700, color: RDSColor.textPrimary, fontSize: 22),
            headlineLarge: TextStyle(fontFamily: 'PlayfairDisplay', fontWeight: FontWeight.w700, color: RDSColor.textPrimary, fontSize: 20),
            headlineMedium:TextStyle(fontFamily: 'Inter',           fontWeight: FontWeight.w700, color: RDSColor.textPrimary, fontSize: 17),
            headlineSmall: TextStyle(fontFamily: 'Inter',           fontWeight: FontWeight.w600, color: RDSColor.textPrimary, fontSize: 15),
            bodyLarge:     TextStyle(fontFamily: 'Inter',           fontWeight: FontWeight.w400, color: RDSColor.textPrimary,     fontSize: 15, height: 1.6),
            bodyMedium:    TextStyle(fontFamily: 'Inter',           fontWeight: FontWeight.w400, color: RDSColor.textMuted, fontSize: 13, height: 1.5),
            bodySmall:     TextStyle(fontFamily: 'Inter',           fontWeight: FontWeight.w400, color: RDSColor.textMuted, fontSize: 11),
            labelLarge:    TextStyle(fontFamily: 'SpaceGrotesk',    fontWeight: FontWeight.w700, color: RDSColor.gold, fontSize: 18, letterSpacing: 0.5),
            labelMedium:   TextStyle(fontFamily: 'SpaceGrotesk',    fontWeight: FontWeight.w600, color: RDSColor.gold, fontSize: 14),
            labelSmall:    TextStyle(fontFamily: 'SpaceGrotesk',    fontWeight: FontWeight.w500, color: RDSColor.textMuted, fontSize: 11, letterSpacing: 0.3),
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}

// ─────────────────────────────────────────
//  RUTERO NAV — Transiciones cinematográficas
// ─────────────────────────────────────────
//  RUTERO NAV — extraído a lib/core/navigation.dart (Fase 6)
// ─────────────────────────────────────────


// ── INPUT — Campo de texto estándar ──────────────────────────────────────
// Patrón unificado. Reemplaza los TextField inline en cada pantalla.
// En Fase 3, cada pantalla que use TextField migra a _RDSInput.
class _RDSInput extends StatelessWidget {
  final TextEditingController? controller;
  final String hint;
  final int maxLines;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final void Function(String)? onChanged;
  final Color? accentColor;       // Color de borde activo; default RDSColor.green
  final bool readOnly;

  const _RDSInput({
    this.controller,
    required this.hint,
    this.maxLines = 1,
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
    this.prefixIcon,
    this.onChanged,
    this.accentColor,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent = accentColor ?? RDSColor.green;
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      obscureText: obscureText,
      readOnly: readOnly,
      onChanged: onChanged,
      style: RDSType.bodyMd.copyWith(color: RDSColor.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: RDSType.bodyMd,                     // RDSColor.textMuted ya en token
        filled: true,
        fillColor: RDSColor.base,                       // RDSColor.base → token
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: RDSSpace.md, vertical: RDSSpace.md - 4),
        border: OutlineInputBorder(
          borderRadius: RDSRadius.bMd,                  // circular(12) → token
          borderSide: BorderSide(color: accent.withOpacity(0.20))),
        enabledBorder: OutlineInputBorder(
          borderRadius: RDSRadius.bMd,
          borderSide: BorderSide(color: accent.withOpacity(0.20))),
        focusedBorder: OutlineInputBorder(
          borderRadius: RDSRadius.bMd,
          borderSide: BorderSide(color: accent, width: 1.5)),
        errorBorder: OutlineInputBorder(
          borderRadius: RDSRadius.bMd,
          borderSide: BorderSide(color: RDSColor.accent, width: 1.5)),
      ));
  }
}

// ── EMPTY STATE ───────────────────────────────────────────────────────────
// Para listas vacías, búsquedas sin resultado, logros sin desbloquear.
// Lucide Icons (trazo fino) — no compiten con el contenido.
class _RDSEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;           // Botón CTA opcional

  const _RDSEmptyState({
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(RDSSpace.xl),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 56, color: RDSColor.textMuted.withOpacity(0.40)),
        const SizedBox(height: RDSSpace.md),
        Text(title,
          textAlign: TextAlign.center,
          style: RDSType.headlineMd.copyWith(color: RDSColor.textMuted)),
        if (subtitle != null) ...[
          const SizedBox(height: RDSSpace.sm),
          Text(subtitle!,
            textAlign: TextAlign.center,
            style: RDSType.bodySm),
        ],
        if (action != null) ...[
          const SizedBox(height: RDSSpace.lg),
          action!,
        ],
      ])));
}

// ── SKELETON — Placeholder de carga ──────────────────────────────────────
// Animación shimmer simple sin dependencia externa (no hay shimmer package).
// Usa AnimatedOpacity para pulso suave. En Fase 3, reemplazar spinners
// inline por _RDSSkeleton mientras carga Firestore.
class _RDSSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const _RDSSkeleton({
    required this.width,
    required this.height,
    this.borderRadius,
  });

  // Preset: esqueleto de RouteCard
  const _RDSSkeleton.card()
      : width = double.infinity,
        height = 0,           // AspectRatio maneja el alto
        borderRadius = null;

  @override
  State<_RDSSkeleton> createState() => _RDSSkeletonState();
}

class _RDSSkeletonState extends State<_RDSSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 0.7)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _anim,
    builder: (_, __) => Opacity(
      opacity: _anim.value,
      child: Container(
        width: widget.width == 0 ? double.infinity : widget.width,
        height: widget.height == 0 ? null : widget.height,
        decoration: BoxDecoration(
          color: RDSColor.card,
          borderRadius: widget.borderRadius ?? RDSRadius.bMd))));
}

// ── DIALOG — Diálogo estándar del sistema ────────────────────────────────
// Reemplaza los AlertDialog inline. Úsalo con showRDSDialog().
// En Fase 3 migrar todos los showDialog() a showRDSDialog().
class _RDSDialog extends StatelessWidget {
  final String title;
  final String? message;
  final Widget? content;          // Contenido custom (alternativo a message)
  final List<_RDSDialogAction> actions;

  const _RDSDialog({
    required this.title,
    this.message,
    this.content,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: RDSColor.card,                    // RDSColor.card → token
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: RDSRadius.bLg,                     // circular(16) → token
      side: BorderSide(color: RDSColor.borderSubtle)),
    title: Text(title,
      style: RDSType.headlineLg.copyWith(color: RDSColor.gold)),
    content: content ??
        (message != null
            ? Text(message!, style: RDSType.bodyMd)
            : null),
    actionsPadding: const EdgeInsets.fromLTRB(
      RDSSpace.md, 0, RDSSpace.md, RDSSpace.md),
    actions: actions.map((a) => TextButton(
      onPressed: a.onTap,
      child: Text(a.label,
        style: RDSType.labelMd.copyWith(
          color: a.isPrimary ? RDSColor.green : RDSColor.textMuted)))).toList());
}

class _RDSDialogAction {
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;
  const _RDSDialogAction({
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });
}

// Helper global — reemplaza showDialog() inline
Future<void> showRDSDialog({
  required BuildContext context,
  required String title,
  String? message,
  Widget? content,
  required List<_RDSDialogAction> actions,
}) => showDialog(
  context: context,
  builder: (_) => _RDSDialog(
    title: title,
    message: message,
    content: content,
    actions: actions));

// ── Bottom Sheet estándar ────────────────────────────────────────────────
// Reemplaza los showModalBottomSheet inline (SOS, filtros, etc.)
Future<T?> showRDSSheet<T>({
  required BuildContext context,
  required Widget child,
  bool isScrollControlled = true,
}) => showModalBottomSheet<T>(
  context: context,
  backgroundColor: RDSColor.card,                     // RDSColor.base → RDSColor.card
  isScrollControlled: isScrollControlled,
  useSafeArea: true,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(
      top: Radius.circular(RDSRadius.xl))),            // circular(20) → token
  builder: (_) => Column(mainAxisSize: MainAxisSize.min, children: [
    // Drag handle
    Container(
      width: 40, height: 4,
      margin: const EdgeInsets.symmetric(vertical: RDSSpace.md),
      decoration: BoxDecoration(
        color: RDSColor.textMuted.withOpacity(0.30),
        borderRadius: RDSRadius.bFull)),
    child,
  ]));

//  SPLASH SCREEN — ESTILO PAISA
// ─────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _ctrl;
  late AnimationController _floatCtrl;
  late Animation<double> _fadeAnim, _scaleAnim, _progressAnim;
  late Animation<double> _floatAnim;


  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
    _floatCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat(reverse: true);

    _fadeAnim = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _scaleAnim = Tween<double>(begin: 0.7, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
    _progressAnim = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: const Interval(0.4, 1.0, curve: Curves.easeInOut)));
    _floatAnim = Tween<double>(begin: -6.0, end: 6.0)
        .animate(CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut));

    _ctrl.forward();

    Future.delayed(const Duration(milliseconds: 3200), () async {
      if (!mounted) return;

      // Esperar a que Firebase Auth restaure la sesión persistida.
      // En iOS release el primer arranque puede tardar más que en Android.
      User? usuarioActual = FirebaseAuth.instance.currentUser;

      if (usuarioActual == null) {
        try {
          usuarioActual = await FirebaseAuth.instance
              .authStateChanges()
              .first
              .timeout(const Duration(seconds: 15));
        } catch (e) {
          usuarioActual = null;
        }
      }

      if (!mounted) return;

      if (usuarioActual != null) {
        Navigator.of(context).pushReplacement(PageRouteBuilder(
          pageBuilder: (_, __, ___) => const MainShell(),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 700),
        ));
        return;
      }
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        pageBuilder: (_, __, ___) => const LangSelectScreen(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 700),
      ));
    });
  }

  @override
  void dispose() { _ctrl.dispose(); _floatCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: const Color(0xFF060A04),
      body: Stack(children: [

        // CAPA 1: Foto full-screen protagonista
        Positioned.fill(
          child: Image.asset(
            'assets/images/splash_bg.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0D2010), Color(0xFF060A04)]))))),

        // CAPA 2: Overlay cinematografico 5 zonas
        Positioned.fill(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.25, 0.50, 0.72, 1.0],
                colors: [
                  Color(0xBB000000),
                  Color(0x33000000),
                  Color(0x66000000),
                  Color(0xCC060A04),
                  Color(0xFF060A04),
                ])))),

        // CAPA 3: Resplandor radial verde
        Positioned(
          bottom: size.height * 0.25,
          left: size.width / 2 - 140,
          child: Container(
            width: 280, height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                RDSColor.green.withOpacity(0.12),
                Colors.transparent,
              ])))),

        // CAPA 4: Contenido anclado al fondo
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: FadeTransition(
            opacity: _fadeAnim,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 32, 52),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  // Logo con glow flotante
                  AnimatedBuilder(
                    animation: _floatAnim,
                    builder: (_, __) => Transform.translate(
                      offset: Offset(0, _floatAnim.value),
                      child: Container(
                        width: 100, height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: RDSColor.green.withOpacity(0.5),
                              blurRadius: 48, spreadRadius: 6),
                            BoxShadow(color: RDSColor.gold.withOpacity(0.2),
                              blurRadius: 24),
                            BoxShadow(color: Colors.black.withOpacity(0.5),
                              blurRadius: 12, offset: const Offset(0, 6)),
                          ]),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(100),
                          child: Image.asset(
                            'assets/images/logo_splash.png',
                            width: 100, height: 100, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: RDSColor.green.withOpacity(0.15)),
                              child: const Center(
                                child: Icon(Icons.explore_rounded,
                                  color: RDSColor.green, size: 44)))))))),

                  const SizedBox(height: 20),

                  // Titulo RUTERO gradiente dorado
                  ShaderMask(
                    shaderCallback: (b) => const LinearGradient(
                      colors: [Color(0xFFD4AF7A), Color(0xFFF5E4A0),
                               Color(0xFFE8C96B), Color(0xFFD4AF7A)],
                      stops: [0.0, 0.35, 0.65, 1.0],
                    ).createShader(b),
                    child: const Text('RUTERO',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'PlayfairDisplay',
                        fontSize: 48, fontWeight: FontWeight.w900,
                        color: Colors.white, letterSpacing: 5, height: 1.0))),

                  const SizedBox(height: 4),

                  // MEDELLIN separador
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(width: 28, height: 1,
                      decoration: BoxDecoration(gradient: LinearGradient(
                        colors: [Colors.transparent, RDSColor.gold.withOpacity(0.5)]))),
                    const SizedBox(width: 10),
                    const Text('MEDELLÍN',
                      style: TextStyle(
                        fontFamily: 'SpaceGrotesk',
                        fontSize: 10, fontWeight: FontWeight.w600,
                        color: Color(0xFF8BA878), letterSpacing: 6)),
                    const SizedBox(width: 10),
                    Container(width: 28, height: 1,
                      decoration: BoxDecoration(gradient: LinearGradient(
                        colors: [RDSColor.gold.withOpacity(0.5), Colors.transparent]))),
                  ]),

                  const SizedBox(height: 18),

                  // Tagline
                  Text(tTaglineSplash,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter', fontSize: 11,
                      color: const Color(0xFFD4AF7A).withOpacity(0.8),
                      fontStyle: FontStyle.italic,
                      letterSpacing: 0.3, height: 1.4)),

                  const SizedBox(height: 32),

                  // Barra de progreso
                  AnimatedBuilder(
                    animation: _progressAnim,
                    builder: (_, __) => SizedBox(
                      width: 120,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(1),
                        child: LinearProgressIndicator(
                          value: _progressAnim.value,
                          backgroundColor: Colors.white.withOpacity(0.07),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Color.lerp(RDSColor.green, RDSColor.gold,
                              _progressAnim.value) ?? RDSColor.green),
                          minHeight: 2)))),

                  const SizedBox(height: 20),

                  // Badge Creame
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.account_balance_rounded,
                      size: 9, color: Color(0xFF6A8AAA)),
                    const SizedBox(width: 5),
                    const Text('Créame · Alcaldía de Medellín',
                      style: TextStyle(
                        color: Color(0xFF6A8AAA),
                        fontSize: 8, letterSpacing: 0.5)),
                  ]),


                ])))),
      ]),
    );
  }
}
// MisPremiosScreen → extraída a lib/features/profile/mis_premios_screen.dart

// ── _InfoPill — chip de metadatos de ruta (tiempo, sitios, dificultad) ──────
class _InfoPill extends StatelessWidget {
  final String icon, text;
  const _InfoPill({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
    child: Text('$icon $text', style: const TextStyle(color: RDSColor.textMuted, fontSize: 10)));
}

// ─────────────────────────────────────────
//  COMPRA SCREEN — Pantalla de compra de ruta
// ─────────────────────────────────────────
class CompraScreen extends StatefulWidget {
  final Map<String, dynamic> ruta;
  const CompraScreen({super.key, required this.ruta});
  @override
  State<CompraScreen> createState() => _CompraScreenState();
}

class _CompraScreenState extends State<CompraScreen> {
  String _metodoPago = 'nequi';
  bool _procesando = false;

  // ── Genera firma de integridad para Wompi ──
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
      // Generar referencia única: RUT-{uid}-{timestamp}
      final uid = AuthService.currentUser?.uid ?? 'anonimo';
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final nombreRuta = widget.ruta['nombre']?.toString()
        .replaceAll(' ', '_').toUpperCase() ?? 'RUTA';
      final referencia = 'RUT-${nombreRuta.substring(0, nombreRuta.length.clamp(0, 8))}-$timestamp';

      // Precio en centavos COP — los precios están en COP formato '\$21.900'
      // Limpiar: '\$21.900' → '21900' → 21900 → × 100 = 2190000 centavos
      final precioRaw = widget.ruta['precio'];
      final precioStr = precioRaw?.toString()
          .replaceAll('\$', '').replaceAll(',', '').replaceAll('.', '')
          .trim() ?? '10000';
      final precioCOP = precioRaw is num
          ? precioRaw.toDouble()
          : double.tryParse(precioStr) ?? 10000.0;
      final montoEnCentavos = (precioCOP * 100).toInt();
      const moneda = 'COP';

      // Firma de integridad
      final firma = _generarFirmaWompi(
        referencia: referencia,
        montoEnCentavos: montoEnCentavos,
        moneda: moneda,
      );

      // URL del checkout Wompi
      final urlWompi = Uri.https('checkout.wompi.co', '/p/', {
        'public-key':         kWompiPublicKey,
        'currency':           moneda,
        'amount-in-cents':    montoEnCentavos.toString(),
        'reference':          referencia,
        'signature:integrity': firma,
        'redirect-url':       kWompiRedirectUrl,
      });

      // Guardar intención de pago en Firestore ANTES de abrir Wompi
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

      // DEBUG — ver URL exacta en consola antes de abrir
      // Wompi params generados — omitidos del log por seguridad

      // Abrir checkout Wompi en navegador del dispositivo
      if (await canLaunchUrl(urlWompi)) {
        await launchUrl(urlWompi, mode: LaunchMode.externalApplication);
        // Mostrar diálogo de espera — el turista vuelve tras pagar
        if (mounted) _mostrarEsperandoPago(referencia);
      } else {
        throw Exception('No se pudo abrir Wompi');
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

  // Diálogo que aparece mientras el turista paga en Wompi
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
            const Text('PAGO EN PROCESO',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900,
                color: RDSColor.gold, letterSpacing: 2)),
            const SizedBox(height: 8),
            Text(t('Completa el pago en el navegador y regresa aquí.',
                   'Complete the payment in the browser and return here.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: RDSColor.textMuted, fontSize: 13)),
            const SizedBox(height: 20),
            // Botón: ya pagué
            GestureDetector(
              onTap: () async {
                Navigator.pop(context); // cerrar diálogo espera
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
            // Botón: cancelar
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Text(t('Cancelar', 'Cancel'),
                style: const TextStyle(color: RDSColor.textMuted, fontSize: 13))),
          ]))));
  }

  // Verificar en Firestore si el pago fue confirmado por Wompi
  Future<void> _verificarPago(String referencia) async {
    setState(() => _procesando = true);
    try {
      // Consultar estado del pago en Firestore
      final doc = await FirebaseFirestore.instance
        .collection('pagos_pendientes')
        .doc(referencia)
        .get();

      final estado = doc.data()?['estado'] ?? 'pendiente';

      if (estado == 'aprobado') {
        // Registrar ruta como comprada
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
        // Pago aún pendiente — sandbox puede tardar
        setState(() => _procesando = false);
        if (mounted) {
          showRDSDialog(
            context: context,
            title: t('Pago pendiente', 'Payment pending'),
            message: t(
              'Tu pago está siendo procesado. Si ya pagaste, espera unos minutos y vuelve a intentar.',
              'Your payment is being processed. If you already paid, wait a few minutes and try again.'),
            actions: [
              _RDSDialogAction(
                label: t('Entendido', 'Got it'),
                onTap: () => Navigator.pop(context)),
              _RDSDialogAction(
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
        // Header con imagen de la ruta
        Builder(builder: (_) {
          final String? imgPath = widget.ruta['imagen']?.toString();
          return Container(height: 200,
            child: Stack(children: [
              // Fondo: imagen si existe, sino gradiente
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
              // Overlay oscuro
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
            // Info de la ruta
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
                    if (tiempo.isNotEmpty) _InfoPill(icon: '⏱', text: tiempo?.toString() ?? ''),
                    const SizedBox(width: 6),
                    _InfoPill(icon: '💪', text: tDificultad(dificultad?.toString() ?? '')),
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

            // Precio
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
              style: TextStyle(color: RDSColor.textMuted, fontSize: 11, letterSpacing: 2)),
            const SizedBox(height: 10),
            ...[
              {'id': 'nequi', 'emoji': '📱', 'nombre': 'Nequi', 'sub': 'Pago inmediato desde tu app'},
              {'id': 'daviplata', 'emoji': '💜', 'nombre': 'Daviplata', 'sub': 'Rápido y seguro'},
              {'id': 'pse', 'emoji': '🏦', 'nombre': 'PSE', 'sub': 'Débito bancario en línea'},
              {'id': 'tarjeta', 'emoji': '💳', 'nombre': 'Tarjeta débito/crédito', 'sub': 'Visa, Mastercard, Amex'},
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

            // Nota sandbox — solo visible en modo pruebas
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

            // Botón pagar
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
              style: TextStyle(color: RDSColor.textMuted, fontSize: 11))),
            const SizedBox(height: 40),
          ]),
        )),
      ]),
    );
  }
}

// Dialog de compra exitosa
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
          GoldButton(label: '🗺️  INICIAR RUTA AHORA',
            onTap: () {
              Navigator.of(context).pop(); // cierra dialog
              Navigator.of(context).pop(); // cierra CompraScreen
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => RouteDetailScreen(ruta: ruta)));
            }),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () { Navigator.of(context).pop(); Navigator.of(context).pop(); },
            child: Text(tHacerDespues, style: const TextStyle(color: RDSColor.textMuted, fontSize: 12))),
        ])));
  }
}

// ─────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════
//  AUTH SCREENS
//  Extraídas a lib/features/auth/auth_screens.dart — Fase 8 (5-dic-2026)
// ═══════════════════════════════════════════════════════════════
// LoginScreen, _LoginScreenState, RegisterScreen, _RegisterScreenState,
// _InputField, _WelcomeStatChip, mostrarBottomSheetConversion
// → ver lib/features/auth/auth_screens.dart
//  LANG SELECT SCREEN — Selección de idioma
// ─────────────────────────────────────────
class LangSelectScreen extends StatefulWidget {
  const LangSelectScreen({super.key});
  @override
  State<LangSelectScreen> createState() => _LangSelectScreenState();
}

class _LangSelectScreenState extends State<LangSelectScreen> {
  // Pre-selecciona el idioma ya detectado en main() según el país del dispositivo
  String _selected = kLang;

  void _continuar() {
    setLang(_selected);
    final visto = _checkOnboardingVisto();
    // FIX 30/06/2026: se elimina BetaWelcomeScreen del flujo — va directo a login.
    // Causaba bug de botón tapado por barra de navegación en Android 15 (3 botones).
    final destino = visto ? const LoginScreen() : const OnboardingScreen();
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, __, ___) => destino,
      transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 500),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060A04),
      body: Stack(children: [

        // ── Fondo: 2 fotos divididas verticalmente ──
        Positioned(top: 0, left: 0, right: 0,
          height: MediaQuery.of(context).size.height * 0.45,
          child: Row(children: [
            Expanded(child: Image.asset('assets/images/rutas/ruta_04_metrocable.jpg',
              fit: BoxFit.cover, cacheWidth: 400,
              errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0D200A)))),
            const SizedBox(width: 2),
            Expanded(child: Image.asset('assets/images/rutas/ruta_09_guatape.jpg',
              fit: BoxFit.cover, cacheWidth: 400,
              errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0A1510)))),
          ])),

        // ── Overlay cinematográfico ──
        Positioned.fill(child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              stops: [0.0, 0.20, 0.45, 0.65, 1.0],
              colors: [
                Color(0x55000000),
                Color(0x22000000),
                Color(0x88060A04),
                Color(0xEE060A04),
                Color(0xFF060A04),
              ])))),

        // ── Contenido anclado abajo ──
        Positioned(bottom: 0, left: 0, right: 0,
          child: SafeArea(top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [

                // Logo + título
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(width: 48, height: 48,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: RDSColor.green.withOpacity(0.4), blurRadius: 20)]),
                    child: ClipRRect(borderRadius: BorderRadius.circular(48),
                      child: Image.asset('assets/images/logo_splash.png', fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.explore_rounded,
                          color: RDSColor.green, size: 28)))),
                  const SizedBox(width: 12),
                  const Text('RUTERO MDE',
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontSize: 24, fontWeight: FontWeight.w900,
                      color: RDSColor.textPrimary, letterSpacing: 2)),
                ]),

                const SizedBox(height: 8),

                Text('Choose your language  ·  Elige tu idioma',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: RDSColor.textMuted.withOpacity(0.7),
                    letterSpacing: 0.3)),

                const SizedBox(height: 28),

                // Opción Español
                GestureDetector(
                  onTap: () => setState(() => _selected = 'es'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: _selected == 'es'
                        ? RDSColor.green.withOpacity(0.12)
                        : Colors.white.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _selected == 'es'
                          ? RDSColor.green.withOpacity(0.6)
                          : Colors.white.withOpacity(0.08),
                        width: _selected == 'es' ? 1.5 : 1),
                      boxShadow: _selected == 'es' ? [
                        BoxShadow(color: RDSColor.green.withOpacity(0.12),
                          blurRadius: 16, offset: const Offset(0, 4))
                      ] : []),
                    child: Row(children: [
                      const Text('🇨🇴', style: TextStyle(fontSize: 28)),
                      const SizedBox(width: 16),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Español',
                          style: TextStyle(fontFamily: 'SpaceGrotesk',
                            color: RDSColor.textPrimary, fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text('Continúa en español',
                          style: TextStyle(color: RDSColor.textMuted.withOpacity(0.7), fontSize: 11)),
                      ])),
                      if (_selected == 'es')
                        Container(width: 22, height: 22,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle, color: RDSColor.green),
                          child: const Center(child: Icon(
                            Icons.check_rounded, color: Colors.white, size: 14))),
                    ]))),

                // Opción English
                GestureDetector(
                  onTap: () => setState(() => _selected = 'en'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: _selected == 'en'
                        ? const Color(0xFF1565C0).withOpacity(0.12)
                        : Colors.white.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _selected == 'en'
                          ? const Color(0xFF4A90D9).withOpacity(0.6)
                          : Colors.white.withOpacity(0.08),
                        width: _selected == 'en' ? 1.5 : 1),
                      boxShadow: _selected == 'en' ? [
                        BoxShadow(color: const Color(0xFF4A90D9).withOpacity(0.12),
                          blurRadius: 16, offset: const Offset(0, 4))
                      ] : []),
                    child: Row(children: [
                      const Text('🇺🇸', style: TextStyle(fontSize: 28)),
                      const SizedBox(width: 16),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('English',
                          style: TextStyle(fontFamily: 'SpaceGrotesk',
                            color: RDSColor.textPrimary, fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text('Continue in English',
                          style: TextStyle(color: RDSColor.textMuted.withOpacity(0.7), fontSize: 11)),
                      ])),
                      if (_selected == 'en')
                        Container(width: 22, height: 22,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle, color: Color(0xFF4A90D9)),
                          child: const Center(child: Icon(
                            Icons.check_rounded, color: Colors.white, size: 14))),
                    ]))),

                const SizedBox(height: 28),

                // Botón continuar
                GestureDetector(
                  onTap: _continuar,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [RDSColor.green, RDSColor.green.withOpacity(0.75)]),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [BoxShadow(
                        color: RDSColor.green.withOpacity(0.35),
                        blurRadius: 24, offset: const Offset(0, 6))]),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(
                        _selected == 'es' ? 'CONTINUAR' : 'CONTINUE',
                        style: const TextStyle(
                          fontFamily: 'SpaceGrotesk',
                          color: Colors.white, fontSize: 15,
                          fontWeight: FontWeight.w900, letterSpacing: 1)),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded,
                        color: Colors.white, size: 18),
                    ]))),
              ])))),
      ])
    );
  }
}

// ─────────────────────────────────────────
//  ONBOARDING — Solo primera vez (persistente)
// ─────────────────────────────────────────
// Flag en memoria para la sesión actual
bool _onboardingVisto = false;

bool _checkOnboardingVisto() => _onboardingVisto;

void _marcarOnboardingVisto() { _onboardingVisto = true; }

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageCtrl = PageController();
  int _paginaActual = 0;

  // Animaciones
  late AnimationController _fadeCtrl;
  late AnimationController _pinCtrl;
  late AnimationController _scaleCtrl;
  late Animation<double> _fadeAnim;
  late Animation<double> _pinAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _pinCtrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _scaleCtrl= AnimationController(vsync: this, duration: const Duration(milliseconds: 400));

    _fadeAnim  = CurvedAnimation(parent: _fadeCtrl,  curve: Curves.easeIn);
    _pinAnim   = CurvedAnimation(parent: _pinCtrl,   curve: Curves.elasticOut);
    _scaleAnim = Tween<double>(begin: 0.8, end: 1.0)
        .animate(CurvedAnimation(parent: _scaleCtrl, curve: Curves.easeOut));

    _fadeCtrl.forward();
    _scaleCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _pinCtrl.dispose();
    _scaleCtrl.dispose();
    super.dispose();
  }

  void _siguiente() {
    if (_paginaActual < 3) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _irARegistro();
    }
  }

  void _irARegistro() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_visto', true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  void _onPageChanged(int idx) {
    setState(() => _paginaActual = idx);
    // Animar pin en pantalla 2
    if (idx == 1) {
      _pinCtrl.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool esUltima = _paginaActual == 3;
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Stack(children: [
        // ── Páginas ──────────────────────────────────────────────────────
        PageView(
          controller: _pageCtrl,
          onPageChanged: _onPageChanged,
          children: [
            const _Pagina1(),
            _Pagina2(pinAnim: _pinAnim),
            const _Pagina3(),
            _Pagina4(onRegistro: _irARegistro),
          ],
        ),

        // ── Indicadores de página ─────────────────────────────────────────
        Positioned(
          bottom: 110, left: 0, right: 0,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (int i = 0; i < 4; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: _paginaActual == i ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _paginaActual == i ? RDSColor.gold : Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(4))),
          ])),

        // ── Botón principal ─────────────────────────────────────────
        if (_paginaActual < 3)
          Positioned(
            bottom: 36, left: RDSSpace.xl, right: RDSSpace.xl,
            child: RDSButtonPrimary(
              label: t('Continuar', 'Continue'),
              onTap: _siguiente)),

        // ── Skip — compacto ─────────────────────────────────────────
        if (_paginaActual < 3)
          Positioned(
            top: MediaQuery.of(context).padding.top + RDSSpace.md,
            right: RDSSpace.lg,
            child: GestureDetector(
              onTap: _irARegistro,
              child: Text(t('Saltar', 'Skip'),
                style: RDSType.bodyMd.copyWith(
                  color: Colors.white.withOpacity(0.45))))),
      ]),
    );
  }
}

// ── Pantalla 1 — Vende la experiencia ────────────────────────────────────────
class _Pagina1 extends StatelessWidget {
  const _Pagina1();
  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      // Imagen de fondo cinematográfica
      Image.asset('assets/images/rutas/ruta_02b_republicano.jpg',
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0xFF1A0A2E), RDSColor.base])))),

      // Gradiente sobre imagen
      Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              RDSColor.base.withOpacity(0.4),
              RDSColor.base.withOpacity(0.9),
              RDSColor.base,
            ],
            stops: const [0.0, 0.4, 0.7, 1.0]))),

      // Contenido
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: RDSColor.gold.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: RDSColor.gold.withOpacity(0.4))),
              child: Text(t('MEDELLÍN · COLOMBIA', 'MEDELLÍN · COLOMBIA'),
                style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2.0, color: RDSColor.gold))),
            const SizedBox(height: 16),
            // Título
            Text(t('Medellín sin guía de turismo.', 'Medellín without a tour guide.'),
              style: RDSType3.displayXl.copyWith(
                color: Colors.white, height: 1.1, fontSize: 28)),
            const SizedBox(height: 16),
            // Descripción
            Text(
              t('Explorá la ciudad como local. Validá tus visitas y ganá premios reales.',
                'Explore the city like a local. Validate your visits and win real prizes.'),
              style: TextStyle(
                color: Colors.white.withOpacity(0.75),
                fontSize: 16, height: 1.5)),
            const SizedBox(height: 80),
          ])),
    ]);
  }
}

// ── Pantalla 2 — Cómo funciona ───────────────────────────────────────────────
class _Pagina2 extends StatelessWidget {
  final Animation<double> pinAnim;
  const _Pagina2({required this.pinAnim});

  @override
  Widget build(BuildContext context) {
    final pasos = [
      {'emoji': '🗺️', 'es': 'Elegí una ruta',     'en': 'Choose a route'},
      {'emoji': '📍', 'es': 'Llegá al lugar',      'en': 'Get to the spot'},
      {'emoji': '📸', 'es': 'Validá con GPS',       'en': 'Validate with GPS'},
      {'emoji': '🏆', 'es': 'Ganás puntos',         'en': 'Earn points'},
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 80),
          Text(t('Así de simple.', 'This simple.'),
              style: RDSType3.displayXl.copyWith(color: Colors.white, fontSize: 28)),
          const SizedBox(height: 8),
          Text(t('Explorá Medellín y conseguí recompensas reales.',
                 'Explore Medellín and get real rewards.'),
            style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 15)),
          const SizedBox(height: 48),
          ...pasos.asMap().entries.map((e) {
            final idx   = e.key;
            final paso  = e.value;
            final esPin = idx == 1;
            return Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(children: [
                // Ícono con animación en el paso 2
                AnimatedBuilder(
                  animation: pinAnim,
                  builder: (_, child) => Transform.scale(
                    scale: esPin ? pinAnim.value.clamp(0.0, 1.2) : 1.0,
                    child: child),
                  child: Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      color: esPin ? RDSColor.gold.withOpacity(0.15) : Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: esPin ? RDSColor.gold.withOpacity(0.5) : Colors.white.withOpacity(0.1))),
                    child: Center(child: Text(paso['emoji'] ?? '•',
                      style: const TextStyle(fontSize: 22))))),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(kLang == 'en' ? paso['en']! : paso['es']!,
                    style: TextStyle(
                      color: esPin ? Colors.white : Colors.white.withOpacity(0.8),
                      fontSize: esPin ? 18 : 16,
                      fontWeight: esPin ? FontWeight.w800 : FontWeight.w500))),
                if (esPin)
                  AnimatedBuilder(
                    animation: pinAnim,
                    builder: (_, __) => Opacity(
                      opacity: pinAnim.value.clamp(0.0, 1.0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: RDSColor.green.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: RDSColor.green.withOpacity(0.4))),
                        child: Text(t('✓ Validado', '✓ Validated'),
                          style: const TextStyle(
                            color: RDSColor.green, fontSize: 11,
                            fontWeight: FontWeight.w700))))),
              ]));
          }),
          const SizedBox(height: 60),
        ]));
  }
}

// ── Pantalla 3 — Recompensas ─────────────────────────────────────────────────
class _Pagina3 extends StatelessWidget {
  const _Pagina3();
  @override
  Widget build(BuildContext context) {
    final insignias = [
      'assets/images/insignias/insignia_feria_clasica.png',
      'assets/images/insignias/insignia_huellas_vivas.png',
      'assets/images/insignias/insignia_paladar_paisa.png',
      'assets/images/insignias/insignia_explorador_45.png',
      'assets/images/insignias/insignia_noctambulo_paisa.png',
      'assets/images/insignias/insignia_conquistador_piedra.png',
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 80),
          Text(t('Explorá. Ganá. Disfrutá.', 'Explore. Earn. Enjoy.'),
              style: RDSType3.displayXl.copyWith(color: Colors.white, fontSize: 28)),
          const SizedBox(height: 8),
          Text(
            t('Insignias, descuentos y experiencias exclusivas te esperan.',
              'Badges, discounts and exclusive experiences await you.'),
            style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 15)),
          const SizedBox(height: 36),
          // Grid de insignias — fondo transparente para no mostrar puntas blancas
          GridView.count(
            crossAxisCount: 3, shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 16, crossAxisSpacing: 16,
            children: insignias.map((path) => Image.asset(path,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                const Icon(Icons.emoji_events, color: RDSColor.gold, size: 32))).toList()),
          const SizedBox(height: 28),
          // Beneficios
          Wrap(spacing: 8, runSpacing: 8, children: [
            _BeneficioChip(icon: RDSIcons.metricPoints, color: RDSColor.gold, label: t('Insignias', 'Badges')),
            _BeneficioChip(icon: Icons.local_offer_rounded, color: RDSColor.green, label: t('Descuentos', 'Discounts')),
            _BeneficioChip(icon: Icons.emoji_events_rounded, color: RDSColor.orchid, label: t('Ranking', 'Ranking')),
          ]),
          const SizedBox(height: 60),
        ]));
  }
}

class _BeneficioChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _BeneficioChip({required this.icon, required this.label,
    this.color = Colors.white});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: RDSSpace.md, vertical: RDSSpace.sm),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: RDSRadius.bFull,
      border: Border.all(color: color.withOpacity(0.2))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: color, size: 14),
      const SizedBox(width: RDSSpace.xs),
      Text(label, style: RDSType.labelSm.copyWith(color: color)),
    ]));
}

// ── Pantalla 4 — Registro ─────────────────────────────────────────────────────
class _Pagina4 extends StatelessWidget {
  final VoidCallback onRegistro;
  const _Pagina4({required this.onRegistro});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(28, MediaQuery.of(context).padding.top + 60, 28, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo
          Row(children: [
            Image.asset('assets/images/rutero_logo.png', height: 36,
              errorBuilder: (_, __, ___) => const Text('🌹',
                style: TextStyle(fontSize: 32))),
            const SizedBox(width: 10),
            const Text('Rutero MDE',
              style: TextStyle(color: Colors.white, fontSize: 18,
                fontWeight: FontWeight.w800, fontFamily: 'SpaceGrotesk')),
          ]),
          const Spacer(),
          Text(
            kLang == 'en' ? 'Your adventure\nstarts here.' : 'Tu aventura\nempieza aqui.',
            style: const TextStyle(
              color: Colors.white, fontSize: 38,
              fontWeight: FontWeight.w900, fontFamily: 'SpaceGrotesk',
              height: 1.05, letterSpacing: -0.5)),
          const SizedBox(height: 12),
          Text(t('Gratis · Sin spam · Cancelá cuando quieras.',
                 'Free · No spam · Cancel anytime.'),
            style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 14)),
          const SizedBox(height: 40),
          // Botón Google
          _AuthButton(
            icon: '',
            materialIcon: Icons.g_mobiledata_rounded,
            label: t('Continuar con Google', 'Continue with Google'),
            color: Colors.white,
            textColor: RDSColor.base,
            onTap: onRegistro,
          ),
          const SizedBox(height: 12),
          // Botón email
          _AuthButton(
            icon: '✉️',
            label: t('Continuar con email', 'Continue with email'),
            color: Colors.white.withOpacity(0.08),
            textColor: Colors.white,
            onTap: onRegistro,
            border: true,
          ),
          const SizedBox(height: 24),
          Center(
            child: GestureDetector(
              onTap: onRegistro,
              child: Text(t('¿Ya tenés cuenta? Iniciá sesión',
                           'Already have an account? Sign in'),
                style: TextStyle(
                  color: RDSColor.gold, fontSize: 13,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                  decorationColor: RDSColor.gold)))),
          const SizedBox(height: 60),
        ]));
  }
}

class _AuthButton extends StatelessWidget {
  final String icon, label;
  final Color color, textColor;
  final bool border;
  final VoidCallback onTap;
  final IconData? materialIcon;
  const _AuthButton({
    required this.icon, required this.label,
    required this.color, required this.textColor,
    required this.onTap, this.border = false, this.materialIcon});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        border: border ? Border.all(color: Colors.white.withOpacity(0.2)) : null),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (materialIcon != null)
          Icon(materialIcon, size: 20, color: textColor)
        else
          Text(icon, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(
          color: textColor, fontSize: 15,
          fontWeight: FontWeight.w700)),
      ])));
}

class _OnbTag extends StatelessWidget {
  final String label;
  final Color color;
  const _OnbTag({required this.label, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5))),
      child: Text(label, style: TextStyle(
        fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white,
        letterSpacing: 0.5)));
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  🌿 WELCOME SCREEN
//  Pantalla informativa de primera apertura — lanzamiento oficial
// ═══════════════════════════════════════════════════════════════════════════
class BetaWelcomeScreen extends StatefulWidget {
  const BetaWelcomeScreen({super.key});
  @override
  State<BetaWelcomeScreen> createState() => _BetaWelcomeScreenState();
}

class _BetaWelcomeScreenState extends State<BetaWelcomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  void _continuar() => Navigator.of(context).pushReplacement(
    PageRouteBuilder(
      pageBuilder: (_, __, ___) => const LoginScreen(),
      transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 600)));

  @override
  Widget build(BuildContext context) {
    // FIX 30/06/2026: en Android 15 con barra de navegación de 3 botones,
    // el sistema a veces fuerza modo edge-to-edge y MediaQuery no reporta
    // bien el inset inferior, dejando el botón "Empezar a explorar" tapado
    // y sin scroll disponible para alcanzarlo. Forzamos un padding inferior
    // mínimo adicional (24px + el inset real del sistema, con un piso de 32px)
    // para garantizar que SIEMPRE haya espacio scrolleable debajo del botón.
    final double insetInferior = MediaQuery.of(context).padding.bottom;
    final double paddingInferiorSeguro = (insetInferior < 32 ? 32 : insetInferior) + 24;

    return Scaffold(
    backgroundColor: RDSColor.overlay,
    body: FadeTransition(opacity: _fadeAnim, child: SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(28, 24, 28, paddingInferiorSeguro),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: RDSColor.gold.withOpacity(0.12), borderRadius: BorderRadius.circular(20),
              border: Border.all(color: RDSColor.gold.withOpacity(0.4))),
            child: Text(t('🌿 ACCESO GRATUITO · Lanzamiento oficial', '🌿 FREE ACCESS · Official launch'),
              style: TextStyle(color: RDSColor.gold, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1))),
          const SizedBox(height: 32),
          const Text('🌿', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 20),
          Text(t('Bienvenido a Rutero MDE', 'Welcome to Rutero MDE'),
            style: const TextStyle(color: RDSColor.textPrimary, fontSize: 26, fontWeight: FontWeight.w900),
            textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text(
            t('Explora Medellín con rutas GPS, gana insignias y desbloquea recompensas reales en negocios locales.',
              'Explore Medellín with GPS routes, earn badges and unlock real rewards at local businesses.'),
            style: const TextStyle(color: RDSColor.textMuted, fontSize: 14, height: 1.6),
            textAlign: TextAlign.center),
          const SizedBox(height: 32),
          _BetaChip(emoji: '🎁', texto: t('Todas las rutas disponibles de forma gratuita', 'All routes available for free')),
          const SizedBox(height: 10),
          _BetaChip(emoji: '📍', texto: t('GPS real en cada sitio del recorrido', 'Real GPS at every route stop')),
          const SizedBox(height: 10),
          _BetaChip(emoji: '💬', texto: t('Comparte tu opinión desde tu perfil', 'Share feedback from your profile')),
          const SizedBox(height: 10),
          _BetaChip(emoji: '🏅', texto: t('Colecciona insignias al completar rutas', 'Collect badges as you complete routes')),
          const SizedBox(height: 40),
          GestureDetector(
            onTap: _continuar,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [RDSColor.green, RDSColor.green.withOpacity(0.7)]),
                borderRadius: BorderRadius.circular(16)),
              child: Text(t('¡Empezar a explorar!', 'Start exploring!'),
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                textAlign: TextAlign.center))),
          const SizedBox(height: 16),
          // Badge Créame — Alcaldía de Medellín
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0A1628),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF1E3A5F), width: 1),
              boxShadow: [BoxShadow(
                color: const Color(0xFF1E3A5F).withOpacity(0.3),
                blurRadius: 12)]),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              // Escudo minimalista
              Container(width: 32, height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1565C0), Color(0xFF0D47A1)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                  boxShadow: [BoxShadow(
                    color: const Color(0xFF1565C0).withOpacity(0.4),
                    blurRadius: 8)]),
                child: const Center(child: Icon(Icons.account_balance_rounded, color: Colors.white, size: 16))),
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min, children: [
                const Text('Proyecto beneficiario',
                  style: TextStyle(
                    color: Color(0xFF90CAF9),
                    fontSize: 9, letterSpacing: 0.5)),
                const Text('Programa Créame',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11, fontWeight: FontWeight.w800,
                    letterSpacing: 0.3)),
                const Text('Alcaldía de Medellín · 2025',
                  style: TextStyle(
                    color: Color(0xFF90CAF9),
                    fontSize: 9, letterSpacing: 0.3)),
              ]),
            ])),
          ]),
        ),
      ),
    ),
  );
  }
}

class _BetaChip extends StatelessWidget {
  final String emoji;
  final String texto;
  const _BetaChip({required this.emoji, required this.texto});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: RDSColor.base, borderRadius: BorderRadius.circular(12),
      border: Border.all(color: RDSColor.green.withOpacity(0.2))),
    child: Row(children: [
      Text(emoji, style: const TextStyle(fontSize: 16)),
      const SizedBox(width: 10),
      Expanded(child: Text(texto, style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12, height: 1.4))),
    ]));
}


// ─────────────────────────────────────────────────────────────────────────
//  PANTALLA — Directorio de Emergencia
// ─────────────────────────────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════════════
//  🛎️ SERVICIOS PARA VIAJEROS
//  Directorio por categoría: Transporte, Guías, Belleza, Tecnología, etc.
//  Cards con WhatsApp directo, dirección y cómo llegar.
//  Datos desde Firestore (colección serviciosViajero) con fallback hardcodeado.
// ═══════════════════════════════════════════════════════════════════════════

// ── Categorías disponibles ───────────────────────────────────────────────
class _CatServicio {
  final String id;
  final String label;
  final String labelEN;
  final String emoji;
  final Color color;
  const _CatServicio({required this.id, required this.label, required this.labelEN, required this.emoji, required this.color});
}

const List<_CatServicio> kCategoriaServicio = [
  _CatServicio(id: 'Todos',            label: 'Todos',            labelEN: 'All',             emoji: '🛎️', color: RDSColor.gold),
  _CatServicio(id: 'Transporte',       label: 'Transporte',       labelEN: 'Transport',       emoji: '🚗', color: Color(0xFF1565C0)),
  _CatServicio(id: 'Guías',            label: 'Guías',            labelEN: 'Guides',          emoji: '🧭', color: Color(0xFF1B6B3A)),
  _CatServicio(id: 'Hospedaje',        label: 'Hospedaje',        labelEN: 'Lodging',         emoji: '🏨', color: Color(0xFF6A1B9A)),
  _CatServicio(id: 'Gastronomía',      label: 'Gastronomía',      labelEN: 'Food',            emoji: '🍽️', color: Color(0xFFE65100)),
  _CatServicio(id: 'Experiencias',     label: 'Experiencias',     labelEN: 'Experiences',     emoji: '🎯', color: Color(0xFF00695C)),
  _CatServicio(id: 'Salud y Bienestar',label: 'Salud',            labelEN: 'Wellness',        emoji: '🧘', color: Color(0xFF2E7D32)),
  _CatServicio(id: 'Belleza',          label: 'Belleza',          labelEN: 'Beauty',          emoji: '💅', color: Color(0xFFAD1457)),
  _CatServicio(id: 'Tecnología',       label: 'Tecnología',       labelEN: 'Tech',            emoji: '🔧', color: Color(0xFF0D47A1)),
  _CatServicio(id: 'Comercio',         label: 'Comercio',         labelEN: 'Commerce',        emoji: '🛍️', color: Color(0xFF4527A0)),
  _CatServicio(id: 'Otro',             label: 'Otro',             labelEN: 'Other',           emoji: '✨', color: Color(0xFF37474F)),
];

// ── Modelo hardcodeado (fallback) ────────────────────────────────────────
class _ServicioViajero {
  final String nombre;
  final String empresa;
  final String categoria;       // id de _CatServicio
  final String especialidad;    // describí tu categoría (formulario paso 1)
  final String descripcion;
  final String descripcionEN;
  final String whatsapp;
  final String email;
  final String urlExterna;
  final String emoji;
  final String? logoAsset;
  final String idiomas;
  final String idiomasEN;
  final String direccion;
  final String zona;            // barrio / zona
  final String modalidad;       // presencial / domicilio / ambas
  final String horario;
  final String precio;          // precio base o rango (ej: "COP 80.000/hora")
  final String ofertaRutero;    // oferta exclusiva para viajeros Rutero MDE
  final String comoLlegar;
  final String comoLlegarEN;
  final String mapsQuery;
  final Color color;
  const _ServicioViajero({
    required this.nombre, required this.empresa,
    required this.categoria,
    this.especialidad = '',
    required this.descripcion, required this.descripcionEN,
    this.whatsapp = '', this.email = '', this.urlExterna = '',
    required this.emoji, this.logoAsset,
    this.idiomas = '', this.idiomasEN = '',
    this.direccion = '', this.zona = '', this.modalidad = '',
    this.horario = '', this.precio = '', this.ofertaRutero = '',
    this.comoLlegar = '', this.comoLlegarEN = '',
    this.mapsQuery = '',
    required this.color,
  });
}

final List<_ServicioViajero> kServiciosViajero = [
  _ServicioViajero(
    nombre: 'Sebastián Lopera', empresa: 'Iguideu',
    categoria: 'Guías',
    especialidad: 'Intérprete y guía turístico bilingüe',
    descripcion: 'Intérprete inglés ↔ español. Disponible para tours, reuniones de negocios, trámites y acompañamiento personalizado en Medellín.',
    descripcionEN: 'English ↔ Spanish interpreter. Available for tours, business meetings, procedures and personalized assistance in Medellín.',
    whatsapp: '+573003760845',
    emoji: '🗣️', logoAsset: 'assets/images/servicios/logo_iguideu.png',
    idiomas: '🇬🇧 Inglés · 🇨🇴 Español', idiomasEN: '🇬🇧 English · 🇨🇴 Spanish',
    modalidad: 'Ambas modalidades',
    horario: 'Lun–Sáb 8:00 am – 8:00 pm',
    precio: 'Desde COP 120.000/hora',
    ofertaRutero: '10% descuento en tu primer tour al mostrar Rutero MDE',
    color: Color(0xFF1B6B3A)),
  _ServicioViajero(
    nombre: 'MedeGuide', empresa: 'MedeGuide',
    categoria: 'Guías',
    especialidad: 'Guía turístico francófono',
    descripcion: 'Intérprete y guía turístico para turistas francófonos. Recorridos por Medellín, comunas, alrededores y experiencias auténticas.',
    descripcionEN: 'Interpreter and tour guide for French-speaking tourists. Tours through Medellín, comunas, surroundings and authentic experiences.',
    whatsapp: '+573115908072',
    emoji: '🧭', logoAsset: 'assets/images/servicios/logo_medeguide.png',
    idiomas: '🇫🇷 Francés · 🇨🇴 Español', idiomasEN: '🇫🇷 French · 🇨🇴 Spanish',
    modalidad: 'Ambas modalidades',
    horario: 'Lun–Dom 8:00 am – 7:00 pm',
    precio: 'Desde COP 150.000/tour',
    ofertaRutero: 'Tour de bienvenida a Medellín con descuento especial para viajeros Rutero',
    color: Color(0xFF1565C0)),
  _ServicioViajero(
    nombre: 'Mobiplab', empresa: 'Mobiplab',
    categoria: 'Tecnología',
    especialidad: 'Reparación de iPhone y Android',
    descripcion: 'Reparación de celulares iPhone en el centro de Medellín. Especialistas en pantallas, batería y diagnóstico rápido.',
    descripcionEN: 'iPhone repair in downtown Medellín. Screen, battery and fast diagnosis.',
    whatsapp: '+573001852758',
    emoji: '🔧', logoAsset: 'assets/images/servicios/Mobiplab.jpg',
    idiomas: '🇨🇴 Español', idiomasEN: '🇨🇴 Spanish',
    direccion: 'Calle 50 N° 55-50, piso 2, Centro, Medellín',
    zona: 'Centro, Medellín',
    modalidad: 'Solo presencial',
    horario: 'Lun–Sáb 9:00 am – 6:00 pm',
    precio: 'Diagnóstico gratis · Pantalla desde COP 180.000',
    ofertaRutero: 'Diagnóstico gratuito + 10% descuento en reparación al mostrar Rutero MDE',
    comoLlegar: 'Metro línea A, estación Parque Berrío. Camina 3 min hacia el norte por la Calle 50.',
    comoLlegarEN: 'Metro line A, Parque Berrío station. Walk 3 min north along Calle 50.',
    mapsQuery: 'Calle 50 55-50 Medellín',
    color: Color(0xFF0D47A1)),
  _ServicioViajero(
    nombre: 'Whoosh Colombia', empresa: 'Whoosh',
    categoria: 'Transporte',
    especialidad: 'Patinetas eléctricas compartidas',
    descripcion: 'Patinetas eléctricas compartidas en Medellín. Más de 1.000 patinetas en zonas planas. Perfectas para recorrer rutas de Rutero MDE. Buscá el punto P más cercano en la app.',
    descripcionEN: 'Shared electric scooters in Medellín. Over 1,000 scooters in flat areas. Perfect for Rutero MDE routes. Find the nearest P point in the app.',
    urlExterna: 'https://whoosh.bike/es_la',
    emoji: '🛴', logoAsset: 'assets/images/servicios/whoosh_logo_amarillo.png',
    idiomas: '🇨🇴 Español · 🇬🇧 English', idiomasEN: '🇨🇴 Spanish · 🇬🇧 English',
    modalidad: 'Solo presencial',
    horario: 'Disponible 24/7 — depende disponibilidad de patinetas en la zona',
    precio: 'Desde COP 2.000 por minuto',
    ofertaRutero: 'Primeros 10 minutos gratis al registrarse con código RUTERO',
    color: Color(0xFFFFD000)),
];

// ─────────────────────────────────────────
//  SERVICIOS SCREEN — Extraído a features/servicios/servicios_screen.dart (Fase 7d)
// ─────────────────────────────────────────
// ServiciosScreen, _ServiciosScreenState → ver lib/features/servicios/servicios_screen.dart



// PlannerScreen → lib/features/planner/planner_screen.dart (Fase 9, 5-dic-2026)

// WelcomeScreen, _WelcomeScreenState
// → lib/features/welcome/welcome_screen.dart (Fase 10, 5-dic-2026)

// ─────────────────────────────────────────
//  HOME SCREEN — Extraído a features/home/home_screen.dart (Fase 7d)
// ─────────────────────────────────────────
// HomeScreen, HomeBody, _HomeBodyState, _BannerPanoramico,
// _BannerAliados, _HotelBanner → ver lib/features/home/home_screen.dart

// ─────────────────────────────────────────
//  ROUTE DETAIL SCREEN — Extraído a features/rutas/route_detail_screen.dart (Fase 7d)
// ─────────────────────────────────────────
// RouteDetailScreen, _RouteDetailScreenState → ver lib/features/rutas/route_detail_screen.dart

// ═══════════════════════════════════════════════════════════════
//  WIDGETS DE GAMIFICACIÓN
//  Extraídos a lib/features/home/gamification_cards.dart — Fase 8 (5-dic-2026)
// ═══════════════════════════════════════════════════════════════
// CuriosidadCard, RetoCard, TriviaCard, TipSensorialCard, MisionEpicaCard
// → ver lib/features/home/gamification_cards.dart
//  CAMERA SCREEN / REWARD SCREEN
//  Extraídas a lib/features/rutas/camera_screen.dart — Fase 8 (5-dic-2026)
// ═══════════════════════════════════════════════════════════════
// CameraScreen, _CameraScreenState, RewardScreen, _RewardScreenState,
// _RewardStat, _ConfettiParticle, _ConfettiPainter → ver camera_screen.dart


// ─────────────────────────────────────────
//  PERFIL DE USUARIO — Extraído a features/profile/profile_screen.dart (Fase 11)
// ─────────────────────────────────────────
// ProfileScreen, AchievementsScreen, _InsigniaCell, _InsigniaDetalleSheet
// → ver lib/features/profile/profile_screen.dart


// ─────────────────────────────────────────
//  AVATAR RUTERO — TIPS POR SITIO
// ─────────────────────────────────────────

// ── Widget heredado para pasar cambiarIdioma a toda la app ──
// i18n: usar langNotifier (ValueNotifier)

// ═══════════════════════════════════════════════════════════════
//  SISTEMA DE GAMIFICACIÓN — movido a lib/core/constants.dart
//  (Fase 8, 5-dic-2026)
// ═══════════════════════════════════════════════════════════════
// kCuriosidadesPorSitio, kRetosPorSitio, kTriviasPorSitio,
// kTipsSensorialesPorSitio, kMisionesPorRuta → ver constants.dart


// Tips por ruta (al abrir la ruta)



//  TIPS DEL AVATAR POR SITIO
// ─────────────────────────────────────────

// Tips genéricos por zona cuando no hay tip específico

// ── Fase 12 (5-dic-2026) ──────────────────────────────────────────────────────
// Bloque MapScreen (3155→8054) extraído a lib/features/map/map_screen.dart
// kTipsZona, kRuteroMapStyle, MapScreen, _MapScreenState, _FabOpcion,
// _AvatarRutero, _AvatarRuteroState, _BubbleTailPainter,
// MisFotosScreen, _MisFotosScreenState, _PremioCard, _PremioCardState,
// _AliadoRutaCard, _WelcomeChip, _HeaderChip, _FiltroChip,
// _FeriaCountdownWidget, _FeriaCountdownWidgetState, _CountBox, _Sep,
// _ComoLlegarCard, _AntesDeSalirCard, _ConsejosCard, _ConsejosCardState,
// _RuteroAppBar, _MetaChip, _TransporteAliadoCard, _TransporteAliadoCardState,
// _MuseoEscobarCard, _MuseoEscobarCardState, _PasoHopOn, _SiteItem,
// _RDSMetricChip, _CardCodigoAliado, _MapStat, _ProfileStat, _BadgeChip,
// _SwitchTile, _ProfileMenuItem, _LogroCard, _LogroStat, _CamBtn,
// _BottomNav, _NavItem

// ═══════════════════════════════════════════════════════════════════════════════
//  FERIA DE LAS FLORES — PANTALLA PRINCIPAL
// ═══════════════════════════════════════════════════════════════════════════════

