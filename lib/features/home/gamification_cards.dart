// ignore_for_file: use_build_context_synchronously
// lib/features/home/gamification_cards.dart
// Fase 8 — extraído de main.dart (4-dic-2026)
// Contiene: CuriosidadCard, RetoCard, TriviaCard,
//           TipSensorialCard, MisionEpicaCard

import 'package:flutter/material.dart';
import '../../design_system_rutero.dart'
    show RDSColor, RDSIcons, RDSSpace, RDSType;
import '../../core/constants.dart'
    show t, kLang, kCafe,
         kCuriosidadesPorSitio, kRetosPorSitio,
         kTriviasPorSitio, kTipsSensorialesPorSitio, kMisionesPorRuta;
import '../../services/rutas_service.dart' show RutasService;

// ─────────────────────────────────────────
//  DATO CURIOSO
// ─────────────────────────────────────────
class CuriosidadCard extends StatelessWidget {
  final String sitioNombre;
  const CuriosidadCard({super.key, required this.sitioNombre});

  @override
  Widget build(BuildContext context) {
    final data = kCuriosidadesPorSitio[sitioNombre] ??
        RutasService().getCuriosidad(sitioNombre);
    if (data == null) return const SizedBox.shrink();
    final texto = kLang == 'en'
        ? (data['en'] ?? data['es'] ?? '')
        : (data['es'] ?? '');
    if (texto.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: RDSColor.gold.withOpacity(0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: RDSColor.gold.withOpacity(0.35)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('💡', style: TextStyle(fontSize: 24)),
        const SizedBox(width: 10),
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(t('¿Sabías que...?', 'Did you know?'),
                  style: const TextStyle(
                      color: RDSColor.gold,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3)),
              const SizedBox(height: 4),
              Text(texto,
                  style: const TextStyle(
                      color: RDSColor.textPrimary,
                      fontSize: 13,
                      height: 1.4)),
            ])),
      ]),
    );
  }
}

// ─────────────────────────────────────────
//  MINI-RETO
// ─────────────────────────────────────────
class RetoCard extends StatefulWidget {
  final String sitioNombre;
  final VoidCallback? onCompletado;
  const RetoCard(
      {super.key, required this.sitioNombre, this.onCompletado});

  @override
  State<RetoCard> createState() => _RetoCardState();
}

class _RetoCardState extends State<RetoCard> {
  bool _completado = false;

  @override
  Widget build(BuildContext context) {
    final data = kRetosPorSitio[widget.sitioNombre] ??
        RutasService().getReto(widget.sitioNombre);
    if (data == null) return const SizedBox.shrink();
    final reto = kLang == 'en'
        ? (data['reto_en'] ?? data['reto_es'])
        : data['reto_es'];
    final puntos = data['puntos'] ?? 10;
    final emoji = data['emoji'] ?? '🎯';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: _completado
            ? [
                RDSColor.green.withOpacity(0.2),
                RDSColor.green.withOpacity(0.05)
              ]
            : [
                RDSColor.orchid.withOpacity(0.15),
                RDSColor.orchid.withOpacity(0.03)
              ]),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _completado
              ? RDSColor.green.withOpacity(0.5)
              : RDSColor.orchid.withOpacity(0.4),
          width: 1.5,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Text(t('MINI-RETO', 'MINI-CHALLENGE'),
              style: TextStyle(
                  color: _completado ? RDSColor.green : RDSColor.orchid,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5)),
          const Spacer(),
          Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color:
                      (_completado ? RDSColor.green : RDSColor.orchid)
                          .withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10)),
              child: Text('+$puntos pts',
                  style: TextStyle(
                      color: _completado
                          ? RDSColor.green
                          : RDSColor.orchid,
                      fontSize: 11,
                      fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 8),
        Text(reto,
            style: const TextStyle(
                color: RDSColor.textPrimary,
                fontSize: 14,
                height: 1.4)),
        const SizedBox(height: 10),
        GestureDetector(
            onTap: _completado
                ? null
                : () {
                    setState(() => _completado = true);
                    widget.onCompletado?.call();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        backgroundColor: RDSColor.green,
                        content: Text(t(
                            '🎉 ¡Reto completado! +$puntos puntos',
                            '🎉 Challenge completed! +$puntos points')),
                        duration: const Duration(seconds: 2)));
                  },
            child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                    color: _completado ? RDSColor.green : RDSColor.orchid,
                    borderRadius: BorderRadius.circular(10)),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_completado ? '✅' : '🎯',
                          style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 8),
                      Text(
                          _completado
                              ? t('COMPLETADO', 'COMPLETED')
                              : t('MARCAR COMO COMPLETADO',
                                  'MARK AS COMPLETED'),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2)),
                    ]))),
      ]),
    );
  }
}

