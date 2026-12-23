// ignore_for_file: use_build_context_synchronously
// lib/features/auth/auth_screens.dart
// Fase 8 — extraído de main.dart (4-dic-2026)
// Fase 14 — fix navegación post-login: HomeScreen → MainShell (6-dic-2026)
// Contiene: LoginScreen, RegisterScreen, mostrarBottomSheetConversion,
//           _InputField, _WelcomeStatChip

import 'package:flutter/material.dart';
import '../../design_system_rutero.dart'
    show RDSColor, RDSIcons, RDSRadius, RDSSpace, RDSType;
import '../../core/constants.dart'
    show t, kLang, tTaglineLogin, tContinuarGoogleUp, tCorreo, tContrasena,
         tCrearCuenta, tUneteRuteros,
         kMainShellFactory; // Fase 14: factory para evitar ciclo circular con main_shell.dart
import '../../services/auth_service.dart' show AuthService;
// FIX Fase 14: post-login → MainShell via kMainShellFactory (evita ciclo circular).
// auth_screens.dart NO importa main_shell.dart directamente porque:
//   main_shell.dart importa lang_select_screen.dart (que antes importaba auth_screens → ciclo).
// kMainShellFactory se asigna en main() antes de runApp().

// ── Helpers de diálogo privados (versión local para auth) ─────────────────
class _RDSDialogAction {
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;
  const _RDSDialogAction(
      {required this.label, this.isPrimary = false, required this.onTap});
}

Future<void> showRDSDialog({
  required BuildContext context,
  required String title,
  required String message,
  required List<_RDSDialogAction> actions,
}) async {
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: RDSColor.card,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RDSRadius.xl)),
      title: Text(title,
          style: const TextStyle(
              color: RDSColor.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800)),
      content: Text(message,
          style: const TextStyle(
              color: RDSColor.textMuted, fontSize: 13, height: 1.5)),
      actions: actions
          .map((a) => TextButton(
                onPressed: a.onTap,
                child: Text(a.label,
                    style: TextStyle(
                        color: a.isPrimary
                            ? RDSColor.green
                            : RDSColor.textMuted,
                        fontWeight: FontWeight.w700)),
              ))
          .toList(),
    ),
  );
}

