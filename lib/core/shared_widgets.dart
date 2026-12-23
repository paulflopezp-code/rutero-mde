// lib/core/shared_widgets.dart
// Widgets y painters compartidos entre main.dart y archivos extraídos.
// Estos fueron originalmente privados en main.dart (con _) y se hacen
// públicos aquí para que circuitos_screen.dart y otros puedan importarlos.
// ════════════════════════════════════════════════════════════════════════════

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../design_system_rutero.dart' show RDSColor;
import 'constants.dart' show t;
import '../models/circuito.dart' show ParadaCircuito, TriviaParada;
import '../services/pasaportes_service.dart' show PasaportesService;

// ─────────────────────────────────────────────────────────────────────────────
//  SectionHeader — encabezado de sección con título y subtítulo (versión pública)
// ─────────────────────────────────────────────────────────────────────────────

class SectionHeader extends StatelessWidget {
  final String titulo, subtitulo;
  const SectionHeader({super.key, required this.titulo, required this.subtitulo});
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

// ─────────────────────────────────────────────────────────────────────────────
//  LeafPatternPainter — patrón de hojas estilizadas, identidad paisa
// ─────────────────────────────────────────────────────────────────────────────

class LeafPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = RDSColor.green.withOpacity(0.04)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    // Líneas diagonales suaves
    const spacing = 32.0;
    for (double i = -size.height; i < size.width + size.height; i += spacing) {
      canvas.drawLine(Offset(i, 0), Offset(i + size.height, size.height), paint);
    }

    // Puntos decorativos tipo flor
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

// ─────────────────────────────────────────────────────────────────────────────
//  VasoCervezaPainter + VasoCerveza — widget animado del pasaporte cerveza
// ─────────────────────────────────────────────────────────────────────────────

class VasoCervezaPainter extends CustomPainter {
  final double progreso;
  final Color colorCerveza;
  final Color colorEspuma;
  VasoCervezaPainter({
    required this.progreso,
    this.colorCerveza = const Color(0xFFE8A020),
    this.colorEspuma = const Color(0xFFF5E6C0),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final vasoPath = Path()
      ..moveTo(w * 0.12, h * 0.05)
      ..lineTo(w * 0.88, h * 0.05)
      ..lineTo(w * 0.80, h * 0.95)
      ..lineTo(w * 0.20, h * 0.95)
      ..close();

    canvas.save();
    canvas.clipPath(vasoPath);
    canvas.drawPaint(Paint()..color = Colors.transparent);

    final nivelLiquido = h * 0.95 - (h * 0.85 * progreso.clamp(0.0, 1.0));
    final liquidoRect = Rect.fromLTRB(0, nivelLiquido, w, h * 0.95);
    canvas.drawRect(liquidoRect, Paint()..color = colorCerveza.withOpacity(0.85));

    if (progreso > 0.05) {
      final brilloRect = Rect.fromLTRB(w * 0.14, nivelLiquido, w * 0.19, h * 0.95);
      canvas.drawRect(brilloRect, Paint()
        ..color = Colors.white.withOpacity(0.18)
        ..blendMode = BlendMode.overlay);
    }

    if (progreso > 0.05) {
      final espumaH = h * 0.06;
      final espumaRect = Rect.fromLTRB(0, nivelLiquido - espumaH * 0.6, w, nivelLiquido + espumaH * 0.4);
      final espumaPath = Path();
      const int nBurbujas = 8;
      final bW = w / nBurbujas;
      espumaPath.moveTo(0, nivelLiquido);
      for (int i = 0; i < nBurbujas; i++) {
        espumaPath.arcToPoint(
          Offset((i + 1) * bW, nivelLiquido),
          radius: Radius.circular(bW * 0.6),
          clockwise: false,
        );
      }
      espumaPath.lineTo(w, espumaRect.top);
      espumaPath.lineTo(0, espumaRect.top);
      espumaPath.close();
      canvas.drawPath(espumaPath, Paint()..color = colorEspuma.withOpacity(0.90));
    }

    canvas.restore();

    final vasoStroke = Paint()
      ..color = Colors.white.withOpacity(0.55)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawPath(vasoPath, vasoStroke);

    final reflejoPaint = Paint()
      ..color = Colors.white.withOpacity(0.12)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final reflejoPath = Path()
      ..moveTo(w * 0.17, h * 0.12)
      ..lineTo(w * 0.22, h * 0.88);
    canvas.drawPath(reflejoPath, reflejoPaint);
  }

  @override
  bool shouldRepaint(VasoCervezaPainter old) => old.progreso != progreso;
}

/// Widget animado de vaso de cerveza para el pasaporte del circuito cerveza.
class VasoCerveza extends StatefulWidget {
  final int visitadas;
  final int total;
  final Color colorAccent;