// ─────────────────────────────────────────
//  TRIVIA
// ─────────────────────────────────────────
class TriviaCard extends StatefulWidget {
  final String sitioNombre;
  final VoidCallback? onAcertado;
  const TriviaCard(
      {super.key, required this.sitioNombre, this.onAcertado});

  @override
  State<TriviaCard> createState() => _TriviaCardState();
}

class _TriviaCardState extends State<TriviaCard> {
  int? _seleccion;
  bool _respondido = false;

  @override
  Widget build(BuildContext context) {
    final data = kTriviasPorSitio[widget.sitioNombre];
    if (data == null) return const SizedBox.shrink();
    final pregunta = kLang == 'en'
        ? (data['pregunta_en'] ?? data['pregunta_es'])
        : data['pregunta_es'];
    final opciones =
        (kLang == 'en' ? data['opciones_en'] : data['opciones_es'])
            as List;
    final correcta = (data['correcta'] as int?) ?? 0;
    final puntos = data['puntos'] ?? 10;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: RDSColor.surface,
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: RDSColor.accent.withOpacity(0.4), width: 1.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('🤔', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Text(t('TRIVIA', 'TRIVIA'),
              style: const TextStyle(
                  color: RDSColor.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5)),
          const Spacer(),
          Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: RDSColor.accent.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10)),
              child: Text('+$puntos pts',
                  style: const TextStyle(
                      color: RDSColor.accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 10),
        Text(pregunta,
            style: const TextStyle(
                color: RDSColor.textPrimary, fontSize: 14, height: 1.4)),
        const SizedBox(height: 12),
        ...List.generate(opciones.length, (i) {
          final esCorrecta = i == correcta;
          final esSeleccionada = _seleccion == i;
          Color bg = Colors.white.withOpacity(0.04);
          Color border = Colors.white.withOpacity(0.1);
          if (_respondido) {
            if (esCorrecta) {
              bg = RDSColor.green.withOpacity(0.2);
              border = RDSColor.green;
            } else if (esSeleccionada) {
              bg = Colors.red.withOpacity(0.15);
              border = Colors.red.withOpacity(0.5);
            }
          }
          return GestureDetector(
              onTap: _respondido
                  ? null
                  : () {
                      setState(() {
                        _seleccion = i;
                        _respondido = true;
                      });
                      if (esCorrecta) widget.onAcertado?.call();
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          backgroundColor: esCorrecta
                              ? RDSColor.green
                              : Colors.red.shade700,
                          content: Text(esCorrecta
                              ? t('✅ ¡Correcto! +$puntos puntos',
                                  '✅ Correct! +$puntos points')
                              : t(
                                  '❌ Casi — la respuesta correcta está marcada',
                                  '❌ Close — correct answer is marked')),
                          duration: const Duration(seconds: 3)));
                    },
              child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: border)),
                  child: Row(children: [
                    Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: RDSColor.textMuted),
                            color: _respondido && esCorrecta
                                ? RDSColor.green
                                : Colors.transparent),
                        child: _respondido && esCorrecta
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 14)
                            : Center(
                                child: Text(
                                    String.fromCharCode(65 + i),
                                    style: const TextStyle(
                                        color: RDSColor.textMuted,
                                        fontSize: 11,
                                        fontWeight:
                                            FontWeight.w700)))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Text(opciones[i].toString(),
                            style: const TextStyle(
                                color: RDSColor.textPrimary,
                                fontSize: 13))),
                  ])));
        }),
      ]),
    );
  }
}

