// ═══════════════════════════════════════════════════════════════════════════════
//  PROFILE SCREEN + ACHIEVEMENTS SCREEN — Rutero MDE
//  Fase 11 (5-dic-2026): Extraído de main.dart → lib/features/profile/profile_screen.dart
//  Clases: ProfileScreen, AchievementsScreen, _InsigniaCell, _InsigniaDetalleSheet
// ═══════════════════════════════════════════════════════════════════════════════

import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:share_plus/share_plus.dart';
import '../../core/constants.dart';
import '../../core/deep_link_manager.dart' show DeepLinkManager;
import '../../core/dialogs.dart' show RDSDialog, RDSDialogAction;
import '../../core/navigation.dart' show RuteroNav;
import '../../design_system_rutero.dart';
import '../../features/auth/auth_screens.dart' show LoginScreen;
import '../../features/home/colaboradores_screen.dart' show FeedbackBetaScreen, GoldButton;
import '../../features/home/home_screen.dart' show HotelCodigoField, HotelBanner, LeafPatternPainter;
import '../../features/hotels/hotels_screen.dart' show HotelesPartnerScreen;
import '../../features/map/map_screen.dart'
    show ProfileStat, BadgeChip, SwitchTile, ProfileMenuItem, LogroStat;
import '../../features/rutas/route_detail_screen.dart' show RouteDetailScreen;
import '../../services/auth_service.dart';
import '../../services/rutas_service.dart';
import 'mis_premios_screen.dart' show MisPremiosScreen;

