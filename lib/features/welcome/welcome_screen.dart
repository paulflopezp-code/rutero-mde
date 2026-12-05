// ═══════════════════════════════════════════════════════════════════════════════
//  WELCOME SCREEN — Pantalla de bienvenida de Rutero MDE
//  Fase 10 (5-dic-2026): Extraído de main.dart → lib/features/welcome/welcome_screen.dart
//  Clases: WelcomeScreen, _WelcomeScreenState
//  Clases locales (privadas): _WelcomeChip, _WelcomeStatChip,
//                             _GoldButton, _OutlineButton, _GoogleButton,
//                             _RDSButtonPrimary, _RDSButtonSecondary, _RDSButtonGoogle
// ═══════════════════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../design_system_rutero.dart';
import '../../features/auth/auth_screens.dart' show LoginScreen, RegisterScreen, WelcomeStatChip;
import '../../features/home/home_screen.dart' show HotelCodigoField;
// MainShell se pasa como parámetro homeWidget para evitar dependencia circular
// (MainShell depende de ProfileScreen/MapScreen/etc que aún están en main.dart)
import '../../services/auth_service.dart';
import '../../services/rutas_service.dart';

// ─── Clases locales (privadas de main.dart, copiadas para evitar dependencias cruzadas) ─────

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

class _WelcomeStatChip extends StatelessWidget {
  final IconData icon; final String label;
  const _WelcomeStatChip({super.key, required this.icon, required this.label});
  @override
  Widget build(BuildContext context) =>
      WelcomeStatChip(icon: icon, label: label);
}

class _RDSButtonPrimary extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;   // null = estado disabled automático
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;

  const _RDSButtonPrimary({
    required this.label,
    required this.onTap,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
  });

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null && !isLoading;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        opacity: enabled ? 1.0 : 0.45,
        duration: RDSDuration.fast,
        child: Container(
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(
            horizontal: RDSSpace.lg, vertical: RDSSpace.md),
          decoration: BoxDecoration(
            gradient: enabled
                ? const LinearGradient(colors: RDSColor.gradientPrimary)
                : null,
            color: enabled ? null : RDSColor.textMuted,
            borderRadius: RDSRadius.bMd,                 // circular(14) → token md(12)
            boxShadow: enabled
                ? RDSElevation.glow(color: RDSColor.green, opacity: 0.35)
                : null),
          child: isLoading
              ? const Center(
                  child: SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white)))
              : Row(
                  mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 18, color: Colors.white),
                      const SizedBox(width: RDSSpace.sm),
                    ],
                    Text(label,
                      style: RDSType.headlineMd.copyWith(
                        color: Colors.white, letterSpacing: 1.2)),
                  ]),
        ),
      ),
    );
  }
}

// ── 2. Botón Secundario (Outline) ─────────────────────────────────────────
// Borde de color, fondo transparente.
// Úsalo para la segunda acción de la pantalla ("Cancelar", "Ver más").

class _RDSButtonSecondary extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? borderColor;
  final bool fullWidth;

  const _RDSButtonSecondary({
    required this.label,
    required this.onTap,
    this.icon,
    this.borderColor,
    this.fullWidth = true,
  });

  @override
  Widget build(BuildContext context) {
    final bool enabled   = onTap != null;
    final Color borde    = borderColor ?? RDSColor.textPrimary.withOpacity(0.25);
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        opacity: enabled ? 1.0 : 0.45,
        duration: RDSDuration.fast,
        child: Container(
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(
            horizontal: RDSSpace.lg, vertical: RDSSpace.md),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: RDSRadius.bMd,
            border: Border.all(color: borde, width: 1.5)),
          child: Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: RDSColor.textPrimary),
                const SizedBox(width: RDSSpace.sm),
              ],
              Text(label,
                style: RDSType.headlineMd.copyWith(
                  color: RDSColor.textPrimary, letterSpacing: 1.2)),
            ]),
        ),
      ),
    );
  }
}

// ── 3. Botón Terciario (texto plano) ──────────────────────────────────────
// Sin fondo ni borde. Para acciones de bajo peso: "Omitir", "Ver después".

class _RDSButtonGoogle extends StatelessWidget {
  final VoidCallback onTap;
  const _RDSButtonGoogle({required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: RDSSpace.lg, vertical: RDSSpace.md - 2),
      decoration: BoxDecoration(
        color: RDSColor.surface,            // RDSColor.surface → token surface
        borderRadius: RDSRadius.bMd,
        border: Border.all(
          color: RDSColor.borderSubtle, width: 1.0)),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        // Logo Google — círculo azul con 'G' (sin imágenes externas)
        Container(
          width: 20, height: 20,
          decoration: const BoxDecoration(
            shape: BoxShape.circle, color: Color(0xFF4285F4)),
          child: const Center(
            child: Text('G',
              style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700,
                color: Colors.white)))),
        const SizedBox(width: RDSSpace.sm + 2),
        Text(tContinuarGoogle,
          style: RDSType.bodyMd.copyWith(color: RDSColor.textPrimary)),
      ])));
}