// ─────────────────────────────────────────
//  LOGIN SCREEN
// ─────────────────────────────────────────
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _cargando = false;
  bool _verPass = false;
  String _error = '';

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _loginEmail() async {
    setState(() {
      _cargando = true;
      _error = '';
    });
    final cred = await AuthService.signInWithEmail(
        _emailCtrl.text.trim(), _passCtrl.text);
    if (mounted) {
      setState(() => _cargando = false);
      if (cred == null) {
        setState(() => _error = AuthService.ultimoError ??
            t('Email o contraseña incorrectos',
                'Incorrect email or password'));
      } else {
        // FIX Fase 14: navegar a MainShell, no a HomeScreen directamente.
        // HomeScreen era el destino incorrecto — rompía la jerarquía del shell
        // y causaba "No Material widget found" al hacer sign-out posterior.
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => kMainShellFactory!()),
            (route) => false);
      }
    }
  }

  Future<void> _loginGoogle() async {
    setState(() {
      _cargando = true;
      _error = '';
    });
    final cred = await AuthService.signInWithGoogle();
    if (mounted) {
      setState(() => _cargando = false);
      if (cred == null) {
        setState(() => _error = t('No se pudo iniciar con Google',
            'Could not sign in with Google'));
      } else {
        // FIX Fase 14: navegar a MainShell, no a HomeScreen directamente.
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => kMainShellFactory!()),
            (route) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: RDSColor.base,
        body: Container(
            decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.3, 1.0],
                    colors: [
                  Color(0xFF0A1A0A),
                  Color(0xFF060A04),
                  Color(0xFF060A04),
                ])),
            child: SafeArea(
                child: SingleChildScrollView(
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(28, 48, 28, 40),
                        child: Column(children: [
                          // Logo
                          Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                        color:
                                            RDSColor.green.withOpacity(0.4),
                                        blurRadius: 24)
                                  ]),
                              child: ClipRRect(
                                  borderRadius: BorderRadius.circular(56),
                                  child: Image.asset(
                                      'assets/images/logo_splash.png',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(
                                          Icons.explore_rounded,
                                          color: RDSColor.green,
                                          size: 32)))),
                          const SizedBox(height: 20),
                          const Text('RUTERO MDE',
                              style: TextStyle(
                                  fontFamily: 'PlayfairDisplay',
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: RDSColor.textPrimary,
                                  letterSpacing: 2)),
                          const SizedBox(height: 6),
                          Text(tTaglineLogin,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: RDSColor.textMuted,
                                  letterSpacing: 0.3)),
                          const SizedBox(height: 36),

                          // Botón Google
                          GestureDetector(
                              onTap: _cargando ? null : _loginGoogle,
                              child: Container(
                                  width: double.infinity,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  decoration: BoxDecoration(
                                      color: RDSColor.card,
                                      borderRadius:
                                          BorderRadius.circular(14),
                                      border: Border.all(
                                          color:
                                              Colors.white.withOpacity(0.1))),
                                  child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Image.asset(
                                            'assets/images/google_icon.png',
                                            width: 20,
                                            height: 20,
                                            errorBuilder: (_, __, ___) =>
                                                const Icon(Icons.g_mobiledata,
                                                    color:
                                                        RDSColor.textPrimary,
                                                    size: 22)),
                                        const SizedBox(width: 10),
                                        Text(
                                            tContinuarGoogleUp,
                                            style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: RDSColor.textPrimary,
                                                letterSpacing: 1)),
                                      ]))),
                          const SizedBox(height: RDSSpace.sm),

                          // Botón Apple
                          GestureDetector(
                              onTap: _cargando
                                  ? null
                                  : () async {
                                      setState(() => _cargando = true);
                                      final result =
                                          await AuthService.loginConApple();
                                      if (!mounted) return;
                                      if (result != null) {
                                        // FIX Fase 14: navegar a MainShell.
                                        Navigator.of(context,
                                                rootNavigator: true)
                                            .pushAndRemoveUntil(
                                                MaterialPageRoute(
                                                    builder: (_) =>
                                                        kMainShellFactory!()),
                                                (r) => false);
                                      } else {
                                        setState(() {
                                          _cargando = false;
                                          _error = AuthService.ultimoError ??
                                              t('Error con Apple ID',
                                                  'Apple ID error');
                                        });
                                      }
                                    },
                              child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 14),
                                  decoration: BoxDecoration(
                                      color: RDSColor.card,
                                      borderRadius:
                                          BorderRadius.circular(14),
                                      border: Border.all(
                                          color: Colors.white
                                              .withOpacity(0.1))),
                                  child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.apple,
                                            color: RDSColor.textPrimary,
                                            size: 22),
                                        const SizedBox(width: 10),
                                        Text(
                                            t('CONTINUAR CON APPLE',
                                                'CONTINUE WITH APPLE'),
                                            style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight:
                                                    FontWeight.w700,
                                                color:
                                                    RDSColor.textPrimary,
                                                letterSpacing: 1)),
                                      ]))),
                          const SizedBox(height: 16),

                          // Divider
                          Row(children: [
                            Expanded(
                                child: Divider(
                                    color: Colors.white.withOpacity(0.1))),
                            Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12),
                                child: Text(t('o', 'or'),
                                    style: const TextStyle(
                                        color: RDSColor.textMuted,
                                        fontSize: 12))),
                            Expanded(
                                child: Divider(
                                    color: Colors.white.withOpacity(0.1))),
                          ]),
                          const SizedBox(height: 16),

                          // Campo email
                          _InputField(
                              ctrl: _emailCtrl,
                              hint: tCorreo,
                              icon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress),
                          const SizedBox(height: RDSSpace.sm),

                          // Campo contraseña
                          _InputField(
                              ctrl: _passCtrl,
                              hint: tContrasena,
                              icon: Icons.lock_outline_rounded,
                              obscure: !_verPass,
                              suffix: GestureDetector(
                                  onTap: () => setState(
                                      () => _verPass = !_verPass),
                                  child: Icon(
                                      _verPass
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                      color: RDSColor.textMuted,
                                      size: 18))),
                          const SizedBox(height: 8),

                          // Error
                          if (_error.isNotEmpty)
                            Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                    color:
                                        RDSColor.accent.withOpacity(0.1),
                                    borderRadius:
                                        BorderRadius.circular(8),
                                    border: Border.all(
                                        color: RDSColor.accent
                                            .withOpacity(0.3))),
                                child: Text(_error,
                                    style: const TextStyle(
                                        color: RDSColor.accent,
                                        fontSize: 12))),
                          const SizedBox(height: 20),

                          // Botón login email
                          _GoldButton(
                              label: _cargando
                                  ? t('Entrando...', 'Signing in...')
                                  : t('ENTRAR CON EMAIL',
                                      'SIGN IN WITH EMAIL'),
                              onTap: _cargando ? () {} : _loginEmail),
                          const SizedBox(height: 24),

                          // Explorar sin cuenta
                          // FIX Fase 14: también va a MainShell, no HomeScreen.
                          GestureDetector(
                              onTap: () => Navigator.of(context,
                                      rootNavigator: true)
                                  .pushAndRemoveUntil(
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              kMainShellFactory!()),
                                      (route) => false),
                              child: Text(
                                  t('Explorar sin cuenta →',
                                      'Explore without account →'),
                                  style: const TextStyle(
                                      color: RDSColor.textMuted,
                                      fontSize: 12,
                                      decoration:
                                          TextDecoration.underline))),
                        ]))))));
  }
}