/// URL de la foto de perfil: la del usuario o la del proveedor (Google).
/// Apple no entrega foto, así que ahí se muestra el emoji de nivel.
String? _fotoPerfilUrl(dynamic user) {
  if (user == null) return null;
  String? url = user.photoURL as String?;
  if (url == null || url.isEmpty) {
    for (final info in (user.providerData as List)) {
      final u = info.photoURL as String?;
      if (u != null && u.isNotEmpty) { url = u; break; }
    }
  }
  if (url == null || url.isEmpty) return null;
  // Google entrega 96 px por defecto; pedimos una versión más nítida.
  return url.replaceFirst(RegExp(r'=s\d+-c$'), '=s400-c');
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _mostrarEditarPerfil(BuildContext context) {
    final user = AuthService.currentUser;
    final nombreCtrl = TextEditingController(text: user?.displayName ?? '');
    bool _guardando = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: RDSColor.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(RDSRadius.xl))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 24, right: 24, top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 32),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [

            Text(t('Editar perfil','Edit profile'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: RDSColor.textPrimary)),
            const SizedBox(height: 16),

            // Foto de perfil
            Center(child: GestureDetector(
              onTap: () async {
                final picker = ImagePicker();
                final XFile? img = await picker.pickImage(
                  source: ImageSource.gallery,
                  imageQuality: 80, maxWidth: 400);
                if (img == null) return;
                setModal(() => _guardando = true);
                try {
                  final ref = FirebaseStorage.instance
                    .ref('fotos_perfil/${user!.uid}.jpg');
                  await ref.putFile(File(img.path));
                  final url = await ref.getDownloadURL();
                  await user.updatePhotoURL(url);
                  if (ctx.mounted) setModal(() => _guardando = false);
                } catch (e) {
                  if (ctx.mounted) setModal(() => _guardando = false);
                  debugPrint('Error foto perfil: $e');
                }
              },
              child: Stack(alignment: Alignment.bottomRight, children: [
                Container(width: 80, height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: RDSColor.gold.withOpacity(0.5), width: 2),
                    boxShadow: [BoxShadow(color: RDSColor.gold.withOpacity(0.2), blurRadius: 12)]),
                  child: ClipOval(child: _fotoPerfilUrl(user) != null
                    ? Image.network(_fotoPerfilUrl(user)!, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Text('👤', style: TextStyle(fontSize: 32))))
                    : const Center(child: Text('👤', style: TextStyle(fontSize: 32))))),
                Container(width: 26, height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: RDSColor.green,
                    border: Border.all(color: RDSColor.card, width: 2)),
                  child: const Center(child: Text('📷', style: TextStyle(fontSize: 12)))),
              ]))),

            const SizedBox(height: 16),

            // Campo nombre
            Container(
              decoration: BoxDecoration(color: RDSColor.surface, borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.1))),
              child: TextField(
                controller: nombreCtrl,
                style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  hintText: t('Tu nombre','Your name'),
                  hintStyle: const TextStyle(color: RDSColor.textMuted),
                  prefixIcon: const Padding(padding: EdgeInsets.all(12),
                    child: Text('👤', style: TextStyle(fontSize: 16))),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14)))),

            const SizedBox(height: 8),

            // Email (no editable)
            Container(padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: RDSColor.surface, borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.06))),
              child: Row(children: [
                const Text('📧', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 10),
                Text(user?.email ?? '', style: const TextStyle(color: RDSColor.textMuted, fontSize: 13)),
                const Spacer(),
                Text(tNoEditable, style: const TextStyle(color: RDSColor.textMuted, fontSize: 10)),
              ])),

            const SizedBox(height: RDSSpace.md),

            // ── Hoteles partner ──────────────────────────────────────────
            HotelCodigoField(onActivado: () => setModal(() {})),
            const SizedBox(height: RDSSpace.sm),
            GestureDetector(
              onTap: () => Navigator.push(ctx,
                MaterialPageRoute(builder: (_) => HotelesPartnerScreen())),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                  borderRadius: RDSRadius.bMd,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.hotel_rounded,
                      color: RDSColor.textMuted, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      t('Ver hoteles partner', 'View partner hotels'),
                      style: const TextStyle(
                        fontFamily: 'SpaceGrotesk',
                        fontSize: 12, fontWeight: FontWeight.w600,
                        letterSpacing: 0.8, color: RDSColor.textMuted),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 20),

            GoldButton(
              label: _guardando
                ? t('GUARDANDO...','SAVING...')
                : t('GUARDAR CAMBIOS','SAVE CHANGES'),
              onTap: _guardando ? () {} : () async {
                setModal(() => _guardando = true);
                try {
                  if (nombreCtrl.text.trim().isNotEmpty) {
                    await user?.updateDisplayName(nombreCtrl.text.trim());
                  }
                } catch (e) {
                  debugPrint('Error guardando nombre: $e');
                }
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(t('✅ Perfil actualizado','✅ Profile updated')),
                      backgroundColor: RDSColor.green,
                      duration: const Duration(seconds: 2)));
                }
              }),
          ])))); 
  }

  void _mostrarNotificaciones(BuildContext context) {
    bool rutasNuevas = true;
    bool premiosVencen = true;
    bool eventos = false;
    showModalBottomSheet(
      context: context,
      backgroundColor: RDSColor.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(RDSRadius.xl))),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('Notificaciones','Notifications'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: RDSColor.textPrimary)),
            const SizedBox(height: 16),
            SwitchTile(
              emoji: '🗺️', titulo: 'Rutas nuevas',
              subtitulo: 'Cuando se agreguen rutas al catálogo',
              valor: rutasNuevas,
              onChange: (v) => setModalState(() => rutasNuevas = v)),
            SwitchTile(
              emoji: '🏆', titulo: 'Premios por vencer',
              subtitulo: 'Recordatorio 5 días antes de que expire',
              valor: premiosVencen,
              onChange: (v) => setModalState(() => premiosVencen = v)),
            SwitchTile(
              emoji: '🎆', titulo: 'Eventos de temporada',
              subtitulo: 'Feria de las Flores, Alumbrado, etc.',
              valor: eventos,
              onChange: (v) => setModalState(() => eventos = v)),
            const SizedBox(height: 16),
            GoldButton(label: 'GUARDAR', onTap: () => Navigator.pop(ctx)),
          ]))));
  }

  void _mostrarIdioma(BuildContext context) {
    // Inicializar con el idioma actual
    String idiomaSeleccionado = kLang == 'en' ? 'English' : 'Español';
    showModalBottomSheet(
      context: context,
      backgroundColor: RDSColor.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(RDSRadius.xl))),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) {
          Widget _idiomaItem(String idioma) => GestureDetector(
            onTap: () => setModalState(() => idiomaSeleccionado = idioma),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: idiomaSeleccionado == idioma ? RDSColor.green.withOpacity(0.1) : const Color(0xFF050A04),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: idiomaSeleccionado == idioma ? RDSColor.green : Colors.white.withOpacity(0.06))),
              child: Row(children: [
                Text(idioma == 'Español' ? '🇨🇴' : '🇺🇸', style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(child: Text(idioma,
                  style: TextStyle(
                    color: idiomaSeleccionado == idioma ? RDSColor.green : RDSColor.textPrimary,
                    fontSize: 14, fontWeight: FontWeight.w600))),
                if (idiomaSeleccionado == idioma)
                  Container(width: 20, height: 20,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: RDSColor.green),
                    child: const Center(child: Text('✓',
                      style: TextStyle(color: Colors.white, fontSize: 12)))),
              ])));
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('Idioma', 'Language'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: RDSColor.textPrimary)),
              const SizedBox(height: 4),
              Text(t('Próximamente disponible en más idiomas', 'More languages coming soon'),
                style: const TextStyle(color: RDSColor.textMuted, fontSize: 12)),
              const SizedBox(height: 16),
              _idiomaItem('Español'),
              _idiomaItem('English'),
              const SizedBox(height: 16),
              GoldButton(
                label: t('CONFIRMAR', 'CONFIRM'),
                onTap: () {
                  final lang = idiomaSeleccionado == 'English' ? 'en' : 'es';
                  setLang(lang);
                  Navigator.pop(ctx);
                }),
            ]));
        }));
  }
  void _mostrarAudio(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: RDSColor.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(RDSRadius.xl))),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Handle
            Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            Row(children: [
              const Text('🎵', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 10),
              Text(tConfigAudio,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: RDSColor.textPrimary)),
            ]),
            const SizedBox(height: 24),

            // Silenciar todo
            Container(padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: RDSColor.surface, borderRadius: BorderRadius.circular(14),
                border: Border.all(color: RDSColor.green.withOpacity(0.2))),
              child: Row(children: [
                const Text('🔇', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tSilenciarTodo, style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                  Text(tApagaMusicaEfectos, style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
                ])),
                Switch(
                  value: AudioManager().silenciado,
                  onChanged: (_) async {
                    await AudioManager().toggleSilencio();
                    setModalState(() {});
                  },
                  activeColor: RDSColor.accent, inactiveTrackColor: Colors.white12),
              ])),
            const SizedBox(height: 16),

            // Volumen música
            Container(padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: RDSColor.surface, borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(0.06))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Text('🎶', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(tVolumenMusica,
                    style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14, fontWeight: FontWeight.w600))),
                  Text('${(AudioManager().volumenMusica * 100).toInt()}%',
                    style: TextStyle(color: RDSColor.green, fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
                SliderTheme(
                  data: SliderTheme.of(ctx).copyWith(
                    activeTrackColor: RDSColor.green,
                    inactiveTrackColor: Colors.white12,
                    thumbColor: RDSColor.green,
                    overlayColor: RDSColor.green.withOpacity(0.2)),
                  child: Slider(
                    value: AudioManager().volumenMusica,
                    min: 0.0, max: 1.0,
                    onChanged: (v) async {
                      await AudioManager().setVolumenMusica(v);
                      setModalState(() {});
                    })),
              ])),
            const SizedBox(height: 12),

            // Volumen efectos
            Container(padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: RDSColor.surface, borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(0.06))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Text('🎉', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(tVolumenCelebracion,
                    style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14, fontWeight: FontWeight.w600))),
                  Text('${(AudioManager().volumenEfectos * 100).toInt()}%',
                    style: TextStyle(color: RDSColor.gold, fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
                SliderTheme(
                  data: SliderTheme.of(ctx).copyWith(
                    activeTrackColor: RDSColor.gold,
                    inactiveTrackColor: Colors.white12,
                    thumbColor: RDSColor.gold,
                    overlayColor: RDSColor.gold.withOpacity(0.2)),
                  child: Slider(
                    value: AudioManager().volumenEfectos,
                    min: 0.0, max: 1.0,
                    onChanged: (v) async {
                      await AudioManager().setVolumenEfectos(v);
                      setModalState(() {});
                    })),
              ])),
            const SizedBox(height: 16),

            // Botón probar celebración
            GestureDetector(
              onTap: () => AudioManager().sonarCelebracion(),
              child: Container(width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [RDSColor.gold, kGoldLight]),
                  borderRadius: BorderRadius.circular(14)),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Text('🎉', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                   Text(tProbarSonido, style: const TextStyle(
                    color: Colors.black87, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 1)),
                ]))),
            const SizedBox(height: 8),
          ]))));
  }

  void _mostrarAyuda(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: RDSColor.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(RDSRadius.xl))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (_, ctrl) => SingleChildScrollView(
          controller: ctrl,
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('Ayuda y soporte','Help & support'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: RDSColor.textPrimary)),
            const SizedBox(height: 20),
            ...[
              {'q': t('¿Cómo funciona Rutero MDE?','How does Rutero MDE work?'), 'a': t('Elige una ruta, visita los sitios y valida cada visita estando en el lugar. Sumas puntos, subes de nivel y coleccionas insignias al completar rutas.','Pick a route, visit the stops and validate each visit while you are at the place. You earn points, level up and collect badges when you complete routes.')},
              {'q': t('¿El GPS siempre tiene que estar activo?','Does GPS need to be on?'), 'a': t('Sí. El GPS confirma que estás cerca del lugar antes de dejarte validar la visita. Si estás lejos, la app te lo indica.','Yes. GPS confirms you are near the place before letting you validate your visit. If you are too far, the app tells you.')},
              {'q': t('¿Puedo pausar una ruta y continuarla después?','Can I pause a route and continue later?'), 'a': t('Sí, tu progreso se guarda automáticamente. Puedes retomar la ruta cuando quieras.','Yes, your progress is saved automatically. You can resume the route whenever you want.')},
              {'q': t('¿Cómo colecciono insignias?','How do I collect badges?'), 'a': t('Completa todos los sitios de una ruta para desbloquear su insignia. Cada ruta tiene una insignia única que queda en tu perfil.','Complete all stops on a route to unlock its badge. Each route has a unique badge that stays in your profile.')},
              {'q': t('¿Dónde quedan mis fotos y mis premios?','Where do my photos and prizes go?'), 'a': t('Las fotos que tomas al validar un sitio se guardan en la galería de tu celular. Tus premios están en tu Perfil, en "Mis premios", con su código y su QR para canjear en el lugar.','The photos you take when validating a spot are saved in your phone gallery. Your prizes are in your Profile, under "My prizes", with a code and QR to redeem on site.')},
              {'q': t('¿Qué hago en una emergencia?','What do I do in an emergency?'), 'a': t('Toca el botón SOS de la app: allí están las líneas de emergencia, los CAI (puntos de apoyo de la Policía) cercanos y los consulados.','Tap the SOS button in the app: it lists emergency lines, nearby CAI police support points and consulates.')},
              {'q': t('¿Puedo usar la app en inglés?','Can I use the app in English?'), 'a': t('Sí. En tu Perfil toca el botón de idioma (🌐) para cambiar entre español e inglés.','Yes. In your Profile tap the language button (🌐) to switch between Spanish and English.')},
              {'q': t('¿Las rutas y los circuitos tienen costo?','Do routes and circuits cost anything?'), 'a': t('Las rutas se pueden explorar sin costo. Algunos circuitos, pasaportes y festivales tienen su propio valor o requisitos, y los verás en cada uno antes de participar.','Routes can be explored at no cost. Some circuits, passports and festivals have their own price or requirements, shown on each one before you join.')},
              {'q': t('¿Cómo doy mi opinión?','How do I share feedback?'), 'a': t('Ve a tu Perfil → "Dar mi opinión". Tus comentarios llegan directamente al equipo de Rutero MDE.','Go to your Profile → "Share feedback". Your comments go directly to the Rutero MDE team.')},
            ].map((faq) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: RDSColor.surface, borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.06))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Text('❓', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(faq['q']!,
                    style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13, fontWeight: FontWeight.w700))),
                ]),
                const SizedBox(height: 6),
                Text(faq['a']!, style: const TextStyle(color: RDSColor.textMuted, fontSize: 12, height: 1.5)),
              ]))),
            const SizedBox(height: 16),
            Container(padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: RDSColor.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: RDSColor.green.withOpacity(0.3))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tNecesitasAyuda, style: const TextStyle(color: RDSColor.green, fontSize: 13, fontWeight: FontWeight.w700)),
                SizedBox(height: 4),
                Text('📧 paulflopezp@gmail.com', style: const TextStyle(color: RDSColor.textMuted, fontSize: 12)),
                Text('📱 WhatsApp: +57 319 484 0611', style: const TextStyle(color: RDSColor.textMuted, fontSize: 12)),
                Text('⏰ Lunes a viernes 8am – 6pm', style: const TextStyle(color: RDSColor.textMuted, fontSize: 12)),
              ])),
            const SizedBox(height: 24),
          ]))));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: SingleChildScrollView(child: Column(children: [
        // ── Header editorial — foto de ciudad + datos usuario ────────────
        Container(
          color: RDSColor.base,
          child: SafeArea(child: Stack(children: [
            // Patrón sutil de identidad
            Positioned.fill(child: CustomPaint(painter: LeafPatternPainter())),
            Padding(padding: const EdgeInsets.fromLTRB(
              RDSSpace.lg, RDSSpace.xl, RDSSpace.lg, RDSSpace.xl),
              child: StreamBuilder<DocumentSnapshot>(
                stream: AuthService.currentUser != null
                  ? FirebaseFirestore.instance.collection('usuarios').doc(AuthService.currentUser!.uid).snapshots()
                  : const Stream.empty(),
                builder: (ctx, snap) {
                  final data = snap.data?.data() as Map<String, dynamic>? ?? {};
                  final int puntos = (data['puntosTotal'] ?? 0) as int;
                  const niveles = [
                    {'min': 0,    'emoji': '🌱', 'nombre': 'Novato Rutero',       'nombreEN': 'Rutero Novice'},
                    {'min': 300,  'emoji': '🌿', 'nombre': 'Explorador Urbano',   'nombreEN': 'Urban Explorer'},
                    {'min': 700,  'emoji': '⛰️', 'nombre': 'Rutero Paisa',        'nombreEN': 'Paisa Rutero'},
                    {'min': 1200, 'emoji': '🦅', 'nombre': 'Aventurero MDE',      'nombreEN': 'MDE Adventurer'},
                    {'min': 2000, 'emoji': '🏆', 'nombre': 'Leyenda de Medellín', 'nombreEN': 'Medellín Legend'},
                  ];
                  final nivel = niveles.lastWhere((n) => puntos >= ((n['min'] as int?) ?? 0), orElse: () => niveles[0]);
                  final int nivelIdx = niveles.indexOf(nivel) + 1;
                  final String nombreNivel = kLang == 'en' ? nivel['nombreEN']?.toString() ?? '' : nivel['nombre']?.toString() ?? '';
                  final String nivelEmoji = nivel['emoji']?.toString() ?? '';
                  return Column(children: [
                    // Avatar con foto/emoji + botón editar + emoji nivel
                    Stack(alignment: Alignment.bottomRight, children: [
                      Container(width: 100, height: 100,
                        decoration: BoxDecoration(shape: BoxShape.circle,
                          color: RDSColor.card,
                          border: Border.all(color: RDSColor.gold.withOpacity(0.5), width: 2),
                          boxShadow: [BoxShadow(color: RDSColor.gold.withOpacity(0.25), blurRadius: 24, spreadRadius: 2)]),
                        child: ClipOval(child: _fotoPerfilUrl(AuthService.currentUser) != null
                          ? Image.network(_fotoPerfilUrl(AuthService.currentUser)!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Center(
                                child: Text(nivelEmoji, style: const TextStyle(fontSize: 48))))
                          : Center(child: Text(nivelEmoji, style: const TextStyle(fontSize: 48))))),
                      // Botón lápiz + emoji nivel
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        // Emoji nivel
                        Container(width: 28, height: 28,
                          decoration: BoxDecoration(shape: BoxShape.circle,
                            color: RDSColor.base,
                            border: Border.all(color: RDSColor.gold.withOpacity(0.4), width: 1.5)),
                          child: Center(child: Text(nivelEmoji, style: const TextStyle(fontSize: 14)))),
                        const SizedBox(width: 4),
                        // Botón editar — ícono sistema
                        GestureDetector(
                          onTap: () => _mostrarEditarPerfil(context),
                          child: Container(width: 30, height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: RDSColor.card,
                              border: Border.all(
                                color: RDSColor.gold.withOpacity(0.5),
                                width: 1.5)),
                            child: const Icon(
                              Icons.edit_rounded,
                              color: RDSColor.gold, size: 14))),
                      ]),
                    ]),
                    const SizedBox(height: 14),
                    // Nombre — PlayfairDisplay editorial
                    Text(
                      AuthService.currentUser?.displayName ?? 'Rutero MDE',
                      style: RDSType3.displayXl.copyWith(
                        fontSize: 24, letterSpacing: 0.5)),
                    const SizedBox(height: RDSSpace.xs),
                    Text(AuthService.currentUser?.email ?? '',
                      style: RDSType.caption),
                    const SizedBox(height: 12),
                    // Badge nivel — compacto, tokens RDS ─────────────
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: RDSSpace.md, vertical: RDSSpace.xs + 2),
                      decoration: BoxDecoration(
                        color: RDSColor.gold.withOpacity(0.1),
                        borderRadius: RDSRadius.bFull,
                        border: Border.all(
                          color: RDSColor.gold.withOpacity(0.35))),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(nivelEmoji,
                          style: const TextStyle(fontSize: 12)),
                        const SizedBox(width: RDSSpace.xs),
                        Text(
                          'NV.$nivelIdx · ${nombreNivel.toUpperCase()}',
                          style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2.0, color: RDSColor.textMuted).copyWith(
                            color: RDSColor.gold,
                            letterSpacing: 1.5)),
                      ])),
                  ]);
                })),
          ]))),

        Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Stats dinámicos desde subcolección 'progreso' (fuente confiable)
          StreamBuilder<QuerySnapshot>(
            stream: AuthService.currentUser != null
              ? FirebaseFirestore.instance.collection('usuarios')
                  .doc(AuthService.currentUser!.uid)
                  .collection('progreso')
                  .snapshots()
              : const Stream.empty(),
            builder: (ctx, snap) {
              final docs = snap.data?.docs ?? [];
              final rutasCompletadas = docs.where((d) => (d.data() as Map)['completada'] == true).length;
              int sitiosTotales = 0;
              int puntosTotales = 0;
              for (final d in docs) {
                final data = d.data() as Map<String, dynamic>;
                final completados = (data['sitiosCompletados'] as int? ?? 0);
                sitiosTotales += completados;
                puntosTotales += completados * 30;
                if (data['completada'] == true) puntosTotales += 50;
              }
              return Row(children: [
                ProfileStat(valor: '$rutasCompletadas',
                  label: t('Rutas','Routes'),
                  icon: RDSIcons.metricRoutes,
                  color: RDSColor.green),
                const SizedBox(width: RDSSpace.sm),
                ProfileStat(valor: '$sitiosTotales',
                  label: t('Sitios','Spots'),
                  icon: RDSIcons.metricSpots,
                  color: RDSColor.orchid),
                const SizedBox(width: RDSSpace.sm),
                ProfileStat(valor: '$puntosTotales',
                  label: t('Puntos','Points'),
                  icon: RDSIcons.metricPoints,
                  color: RDSColor.gold),
              ]);
            }),

          const SizedBox(height: 24),

          // ── Hotel activo ─────────────────────────────────────────────
          HotelBanner(margin: EdgeInsets.only(bottom: RDSSpace.lg)),

          // Nivel dinámico
          // ── Mi aventura ─────────────────────────────────────────────
          Text(t('MI AVENTURA', 'MY ADVENTURE'),
            style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2.0, color: RDSColor.textMuted).copyWith(
              color: RDSColor.textMuted, letterSpacing: 2.5)),
          const SizedBox(height: RDSSpace.md),
          StreamBuilder<DocumentSnapshot>(
            stream: AuthService.currentUser != null
              ? FirebaseFirestore.instance.collection('usuarios').doc(AuthService.currentUser!.uid).snapshots()
              : const Stream.empty(),
            builder: (ctx, snap) {
              final data = snap.data?.data() as Map<String, dynamic>? ?? {};
              final puntos = (data['puntosTotal'] ?? 0) as int;
              // Niveles: 0→Novato, 300→Explorador, 700→Rutero, 1200→Aventurero, 2000→Leyenda
              final niveles = [
                {'min': 0,    'max': 299,  'nombre': t('Novato Rutero','Rutero Novice'),       'emoji': '🌱', 'siguiente': t('Explorador Urbano','Urban Explorer')},
                {'min': 300,  'max': 699,  'nombre': t('Explorador Urbano','Urban Explorer'),   'emoji': '🌿', 'siguiente': t('Rutero Paisa','Paisa Rutero')},
                {'min': 700,  'max': 1199, 'nombre': t('Rutero Paisa','Paisa Rutero'),        'emoji': '⛰️', 'siguiente': t('Aventurero','Adventurer')},
                {'min': 1200, 'max': 1999, 'nombre': t('Aventurero MDE','MDE Adventurer'),      'emoji': '🦅', 'siguiente': t('Leyenda','Legend')},
                {'min': 2000, 'max': 99999,'nombre': t('Leyenda de Medellín','Medellín Legend'), 'emoji': '🏆', 'siguiente': ''},
              ];
              final nivel = niveles.lastWhere((n) => puntos >= ((n['min'] as int?) ?? 0), orElse: () => niveles[0]);
              final maxNivel = (nivel['max'] as int?) ?? 0;
              final minNivel = (nivel['min'] as int?) ?? 0;
              final progreso = maxNivel < 99999
                ? (puntos - minNivel) / (maxNivel - minNivel + 1)
                : 1.0;
              final ptsFaltantes = maxNivel < 99999 ? maxNivel + 1 - puntos : 0;
              return Container(padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: RDSColor.card, borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: RDSColor.gold.withOpacity(0.15))),
                child: Column(children: [
                  Row(children: [
                    Container(width: 36, height: 36,
                      decoration: BoxDecoration(shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [RDSColor.green.withOpacity(0.3), RDSColor.gold.withOpacity(0.2)])),
                      child: Center(child: Text(nivel['emoji']?.toString() ?? '', style: const TextStyle(fontSize: 18)))),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${nivel['nombre']}', style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                      Text('$puntos / ${maxNivel < 99999 ? maxNivel + 1 : puntos} ${t("puntos","pts")}',
                        style: const TextStyle(color: RDSColor.textMuted, fontSize: 11)),
                    ])),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: RDSColor.gold.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                      child: Text('${(progreso * 100).toInt()}%',
                        style: const TextStyle(color: RDSColor.gold, fontSize: 12, fontWeight: FontWeight.w700))),
                  ]),
                  const SizedBox(height: 12),
                  ClipRRect(borderRadius: BorderRadius.circular(6),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: progreso.clamp(0.0, 1.0)),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, value, __) => LinearProgressIndicator(
                        value: value,
                        backgroundColor: Colors.white.withOpacity(0.06),
                        valueColor: const AlwaysStoppedAnimation<Color>(RDSColor.gold),
                        minHeight: 10))),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(maxNivel < 99999
                      ? '$ptsFaltantes ${t("pts para","pts to")} ${nivel['siguiente']} 🎯'
                      : t('¡Leyenda de Medellín! 🏆','Medellín Legend! 🏆'),
                      style: TextStyle(color: RDSColor.textMuted.withOpacity(0.7), fontSize: 10)),
                    if (maxNivel < 99999)
                      Text('${t("Próximo","Next")}: ${nivel['siguiente']}',
                        style: TextStyle(color: RDSColor.gold.withOpacity(0.5), fontSize: 10)),
                  ]),
                ]));
            }),

          const SizedBox(height: 24),

          const SizedBox(height: RDSSpace.xl),
          // ── Mis insignias ────────────────────────────────────────────
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(t('MIS INSIGNIAS', 'MY BADGES'),
              style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2.0, color: RDSColor.textMuted).copyWith(
                color: RDSColor.textMuted, letterSpacing: 2.5)),
            GestureDetector(
              onTap: () => Navigator.of(context, rootNavigator: false).push(MaterialPageRoute(builder: (_) => const AchievementsScreen())),
              child: Text(tVerTodas, style: const TextStyle(color: RDSColor.gold, fontSize: 11))),
          ]),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: const [
            BadgeChip(emoji: '🌿', nombre: 'Explorador 13',
              insigniaImg: 'assets/images/insignias/insignia_01_explorador_13.png',
              desbloqueado: true),
            BadgeChip(emoji: '🏛️', nombre: 'Guardián',
              insigniaImg: 'assets/images/insignias/insignia_02_guardian_patrimonio.png',
              desbloqueado: true),
            BadgeChip(emoji: '🌿', nombre: 'Guardabosque',
              insigniaImg: 'assets/images/insignias/insignia_03_guardabosque.png',
              desbloqueado: true),
            BadgeChip(emoji: '🌸', nombre: 'Cóndor',
              insigniaImg: 'assets/images/insignias/insignia_07_condor_andes.png',
              desbloqueado: false),
          ]),

          const SizedBox(height: 24),

          const SizedBox(height: RDSSpace.xl),
          // ── Configuración ────────────────────────────────────────────
          Text(t('CONFIGURACIÓN', 'SETTINGS'),
            style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2.0, color: RDSColor.textMuted).copyWith(
              color: RDSColor.textMuted, letterSpacing: 2.5)),
          const SizedBox(height: RDSSpace.md),
          ProfileMenuItem(
            icon: Icons.emoji_events_rounded,
            color: RDSColor.gold,
            label: tMisPremiosPerfil,
            sublabel: tCodigosQR,
            onTap: () => Navigator.of(context, rootNavigator: false).push(
              MaterialPageRoute(builder: (_) => MisPremiosScreen()))),
          ProfileMenuItem(
            emoji: '✏️', label: t('Editar perfil','Edit profile'),
            onTap: () => _mostrarEditarPerfil(context)),
          ProfileMenuItem(
            emoji: '🔔', label: t('Notificaciones','Notifications'),
            onTap: () => _mostrarNotificaciones(context)),

          ProfileMenuItem(
            emoji: '🎵', label: t('Configuración de audio','Audio settings'),
            onTap: () => _mostrarAudio(context)),
          ProfileMenuItem(
            emoji: '📤', label: t('Compartir mi perfil', 'Share my profile'),
            onTap: () {
              final user = AuthService.currentUser;
              final nombre = user?.displayName ?? user?.email?.split('@').first ?? 'Rutero';
              final link = DeepLinkManager.linkPerfil(nombre);
              final texto = t(
                '¡Mira mis insignias en Rutero MDE! 🌿\n'
                '\n#RuteroMDE #Medellín #TurismoMedellín #DescubreMedellín\n'
                '$link',
                'Check out my badges on Rutero MDE! 🌿\n'
                '\n#RuteroMDE #Medellin #TourismMedellin\n'
                '$link');
              Share.share(texto);
            }),


          ProfileMenuItem(
            emoji: '❓', label: t('Ayuda y soporte','Help & support'),
            onTap: () => _mostrarAyuda(context)),
          ValueListenableBuilder<String>(
            valueListenable: langNotifier,
            builder: (_, lang, __) => ProfileMenuItem(
              emoji: '🌐',
              label: lang == 'es' ? '🇨🇴 Español  →  English 🇺🇸' : '🇺🇸 English  →  Español 🇨🇴',
              onTap: () => setLang(lang == 'es' ? 'en' : 'es'))),
          // ── Toggle MODO DEMO — solo visible para el admin ──
          // Permite alternar entre GPS real (campo) y simulado (oficina)
          // sin recompilar la app. Los usuarios normales nunca ven esta opción.
          if (esAdmin) ValueListenableBuilder<bool>(
            valueListenable: kModoDemoNotifier,
            builder: (_, demoActivo, __) => ProfileMenuItem(
              emoji: demoActivo ? '🧪' : '🛰️',
              label: demoActivo
                ? t('Modo DEMO (GPS simulado) — ACTIVO', 'DEMO mode (simulated GPS) — ON')
                : t('Modo PRODUCCIÓN (GPS real)', 'PRODUCTION mode (real GPS)'),
              onTap: () async {
                await toggleModoDemo();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(kModoDemo
                      ? t('🧪 Modo DEMO activado — el GPS aparecerá siempre dentro del rango',
                          '🧪 DEMO mode ON — GPS will always appear in range')
                      : t('🛰️ Modo PRODUCCIÓN activado — GPS real, validación por ubicación',
                          '🛰️ PRODUCTION mode ON — real GPS, location-based validation')),
                    backgroundColor: kModoDemo ? RDSColor.orchid : RDSColor.green,
                    duration: const Duration(seconds: 3),
                  ));
                }
              })),
          ProfileMenuItem(
            emoji: '💬',
            label: t('Dar mi opinión', 'Share feedback'),
            onTap: () => Navigator.of(context, rootNavigator: false).push(
              MaterialPageRoute(builder: (_) => FeedbackBetaScreen()))),
          const SizedBox(height: 4),
          ProfileMenuItem(
            emoji: '🗑️',
            label: t('Eliminar cuenta', 'Delete account'),
            isRed: true,
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => RDSDialog(
                  title: t('⚠️ ¿Eliminar cuenta?', '⚠️ Delete account?'),
                  message: t(
                    'Se borrarán permanentemente tu cuenta y todos tus datos. Esta acción no se puede deshacer.',
                    'Your account and all your data will be permanently deleted. This action cannot be undone.'),
                  actions: [
                    RDSDialogAction(
                      label: t('Cancelar', 'Cancel'),
                      onTap: () => Navigator.pop(ctx, false)),
                    RDSDialogAction(
                      label: t('Eliminar', 'Delete'),
                      isPrimary: true,
                      onTap: () => Navigator.pop(ctx, true)),
                  ]));
              if (confirm == true && context.mounted) {
                try {
                  await AuthService.eliminarCuenta();
                  if (context.mounted) {
                    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                      PageRouteBuilder(
                        pageBuilder: (_, __, ___) => const LoginScreen(),
                        transitionsBuilder: (_, anim, __, child) =>
                          FadeTransition(opacity: anim, child: child),
                        transitionDuration: const Duration(milliseconds: 500)),
                      (route) => false);
                  }
                } catch (e) {
                  debugPrint('🔴 Error eliminarCuenta: $e');
                  if (context.mounted) {
                    final msg = e.toString().contains('cancelada')
                      ? t('Debes confirmar con tu cuenta Google para eliminar.', 'You must confirm with your Google account to delete.')
                      : 'Error: ${e.toString().substring(0, e.toString().length.clamp(0, 120))}';
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(msg),
                      duration: const Duration(seconds: 6)));
                  }
                }
              }
            }),
          const SizedBox(height: 4),
          ProfileMenuItem(
            emoji: '🚪', label: tCerrarSesion, isRed: true,
            onTap: () async {
              await AuthService.signOut();
              if (context.mounted) {
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  PageRouteBuilder(
                    pageBuilder: (_, __, ___) => const LoginScreen(),
                    transitionsBuilder: (_, anim, __, child) =>
                      FadeTransition(opacity: anim, child: child),
                    transitionDuration: const Duration(milliseconds: 500)),
                  (route) => false);
              }
            }),
          // Padding extra para iPad y dispositivos con home indicator
          SizedBox(height: MediaQuery.of(context).padding.bottom + 100),
        ])),
      ])),
    );
  }
}

