// ════════════════════════════════════════════════════════════════════════════
//  RUTERO MDE — MainShell: shell principal de navegación con Bottom Nav
//  © 2025-2026 Paul Fernando López Prieto — Todos los derechos reservados
//
//  Extraído de main.dart — Fase 12b (5-dic-2026)
//  Clases incluidas:
//    MainShell, _MainShellState
//    _AudioFloatingButton, _AudioFloatingButtonState
//    _SOSFloatingButton
//    _MenuOpcion
//    _RDSFab
//    _RDSMenuOpcion
//
//  FIX Fase 14 (6-dic-2026): import LangSelectScreen desde lang_select_screen.dart
//    (antes importaba de auth_screens.dart donde no existe).
//  FIX build-40 (6-dic-2026):
//    - Eliminado StreamBuilder(authStateChanges) del body — era inútil
//      (authSnap nunca se usaba) y causaba reconstrucción de Navigators
//      con GlobalKey en cada cambio de auth, destruyendo el estado de nav.
//    - Agregado listener de authStateChanges en initState para redirigir
//      a LangSelectScreen cuando el usuario hace sign-out / cambia cuenta.
//      Esto elimina el subrayado amarillo y el texto corrompido al cambiar
//      de sesión (iCloud ↔ Gmail).
// ════════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants.dart'; // incluye kLoginScreenFactory (Fase 14)
import '../../design_system_rutero.dart';
import '../../services/rutas_service.dart';
import '../auth/lang_select_screen.dart' show LangSelectScreen;
import '../feria/feria_screen.dart' show FeriaScreen;
import '../home/colaboradores_screen.dart' show EmergenciaScreen, SOSConfigScreen;
import '../home/home_screen.dart' show HomeBody;
import '../map/map_screen.dart' show MapScreen, BottomNav;
import '../profile/profile_screen.dart' show AchievementsScreen, ProfileScreen;
import '../rutas/route_detail_screen.dart' show RouteDetailScreen;

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentTab = 0;
  final List<GlobalKey<NavigatorState>> _navKeys = [
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
  ];

  // FIX build-40: listener de auth para detectar sign-out
  StreamSubscription<User?>? _authSub;

  void _onTabNotifier() {
    if (mounted) setState(() => _currentTab = tabNotifier.value);
  }

  @override
  void initState() {
    super.initState();
    // Audio con try/catch — en iPadOS puede fallar sin crashear la app
    try { AudioManager().iniciarMusicaPrincipal(); } catch (e) {
      debugPrint('⚠️ AudioManager init error: $e');
    }
    tabNotifier.addListener(_onTabNotifier);
    Future.delayed(const Duration(seconds: 3), () {
      try { NotificationManager().bienvenidaDeVuelta(); } catch (_) {}
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try { _restaurarRutaActiva(); } catch (e) {
        debugPrint('⚠️ postFrameCallback error: $e');
      }
    });

    // FIX build-40: escuchar cambios de auth para redirigir al sign-out
    // Se usa skip(1) para ignorar el estado inicial (usuario ya autenticado
    // cuando llega aquí). Solo reacciona a cambios posteriores.
    _authSub = FirebaseAuth.instance.authStateChanges().skip(1).listen((user) {
      if (!mounted) return;
      if (user == null) {
        // Usuario hizo sign-out o cambió de cuenta — redirigir a LangSelectScreen.
        // FIX Fase 14: LangSelectScreen requiere onContinuar (no importa auth_screens
        // directamente para evitar ciclo circular). Al hacer sign-out, el onboarding
        // ya fue visto, así que onContinuar navega directo a LoginScreen via factory.
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => LangSelectScreen(
              onContinuar: (ctx) {
                Navigator.of(ctx, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute(
                      builder: (_) => kLoginScreenFactory!()),
                  (_) => false,
                );
              },
            ),
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
            transitionDuration: const Duration(milliseconds: 500),
          ),
          (_) => false,
        );
      }
    });
  }

  /// Si hay una ruta activa guardada, navega automáticamente a ella
  /// con el progreso restaurado. El usuario puede salir si no quiere continuarla.
  void _restaurarRutaActiva() {
    try {
      final nombreRuta = SesionManager().rutaActivaNombre;
      if (nombreRuta == null || nombreRuta.isEmpty) return;

      final ruta = RutasService().rutas.firstWhere(
        (r) => r['nombre'] == nombreRuta,
        orElse: () => <String, dynamic>{});
      if (ruta.isEmpty) {
        SesionManager().limpiarRutaActiva();
        return;
      }

      final totalSitios = (ruta['sitiosList'] as List?)?.length ?? 0;
      final progreso = SesionManager().ultimoSitioIndex ?? 0;

      if (progreso <= 0 || progreso >= totalSitios) {
        SesionManager().limpiarRutaActiva();
        return;
      }

      // Mostrar diálogo de confirmación — no navegar silenciosamente
      final ctx = kNavKey.currentContext;
      if (ctx == null) return;

      Future.delayed(const Duration(milliseconds: 400), () {
        if (!mounted) return;
        final c = ruta;
        final nombreDisplay = c['nombre']?.toString() ?? nombreRuta;
        final sitiosList = c['sitiosList'] as List?;
        final sitioNombre = (sitiosList != null && progreso < sitiosList.length)
          ? ((sitiosList[progreso] as Map?)?['nombre']?.toString() ?? '')
          : '';
        showModalBottomSheet(
          context: ctx,
          backgroundColor: RDSColor.card,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(RDSRadius.xl))),
          builder: (_) => Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // Handle
              Container(width: 36, height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: RDSColor.borderSubtle,
                  borderRadius: BorderRadius.circular(2))),
              const Text('🧭', style: TextStyle(fontSize: 36)),
              const SizedBox(height: 12),
              Text(t('¿Continuar ruta?', 'Continue route?'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800,
                  color: RDSColor.textPrimary)),
              const SizedBox(height: 8),
              Text(nombreDisplay,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                  color: RDSColor.gold)),
              if (sitioNombre.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(t('Próximo: $sitioNombre', 'Next: $sitioNombre'),
                  textAlign: TextAlign.center,
                  style: RDSType.bodyMd),
              ],
              const SizedBox(height: 20),
              Row(children: [
                // No, empezar de nuevo
                Expanded(child: GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    SesionManager().limpiarRutaActiva();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: RDSColor.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: RDSColor.borderSubtle)),
                    child: Text(t('No, gracias', 'No thanks'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                        color: RDSColor.textMuted))))),
                const SizedBox(width: 12),
                // Sí, continuar
                Expanded(child: GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    _navKeys[0].currentState?.push(
                      MaterialPageRoute(builder: (_) => RouteDetailScreen(
                        ruta: ruta,
                        progresoInicial: progreso,
                      )),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: RDSColor.green,
                      borderRadius: BorderRadius.circular(14)),
                    child: Text(t('Sí, continuar', 'Continue'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
                        color: Colors.black))))),
              ]),
            ])));
      });
    } catch (e) {
      debugPrint('⚠️ _restaurarRutaActiva error: $e');
      try { SesionManager().limpiarRutaActiva(); } catch (_) {}
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();           // FIX build-40: cancelar listener de auth
    tabNotifier.removeListener(_onTabNotifier);
    AudioManager().dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    final canPop = _navKeys[_currentTab].currentState?.canPop() ?? false;
    if (canPop) {
      _navKeys[_currentTab].currentState?.pop();
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    // FIX build-40: eliminado StreamBuilder(authStateChanges) — el auth se
    // maneja en initState con un listener. El body ahora es estático y
    // no recrea los Navigator widgets en cada cambio de auth.
    return ValueListenableBuilder<String>(
      valueListenable: langNotifier,
      builder: (context, lang, _) => WillPopScope(
        onWillPop: _onWillPop,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: ValueListenableBuilder<String>(
            valueListenable: langNotifier,
            builder: (_, __, ___) {
              // Durante pre-feria y feria (19 jul — 9 ago): Feria va primero
              // Admin siempre ve Feria (feriaModuloActivo retorna true para admin)
              final feria = feriaModuloActivo;
              final screens = feria ? [
                Navigator(
                  key: _navKeys[4],
                  onGenerateRoute: (settings) => MaterialPageRoute(
                    builder: (_) => const FeriaScreen()),
                ),
                Navigator(
                  key: _navKeys[1],
                  onGenerateRoute: (settings) => MaterialPageRoute(
                    builder: (_) => MapScreen()),
                ),
                Navigator(
                  key: _navKeys[0],
                  onGenerateRoute: (settings) => MaterialPageRoute(
                    builder: (_) => HomeBody(
                      onTabChange: (i) => tabNotifier.value = i)),
                ),
                Navigator(
                  key: _navKeys[2],
                  onGenerateRoute: (settings) => MaterialPageRoute(
                    builder: (_) => AchievementsScreen()),
                ),
                Navigator(
                  key: _navKeys[3],
                  onGenerateRoute: (settings) => MaterialPageRoute(
                    builder: (_) => const ProfileScreen()),
                ),
              ] : [
                Navigator(
                  key: _navKeys[1],
                  onGenerateRoute: (settings) => MaterialPageRoute(
                    builder: (_) => MapScreen()),
                ),
                Navigator(
                  key: _navKeys[0],
                  onGenerateRoute: (settings) => MaterialPageRoute(
                    builder: (_) => HomeBody(
                      onTabChange: (i) => tabNotifier.value = i)),
                ),
                Navigator(
                  key: _navKeys[2],
                  onGenerateRoute: (settings) => MaterialPageRoute(
                    builder: (_) => AchievementsScreen()),
                ),
                Navigator(
                  key: _navKeys[3],
                  onGenerateRoute: (settings) => MaterialPageRoute(
                    builder: (_) => const ProfileScreen()),
                ),
              ];
              return IndexedStack(index: _currentTab, children: screens);
            },
          ),
          bottomNavigationBar: BottomNav(
            currentIndex: _currentTab,
            onTap: (i) => setState(() => _currentTab = i),
            feriaActiva: feriaModuloActivo,
          ),
          floatingActionButton: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 🔊 Botón de audio — discreto, estilo marca de agua
              _AudioFloatingButton(),
              const SizedBox(height: 8),
              _SOSFloatingButton(),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────────────────
//  🔊 AUDIO — Botón flotante discreto para control de música
//  Estilo marca de agua: semitransparente, pequeño, no invasivo
// ───────────────────────────────────────────────────────────────────────────
class _AudioFloatingButton extends StatefulWidget {
  const _AudioFloatingButton();
  @override
  State<_AudioFloatingButton> createState() => _AudioFloatingButtonState();
}

class _AudioFloatingButtonState extends State<_AudioFloatingButton> {
  bool get _silenciado => AudioManager().silenciado;
  double get _volumen => AudioManager().volumenMusica;

  void _mostrarControl(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: RDSColor.card,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(RDSRadius.xl))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(color: RDSColor.textMuted.withOpacity(0.3), borderRadius: BorderRadius.circular(2))),

            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(t('Música de fondo', 'Background music'),
                style: const TextStyle(color: RDSColor.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
              GestureDetector(
                onTap: () async {
                  await AudioManager().toggleSilencio();
                  setS(() {});
                  setState(() {});
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: AudioManager().silenciado ? RDSColor.accent.withOpacity(0.15) : RDSColor.green.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AudioManager().silenciado ? RDSColor.accent.withOpacity(0.4) : RDSColor.green.withOpacity(0.4))),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(AudioManager().silenciado ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                      color: AudioManager().silenciado ? RDSColor.accent : RDSColor.green, size: 16),
                    const SizedBox(width: 6),
                    Text(AudioManager().silenciado ? t('Silenciado', 'Muted') : t('Activo', 'On'),
                      style: TextStyle(color: AudioManager().silenciado ? RDSColor.accent : RDSColor.green,
                        fontSize: 12, fontWeight: FontWeight.w700)),
                  ])),
              ),
            ]),

            const SizedBox(height: 20),

            Row(children: [
              Icon(Icons.volume_mute_rounded, color: RDSColor.textMuted, size: 18),
              Expanded(
                child: Slider(
                  value: AudioManager().volumenMusica,
                  min: 0.0, max: 1.0,
                  activeColor: RDSColor.green,
                  inactiveColor: RDSColor.textMuted.withOpacity(0.2),
                  onChanged: (v) async {
                    await AudioManager().setVolumenMusica(v);
                    setS(() {});
                    setState(() {});
                  },
                )),
              Icon(Icons.volume_up_rounded, color: RDSColor.textMuted, size: 18),
              const SizedBox(width: 8),
              Text('${(AudioManager().volumenMusica * 100).toInt()}%',
                style: const TextStyle(color: RDSColor.textMuted, fontSize: 12)),
            ]),

            const SizedBox(height: 4),
            Text(t('Ajusta el volumen de la música de fondo', 'Adjust background music volume'),
              style: const TextStyle(color: RDSColor.textMuted, fontSize: 11),
              textAlign: TextAlign.center),
          ]))));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _mostrarControl(context),
      child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: kDark.withOpacity(0.55),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.08)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8)]),
        child: Icon(
          AudioManager().silenciado ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          color: AudioManager().silenciado ? RDSColor.accent.withOpacity(0.7) : Colors.white.withOpacity(0.45),
          size: 16)),
    );
  }
}