// ─────────────────────────────────────────
//  REGISTER SCREEN
// ─────────────────────────────────────────
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nombreCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _pass2Ctrl = TextEditingController();
  bool _cargando = false;
  String _error = '';

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _pass2Ctrl.dispose();
    super.dispose();
  }

  Future<void> _registrar() async {
    if (_passCtrl.text != _pass2Ctrl.text) {
      setState(() => _error = t('Las contraseñas no coinciden',
          'Passwords do not match'));
      return;
    }
    if (_passCtrl.text.length < 8) {
      setState(() => _error = t(
          'La contraseña debe tener mínimo 8 caracteres',
          'Password must be at least 8 characters'));
      return;
    }
    setState(() {
      _cargando = true;
      _error = '';
    });
    final cred = await AuthService.registerWithEmail(
        _nombreCtrl.text.trim(), _emailCtrl.text.trim(), _passCtrl.text);
    if (mounted) {
      setState(() => _cargando = false);
      if (cred == null) {
        setState(() => _error = AuthService.ultimoError ??
            t('No se pudo crear la cuenta. Intenta de nuevo.',
                'Could not create account. Please try again.'));
      } else {
        await showRDSDialog(
            context: context,
            title: t('📧 Verifica tu correo', '📧 Verify your email'),
            message: t(
                'Te enviamos un correo de verificación. Verifica tu cuenta para acceder a todas las funciones.',
                'We sent a verification email. Verify your account to access all features.'),
            actions: [
              _RDSDialogAction(
                  label: t('¡Vamos!', "Let's go!"),
                  isPrimary: true,
                  onTap: () => Navigator.pop(context)),
            ]);
        if (mounted) {
          // FIX Fase 14: navegar a MainShell tras registro exitoso.
          Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => kMainShellFactory!()),
              (route) => false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: const Color(0xFF060A04),
        body: Stack(children: [
          // ── Hero header cinematográfico ──
          Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 200,
              child: Stack(fit: StackFit.expand, children: [
                Image.asset(
                  'assets/images/rutas/ruta_04_metrocable.jpg',
                  fit: BoxFit.cover,
                  cacheWidth: 600,
                  errorBuilder: (_, __, ___) =>
                      Container(color: const Color(0xFF0D200A)),
                ),
                Container(
                    decoration: const BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0.0, 0.4, 1.0],
                            colors: [
                      Color(0x44000000),
                      Colors.transparent,
                      Color(0xFF060A04)
                    ]))),
              ])),

          // ── Contenido scrolleable ──
          SafeArea(
              child: SingleChildScrollView(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                // Botón atrás sobre la foto
                Padding(
                    padding:
                        const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                                color:
                                    Colors.black.withOpacity(0.45),
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: Colors.white
                                        .withOpacity(0.15))),
                            child: const Center(
                                child: Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    color: Colors.white,
                                    size: 16))))),

                const SizedBox(height: 120),

                Padding(
                    padding:
                        const EdgeInsets.fromLTRB(28, 0, 28, 40),
                    child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(tCrearCuenta,
                              style: const TextStyle(
                                  fontFamily: 'PlayfairDisplay',
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  color: RDSColor.textPrimary)),
                          const SizedBox(height: 4),
                          Text(tUneteRuteros,
                              style: const TextStyle(
                                  fontSize: 13,
                                  color: RDSColor.textMuted)),
                          const SizedBox(height: 28),

                          _InputField(
                              ctrl: _nombreCtrl,
                              hint: t('Nombre completo', 'Full name'),
                              emoji: '👤'),
                          const SizedBox(height: 12),
                          _InputField(
                              ctrl: _emailCtrl,
                              hint: tCorreo,
                              emoji: '📧',
                              keyboardType:
                                  TextInputType.emailAddress),
                          const SizedBox(height: 12),
                          _InputField(
                              ctrl: _passCtrl,
                              hint: t('Contraseña (mín. 8 caracteres)',
                                  'Password (min. 8 characters)'),
                              emoji: '🔒',
                              obscure: true),
                          const SizedBox(height: 12),
                          _InputField(
                              ctrl: _pass2Ctrl,
                              hint: t('Confirmar contraseña', 'Confirm password'),
                              emoji: '🔒',
                              obscure: true),
                          const SizedBox(height: 8),

                          if (_error.isNotEmpty)
                            Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                    color: RDSColor.accent
                                        .withOpacity(0.1),
                                    borderRadius:
                                        BorderRadius.circular(8),
                                    border: Border.all(
                                        color: RDSColor.accent
                                            .withOpacity(0.3))),
                                child: Text(_error,
                                    style: const TextStyle(
                                        color: RDSColor.accent,
                                        fontSize: 12))),
                          const SizedBox(height: 20),

                          _GoldButton(
                              label: _cargando
                                  ? t('Creando cuenta...', 'Creating account...')
                                  : t('CREAR MI CUENTA', 'CREATE MY ACCOUNT'),
                              onTap: _cargando
                                  ? () {}
                                  : _registrar),
                        ])),
              ])))
        ]));
  }
}