// ─────────────────────────────────────────
//  LOGROS E INSIGNIAS
// ─────────────────────────────────────────
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  static String _nombreInsignia(String rutaNombre) {
    try {
      final ruta = RutasService().rutas.firstWhere(
        (r) => r['nombre'] == rutaNombre, orElse: () => {});
      return ruta['insignia']?.toString() ?? rutaNombre;
    } catch (_) { return rutaNombre; }
  }

  static String _emojiRuta(String rutaNombre) {
    try {
      final ruta = RutasService().rutas.firstWhere(
        (r) => r['nombre'] == rutaNombre, orElse: () => {});
      return ruta['emoji']?.toString() ?? '🏅';
    } catch (_) { return '🏅'; }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    if (user == null) return const Scaffold(backgroundColor: RDSColor.base,
      body: Center(child: Text('Inicia sesión para ver tus logros',
        style: TextStyle(color: RDSColor.textMuted))));

    // Deduplicar — no mostrar la misma insignia dos veces
    final _seenImgs = <String>{};
    final todasInsignias = kInsigniaPorRuta.entries
      .where((e) => _seenImgs.add(e.value))
      .map((e) => {
        'rutaNombre': e.key,
        'insigniaImg': e.value,
        'nombre': _nombreInsignia(e.key),
        'emoji': _emojiRuta(e.key),
      }).toList();

    return Scaffold(
      backgroundColor: RDSColor.base,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
          .collection('usuarios').doc(user.uid)
          .collection('insignias').snapshots(),
        builder: (ctx, snap) {
          final insigniasGanadas = snap.hasData
            ? snap.data!.docs.map((d) => d.id).toSet()
            : <String>{};
          final puntosTotal = snap.hasData
            ? snap.data!.docs.fold<int>(0, (s, d) {
                final data = d.data() as Map<String, dynamic>;
                return s + ((data['puntos'] as int?) ?? 0);
              })
            : 0;

          final ganadas = todasInsignias.where((i) =>
            insigniasGanadas.contains(i['rutaNombre'])).toList();
          final bloqueadas = todasInsignias.where((i) =>
            !insigniasGanadas.contains(i['rutaNombre'])).toList();

          return Column(children: [
            // ── Header ──
            Container(
              decoration: BoxDecoration(
                color: RDSColor.base,
                border: Border(bottom: BorderSide(color: RDSColor.gold.withOpacity(0.1)))),
              child: SafeArea(bottom: false, child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(children: [
                  Row(children: [
                    if (Navigator.canPop(context))
                      GestureDetector(onTap: () => Navigator.pop(context),
                        child: Container(width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.06),
                            shape: BoxShape.circle,
                            border: Border.all(color: RDSColor.gold.withOpacity(0.2))),
                          child: const Center(child: Text('←',
                            style: TextStyle(color: RDSColor.textPrimary, fontSize: 16))))),
                    if (Navigator.canPop(context)) const SizedBox(width: 12),
                    Expanded(child: Text(tMisLogrosTitle,
                      style: const TextStyle(
                        fontFamily: 'PlayfairDisplay',
                        fontSize: 20, fontWeight: FontWeight.w900,
                        color: RDSColor.textPrimary, letterSpacing: 0.5))),
                    const Text('🏆', style: TextStyle(fontSize: 22)),
                  ]),
                  const SizedBox(height: 16),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    LogroStat(valor: '${ganadas.length}',
                      label: t('Desbloqueadas','Unlocked'), color: RDSColor.gold),
                    LogroStat(valor: '${todasInsignias.length}',
                      label: t('Total','Total'), color: RDSColor.textMuted),
                    LogroStat(valor: '$puntosTotal',
                      label: t('Puntos','Points'), color: RDSColor.green),
                  ]),
                  const SizedBox(height: 12),
                  ClipRRect(borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: todasInsignias.isEmpty ? 0
                        : ganadas.length / todasInsignias.length,
                      backgroundColor: Colors.white.withOpacity(0.06),
                      valueColor: const AlwaysStoppedAnimation<Color>(RDSColor.gold),
                      minHeight: 4)),
                  const SizedBox(height: 6),
                  Text(
                    '${((ganadas.length / (todasInsignias.isEmpty ? 1 : todasInsignias.length)) * 100).toInt()}% ${t("de la colección","of the collection")}',
                    style: const TextStyle(
                      fontFamily: 'SpaceGrotesk',
                      fontSize: 10, color: RDSColor.gold)),
                ])))),
            Expanded(child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 80),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (ganadas.isNotEmpty) ...[
                  Text(tDesbloqueados,
                    style: const TextStyle(fontFamily: 'SpaceGrotesk',
                      fontSize: 11, color: RDSColor.gold,
                      fontWeight: FontWeight.w700, letterSpacing: 2)),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3, crossAxisSpacing: 12,
                      mainAxisSpacing: 12, childAspectRatio: 0.8),
                    itemCount: ganadas.length,
                    itemBuilder: (_, idx) => _InsigniaCell(
                      insignia: ganadas[idx], desbloqueada: true,
                      onTap: () => _mostrarDetalle(context, ganadas[idx], true))),
                  const SizedBox(height: 28),
                ],
                Text(tPorDesbloquearTab,
                  style: const TextStyle(fontFamily: 'SpaceGrotesk',
                    fontSize: 11, color: RDSColor.textMuted,
                    fontWeight: FontWeight.w700, letterSpacing: 2)),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, crossAxisSpacing: 12,
                    mainAxisSpacing: 12, childAspectRatio: 0.8),
                  itemCount: bloqueadas.length,
                  itemBuilder: (_, idx) => _InsigniaCell(
                    insignia: bloqueadas[idx], desbloqueada: false,
                    onTap: () => _mostrarDetalle(context, bloqueadas[idx], false))),
              ]))),
          ]);
        }));
  }

  void _mostrarDetalle(BuildContext context, Map<String, dynamic> insignia, bool desbloqueada) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _InsigniaDetalleSheet(
        insignia: insignia, desbloqueada: desbloqueada));
  }
}