  const VasoCerveza({
    super.key,
    required this.visitadas,
    required this.total,
    required this.colorAccent,
  });

  @override
  State<VasoCerveza> createState() => _VasoCervezaState();
}

class _VasoCervezaState extends State<VasoCerveza>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
  }

  @override
  void didUpdateWidget(VasoCerveza old) {
    super.didUpdateWidget(old);
    if (old.visitadas != widget.visitadas) {
      _ctrl.forward(from: old.visitadas / (old.total > 0 ? old.total : 1));
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double get _progresoFinal =>
      widget.total > 0 ? (widget.visitadas / widget.total).clamp(0.0, 1.0) : 0.0;

  @override
  Widget build(BuildContext context) {
    final hitos = <Map<String, dynamic>>[
      {'min': 1,  'emoji': '🍺', 'label': 'Primer sorbo'},
      {'min': (widget.total * 0.25).ceil(), 'emoji': '🌟', 'label': '25% — Explorador'},
      {'min': (widget.total * 0.50).ceil(), 'emoji': '🔥', 'label': '50% — Medio lleno'},
      {'min': (widget.total * 0.75).ceil(), 'emoji': '⚡', 'label': '75% — Casi listo'},
      {'min': widget.total, 'emoji': '🏆', 'label': '¡Circuito completo!'},
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A0A00),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.colorAccent.withOpacity(0.35), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: widget.colorAccent.withOpacity(0.12),
            blurRadius: 12, offset: const Offset(0, 4)),
        ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('🍺', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Text(
            'Tu pola va llenándose',
            style: TextStyle(
              color: widget.colorAccent,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              fontFamily: 'SpaceGrotesk',
              letterSpacing: -0.3,
            )),
          const Spacer(),
          Text(
            '${widget.visitadas}/${widget.total}',
            style: TextStyle(
              color: widget.colorAccent,
              fontSize: 15,
              fontWeight: FontWeight.w900,
              fontFamily: 'SpaceGrotesk',
            )),
        ]),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          AnimatedBuilder(
            animation: _anim,
            builder: (_, __) {
              final progresoAnimado = _anim.value * _progresoFinal;
              return SizedBox(
                width: 72,
                height: 110,
                child: CustomPaint(
                  painter: VasoCervezaPainter(
                    progreso: progresoAnimado,
                    colorCerveza: widget.colorAccent,
                    colorEspuma: const Color(0xFFF5E6C0),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: hitos.map((h) {
                final int min = h['min'] as int;
                final bool alcanzado = widget.visitadas >= min;
                final bool esSiguiente =
                    !alcanzado && widget.visitadas < min &&
                    hitos.indexWhere((x) => !(widget.visitadas >= (x['min'] as int))) ==
                        hitos.indexOf(h);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Text(
                      h['emoji'] as String,
                      style: TextStyle(
                        fontSize: 14,
                        color: alcanzado ? null : Colors.white24,
                      )),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        h['label'] as String,
                        style: TextStyle(
                          color: alcanzado
                              ? Colors.white
                              : esSiguiente
                                  ? widget.colorAccent.withOpacity(0.65)
                                  : Colors.white24,
                          fontSize: 10,
                          fontWeight: alcanzado
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ))),
                    if (alcanzado)
                      const Text('✓',
                        style: TextStyle(color: Color(0xFF5BAD6F),
                          fontSize: 11, fontWeight: FontWeight.w900)),
                  ]),
                );
              }).toList(),
            )),
        ]),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: widget.colorAccent.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: widget.colorAccent.withOpacity(0.20))),
          child: Text(
            widget.visitadas == 0
                ? '¡Arrancá tu recorrido por las mejores cervezas de Medellín!'
                : widget.visitadas >= widget.total
                    ? '🏆 ¡Circuito completado! Sos un verdadero Loco por la Pola.'
                    : '¡Vas bien! Todavía te quedan ${widget.total - widget.visitadas} cervecerías por explorar.',
            style: TextStyle(
              color: widget.colorAccent.withOpacity(0.80),
              fontSize: 11,
              fontStyle: FontStyle.italic,
              height: 1.4,
            ))),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  QRScannerScreen — Pantalla de escaneo QR para validación de museos/bares