// ─────────────────────────────────────────
//  CONVERSIÓN — Bottom Sheet para usuarios sin cuenta
//  Retorna: true → Registro · false → Login · null → continuar sin cuenta
// ─────────────────────────────────────────
Future<bool?> mostrarBottomSheetConversion(BuildContext context) async {
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1A1A1A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 40),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 24),
        const Text('🏆', style: TextStyle(fontSize: 52)),
        const SizedBox(height: 12),
        Text(t('¡Estás en el lugar!', "You're at the spot!"),
            style: const TextStyle(
                color: RDSColor.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w900),
            textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
            t(
              'Crea una cuenta gratis para guardar tu progreso,\ninsignias y puntos.',
              'Create a free account to save your progress,\nbadges and points.',
            ),
            style: const TextStyle(
                color: RDSColor.textMuted, fontSize: 14, height: 1.5),
            textAlign: TextAlign.center),
        const SizedBox(height: 28),
        // Botón Registrarse
        GestureDetector(
            onTap: () => Navigator.pop(ctx, true),
            child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [RDSColor.green, Color(0xFF3D8B55)]),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                          color: RDSColor.green.withOpacity(0.35),
                          blurRadius: 20,
                          offset: const Offset(0, 8))
                    ]),
                child: Text(
                    t('🌿  CREAR CUENTA GRATIS',
                        '🌿  CREATE FREE ACCOUNT'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2)))),
        const SizedBox(height: 12),
        // Botón Ya tengo cuenta
        GestureDetector(
            onTap: () => Navigator.pop(ctx, false),
            child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                    border: Border.all(color: Colors.white12),
                    borderRadius: BorderRadius.circular(14)),
                child: Text(
                    t('Ya tengo cuenta — Iniciar sesión',
                        'I have an account — Sign in'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: RDSColor.textMuted,
                        fontSize: 14,
                        fontWeight: FontWeight.w600)))),
        const SizedBox(height: 12),
        // Escape
        GestureDetector(
            onTap: () => Navigator.pop(ctx, null),
            child: Text(
                t('Continuar sin guardar →', 'Continue without saving →'),
                style: TextStyle(
                    color: RDSColor.textMuted.withOpacity(0.5),
                    fontSize: 12,
                    decoration: TextDecoration.underline))),
      ]),
    ),
  );
}