// ── Botón ícono compacto ───────────────────────────────────────────────────
// Para filas de acciones: compartir, copiar, SOS, etc.
class _RDSButtonIcon extends StatelessWidget {
  final IconData icon;
  final String? label;
  final VoidCallback? onTap;
  final Color? color;
  final Color? backgroundColor;

  const _RDSButtonIcon({
    required this.icon,
    this.label,
    this.onTap,
    this.color,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final Color iconColor = color ?? RDSColor.textPrimary;
    final Color bgColor   = backgroundColor ?? RDSColor.card;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: label != null
            ? const EdgeInsets.symmetric(horizontal: 14, vertical: 8)
            : const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: RDSRadius.bSm,
          border: Border.all(color: RDSColor.borderSubtle)),
        child: label != null
            ? Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 16, color: iconColor),
                const SizedBox(width: RDSSpace.xs),
                Text(label!, style: RDSType.labelSm.copyWith(color: iconColor)),
              ])
            : Icon(icon, size: 20, color: iconColor)));
  }
}

// ── Aliases de compatibilidad — clases extraídas en Fase 8 ──────────────────
// _GoldButton → auth_screens.dart (copia local para clases que aún están en main.dart)

class _GoldButton extends StatelessWidget {
  final String label; final VoidCallback onTap;
  const _GoldButton({required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) =>
      _RDSButtonPrimary(label: label, onTap: onTap);
}
// _WelcomeStatChip → alias privado de WelcomeStatChip (auth_screens.dart)

class _OutlineButton extends StatelessWidget {
  final String label; final VoidCallback onTap;
  const _OutlineButton({required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) =>
      _RDSButtonSecondary(label: label, onTap: onTap);
}


class _GoogleButton extends StatelessWidget {
  final VoidCallback onTap;
  const _GoogleButton({required this.onTap});
  @override
  Widget build(BuildContext context) => _RDSButtonGoogle(onTap: onTap);
}

// ─── WelcomeScreen ───────────────────────────────────────────────────────────

class WelcomeScreen extends StatefulWidget {
  /// Widget a mostrar tras autenticación exitosa (normalmente MainShell).
  /// Se recibe como parámetro para evitar dependencia circular con main.dart.
  final Widget homeWidget;
  const WelcomeScreen({super.key, required this.homeWidget});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  CiudadRegistrada? _ciudadWelcome;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _fadeAnim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
    _detectarCiudadWelcome();
  }

  Future<void> _detectarCiudadWelcome() async {
    final ciudad = await detectarCiudadActual();
    if (mounted) setState(() => _ciudadWelcome = ciudad ?? kCiudadesRegistradas[0]);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  void _goToHome() {
    final destino = AuthService.currentUser != null
      ? widget.homeWidget
      : const LoginScreen();
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => destino,
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
      (route) => false,
    );
  }

  void _goToRegister() {
    Navigator.of(context).push(PageRouteBuilder(
      pageBuilder: (_, __, ___) => const RegisterScreen(),
      transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 400),
    ));
  }

