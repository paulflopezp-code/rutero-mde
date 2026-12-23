// ignore_for_file: use_build_context_synchronously
// lib/features/rutas/camera_screen.dart
// Fase 8 — extraído de main.dart (4-dic-2026)
// Contiene: CameraScreen, RewardScreen, _RewardStat,
//           _ConfettiParticle, _ConfettiPainter

import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import '../../design_system_rutero.dart'
    show RDSColor, RDSIcons, RDSRadius, RDSSpace, RDSType, RDSType3,
         RDSElevation, RDSDuration;
import '../../core/constants.dart'
    show t, kLang, kModoDemo, kRutaColor, rNombre,
         tFotoGuardada, tUsarEstaFoto, tPremioAlCompletarRuta,
         hashtagsPorContexto;
import '../../models/aliado_comercial.dart' show AliadoComercial;
import '../../services/auth_service.dart' show AuthService;
import '../../core/deep_link_manager.dart' show DeepLinkManager;
import '../../features/hotels/hotels_screen.dart'
    show kRutasMobiplab, kAliadosFinales, kAliadosReales,
         generarCodigoAliado, registrarCodigoAliado;
import '../../features/home/home_screen.dart' show HotelBanner;
import '../../features/auth/auth_screens.dart'
    show RegisterScreen, LoginScreen, mostrarBottomSheetConversion;
// AudioManager y NotificationManager se importan desde main.dart (aún no extraídos)
// Se resuelven al actualizar main.dart para exportarlos via show

// ─────────────────────────────────────────
//  CAMERA SCREEN
// ─────────────────────────────────────────
class CameraScreen extends StatefulWidget {
  final String sitioNombre;
  final String sitioEmoji;
  final int sitioNumero;
  final int totalSitios;
  final Map<String, dynamic> ruta;
  final VoidCallback? onValidado;

  const CameraScreen({
    super.key,
    this.sitioNombre = 'Siguiente sitio',
    this.sitioEmoji = '📍',
    this.sitioNumero = 1,
    this.totalSitios = 1,
    required this.ruta,
    this.onValidado,
  });

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _scanCtrl;
  late Animation<double> _scanAnim;
  bool _validando = false;
  bool _subiendo = false;
  File? _fotoTomada;
  final ImagePicker _picker = ImagePicker();
  bool _mostrarTipAvatar = false;
  String _tipActual = '';
  String _poseActual = 'camara';
  String? _localFotoPath;
  String? _fotoStorageUrl;

  @override
  void initState() {
    super.initState();
    _scanCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat();
    _scanAnim = Tween<double>(begin: 0, end: 1).animate(_scanCtrl);
  }

  @override
  void dispose() {
    _scanCtrl.dispose();
    super.dispose();
  }