// ── _InputField — campo de texto compartido por Login y Register ──────────
class _InputField extends StatelessWidget {
  final TextEditingController ctrl;
  final String hint;
  final String? emoji;
  final IconData? icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final Widget? suffix;

  const _InputField({
    required this.ctrl,
    required this.hint,
    this.emoji,
    this.icon,
    this.obscure = false,
    this.keyboardType,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) => Container(
      decoration: BoxDecoration(
          color: RDSColor.surface,
          borderRadius: RDSRadius.bMd,
          border: Border.all(color: RDSColor.borderSubtle)),
      child: TextField(
        controller: ctrl,
        obscureText: obscure,
        keyboardType: keyboardType,
        style:
            const TextStyle(color: RDSColor.textPrimary, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              const TextStyle(color: RDSColor.textMuted, fontSize: 13),
          prefixIcon: icon != null
              ? Icon(icon, color: RDSColor.textMuted, size: 18)
              : Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(emoji ?? '',
                      style: const TextStyle(fontSize: 16))),
          suffixIcon: suffix != null
              ? Padding(padding: const EdgeInsets.all(12), child: suffix)
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(vertical: RDSSpace.md),
        ),
      ));
}

// ── _GoldButton — botón CTA dorado compartido ─────────────────────────────
class _GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _GoldButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: onTap,
      child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: RDSSpace.md + 2),
          decoration: BoxDecoration(
              gradient:
                  const LinearGradient(colors: RDSColor.gradientPrimary),
              borderRadius: RDSRadius.bMd),
          child: Text(label,
              textAlign: TextAlign.center,
              style: RDSType.headlineMd
                  .copyWith(color: Colors.white, letterSpacing: 0.5))));
}

// ── _WelcomeStatChip — chip de stat para WelcomeScreen ───────────────────
class WelcomeStatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const WelcomeStatChip({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(
          horizontal: RDSSpace.md, vertical: RDSSpace.xs + 2),
      decoration: BoxDecoration(
          color: RDSColor.surface,
          borderRadius: RDSRadius.bFull,
          border: Border.all(color: RDSColor.borderSubtle)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: RDSColor.gold, size: 13),
        const SizedBox(width: RDSSpace.xs),
        Text(label,
            style: RDSType.labelSm
                .copyWith(color: RDSColor.textPrimary, fontSize: 11)),
      ]));
}