  void _goToLogin() {
    Navigator.of(context).push(PageRouteBuilder(
      pageBuilder: (_, __, ___) => const LoginScreen(),
      transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 400),
    ));
  }

  bool _cargandoGoogle = false;

  Future<void> _loginGoogleWelcome() async {
    setState(() => _cargandoGoogle = true);
    final cred = await AuthService.signInWithGoogle();
    if (mounted) {
      setState(() => _cargandoGoogle = false);
      if (cred != null) {
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => widget.homeWidget),
          (route) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: langNotifier,
      builder: (context, lang, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060A04),
      body: Stack(children: [

        // ── Mosaico de fotos — parte superior ──
        // 2 filas x 3 fotos = 6 imágenes de Antioquia
        Positioned(top: 0, left: 0, right: 0,
          height: MediaQuery.of(context).size.height * 0.52,
          child: Column(children: [
            Expanded(child: Row(children: [
              Expanded(child: Image.asset('assets/images/rutas/ruta_09_guatape.jpg',
                fit: BoxFit.cover, cacheWidth: 400,
                errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0D1A0A)))),
              const SizedBox(width: 2),
              Expanded(child: Image.asset('assets/images/rutas/ruta_04_metrocable.jpg',
                fit: BoxFit.cover, cacheWidth: 400,
                errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0A150A)))),
              const SizedBox(width: 2),
              Expanded(child: Image.asset('assets/images/rutas/ruta_12_jardin.jpg',
                fit: BoxFit.cover, cacheWidth: 400,
                errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0D200A)))),
            ])),
            const SizedBox(height: 2),
            Expanded(child: Row(children: [
              Expanded(child: Image.asset('assets/images/rutas/ruta_13_santa_fe.jpg',
                fit: BoxFit.cover, cacheWidth: 400,
                errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0A1510)))),
              const SizedBox(width: 2),
              Expanded(child: Image.asset('assets/images/rutas/ruta_01_transformacion.jpg',
                fit: BoxFit.cover, cacheWidth: 400,
                errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0D1A0D)))),
              const SizedBox(width: 2),
              Expanded(child: Image.asset('assets/images/rutas/ruta_15_alumbrado.jpg',
                fit: BoxFit.cover, cacheWidth: 400,
                errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0A1208)))),
            ])),
          ])),

        // ── Overlay — gradiente que devora las fotos hacia abajo ──
        Positioned.fill(child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              stops: [0.0, 0.15, 0.42, 0.60, 1.0],
              colors: [
                Color(0x44000000), // top — fotos respiran
                Color(0x22000000), // fotos visibles
                Color(0x99060A04), // transición
                Color(0xEE060A04), // zona contenido
                Color(0xFF060A04), // sólido abajo
              ])))),

        // ── Contenido — anclado abajo ──
        Positioned(bottom: 0, left: 0, right: 0,
          child: SafeArea(
            top: false,
            child: FadeTransition(opacity: _fadeAnim, child: SlideTransition(position: _slideAnim,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [

                  // Logo pequeño + título
                  Container(width: 72, height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: RDSColor.green.withOpacity(0.4),
                          blurRadius: 32, spreadRadius: 4),
                      ]),
                    child: ClipRRect(borderRadius: BorderRadius.circular(72),
                      child: Image.asset('assets/images/logo_splash.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.explore_rounded, color: RDSColor.green, size: 36)))),

                  const SizedBox(height: 16),

                  Text(tExplorarCiudad(_ciudadWelcome?.ciudad ?? 'Medellín'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontSize: 32, fontWeight: FontWeight.w900,
                      color: RDSColor.textPrimary, letterSpacing: 1, height: 1.1)),

                  const SizedBox(height: 6),

                  Text(
                    t('La app de turismo más completa de Colombia',
                      'The most complete tourism app in Colombia'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: RDSColor.textPrimary.withOpacity(0.4),
                      height: 1.4)),

                  const SizedBox(height: 16),

                  // Chips de datos — Wrap para pantallas pequeñas
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8, runSpacing: 8,
                    children: [
                    _WelcomeChip(icon: RDSIcons.navExplore,
                      label: '${RutasService().rutas.where((r) => r['activa'] != false && r['pausada'] != true && !(r['esFeria'] == true) && !['FERIA CLÁSICA','FERIA DE LAS FLORES'].contains(r['nombre']?.toString())).length} ${t("rutas","routes")}'),
                    _WelcomeStatChip(icon: RDSIcons.metricSpots,
                      label: '${RutasService().rutas.fold<int>(0, (sum, r) { final sd = r['sitiosDetalle']; final gps = r['gpsSitios']; return sum + ((sd is List ? sd.length : 0) + (gps is List ? gps.length : 0) > 0 ? (sd is List ? sd.length : (gps is List ? gps.length : 0)) : 0); })} ${t("sitios","spots")}'),
                    _WelcomeStatChip(icon: Icons.emoji_events_rounded,
                      label: t('Premios','Rewards')),
                  ]),

                  const SizedBox(height: 24),

                  // ── Código de hotel aliado ──────────────────────────
                  HotelCodigoField(onActivado: () {
                    if (mounted) setState(() {});
                  }),
                  const SizedBox(height: 16),

                  // CTA principal
                  _GoldButton(label: t('CREAR CUENTA','CREATE ACCOUNT'), onTap: _goToRegister),
                  const SizedBox(height: 10),
                  _OutlineButton(label: t('YA TENGO CUENTA','I HAVE AN ACCOUNT'), onTap: _goToLogin),
                  const SizedBox(height: 10),
                  _cargandoGoogle
                    ? Container(width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(color: RDSColor.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withOpacity(0.1))),
                        child: const Center(child: SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2,
                            color: Color(0xFF4285F4)))))
                    : _GoogleButton(onTap: _loginGoogleWelcome),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: _goToHome,
                    child: Text(tExplorarSinReg,
                      style: TextStyle(fontSize: 11,
                        color: RDSColor.textPrimary.withOpacity(0.25),
                        letterSpacing: 0.3))),
                ])))))),
      ]),
    );
  }
}

