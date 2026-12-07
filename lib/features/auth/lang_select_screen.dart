// ════════════════════════════════════════════════════════════════════════════
//  RUTERO MDE — LangSelectScreen: selección de idioma y entrada a la app
//  © 2025-2026 Paul Fernando López Prieto — Todos los derechos reservados
//
//  Extraído de main.dart — Fase 14 (6-dic-2026)
//  Exporta:
//    LangSelectScreen          — pantalla de selección de idioma
//    checkOnboardingVisto()    — retorna true si onboarding ya fue visto
//    marcarOnboardingVisto()   — marca onboarding como visto en SharedPreferences
// ════════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants.dart';
import '../../design_system_rutero.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Helpers de onboarding (movidos desde main.dart — Fase 14)
// ─────────────────────────────────────────────────────────────────────────────

// Caché en memoria: se inicializa en main() antes de runApp() via
// SharedPreferences.getInstance(). Permite uso síncrono posterior.
bool _onboardingVistoCache = false;

/// Inicializa la caché de onboarding. Llamar desde main() antes de runApp().
Future<void> inicializarOnboardingCache() async {
  final prefs = await SharedPreferences.getInstance();
  _onboardingVistoCache = prefs.getBool('onboarding_visto') ?? false;
}

/// Retorna true si el onboarding ya fue visto.
/// Requiere que [inicializarOnboardingCache] haya sido llamado antes.
bool checkOnboardingVisto() => _onboardingVistoCache;

/// Marca el onboarding como visto en SharedPreferences y actualiza la caché.
Future<void> marcarOnboardingVisto() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('onboarding_visto', true);
  _onboardingVistoCache = true;
}

// ─────────────────────────────────────────────────────────────────────────────
//  LangSelectScreen — Selección de idioma (ES / EN)
// ─────────────────────────────────────────────────────────────────────────────

class LangSelectScreen extends StatelessWidget {
  /// Callback que se ejecuta cuando el usuario confirma el idioma.
  /// Recibe el [BuildContext] para que el caller pueda navegar desde él.
  final void Function(BuildContext ctx) onContinuar;

  const LangSelectScreen({super.key, required this.onContinuar});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),

              // Logo / ícono
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: RDSColor.gold.withOpacity(0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: RDSColor.gold.withOpacity(0.3), width: 1.5),
                ),
                child: const Center(
                  child: Text('🌿', style: TextStyle(fontSize: 36)),
                ),
              ),
              const SizedBox(height: 24),

              // Título
              const Text(
                'Rutero MDE',
                style: TextStyle(
                  color: RDSColor.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Elige tu idioma / Choose your language',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: RDSColor.textMuted,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),

              const SizedBox(height: 48),

              // Botón Español
              _LangButton(
                emoji: '🇨🇴',
                label: 'Español',
                selected: langNotifier.value == 'es',
                onTap: () {
                  langNotifier.value = 'es';
                },
              ),
              const SizedBox(height: 12),

              // Botón English
              _LangButton(
                emoji: '🇺🇸',
                label: 'English',
                selected: langNotifier.value == 'en',
                onTap: () {
                  langNotifier.value = 'en';
                },
              ),

              const SizedBox(height: 48),

              // Botón continuar
              ValueListenableBuilder<String>(
                valueListenable: langNotifier,
                builder: (_, lang, __) => GestureDetector(
                  onTap: () => onContinuar(context),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: RDSColor.gold,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: RDSColor.gold.withOpacity(0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Text(
                      lang == 'en' ? 'Continue' : 'Continuar',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),

              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _LangButton extends StatelessWidget {
  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LangButton({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: selected ? RDSColor.gold.withOpacity(0.12) : RDSColor.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? RDSColor.gold : RDSColor.borderSubtle,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(
                color: selected ? RDSColor.gold : RDSColor.textPrimary,
                fontSize: 16,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const Spacer(),
            if (selected)
              const Icon(Icons.check_circle_rounded,
                  color: RDSColor.gold, size: 20),
          ],
        ),
      ),
    );
  }
}