// ─────────────────────────────────────────
//  TIP SENSORIAL
// ─────────────────────────────────────────
class TipSensorialCard extends StatelessWidget {
  final String sitioNombre;
  const TipSensorialCard({super.key, required this.sitioNombre});

  @override
  Widget build(BuildContext context) {
    final data = kTipsSensorialesPorSitio[sitioNombre] ??
        RutasService().getTip(sitioNombre);
    if (data == null) return const SizedBox.shrink();
    final texto = kLang == 'en'
        ? (data['en'] ?? data['es'] ?? '')
        : (data['es'] ?? '');
    final emoji = data['emoji'] ?? '✨';
    if (texto.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kCafe.withOpacity(0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kCafe.withOpacity(0.3)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(width: 10),
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(t('VIVE EL LUGAR', 'LIVE THE MOMENT'),
                  style: TextStyle(
                      color: kCafe.withOpacity(0.9),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3)),
              const SizedBox(height: 4),
              Text(texto,
                  style: const TextStyle(
                      color: RDSColor.textPrimary,
                      fontSize: 13,
                      height: 1.4,
                      fontStyle: FontStyle.italic)),
            ])),
      ]),
    );
  }
}

// ─────────────────────────────────────────
//  MISIÓN ÉPICA
// ─────────────────────────────────────────
class MisionEpicaCard extends StatelessWidget {
  final String rutaNombre;
  const MisionEpicaCard({super.key, required this.rutaNombre});

  @override
  Widget build(BuildContext context) {
    final data = kMisionesPorRuta[rutaNombre] ??
        RutasService().getMisionEpica(rutaNombre);
    if (data == null) return const SizedBox.shrink();
    final nombre =
        kLang == 'en' ? data['nombre_en'] : data['nombre_es'];
    final descripcion =
        kLang == 'en' ? data['descripcion_en'] : data['descripcion_es'];
    final recompensa =
        kLang == 'en' ? data['recompensa_en'] : data['recompensa_es'];
    final objetivo = data['objetivo'];
    final puntos = data['puntos'];
    final emoji = data['emoji'] ?? '🏆';

    return Container(
      margin: const EdgeInsets.only(top: 16, bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: [
              RDSColor.gold.withOpacity(0.25),
              RDSColor.orchid.withOpacity(0.15)
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RDSColor.gold.withOpacity(0.6), width: 2),
        boxShadow: [
          BoxShadow(
              color: RDSColor.gold.withOpacity(0.15), blurRadius: 16)
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(t('MISIÓN ÉPICA', 'EPIC MISSION'),
                    style: const TextStyle(
                        color: RDSColor.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5)),
                Text(nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: RDSColor.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w900)),
              ])),
          Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: RDSColor.gold.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(12)),
              child: Text('+$puntos pts',
                  style: const TextStyle(
                      color: RDSColor.gold,
                      fontSize: 12,
                      fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 12),
        Text(descripcion,
            style: const TextStyle(
                color: RDSColor.textPrimary, fontSize: 13, height: 1.5)),
        const SizedBox(height: 10),
        Row(children: [
          const Text('🎯', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(t('Objetivo:', 'Target:'),
              style: const TextStyle(
                  color: RDSColor.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
          const SizedBox(width: 4),
          Text('$objetivo',
              style: const TextStyle(
                  color: RDSColor.gold,
                  fontSize: 12,
                  fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          const Text('🏅', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(t('Recompensa:', 'Reward:'),
              style: const TextStyle(
                  color: RDSColor.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
          const SizedBox(width: 4),
          Expanded(
              child: Text(recompensa,
                  style: const TextStyle(
                      color: RDSColor.textPrimary,
                      fontSize: 11,
                      fontStyle: FontStyle.italic))),
        ]),
      ]),
    );
  }
}
