// lib/features/shared/public_screens.dart
// Pantallas públicas — LogroPublicoScreen y PerfilPublicoScreen
// Extraído de main.dart (Fase 3 · 4-dic-2026)
// ════════════════════════════════════════════════════════════════════════════

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../design_system_rutero.dart' show RDSColor, kText, kTextMuted, kGold, kGreen, kOrchid;
import '../../core/constants.dart' show t;

// ═══════════════════════════════════════════════════════════════
//  LOGRO PÚBLICO — Pantalla de logro compartido (deep link)
// ═══════════════════════════════════════════════════════════════
class LogroPublicoScreen extends StatelessWidget {
  final String usuario;
  final String insignia;
  /// Widget al que navegar al pulsar "EXPLORAR RUTAS".
  /// Si se omite, hace pop() de la ruta actual.
  final Widget Function()? homeBuilder;
  const LogroPublicoScreen({
    super.key,
    required this.usuario,
    required this.insignia,
    this.homeBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Header
          Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(width: 40, height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08), shape: BoxShape.circle),
                child: const Center(child: Text('←',
                  style: TextStyle(color: kText, fontSize: 18))))),
            const SizedBox(width: 12),
            Text(t('Logro Compartido', 'Shared Achievement'),
              style: const TextStyle(color: kText, fontSize: 16, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 32),
          // Card del logro
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [kGold.withOpacity(0.2), kOrchid.withOpacity(0.1)],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: RDSColor.gold.withOpacity(0.3), width: 2)),
            child: Column(children: [
              const Text('🏆', style: TextStyle(fontSize: 72)),
              const SizedBox(height: 16),
              Text(usuario,
                style: const TextStyle(color: kText, fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(t('ganó la insignia', 'earned the badge'),
                style: const TextStyle(color: kTextMuted, fontSize: 13)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: RDSColor.gold.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: RDSColor.gold.withOpacity(0.5))),
                child: Text('✨ $insignia ✨',
                  style: const TextStyle(color: kGold, fontSize: 16, fontWeight: FontWeight.w800))),
            ])),
          const SizedBox(height: 32),
          Text(
            t('¡Consigue la tuya!', 'Get yours!'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: kText, fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(
            t('Explora Medellín con Rutero MDE y desbloquea insignias únicas.',
              'Explore Medellín with Rutero MDE and unlock unique badges.'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: kTextMuted, fontSize: 14, height: 1.5)),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () {
              if (homeBuilder != null) {
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => homeBuilder!()),
                  (route) => false);
              } else {
                Navigator.of(context, rootNavigator: true)
                  .popUntil((route) => route.isFirst);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [RDSColor.green, kGreen.withOpacity(0.7)]),
                borderRadius: BorderRadius.circular(14)),
              child: Text(t('EXPLORAR RUTAS', 'EXPLORE ROUTES'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white, fontSize: 14,
                  fontWeight: FontWeight.w900, letterSpacing: 2)))),
        ]))));
  }
}

// ═══════════════════════════════════════════════════════════════
//  PERFIL PÚBLICO — Muestra insignias de otro usuario
// ═══════════════════════════════════════════════════════════════
class PerfilPublicoScreen extends StatelessWidget {
  final String usuario;
  const PerfilPublicoScreen({super.key, required this.usuario});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(width: 40, height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08), shape: BoxShape.circle),
                child: const Center(child: Text('←',
                  style: TextStyle(color: kText, fontSize: 18))))),
          ]),
          const SizedBox(height: 24),
          Center(child: Container(
            width: 90, height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [RDSColor.green, kOrchid]),
              boxShadow: [BoxShadow(color: RDSColor.green.withOpacity(0.4), blurRadius: 20)]),
            child: Center(child: Text(
              usuario.isNotEmpty ? usuario[0].toUpperCase() : '?',
              style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w900))))),
          const SizedBox(height: 16),
          Center(child: Text(usuario,
            style: const TextStyle(color: kText, fontSize: 24, fontWeight: FontWeight.w900))),
          const SizedBox(height: 4),
          Center(child: Text(t('Rutero MDE', 'Rutero MDE'),
            style: TextStyle(color: kGreen, fontSize: 13, fontWeight: FontWeight.w600))),
          const SizedBox(height: 32),
          // Cargar insignias desde Firestore
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('usuarios_publicos')
                .doc(usuario)
                .collection('insignias')
                .snapshots(),
            builder: (ctx, snap) {
              if (!snap.hasData) {
                return const Center(child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(color: kGreen)));
              }
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(children: [
                    const Text('🏆', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 12),
                    Text(t('Aún sin insignias públicas',
                           'No public badges yet'),
                      style: const TextStyle(color: kTextMuted, fontSize: 14)),
                  ]));
              }
              return Column(children: [
                Text(t('${docs.length} insignias ganadas',
                       '${docs.length} badges earned'),
                  style: TextStyle(color: kGold, fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12, crossAxisSpacing: 12,
                  children: docs.map((d) {
                    final data = d.data() as Map<String, dynamic>;
                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: RDSColor.card, borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: RDSColor.gold.withOpacity(0.3))),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Text('🏅', style: TextStyle(fontSize: 32)),
                        const SizedBox(height: 6),
                        Text(data['nombre']?.toString() ?? '',
                          textAlign: TextAlign.center,
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: kText, fontSize: 10, fontWeight: FontWeight.w700)),
                      ]));
                  }).toList()),
              ]);
            }),
        ]))));
  }
}