// ─────────────────────────────────────────────────────────────────────────────

class QRScannerScreen extends StatefulWidget {
  final String nombreParada;
  final String paradaId;
  final String tipoCircuito;
  const QRScannerScreen({
    super.key,
    required this.nombreParada,
    required this.paradaId,
    this.tipoCircuito = 'museo',
  });

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
    torchEnabled: false,
  );
  bool _escaneado = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_escaneado) return;
    final barcode = capture.barcodes.firstOrNull;
    final valor = barcode?.rawValue;
    if (valor == null || valor.isEmpty) return;
    _escaneado = true;
    _controller.stop();
    Navigator.pop(context, valor);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 18),
        ),
        title: Text(
          widget.nombreParada,
          style: const TextStyle(color: Colors.white, fontSize: 14,
              fontWeight: FontWeight.w700),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: ValueListenableBuilder(
              valueListenable: _controller,
              builder: (_, state, __) {
                final torchOn = state.torchState == TorchState.on;
                return Icon(
                  torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                  color: torchOn ? RDSColor.gold : Colors.white54,
                );
              },
            ),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          CustomPaint(
            painter: QROverlayPainter(),
            child: const SizedBox.expand(),
          ),
          Positioned(
            bottom: 60,
            left: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.tipoCircuito == 'musico'
                      ? 'Apunta al código QR del bar'
                      : 'Apunta al código QR del museo',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white, fontSize: 14,
                      fontWeight: FontWeight.w700,
                      fontFamily: widget.tipoCircuito == 'musico' ? 'SpaceGrotesk' : null,
                      letterSpacing: widget.tipoCircuito == 'musico' ? -0.3 : null)),
                  const SizedBox(height: 4),
                  Text('El QR está en la entrada de ${widget.nombreParada}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white60, fontSize: 12,
                      fontFamily: widget.tipoCircuito == 'musico' ? 'SpaceGrotesk' : null)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class QROverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final dimPaint = Paint()..color = Colors.black.withOpacity(0.55);
    final clearPaint = Paint()..blendMode = BlendMode.clear;
    final borderPaint = Paint()
      ..color = RDSColor.gold
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final windowSize = size.width * 0.68;
    final left = (size.width - windowSize) / 2;
    final top = (size.height - windowSize) / 2 - 30;
    final window = Rect.fromLTWH(left, top, windowSize, windowSize);
    const radius = Radius.circular(16);

    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawRect(Offset.zero & size, dimPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(window, radius), clearPaint);
    canvas.restore();

    canvas.drawRRect(RRect.fromRectAndRadius(window, radius), borderPaint);

    const cornerLen = 24.0;
    final cp = Paint()
      ..color = RDSColor.gold
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(left, top + cornerLen), Offset(left, top), cp);
    canvas.drawLine(Offset(left, top), Offset(left + cornerLen, top), cp);
    canvas.drawLine(Offset(left + windowSize - cornerLen, top),
        Offset(left + windowSize, top), cp);
    canvas.drawLine(Offset(left + windowSize, top),
        Offset(left + windowSize, top + cornerLen), cp);
    canvas.drawLine(Offset(left, top + windowSize - cornerLen),
        Offset(left, top + windowSize), cp);
    canvas.drawLine(Offset(left, top + windowSize),
        Offset(left + cornerLen, top + windowSize), cp);
    canvas.drawLine(Offset(left + windowSize - cornerLen, top + windowSize),
        Offset(left + windowSize, top + windowSize), cp);
    canvas.drawLine(Offset(left + windowSize, top + windowSize - cornerLen),
        Offset(left + windowSize, top + windowSize), cp);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