// ───────────────────────────────────────────────────────────────────────────
//  🆘 SOS — Botón flotante discreto, visible en toda la navegación principal
// ───────────────────────────────────────────────────────────────────────────
class _SOSFloatingButton extends StatelessWidget {
  const _SOSFloatingButton();

  void _mostrarMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: RDSColor.base,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(RDSRadius.xl))),
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(color: RDSColor.textMuted.withOpacity(0.3), borderRadius: BorderRadius.circular(2))),
          Text(t('¿Qué necesitas?', 'What do you need?'),
            style: const TextStyle(color: RDSColor.textPrimary, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          _MenuOpcion(emoji: '🚨', titulo: t('Emergencias', 'Emergencies'),
            subtitulo: t('Líneas de emergencia, hospitales, consulados', 'Emergency lines, hospitals, consulates'),
            color: Colors.red,
            onTap: () { Navigator.pop(ctx); Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => const EmergenciaScreen())); }),
          const SizedBox(height: 10),
          _MenuOpcion(emoji: '📱', titulo: t('Mi botón SOS', 'My SOS button'),
            subtitulo: t('Envía tu ubicación por WhatsApp', 'Send your location via WhatsApp'),
            color: Colors.orange,
            onTap: () { Navigator.pop(ctx); Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => const SOSConfigScreen())); }),
          const SizedBox(height: 4),
        ]))
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: GestureDetector(
        onTap: () => _mostrarMenu(context),
        child: Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.red.withOpacity(0.92),
            boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 3))]),
          child: const Center(child: Text('🆘', style: TextStyle(fontSize: 20))))));
  }
}