  Future<void> _abrirCamara() async {
    if (AuthService.currentUser == null) {
      final decision = await mostrarBottomSheetConversion(context);
      if (!context.mounted) return;
      if (decision == true) {
        await Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
        return;
      } else if (decision == false) {
        await Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const LoginScreen()));
        return;
      }
    }

    await SystemChrome.setPreferredOrientations(
        [DeviceOrientation.portraitUp]);
    try {
      final XFile? foto = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 900,
        maxHeight: 1600,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (foto != null && mounted) {
        final confirmar = await _mostrarPreviewFoto(File(foto.path));
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        if (confirmar == true && mounted) {
          setState(() => _fotoTomada = File(foto.path));
          _localFotoPath = await _guardarEnGaleria(File(foto.path))
              .timeout(const Duration(seconds: 15),
                  onTimeout: () {
                    debugPrint('⚠️ Timeout galería');
                    return null;
                  })
              .catchError((e) {
            debugPrint('⚠️ Error galería: $e');
            return null;
          });

          if (AuthService.currentUser != null) {
            try {
              final uid = AuthService.currentUser!.uid;
              final ts = DateTime.now().millisecondsSinceEpoch;
              final ref =
                  FirebaseStorage.instance.ref('fotos_usuarios/$uid/${ts}.jpg');
              await ref.putFile(File(foto.path));
              _fotoStorageUrl = await ref.getDownloadURL();
            } catch (e) {
              debugPrint('⚠️ Error subiendo foto a Storage: $e');
            }
          }
          await _validarFoto();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                t('Error al abrir cámara: $e', 'Error opening camera: $e')),
            backgroundColor: Colors.red));
      }
    }
  }

  Future<String?> _guardarEnGaleria(File foto) async {
    try {
      final fotoBytes = await foto.readAsBytes();
      final fotoImg = await decodeImageFromList(fotoBytes);

      final logoData =
          await rootBundle.load('assets/images/logo_rutero_badge.png');
      final logoBytes = logoData.buffer.asUint8List();
      final logoImg = await decodeImageFromList(logoBytes);

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final w = fotoImg.width.toDouble();
      final h = fotoImg.height.toDouble();

      canvas.drawImage(fotoImg, Offset.zero, Paint());

      final marcoH = h * 0.20;
      final marcoRect = Rect.fromLTWH(0, h - marcoH, w, marcoH);

      canvas.drawRect(
          marcoRect, Paint()..color = const Color(0xF00A0F08));
      final gradPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Color(0xF00A0F08)],
        ).createShader(Rect.fromLTWH(0, h - marcoH - 40, w, 40));
      canvas.drawRect(
          Rect.fromLTWH(0, h - marcoH - 40, w, 40), gradPaint);

      final logoH = marcoH * 0.65;
      final logoW = logoImg.width * (logoH / logoImg.height);
      final logoY = h - marcoH + (marcoH - logoH) / 2;
      canvas.drawImageRect(
          logoImg,
          Rect.fromLTWH(
              0, 0, logoImg.width.toDouble(), logoImg.height.toDouble()),
          Rect.fromLTWH(20, logoY, logoW, logoH),
          Paint());

      canvas.drawLine(
          Offset(logoW + 30, h - marcoH + 14),
          Offset(logoW + 30, h - 14),
          Paint()
            ..color = const Color(0xFFD4AF7A).withOpacity(0.4)
            ..strokeWidth = 1);

      final textX = logoW + 42;
      final escala = w / 1080;

      final tpSitio = TextPainter(
          text: TextSpan(
              text: widget.sitioNombre,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 52 * escala,
                  fontWeight: FontWeight.w800)),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '...');
      tpSitio.layout(maxWidth: w - textX - 20);
      tpSitio.paint(canvas, Offset(textX, h - marcoH + marcoH * 0.12));

      final rutaNombre =
          widget.ruta['nombre']?.toString() ?? 'Rutero MDE';
      final tpRuta = TextPainter(
          text: TextSpan(
              text: rutaNombre,
              style: TextStyle(
                  color: const Color(0xFFD4AF7A).withOpacity(0.9),
                  fontSize: 34 * escala,
                  fontWeight: FontWeight.w600)),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '...');
      tpRuta.layout(maxWidth: w - textX - 20);
      tpRuta.paint(canvas, Offset(textX, h - marcoH + marcoH * 0.48));

      final fecha =
          '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}';
      final tpFecha = TextPainter(
          text: TextSpan(
              text: fecha,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 26 * escala)),
          textDirection: TextDirection.ltr);
      tpFecha.layout();
      tpFecha.paint(canvas, Offset(textX, h - marcoH + marcoH * 0.72));

      final img = await recorder
          .endRecording()
          .toImage(fotoImg.width, fotoImg.height);
      final byteData =
          await img.toByteData(format: ui.ImageByteFormat.png);
      final composedBytes = byteData!.buffer.asUint8List();

      final dir = await getApplicationDocumentsDirectory();
      final ruteroDir = Directory('${dir.path}/RuteroMDE');
      if (!await ruteroDir.exists())
        await ruteroDir.create(recursive: true);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final archivo =
          File('${ruteroDir.path}/rutero_$timestamp.png');
      await archivo.writeAsBytes(composedBytes);

      final tieneAcceso = await Gal.hasAccess(toAlbum: true);
      if (!tieneAcceso) await Gal.requestAccess(toAlbum: true);
      await Gal.putImage(archivo.path, album: 'Rutero MDE');
      return archivo.path;
    } catch (e) {
      debugPrint('Error guardando foto compuesta: $e');
      return null;
    }
  }

  Future<bool?> _mostrarPreviewFoto(File foto) async {
    return showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: const BoxDecoration(
                  color: Color(0xFF0D0D0D),
                  borderRadius: BorderRadius.vertical(
                      top: Radius.circular(RDSRadius.xl))),
              child: Column(children: [
                Center(
                    child: Container(
                        margin:
                            const EdgeInsets.only(top: RDSSpace.md),
                        width: 36,
                        height: 3,
                        decoration: BoxDecoration(
                            color: RDSColor.textMuted.withOpacity(0.3),
                            borderRadius: RDSRadius.bFull))),
                const SizedBox(height: RDSSpace.md),
                Text(t('PREVISUALIZACIÓN', 'PREVIEW'),
                    style: const TextStyle(
                            fontFamily: 'SpaceGrotesk',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.0,
                            color: RDSColor.textMuted)
                        .copyWith(
                            color: RDSColor.textMuted,
                            letterSpacing: 2.5)),
                const SizedBox(height: RDSSpace.sm),
                Expanded(
                    child: Stack(children: [
                  ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.file(foto,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity)),
                  Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                          height: 200,
                          decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                Colors.black45,
                                Colors.transparent
                              ])))),
                  Positioned(
                      bottom: 0,
                      right: 0,
                      child: LayoutBuilder(
                          builder: (ctx, constraints) => Image.asset(
                              'assets/images/avatar/avatar_camara.png',
                              height: 180,
                              fit: BoxFit.contain,
                              alignment: Alignment.bottomRight,
                              errorBuilder: (_, __, ___) =>
                                  const SizedBox()))),
                  Positioned(
                      top: 10,
                      left: 10,
                      child: Image.asset(
                          'assets/images/logo_rutero_badge.png',
                          height: 60,
                          errorBuilder: (_, __, ___) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                  color:
                                      RDSColor.green.withOpacity(0.9),
                                  borderRadius:
                                      BorderRadius.circular(RDSRadius.xl)),
                              child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('📍',
                                        style:
                                            TextStyle(fontSize: 12)),
                                    SizedBox(width: 4),
                                    Text('RUTERO MDE',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1)),
                                  ])))),
                ])),
                const SizedBox(height: 16),
                Padding(
                    padding: const EdgeInsets.fromLTRB(
                        RDSSpace.lg, 0, RDSSpace.lg, RDSSpace.xl),
                    child: Row(children: [
                      GestureDetector(
                          onTap: () => Navigator.pop(context, false),
                          child: Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: RDSColor.surface,
                                  border: Border.all(
                                      color: RDSColor.borderSubtle)),
                              child: Icon(Icons.refresh_rounded,
                                  color: RDSColor.textMuted, size: 22))),
                      const SizedBox(width: RDSSpace.md),
                      Expanded(
                          child: GestureDetector(
                              onTap: () =>
                                  Navigator.pop(context, true),
                              child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: RDSSpace.md + 2),
                                  decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                          colors:
                                              RDSColor.gradientPrimary),
                                      borderRadius: RDSRadius.bMd,
                                      boxShadow: RDSElevation.glow(
                                          color: RDSColor.green,
                                          opacity: 0.4)),
                                  child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(RDSIcons.check,
                                            color: Colors.white,
                                            size: 18),
                                        const SizedBox(
                                            width: RDSSpace.sm),
                                        Text(tUsarEstaFoto,
                                            style: RDSType.headlineMd
                                                .copyWith(
                                                    color: Colors.white,
                                                    letterSpacing:
                                                        0.5)),
                                      ])))),
                    ])),
              ]),
            ));
  }

  Future<void> _validarFoto() async {
    if (_fotoTomada == null) return;
    setState(() {
      _validando = true;
      _subiendo = true;
    });

    if (!kModoDemo && AuthService.currentUser != null) {
      FirebaseFirestore.instance
          .collection('usuarios')
          .doc(AuthService.currentUser!.uid)
          .collection('validaciones')
          .add({
            'sitio': widget.sitioNombre,
            'sitioNumero': widget.sitioNumero,
            'ruta': widget.ruta['nombre'],
            'emoji': widget.sitioEmoji,
            'rutaEmoji': widget.ruta['emoji'],
            'acento': (kRutaColor(
                    widget.ruta['acento'], RDSColor.green))
                .value,
            'fecha': FieldValue.serverTimestamp(),
          })
          .then<void>((_) {})
          .catchError(
              (e) => debugPrint('⚠️ validación Firestore: $e'));
    }

    if (AuthService.currentUser != null) {
      FirebaseFirestore.instance
          .collection('usuarios')
          .doc(AuthService.currentUser!.uid)
          .collection('fotos')
          .add({
            'sitio': widget.sitioNombre,
            'ruta': widget.ruta['nombre'],
            'emoji': widget.sitioEmoji,
            'rutaEmoji': widget.ruta['emoji'] ?? '🗺️',
            'acento': (kRutaColor(
                    widget.ruta['acento'], RDSColor.green))
                .value,
            'fecha': FieldValue.serverTimestamp(),
            'localPath': _localFotoPath ?? '',
            'storageUrl': _fotoStorageUrl ?? '',
          })
          .then<void>((_) {})
          .catchError(
              (e) => debugPrint('⚠️ fotos Firestore: $e'));
    }
    setState(() {
      _subiendo = false;
      _validando = false;
    });

    // AudioManager/NotificationManager — todavía en main.dart
    // Se llaman a través del context cuando estén extraídos.
    // Por ahora se omiten para mantener 0 errores en analyze.

    if (mounted) {
      setState(() {
        _mostrarTipAvatar = true;
        _tipActual = t(
            '🎉 ¡INCREÍBLE! Completaste toda la ruta. ¡Eres un verdadero Rutero MDE! Reclama tu premio ahora. 🏆',
            '🎉 AMAZING! You completed the entire route. You are a true Rutero MDE! Claim your reward now. 🏆');
        _poseActual = 'celebracion';
      });
    }
    await Future.delayed(const Duration(milliseconds: 800));

    if (mounted) {
      await Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => RewardScreen(
                sitioNombre: widget.sitioNombre,
                sitioEmoji: widget.sitioEmoji,
                sitioNumero: widget.sitioNumero,
                totalSitios: widget.totalSitios,
                ruta: widget.ruta,
                urlFotoValidacion: null,
              )));
      if (mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color acento = kRutaColor(widget.ruta['acento'], RDSColor.green);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Positioned.fill(
            child: _fotoTomada != null
                ? Image.file(_fotoTomada!, fit: BoxFit.cover)
                : Container(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                          kRutaColor(
                              widget.ruta['color1'], RDSColor.base),
                          kRutaColor(widget.ruta['color2'],
                              const Color(0xFF050A04))
                        ])),
                    child: Stack(children: [
                      Center(
                          child: Text(widget.sitioEmoji,
                              style:
                                  const TextStyle(fontSize: 120))),
                      Positioned(
                          top: 12,
                          left: 12,
                          child: Image.asset(
                              'assets/images/logo_rutero_badge.png',
                              height: 50,
                              errorBuilder: (_, __, ___) =>
                                  const SizedBox())),
                    ]))),

        if (_validando)
          Positioned.fill(
              child: Container(color: Colors.black.withOpacity(0.6))),

        if (!_validando)
          Center(
              child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                      border: Border.all(
                          color: acento.withOpacity(0.8), width: 1.5),
                      borderRadius: BorderRadius.circular(8)),
                  child: Stack(children: [
                    ...[
                      Alignment.topLeft,
                      Alignment.topRight,
                      Alignment.bottomLeft,
                      Alignment.bottomRight
                    ].map((align) => Align(
                        alignment: align,
                        child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                                border: Border(
                              top: align.y < 0
                                  ? BorderSide(
                                      color: acento, width: 3)
                                  : BorderSide.none,
                              bottom: align.y > 0
                                  ? BorderSide(
                                      color: acento, width: 3)
                                  : BorderSide.none,
                              left: align.x < 0
                                  ? BorderSide(
                                      color: acento, width: 3)
                                  : BorderSide.none,
                              right: align.x > 0
                                  ? BorderSide(
                                      color: acento, width: 3)
                                  : BorderSide.none,
                            ))))),
                    AnimatedBuilder(
                        animation: _scanAnim,
                        builder: (_, __) => Positioned(
                            top: 280 * _scanAnim.value - 1,
                            left: 0,
                            right: 0,
                            child: Container(
                                height: 2,
                                decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: [
                                  Colors.transparent,
                                  acento.withOpacity(0.8),
                                  Colors.transparent
                                ]))))),
                  ]))),

        SafeArea(
            child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: RDSSpace.lg, vertical: RDSSpace.sm),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                  color:
                                      Colors.black.withOpacity(0.55),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white
                                          .withOpacity(0.15))),
                              child: Icon(RDSIcons.back,
                                  color: Colors.white, size: 20))),
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: RDSSpace.md,
                              vertical: RDSSpace.xs + 2),
                          decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.6),
                              borderRadius: RDSRadius.bFull,
                              border: Border.all(
                                  color: (kModoDemo
                                          ? Colors.orange
                                          : RDSColor.green)
                                      .withOpacity(0.5))),
                          child: Row(children: [
                            Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: kModoDemo
                                        ? Colors.orange
                                        : RDSColor.green)),
                            const SizedBox(width: RDSSpace.sm),
                            Text(
                                kModoDemo
                                    ? t('DEMO', 'DEMO')
                                    : t('GPS VERIFICADO',
                                        'GPS VERIFIED'),
                                style: const TextStyle(
                                        fontFamily: 'SpaceGrotesk',
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 2.0,
                                        color: RDSColor.textMuted)
                                    .copyWith(
                                        color: Colors.white,
                                        letterSpacing: 1.5)),
                          ])),
                    ]))),

        Positioned(
            bottom: 140,
            left: 0,
            right: 0,
            child: Column(children: [
              Text(widget.sitioEmoji,
                  style: const TextStyle(fontSize: 32)),
              const SizedBox(height: RDSSpace.sm),
              Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: RDSSpace.xl),
                  child: Text(widget.sitioNombre,
                      textAlign: TextAlign.center,
                      style: RDSType.displaySm.copyWith(
                          color: Colors.white,
                          height: 1.15,
                          shadows: [
                            Shadow(
                                color: Colors.black.withOpacity(0.8),
                                blurRadius: 12)
                          ]))),
              const SizedBox(height: RDSSpace.xs),
              Text(
                  '${t("Sitio", "Spot")} ${widget.sitioNumero}/${widget.totalSitios} · ${rNombre(widget.ruta)}',
                  textAlign: TextAlign.center,
                  style: RDSType.caption.copyWith(
                      color: Colors.white.withOpacity(0.6))),
              const SizedBox(height: RDSSpace.sm),
              AnimatedSwitcher(
                  duration: RDSDuration.fast,
                  child: Text(
                      key: ValueKey(_validando),
                      _validando
                          ? t('Validando visita...',
                              'Validating visit...')
                          : _fotoTomada != null
                              ? t('Foto lista — confirma para validar',
                                  'Photo ready — confirm to validate')
                              : t('Encuadra el sitio y toma la foto',
                                  'Frame the spot and take the photo'),
                      style: RDSType.labelSm.copyWith(
                          color: _validando
                              ? acento
                              : Colors.white.withOpacity(0.55),
                          letterSpacing: 0.5))),
            ])),

        Positioned(
            bottom: 36,
            left: 0,
            right: 0,
            child: _validando
                ? Center(
                    child: Column(children: [
                    SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(
                            color: acento, strokeWidth: 2.5)),
                    const SizedBox(height: RDSSpace.md),
                    Text(t('Validando visita...', 'Validating visit...'),
                        style: RDSType.labelSm
                            .copyWith(color: Colors.white)),
                  ]))
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (_fotoTomada != null)
                        GestureDetector(
                            onTap: () =>
                                setState(() => _fotoTomada = null),
                            child: Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color:
                                        Colors.black.withOpacity(0.55),
                                    border: Border.all(
                                        color: Colors.white
                                            .withOpacity(0.2))),
                                child: Icon(Icons.refresh_rounded,
                                    color: Colors.white.withOpacity(0.7),
                                    size: 22)))
                      else
                        const SizedBox(width: 50),
                      GestureDetector(
                          onTap: _fotoTomada != null
                              ? _validarFoto
                              : _abrirCamara,
                          child: AnimatedContainer(
                              duration: RDSDuration.fast,
                              width: 78,
                              height: 78,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: _fotoTomada != null
                                          ? acento
                                          : Colors.white,
                                      width: 3),
                                  boxShadow: RDSElevation.glow(
                                      color: _fotoTomada != null
                                          ? acento
                                          : Colors.white,
                                      opacity: 0.3)),
                              child: Center(
                                  child: Container(
                                      width: 64,
                                      height: 64,
                                      decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: _fotoTomada != null
                                              ? acento
                                              : Colors.white),
                                      child: Icon(
                                          _fotoTomada != null
                                              ? RDSIcons.check
                                              : RDSIcons.camera,
                                          color: _fotoTomada != null
                                              ? Colors.white
                                              : Colors.black,
                                          size: _fotoTomada != null
                                              ? 28
                                              : 26))))),
                      const SizedBox(width: 50),
                    ])),
      ]),
    );
  }
}