//  TriviaMuseoScreen — Pantalla de trivia post check-in (1 intento)
// ─────────────────────────────────────────────────────────────────────────────

class TriviaMuseoScreen extends StatefulWidget {
  final String circuitoId;
  final ParadaCircuito parada;

  const TriviaMuseoScreen({
    super.key,
    required this.circuitoId,
    required this.parada,
  });

  @override
  State<TriviaMuseoScreen> createState() => _TriviaMuseoScreenState();
}

class _TriviaMuseoScreenState extends State<TriviaMuseoScreen> {
  int? _opcionSeleccionada;
  bool _respondida = false;
  bool _acertada = false;
  bool _guardando = false;

  TriviaParada get trivia => widget.parada.trivia!;

  Future<void> _responder(int index) async {
    if (_respondida || _guardando) return;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;

    final esCorrecta = index == trivia.correctaIndex;
    setState(() {
      _opcionSeleccionada = index;
      _respondida = true;
      _acertada = esCorrecta;
      _guardando = true;
    });

    await PasaportesService.registrarTrivia(
      uid: uid,
      circuitoId: widget.circuitoId,
      paradaId: widget.parada.id,
      acertada: esCorrecta,
      opcionElegida: index,
      puntosBonus: trivia.puntosBonus,
    );

    if (mounted) setState(() => _guardando = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      appBar: AppBar(
        backgroundColor: RDSColor.base,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context, _respondida ? _acertada : null),
          child: const Icon(Icons.arrow_back_ios_new_rounded,
            color: RDSColor.textPrimary, size: 18)),
        title: Text(
          widget.parada.nombre,
          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14,
            fontWeight: FontWeight.w700),
          overflow: TextOverflow.ellipsis),
      ),
      body: WillPopScope(
        onWillPop: () async {
          Navigator.pop(context, _respondida ? _acertada : null);
          return false;
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [
                    RDSColor.gold.withOpacity(0.18),
                    RDSColor.gold.withOpacity(0.06),
                  ]),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: RDSColor.gold.withOpacity(0.35))),
              child: Column(children: [
                const Text('🧠', style: TextStyle(fontSize: 42)),
                const SizedBox(height: 10),
                const Text('Trivia de observación',
                  style: TextStyle(color: RDSColor.gold, fontSize: 13,
                    fontWeight: FontWeight.w700, letterSpacing: 1)),
                const SizedBox(height: 4),
                Text(
                  _respondida
                    ? (_acertada ? '+${trivia.puntosBonus} pts ganados 🎯' : 'Mejor suerte la próxima')
                    : '+${trivia.puntosBonus} pts si aciertas · Solo 1 intento',
                  style: TextStyle(
                    color: _respondida
                      ? (_acertada ? RDSColor.green : Colors.redAccent)
                      : RDSColor.textMuted,
                    fontSize: 12),
                  textAlign: TextAlign.center),
              ])),
            const SizedBox(height: 24),

            Text(trivia.preguntaT,
              style: const TextStyle(
                color: RDSColor.textPrimary, fontSize: 17,
                fontWeight: FontWeight.w800, height: 1.4)),
            const SizedBox(height: 20),

            ...List.generate(trivia.opcionesT.length, (i) {
              final esSeleccionada = _opcionSeleccionada == i;
              final esCorrecta = i == trivia.correctaIndex;

              Color borderColor = RDSColor.textMuted.withOpacity(0.2);
              Color bgColor = RDSColor.card;
              Color textColor = RDSColor.textPrimary;
              Widget? trailingIcon;

              if (_respondida) {
                if (esCorrecta) {
                  borderColor = RDSColor.green.withOpacity(0.6);
                  bgColor = RDSColor.green.withOpacity(0.1);
                  textColor = RDSColor.green;
                  trailingIcon = const Icon(Icons.check_circle_rounded,
                    color: RDSColor.green, size: 20);
                } else if (esSeleccionada) {
                  borderColor = Colors.redAccent.withOpacity(0.6);
                  bgColor = Colors.redAccent.withOpacity(0.08);
                  textColor = Colors.redAccent;
                  trailingIcon = const Icon(Icons.cancel_rounded,
                    color: Colors.redAccent, size: 20);
                } else {
                  textColor = RDSColor.textMuted;
                }
              } else {
                if (esSeleccionada) {
                  borderColor = RDSColor.gold.withOpacity(0.6);
                  bgColor = RDSColor.gold.withOpacity(0.1);
                  textColor = RDSColor.gold;
                }
              }

              return GestureDetector(
                onTap: _respondida ? null : () => _responder(i),
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor)),
                  child: Row(children: [
                    Container(
                      width: 26, height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _respondida && esCorrecta
                          ? RDSColor.green.withOpacity(0.2)
                          : _respondida && esSeleccionada && !esCorrecta
                            ? Colors.redAccent.withOpacity(0.15)
                            : RDSColor.surface),
                      child: Center(
                        child: Text(
                          ['A', 'B', 'C', 'D'][i],
                          style: TextStyle(
                            color: textColor, fontSize: 12,
                            fontWeight: FontWeight.w800)))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(trivia.opcionesT[i],
                        style: TextStyle(
                          color: textColor, fontSize: 14,
                          fontWeight: esSeleccionada || (_respondida && esCorrecta)
                            ? FontWeight.w700 : FontWeight.w500))),
                    if (trailingIcon != null) trailingIcon,
                  ])));
            }),

            if (_respondida) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: RDSColor.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: RDSColor.textMuted.withOpacity(0.15))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      Text('💡', style: TextStyle(fontSize: 16)),
                      SizedBox(width: 8),
                      Text('¿Sabías que?',
                        style: TextStyle(color: RDSColor.gold, fontSize: 13,
                          fontWeight: FontWeight.w700)),
                    ]),
                    const SizedBox(height: 8),
                    Text(trivia.explicacionT,
                      style: const TextStyle(
                        color: RDSColor.textMuted, fontSize: 13, height: 1.5)),
                  ])),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => Navigator.pop(context, _acertada),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: RDSColor.gold,
                    borderRadius: BorderRadius.circular(14)),
                  child: const Text('Continuar',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black, fontSize: 15,
                      fontWeight: FontWeight.w800)))),
            ],

            const SizedBox(height: 40),
          ]),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  GestionEventoScreen — Admin: activar/desactivar evento en una parada