class _MenuOpcion extends StatelessWidget {
  final String emoji;
  final String titulo;
  final String subtitulo;
  final Color color;
  final VoidCallback onTap;
  const _MenuOpcion({required this.emoji, required this.titulo, required this.subtitulo, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: RDSColor.card, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3))),
        child: Row(children: [
          Container(width: 42, height: 42,
            decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
            child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20)))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(subtitulo, style: TextStyle(color: RDSColor.textMuted.withOpacity(0.8), fontSize: 11)),
          ])),
          Icon(Icons.arrow_forward_ios, color: color.withOpacity(0.5), size: 14),
        ])));
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  FASE 2 — COMPONENTES RESTANTES (FAB, Inputs, Empty States, Skeletons,
//  Dialogs, MenuOpcion migrado)
//  Todos usan tokens RDS. Los widgets legacy se mantienen como aliases.
// ════════════════════════════════════════════════════════════════════════════

// ── FAB — Botón flotante SOS migrado ──────────────────────────────────────
// _SOSFloatingButton sigue existiendo (arriba). Este wrapper aplica tokens
// al decorado del botón y migra el emoji 🆘 → ícono RDSIcons.sos.
// En Fase 3 reemplazar _SOSFloatingButton directamente.
class _RDSFab extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final double size;
  final String? tooltip;

  const _RDSFab({
    required this.icon,
    required this.color,
    required this.onTap,
    this.size = 46,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip ?? '',
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: size, height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withOpacity(0.92),
          boxShadow: RDSElevation.glow(color: color, opacity: 0.40)),
        child: Center(
          child: Icon(icon, color: Colors.white, size: size * 0.45)))));
}