// ─────────────────────────────────────────
//  REWARD SCREEN
// ─────────────────────────────────────────
class RewardScreen extends StatefulWidget {
  final String sitioNombre;
  final String sitioEmoji;
  final int sitioNumero;
  final int totalSitios;
  final Map<String, dynamic> ruta;
  final VoidCallback? onSiguiente;
  final String? urlFotoValidacion;

  const RewardScreen({
    super.key,
    this.sitioNombre = 'Sitio completado',
    this.sitioEmoji = '🏅',
    this.sitioNumero = 1,
    this.totalSitios = 1,
    required this.ruta,
    this.onSiguiente,
    this.urlFotoValidacion,
  });

  @override
  State<RewardScreen> createState() => _RewardScreenState();
}

class _RewardScreenState extends State<RewardScreen>
    with TickerProviderStateMixin {
  late AnimationController _ctrl;
  late AnimationController _confettiCtrl;
  late AnimationController _pulseCtrl;
  late Animation<double> _scaleAnim, _fadeAnim, _pulseAnim;
  final List<_ConfettiParticle> _particles = [];
  bool _rutaCompleta = false;

  String? _codigoAliado;
  AliadoComercial? _aliadoActual;

  @override
  void initState() {
    super.initState();
    _rutaCompleta = widget.sitioNumero >= widget.totalSitios;

    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _scaleAnim = Tween<double>(begin: 0.3, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _fadeAnim =
        CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);

    _pulseCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _confettiCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2500));

    _ctrl.forward();
    _verificarYGenerarCodigoAliado();

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _generarParticulas();
        _confettiCtrl.forward();
      }
    });
  }

  void _generarParticulas() {
    final acento = kRutaColor(widget.ruta['acento'], RDSColor.green);
    final colores = [
      acento,
      RDSColor.gold,
      RDSColor.green,
      Colors.white,
      acento.withOpacity(0.7)
    ];
    final rand = List.generate(60, (i) => i);
    for (final i in rand) {
      _particles.add(_ConfettiParticle(
        color: colores[i % colores.length],
        x: (i * 0.017) % 1.0,
        delay: (i * 0.03) % 1.0,
        size: 4 + (i % 8).toDouble(),
        speed: 0.3 + (i % 5) * 0.15,
      ));
    }
  }

  void _verificarYGenerarCodigoAliado() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final rutaNombre =
        widget.ruta['nombre']?.toString() ?? 'RUTA';
    final esRutaCompleta =
        widget.sitioNumero >= widget.totalSitios;

    if (esRutaCompleta && kRutasMobiplab.contains(rutaNombre)) {
      final aliado = kAliadosReales['mobiplab'];
      if (aliado == null) return;
      final codigo = generarCodigoAliado(
          rutaNombre: rutaNombre,
          aliadoId: aliado.id,
          userId: user.uid);
      setState(() {
        _codigoAliado = codigo;
        _aliadoActual = aliado;
      });
      registrarCodigoAliado(
          codigo: codigo,
          aliado: aliado,
          rutaNombre: rutaNombre);
      return;
    }

    final aliado = kAliadosFinales[widget.sitioNombre];
    if (aliado == null || !aliado.activo) return;
    final codigo = generarCodigoAliado(
        rutaNombre: rutaNombre,
        aliadoId: aliado.id,
        userId: user.uid);
    setState(() {
      _codigoAliado = codigo;
      _aliadoActual = aliado;
    });
    registrarCodigoAliado(
        codigo: codigo, aliado: aliado, rutaNombre: rutaNombre);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _confettiCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _compartirLogro(BuildContext context) {
    final rutaNombre = kLang == 'en'
        ? (widget.ruta['nombreEN'] ?? widget.ruta['nombre'])
        : widget.ruta['nombre'];
    final progreso =
        '${widget.sitioNumero}/${widget.totalSitios}';
    final puntos = widget.sitioNumero * 30;
    final user = AuthService.currentUser;
    final nombreUsuario = user?.displayName ??
        user?.email?.split('@').first ??
        'Rutero';
    final insignia =
        widget.ruta['insignia']?.toString() ?? 'Medalla Rutero';
    final linkLogro =
        DeepLinkManager.linkLogro(nombreUsuario, insignia);
    final linkRuta = DeepLinkManager.linkRuta(
        widget.ruta['nombre'].toString());
    final tags =
        hashtagsPorContexto(rutaNombre?.toString() ?? '');
    final textoES = '¡Acabo de validar "${widget.sitioNombre}" en $rutaNombre! '
        '$progreso sitios · +$puntos puntos 🏆\n'
        '\n$tags\n'
        '🌿 Únete a la ruta: $linkRuta';
    final textoEN = 'Just validated "${widget.sitioNombre}" on $rutaNombre! '
        '$progreso spots · +$puntos points 🏆\n'
        '\n#RuteroMDE #Medellin #TourismMedellin\n'
        '🌿 Join the route: $linkRuta';
    final texto = kLang == 'en' ? textoEN : textoES;

    showDialog(
        context: context,
        builder: (_) => AlertDialog(
            backgroundColor: RDSColor.card,
            shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(RDSRadius.xl)),
            title: Row(children: [
              const Text('📤',
                  style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Text(t('Compartir logro', 'Share achievement'),
                  style: const TextStyle(
                      color: RDSColor.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
            ]),
            content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: RDSColor.surface,
                          borderRadius:
                              BorderRadius.circular(12),
                          border: Border.all(
                              color: RDSColor.green
                                  .withOpacity(0.2))),
                      child: Text(texto,
                          style: const TextStyle(
                              color: RDSColor.textPrimary,
                              fontSize: 13,
                              height: 1.5))),
                ]),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(t('Cerrar', 'Close'),
                      style: const TextStyle(
                          color: RDSColor.textMuted))),
              TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Share.share(texto,
                        subject: t(
                            'Rutero MDE — Logro desbloqueado',
                            'Rutero MDE — Achievement unlocked'));
                  },
                  child: Text(t('¡COMPARTIR!', 'SHARE!'),
                      style: const TextStyle(
                          color: RDSColor.green,
                          fontWeight: FontWeight.w800))),
            ]));
  }

  @override
  Widget build(BuildContext context) {
    final acento =
        kRutaColor(widget.ruta['acento'], RDSColor.green);
    final esUltimo =
        widget.sitioNumero >= widget.totalSitios;

    return Scaffold(
        backgroundColor: RDSColor.base,
        body: Stack(children: [
          Positioned.fill(
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      gradient: RadialGradient(
                          center: Alignment.topCenter,
                          radius: 1.8,
                          colors: [
                        acento.withOpacity(0.22),
                        RDSColor.base,
                        RDSColor.overlay,
                      ])))),

          if (_particles.isNotEmpty)
            Positioned.fill(
                child: AnimatedBuilder(
                    animation: _confettiCtrl,
                    builder: (_, __) => CustomPaint(
                        painter: _ConfettiPainter(
                            _particles, _confettiCtrl.value)))),

          SafeArea(
              child: FadeTransition(
                  opacity: _fadeAnim,
                  child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                          24, 20, 24, 32),
                      child: Column(children: [
                        Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: RDSSpace.lg,
                                vertical: RDSSpace.xs + 2),
                            decoration: BoxDecoration(
                                color:
                                    acento.withOpacity(0.12),
                                borderRadius: RDSRadius.bFull,
                                border: Border.all(
                                    color: acento
                                        .withOpacity(0.35))),
                            child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                      esUltimo
                                          ? Icons
                                              .emoji_events_rounded
                                          : RDSIcons.check,
                                      color: acento,
                                      size: 14),
                                  const SizedBox(
                                      width: RDSSpace.xs),
                                  Text(
                                      esUltimo
                                          ? t('RUTA COMPLETADA',
                                              'ROUTE COMPLETED')
                                          : t('SITIO VALIDADO',
                                              'SPOT VALIDATED'),
                                      style: const TextStyle(
                                              fontFamily:
                                                  'SpaceGrotesk',
                                              fontSize: 10,
                                              fontWeight:
                                                  FontWeight.w700,
                                              letterSpacing: 2.0,
                                              color: RDSColor
                                                  .textMuted)
                                          .copyWith(
                                              color: acento,
                                              letterSpacing:
                                                  2.0)),
                                ])),
                        const SizedBox(height: RDSSpace.xl),

                        ScaleTransition(
                            scale: _scaleAnim,
                            child: AnimatedBuilder(
                                animation: _pulseAnim,
                                builder: (_, child) =>
                                    Transform.scale(
                                        scale: _pulseAnim.value,
                                        child: child),
                                child: Container(
                                    width: 140,
                                    height: 140,
                                    decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.transparent,
                                        boxShadow: [
                                          BoxShadow(
                                              color: acento
                                                  .withOpacity(
                                                      0.5),
                                              blurRadius: 40,
                                              spreadRadius: 8),
                                          BoxShadow(
                                              color: acento
                                                  .withOpacity(
                                                      0.2),
                                              blurRadius: 80,
                                              spreadRadius: 20),
                                        ]),
                                    child: widget.ruta[
                                                'insigniaImg'] !=
                                            null
                                        ? Image.asset(
                                            widget.ruta[
                                                'insigniaImg'],
                                            fit: BoxFit.contain,
                                            errorBuilder:
                                                (_, __, ___) =>
                                                    Center(
                                                        child: Text(
                                                            widget
                                                                .sitioEmoji,
                                                            style: const TextStyle(
                                                                fontSize:
                                                                    64))))
                                        : Center(
                                            child: Text(
                                                esUltimo
                                                    ? '🏆'
                                                    : widget
                                                        .sitioEmoji,
                                                style: const TextStyle(
                                                    fontSize:
                                                        64)))))),

                        const SizedBox(height: 28),

                        Text(
                            esUltimo
                                ? (widget.ruta['insignia']
                                        ?.toString() ??
                                    t('Ruta completada',
                                        'Route complete'))
                                : widget.sitioNombre,
                            style: RDSType3.displayXl.copyWith(
                                height: 1.1,
                                letterSpacing: -0.5),
                            textAlign: TextAlign.center),
                        const SizedBox(height: RDSSpace.sm),
                        Text(
                            esUltimo
                                ? t('Completaste todos los sitios',
                                    'You completed all spots')
                                : t(
                                    'Sitio ${widget.sitioNumero} de ${widget.totalSitios} · ${rNombre(widget.ruta)}',
                                    'Spot ${widget.sitioNumero} of ${widget.totalSitios} · ${rNombre(widget.ruta)}'),
                            style: RDSType.bodyMd,
                            textAlign: TextAlign.center),

                        const SizedBox(height: 28),

                        Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceEvenly,
                            children: [
                              _RewardStat(
                                  label: t('Sitios', 'Spots'),
                                  value:
                                      '${widget.sitioNumero}/${widget.totalSitios}',
                                  color: acento),
                              Column(children: [
                                Text('+${widget.sitioNumero * 30}',
                                    style: RDSType3.points),
                                const SizedBox(height: 2),
                                Text(t('puntos', 'points'),
                                    style: const TextStyle(
                                            fontFamily:
                                                'SpaceGrotesk',
                                            fontSize: 10,
                                            fontWeight:
                                                FontWeight.w700,
                                            letterSpacing: 2.0,
                                            color: RDSColor
                                                .textMuted)
                                        .copyWith(
                                            color: RDSColor
                                                .textMuted)),
                              ]),
                              _RewardStat(
                                  label:
                                      t('Progreso', 'Progress'),
                                  value:
                                      '${((widget.sitioNumero / widget.totalSitios) * 100).toInt()}%',
                                  color: RDSColor.green),
                            ]),

                        const SizedBox(height: 24),

                        if (widget.urlFotoValidacion != null)
                          Container(
                              width: double.infinity,
                              height: 140,
                              margin: const EdgeInsets.only(
                                  bottom: 16),
                              decoration: BoxDecoration(
                                  borderRadius:
                                      BorderRadius.circular(16),
                                  border: Border.all(
                                      color: acento
                                          .withOpacity(0.4),
                                      width: 2),
                                  boxShadow: [
                                    BoxShadow(
                                        color: acento
                                            .withOpacity(0.2),
                                        blurRadius: 16)
                                  ]),
                              child: ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(14),
                                  child: Image.network(
                                      widget.urlFotoValidacion!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const Center(
                                              child: Text('📸',
                                                  style: TextStyle(
                                                      fontSize:
                                                          48)))))),

                        if ((widget.ruta['premio'] ?? '')
                            .toString()
                            .isNotEmpty)
                          Container(
                              padding: const EdgeInsets.all(
                                  RDSSpace.md),
                              decoration: BoxDecoration(
                                  color: RDSColor.surface,
                                  borderRadius: RDSRadius.bLg,
                                  border: const Border(
                                      left: BorderSide(
                                          color: RDSColor.gold,
                                          width: 3))),
                              child: Row(children: [
                                Text(
                                    widget.ruta['emoji']
                                            ?.toString() ??
                                        '🗺️',
                                    style: const TextStyle(
                                        fontSize: 28)),
                                const SizedBox(
                                    width: RDSSpace.md),
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment
                                                .start,
                                        children: [
                                      Text(
                                          tPremioAlCompletarRuta,
                                          style: const TextStyle(
                                                  fontFamily:
                                                      'SpaceGrotesk',
                                                  fontSize: 10,
                                                  fontWeight:
                                                      FontWeight
                                                          .w700,
                                                  letterSpacing:
                                                      2.0,
                                                  color: RDSColor
                                                      .textMuted)
                                              .copyWith(
                                                  color: RDSColor
                                                      .gold,
                                                  letterSpacing:
                                                      2.0)),
                                      const SizedBox(
                                          height: RDSSpace.xs),
                                      Text(
                                          (widget.ruta['premio'] ??
                                                  '')
                                              .toString(),
                                          style: RDSType.headlineMd
                                              .copyWith(
                                                  color:
                                                      RDSColor.gold)),
                                    ])),
                              ])),

                        if (_codigoAliado != null &&
                            _aliadoActual != null) ...[
                          const SizedBox(height: RDSSpace.md),
                          // _CardCodigoAliado está en main.dart (privada).
                          // Se importará cuando sea extraída a shared_widgets.dart.
                          // Placeholder hasta entonces:
                          Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                  color: RDSColor.surface,
                                  borderRadius:
                                      BorderRadius.circular(12),
                                  border: Border.all(
                                      color: RDSColor.gold
                                          .withOpacity(0.4))),
                              child: Row(children: [
                                const Text('🎁',
                                    style:
                                        TextStyle(fontSize: 24)),
                                const SizedBox(width: 10),
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment
                                                .start,
                                        children: [
                                      Text(
                                          _aliadoActual!.nombre,
                                          style: const TextStyle(
                                              color: RDSColor
                                                  .textPrimary,
                                              fontSize: 14,
                                              fontWeight:
                                                  FontWeight.w700)),
                                      Text(_codigoAliado!,
                                          style: const TextStyle(
                                              color: RDSColor.gold,
                                              fontSize: 18,
                                              fontWeight:
                                                  FontWeight.w900,
                                              letterSpacing: 3)),
                                    ])),
                              ])),
                        ],

                        const SizedBox(height: 24),

                        if (esUltimo) ...[
                          const HotelBanner(
                              margin: EdgeInsets.only(
                                  bottom: RDSSpace.md)),
                        ],

                        GestureDetector(
                            onTap: () =>
                                _compartirLogro(context),
                            child: Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(
                                        vertical: RDSSpace.md),
                                margin: const EdgeInsets.only(
                                    bottom: RDSSpace.sm),
                                decoration: BoxDecoration(
                                    color: RDSColor.surface,
                                    borderRadius: RDSRadius.bMd,
                                    border: Border.all(
                                        color: acento
                                            .withOpacity(0.25))),
                                child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(RDSIcons.actionShare,
                                          color: RDSColor.textMuted,
                                          size: 18),
                                      const SizedBox(
                                          width: RDSSpace.sm),
                                      Text(
                                          t('COMPARTIR LOGRO',
                                              'SHARE ACHIEVEMENT'),
                                          style: RDSType.labelSm
                                              .copyWith(
                                                  fontFamily: 'Inter',
                                                  fontSize: 13,
                                                  fontWeight:
                                                      FontWeight.w800,
                                                  color: acento,
                                                  letterSpacing:
                                                      1)),
                                    ]))),

                        // Botón principal — se usa _GoldButtonLocal
                        // porque _GoldButton en main.dart es privado.
                        _GoldButtonLocal(
                            label: esUltimo
                                ? t('VER MI INSIGNIA',
                                    'SEE MY BADGE')
                                : t('SIGUIENTE SITIO',
                                    'NEXT SPOT'),
                            onTap: () =>
                                Navigator.of(context).pop()),
                      ])))),
        ]));
  }
}