// ─────────────────────────────────────────────────────────────────────────────

class GestionEventoScreen extends StatefulWidget {
  final String circuitoId;
  final ParadaCircuito parada;
  const GestionEventoScreen({
    super.key, required this.circuitoId, required this.parada});
  @override
  State<GestionEventoScreen> createState() => _GestionEventoScreenState();
}

class _GestionEventoScreenState extends State<GestionEventoScreen> {
  late bool _eventoActivo;
  late TextEditingController _nombreCtrl;
  late TextEditingController _descripcionCtrl;
  late TextEditingController _horaCtrl;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _eventoActivo   = widget.parada.eventoActivo;
    _nombreCtrl     = TextEditingController(text: widget.parada.eventoNombre);
    _descripcionCtrl= TextEditingController(text: widget.parada.descripcionEvento);
    _horaCtrl       = TextEditingController(text: widget.parada.eventoHora);
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _descripcionCtrl.dispose();
    _horaCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    try {
      final data = <String, dynamic>{
        'eventoActivo':     _eventoActivo,
        'eventoNombre':     _nombreCtrl.text.trim(),
        'descripcionEvento': _descripcionCtrl.text.trim(),
        'eventoHora':       _horaCtrl.text.trim(),
      };
      await FirebaseFirestore.instance
        .collection('circuitos_festivales')
        .doc(widget.circuitoId)
        .collection('paradas')
        .doc(widget.parada.id)
        .update(data);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_eventoActivo
            ? t('🔥 Evento activado — push enviado a inscritos', '🔥 Event activated — push sent to registered users')
            : t('✅ Evento desactivado', '✅ Event deactivated')),
          backgroundColor: _eventoActivo ? RDSColor.gold : RDSColor.green,
          behavior: SnackBarBehavior.floating));
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _guardando = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      appBar: AppBar(
        backgroundColor: RDSColor.base,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.arrow_back_ios_new_rounded,
            color: RDSColor.textPrimary, size: 18)),
        title: Text(t('Gestionar evento', 'Manage event'),
          style: const TextStyle(
            color: RDSColor.textPrimary, fontSize: 15,
            fontWeight: FontWeight.w700)),
        centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: RDSColor.card,
              borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Text(widget.parada.emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.parada.nombre,
                    style: const TextStyle(
                      color: RDSColor.textPrimary,
                      fontSize: 15, fontWeight: FontWeight.w700)),
                  if (widget.parada.barrio.isNotEmpty)
                    Text(widget.parada.barrio,
                      style: const TextStyle(
                        color: RDSColor.textMuted, fontSize: 12)),
                ])),
            ])),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _eventoActivo
                ? RDSColor.gold.withOpacity(0.12)
                : RDSColor.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _eventoActivo
                  ? RDSColor.gold.withOpacity(0.5)
                  : RDSColor.borderSubtle)),
            child: Row(children: [
              Icon(Icons.local_fire_department_rounded,
                color: _eventoActivo ? RDSColor.gold : RDSColor.textMuted,
                size: 22),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('Evento activo ahora', 'Event active now'),
                    style: TextStyle(
                      color: _eventoActivo
                        ? RDSColor.gold : RDSColor.textPrimary,
                      fontSize: 14, fontWeight: FontWeight.w700)),
                  Text(_eventoActivo
                    ? t('Se notificará a los inscritos', 'Registered users will be notified')
                    : t('Sin evento en curso', 'No active event'),
                    style: const TextStyle(
                      color: RDSColor.textMuted, fontSize: 12)),
                ])),
              Switch(
                value: _eventoActivo,
                onChanged: (v) => setState(() => _eventoActivo = v),
                activeColor: RDSColor.gold),
            ])),
          const SizedBox(height: 20),
          Text(t('Nombre del evento', 'Event name'),
            style: const TextStyle(
              color: RDSColor.textMuted, fontSize: 12,
              fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          _campo(_nombreCtrl, t('🎸 Noche de Open Mic', '🎸 Open Mic Night'), maxLines: 1),
          const SizedBox(height: 14),
          Text(t('Descripción', 'Description'),
            style: const TextStyle(
              color: RDSColor.textMuted, fontSize: 12,
              fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          _campo(_descripcionCtrl,
            t('Entrada libre · 2x1 en cervezas artesanales',
              'Free entry · 2x1 on craft beers'),
            maxLines: 2),
          const SizedBox(height: 14),
          Text(t('Horario del evento', 'Event schedule'),
            style: const TextStyle(
              color: RDSColor.textMuted, fontSize: 12,
              fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          _campo(_horaCtrl, '8:00 PM – 11:00 PM', maxLines: 1),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: _guardando ? null : _guardar,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: _eventoActivo ? RDSColor.gold : RDSColor.green,
                borderRadius: BorderRadius.circular(14)),
              child: _guardando
                ? const Center(child: SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.black, strokeWidth: 2)))
                : Text(
                    _eventoActivo ? t('🔥 Activar evento', '🔥 Activate event') : t('✅ Guardar cambios', '✅ Save changes'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.black, fontSize: 15,
                      fontWeight: FontWeight.w800)))),
        ])));
  }

  Widget _campo(TextEditingController ctrl, String hint, {int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: RDSColor.textMuted, fontSize: 13),
        filled: true,
        fillColor: RDSColor.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: RDSColor.borderSubtle)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: RDSColor.borderSubtle)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: RDSColor.gold))));
  }
}