// ── _MenuOpcion migrada ──────────────────────────────────────────────────
// Reemplaza el emoji de ícono por IconData cuando se disponga.
// Por ahora acepta ambos para migración gradual.
class _RDSMenuOpcion extends StatelessWidget {
  final IconData? icon;
  final String? emoji;          // Mantener para los casos actuales (📸 🚨 🛎️ 📱)
  final String titulo;
  final String subtitulo;
  final Color color;
  final VoidCallback onTap;

  const _RDSMenuOpcion({
    this.icon,
    this.emoji,
    required this.titulo,
    required this.subtitulo,
    required this.color,
    required this.onTap,
  }) : assert(icon != null || emoji != null);

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(RDSSpace.md),
      decoration: BoxDecoration(
        color: RDSColor.card,
        borderRadius: RDSRadius.bMd,                    // circular(14) → token
        border: Border.all(color: color.withOpacity(0.30))),
      child: Row(children: [
        Container(
          width: 42, height: 42,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12), shape: BoxShape.circle),
          child: Center(
            child: icon != null
                ? Icon(icon, size: 20, color: color)
                : Text(emoji!, style: const TextStyle(fontSize: 20)))),
        const SizedBox(width: RDSSpace.md - 4),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo,
            style: RDSType.headlineMd.copyWith(color: color)),
          const SizedBox(height: 2),
          Text(subtitulo,
            style: RDSType.caption.copyWith(
              color: RDSColor.textMuted.withOpacity(0.8))),
        ])),
        Icon(RDSIcons.actionExplore,                   // Icons.arrow_forward_ios → token
          color: color.withOpacity(0.50), size: 14),
      ])));
}