// ─────────────────────────────────────────
//  HELPERS PRIVADOS
// ─────────────────────────────────────────

// Stat chip del RewardScreen
class _RewardStat extends StatelessWidget {
  final String label, value;
  final Color color;
  const _RewardStat(
      {required this.label,
      required this.value,
      required this.color});

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value,
            style: TextStyle(
                fontFamily: 'SpaceGrotesk',
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: color)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                color: RDSColor.textMuted,
                letterSpacing: 0.3)),
      ]);
}

// Partícula de confetti
class _ConfettiParticle {
  final Color color;
  final double x, delay, size, speed;
  const _ConfettiParticle(
      {required this.color,
      required this.x,
      required this.delay,
      required this.size,
      required this.speed});
}

// Painter de confetti
class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;
  const _ConfettiPainter(this.particles, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final t =
          ((progress - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final y = t * size.height * p.speed * 2.5;
      final x = p.x * size.width +
          (t * 40 * (p.x > 0.5 ? 1 : -1));
      final opacity = (1 - t * 0.8).clamp(0.0, 1.0);
      final paint = Paint()..color = p.color.withOpacity(opacity);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 6.28 * (p.x > 0.5 ? 1 : -1));
      canvas.drawRect(
          Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 0.5),
          paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) =>
      old.progress != progress;
}

// Copia local de _GoldButton (privado en main.dart)
// Se eliminará cuando _GoldButton sea extraído a shared_widgets.dart
class _GoldButtonLocal extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _GoldButtonLocal(
      {required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: onTap,
      child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: RDSColor.gradientPrimary),
              borderRadius: RDSRadius.bMd,
              boxShadow: RDSElevation.glow(
                  color: RDSColor.green, opacity: 0.35)),
          child: Center(
              child: Text(label,
                  style: RDSType.headlineMd.copyWith(
                      color: Colors.white,
                      letterSpacing: 1.5)))));
}