class _InsigniaCell extends StatelessWidget {
  final Map<String, dynamic> insignia;
  final bool desbloqueada;
  final VoidCallback onTap;
  const _InsigniaCell({required this.insignia, required this.desbloqueada, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      decoration: BoxDecoration(
        color: RDSColor.card, borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: desbloqueada ? RDSColor.gold.withOpacity(0.35) : Colors.white.withOpacity(0.06)),
        boxShadow: desbloqueada
          ? [BoxShadow(color: RDSColor.gold.withOpacity(0.1), blurRadius: 12)] : null),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 72, height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: desbloqueada ? const Color(0xFF0D1209) : const Color(0xFF050A04),
            border: Border.all(
              color: desbloqueada ? RDSColor.gold.withOpacity(0.3) : Colors.white.withOpacity(0.08))),
          child: desbloqueada
            ? Padding(padding: const EdgeInsets.all(4),
                child: Image.asset(insignia['insigniaImg'] ?? '',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Center(
                    child: Text(insignia['emoji'] ?? '🏅',
                      style: const TextStyle(fontSize: 28)))))
            : const Center(child: Icon(Icons.lock_rounded, size: 26, color: RDSColor.textMuted))),
        const SizedBox(height: 8),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(insignia['nombre'] ?? '',
            style: TextStyle(fontFamily: 'Inter', fontSize: 9,
              color: desbloqueada ? RDSColor.textPrimary : RDSColor.textMuted,
              fontWeight: desbloqueada ? FontWeight.w700 : FontWeight.w400,
              height: 1.3),
            textAlign: TextAlign.center,
            maxLines: 2, overflow: TextOverflow.ellipsis)),
      ])));
}

