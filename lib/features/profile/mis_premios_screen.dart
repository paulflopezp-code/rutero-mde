// ════════════════════════════════════════════════════════════════════════════
//  RUTERO MDE — MisPremiosScreen
//  Extraído de main.dart (corrección de imports — 5-dic-2026)
// ════════════════════════════════════════════════════════════════════════════

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/constants.dart';
import '../../design_system_rutero.dart';
import '../../services/auth_service.dart';

class MisPremiosScreen extends StatelessWidget {
  const MisPremiosScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Column(children: [
        // Header
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF1A1000), Color(0xFF2A1A00)])),
          child: SafeArea(child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Row(children: [
              GestureDetector(
                onTap: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                },
                child: Container(width: 36, height: 36,
                  decoration: BoxDecoration(color: Colors.black.withOpacity(0.4), shape: BoxShape.circle),
                  child: const Center(child: Icon(RDSIcons.back, color: RDSColor.textPrimary, size: 18)))),
              const SizedBox(width: 14),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tMisPremiosTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
                  color: RDSColor.gold, letterSpacing: 2)),
                Text(tCodigosGanados,
                  style: const TextStyle(fontSize: 11, color: RDSColor.textMuted)),
              ]),
            ]))),
        ),

        // Lista de premios
        Expanded(
          child: user == null
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('🔒', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 12),
                Text(tIniciarSesionPremios,
                  style: const TextStyle(color: RDSColor.textMuted, fontSize: 14)),
              ]))
            : StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                  .collection('usuarios').doc(user.uid)
                  .collection('premios')
                  .orderBy('fecha', descending: true)
                  .snapshots(),
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting)
                    return const Center(child: CircularProgressIndicator(color: RDSColor.gold));
                  final premios = snap.data?.docs ?? [];
                  if (premios.isEmpty)
                    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text('🏆', style: TextStyle(fontSize: 52)),
                      const SizedBox(height: 12),
                      Text(tSinPremios, style: const TextStyle(color: RDSColor.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(tCompletaRutaPremio,
                        style: const TextStyle(color: RDSColor.textMuted, fontSize: 13), textAlign: TextAlign.center),
                    ]));
                  // Deduplicar premios por rutaNombre — evitar QR repetidos
                  final seenRutas = <String>{};
                  final premiosUnicos = premios.where((doc) {
                    final d = doc.data() as Map<String, dynamic>;
                    final rn = d['rutaNombre']?.toString() ?? doc.id;
                    return seenRutas.add(rn);
                  }).toList();
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: premiosUnicos.length,
                    itemBuilder: (ctx, i) {
                      final data = premiosUnicos[i].data() as Map<String, dynamic>;
                      final canjeado = data['canjeado'] ?? false;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: RDSColor.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: canjeado
                            ? Colors.white.withOpacity(0.06)
                            : RDSColor.gold.withOpacity(0.3))),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            data['insigniaImg'] != null
                              ? Image.asset(data['insigniaImg'], width: 56, height: 56,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) =>
                                    Text(data['emoji'] ?? '🏆', style: const TextStyle(fontSize: 28)))
                              : Text(data['emoji'] ?? '🏆', style: const TextStyle(fontSize: 28)),
                            const SizedBox(width: 10),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(data['rutaNombre'] ?? '',
                                style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                              Text(data['insignia'] ?? '',
                                style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
                            ])),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: canjeado ? RDSColor.textMuted.withOpacity(0.1) : RDSColor.green.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(RDSRadius.xl)),
                              child: Text(canjeado ? t('Canjeado', 'Redeemed') : t('Disponible', 'Available'),
                                style: TextStyle(color: canjeado ? RDSColor.textMuted : RDSColor.green,
                                  fontSize: 10, fontWeight: FontWeight.w700))),
                          ]),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: RDSColor.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: RDSColor.gold.withOpacity(0.2))),
                            child: Column(children: [
                              Text(data['codigo'] ?? '',
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900,
                                  color: RDSColor.gold, letterSpacing: 3)),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                                child: QrImageView(
                                  data: 'RUTERO-MDE|CODIGO:${data['codigo']}|RUTA:${data['rutaNombre']}',
                                  version: QrVersions.auto, size: 80,
                                  backgroundColor: Colors.white)),
                            ])),
                          const SizedBox(height: 10),
                          Text(data['premio'] ?? '',
                            style: const TextStyle(color: RDSColor.textMuted, fontSize: 11, height: 1.4)),
                        ]));
                    });
                })),
      ]),
    );
  }
}