class _InsigniaDetalleSheet extends StatelessWidget {
  final Map<String, dynamic> insignia;
  final bool desbloqueada;
  const _InsigniaDetalleSheet({required this.insignia, required this.desbloqueada});

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic> ruta = {};
    try {
      ruta = RutasService().rutas.firstWhere(
        (r) => r['nombre'] == insignia['rutaNombre'], orElse: () => {});
    } catch (_) {}
    final acento = kRutaColor(ruta['acento'], RDSColor.gold);

    return Container(
      decoration: const BoxDecoration(color: RDSColor.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 36),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4,
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 24),
        Container(width: 110, height: 110,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.transparent,
            boxShadow: desbloqueada
              ? [BoxShadow(color: acento.withOpacity(0.3), blurRadius: 30, spreadRadius: 4)] : null),
          child: desbloqueada
            ? Image.asset(insignia['insigniaImg'] ?? '',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Center(
                  child: Text(insignia['emoji'] ?? '🏅',
                    style: const TextStyle(fontSize: 52))))
            : Container(
                decoration: BoxDecoration(shape: BoxShape.circle,
                  color: const Color(0xFF050A04),
                  border: Border.all(color: Colors.white.withOpacity(0.1), width: 2)),
                child: const Center(child: Icon(Icons.lock_rounded, size: 48, color: RDSColor.textMuted)))),
        const SizedBox(height: 20),
        Text(insignia['nombre'] ?? '',
          style: const TextStyle(fontFamily: 'PlayfairDisplay',
            fontSize: 22, fontWeight: FontWeight.w900, color: RDSColor.textPrimary),
          textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(insignia['rutaNombre'] ?? '',
          style: TextStyle(fontSize: 11, color: acento,
            fontFamily: 'SpaceGrotesk', letterSpacing: 0.5),
          textAlign: TextAlign.center),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: desbloqueada ? RDSColor.gold.withOpacity(0.1) : const Color(0xFF050A04),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: desbloqueada ? RDSColor.gold.withOpacity(0.4) : Colors.white.withOpacity(0.08))),
          child: Text(
            desbloqueada
              ? t('✅ Insignia desbloqueada', '✅ Badge unlocked')
              : t('🔒 Completa la ruta para desbloquear', '🔒 Complete the route to unlock'),
            style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 11,
              color: desbloqueada ? RDSColor.gold : RDSColor.textMuted,
              fontWeight: FontWeight.w700))),
        if (ruta['descripcion'] != null) ...[
          const SizedBox(height: 16),
          Text((kLang == 'en' ? (ruta['descripcionEN'] ?? ruta['descripcion']) : ruta['descripcion']).toString(),
            style: const TextStyle(color: RDSColor.textMuted, fontSize: 12, height: 1.5),
            textAlign: TextAlign.center,
            maxLines: 3, overflow: TextOverflow.ellipsis),
        ],
        const SizedBox(height: 20),
        if (!desbloqueada && ruta.isNotEmpty)
          GoldButton(
            label: t('🗺️  IR A LA RUTA', '🗺️  GO TO ROUTE'),
            onTap: () {
              Navigator.pop(context);
              RuteroNav.push(context, RouteDetailScreen(ruta: ruta));
            }),
      ]));
  }
}
