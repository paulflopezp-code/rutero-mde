// ════════════════════════════════════════════════════════════════════════════
//  RUTERO MDE — FeriaScreen y clases del módulo Feria / Circuitos festival
//  © 2025-2026 Paul Fernando López Prieto — Todos los derechos reservados
//
//  Extraído de main.dart — Fase 13 (5-dic-2026)
//  Clases incluidas:
//    FeriaScreen, _FeriaScreenState, y ~35 clases auxiliares del módulo feria
//    (excluida GestionEventoScreen — duplicado en core/shared_widgets.dart)
// ════════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants.dart';
import '../../core/navigation.dart' show RuteroNav;
import '../../design_system_rutero.dart';
import '../../models/circuito.dart';
import '../../core/shared_widgets.dart';
import '../../services/auth_service.dart' show AuthService;
import '../../services/pasaportes_service.dart' show PasaportesService;
import '../../services/rutas_service.dart' show RutasService, kFeriaRutasCompletas;
import '../rutas/route_detail_screen.dart' show RouteDetailScreen, textoConWhoosh;

class FeriaScreen extends StatefulWidget {
  const FeriaScreen({super.key});
  @override
  State<FeriaScreen> createState() => _FeriaScreenState();
}

class _FeriaScreenState extends State<FeriaScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  int _diaSeleccionado = -1; // -1 = hoy

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    // Notificaciones de la feria
    _programarNotificaciones();
  }

  @override
  void dispose() { _tabCtrl.dispose(); super.dispose(); }

  Future<void> _programarNotificaciones() async {
    // Solo programar si la feria no ha pasado
    if (diasParaFeria > -10) {
      await NotificationManager().programarFeria();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverToBoxAdapter(
            child: ValueListenableBuilder<String>(
              valueListenable: langNotifier,
              builder: (_, __, ___) => _FeriaHeader(diasParaFeria: diasParaFeria))),
          SliverPersistentHeader(
            pinned: true,
            delegate: _FeriaTabDelegate(tabController: _tabCtrl),
          ),
        ],
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            _FeriaAgendaTab(),
            _FeriaRutasTab(),
            _FeriaTableadosV2(),
          ],
        ),
      ),
    );
  }
}

// ─── HEADER ────────────────────────────────────────────────────────────────────
class _FeriaHeader extends StatelessWidget {
  final int diasParaFeria;
  const _FeriaHeader({required this.diasParaFeria});

  @override
  Widget build(BuildContext context) {
    final activa = feriaActiva;       // usa el getter real de fecha
    final terminada = DateTime.now().isAfter(DateTime(kFeriaAno, kFeriaFin[0], kFeriaFin[1], 23, 59));
    // Contenido primero — imagen se adapta al alto del contenido
    return LayoutBuilder(builder: (context, constraints) {
      return Stack(children: [
        // Fondo hero: ocupa todo el alto que defina el contenido
        Positioned.fill(
          child: Container(
            decoration: const BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF1A0A10), Color(0xFF2A1020), Color(0xFF0D1209)]))),
        ),
        // Gradiente oscuro encima de la imagen
        Positioned.fill(
          child: Container(decoration: const BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            stops: [0.0, 0.4, 0.75, 1.0],
            colors: [Color(0x88000000), Color(0x44000000), Color(0xBB000000), Color(0xFF0D1209)]))),
        ),
        // Contenido — define el alto real del Stack
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Badge edición
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: kFeriaRojo.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: kFeriaRojo.withOpacity(0.5))),
                child: Text(
                  t('🌹 69ª Edición · Medellín', '🌹 69th Edition · Medellín'),
                  style: const TextStyle(fontSize: 10, color: kFeriaRojo,
                    fontWeight: FontWeight.w700, letterSpacing: 0.5))),
              const SizedBox(height: 12),

              // Título display grande
              Text(t('FERIA DE\nLAS FLORES', 'FLOWER\nFESTIVAL'),
                style: const TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 44, fontWeight: FontWeight.w900,
                  color: RDSColor.textPrimary, letterSpacing: -1, height: 0.95)),
              Text('2026',
                style: const TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 44, fontWeight: FontWeight.w900,
                  color: kFeriaDorado, letterSpacing: -1, height: 1.05)),
              const SizedBox(height: 4),
              Text(t('"Medellín te quiere" 🌺', '"Medellín te quiere" 🌺'),
                style: TextStyle(fontSize: 12, color: RDSColor.textPrimary.withOpacity(0.75),
                  fontStyle: FontStyle.italic)),
              const SizedBox(height: 14),

              // Countdown / estado
              if (activa)
                _FeriaCountdownHoy()
              else if (terminada)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: RDSColor.card, borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    t('La Feria 2026 ha concluido · Hasta el año que viene 🌹',
                      'Festival 2026 has concluded · See you next year 🌹'),
                    style: TextStyle(fontSize: 12, color: RDSColor.textMuted)))
              else
                _FeriaCountdownDias(dias: diasParaFeria),

              const SizedBox(height: 12),

              const SizedBox(height: 12),

              // Stats chips
              Row(children: [
                _FeriaStatChip('21', t('tablados','stages'), RDSColor.green),
                const SizedBox(width: 6),
                _FeriaStatChip('3', t('rutas','routes'), kFeriaDorado),
                const SizedBox(width: 6),
                _FeriaStatChip('49', t('eventos','events'), kFeriaRojo),
              ]),
              const SizedBox(height: 16),

              // ── Contexto histórico enriquecido ──
              _FeriaContextCard(),

              const SizedBox(height: 12),
              _FeriaGameStats(),
            ]))),
      ]);
    });
  }
}

// ─── CONTEXTO HISTÓRICO FERIA ─────────────────────────────────────────────────
class _FeriaContextCard extends StatefulWidget {
  const _FeriaContextCard();
  @override
  State<_FeriaContextCard> createState() => _FeriaContextCardState();
}

class _FeriaContextCardState extends State<_FeriaContextCard> {
  bool _expandido = false;

  static const _historiaES = '''La Feria de las Flores nació en 1957 como una idea del escritor y periodista Arturo Uribe Arango, inspirado en el carnaval de flores de Niza, Francia. La primera edición tuvo apenas 40 silleteros y unos pocos curiosos. Hoy es el festival más importante de Colombia, declarado Patrimonio Cultural de la Nación.

🌺 LOS SILLETEROS
Las familias silleteras de Santa Elena llevan más de 200 años cultivando flores en los suelos volcánicos a 2.600 metros de altura. La tradición nació cuando los campesinos bajaban a vender flores al centro de Medellín cargándolas en silletas de madera en sus espaldas — de ahí el nombre. Hoy hay más de 500 familias silleteras registradas. Una silleta Monumental puede pesar hasta 80 kilos y llevar más de 600 flores diferentes.

🏆 EDICIÓN 69 · 2026
Este año la Feria tiene un hito histórico: por primera vez participan 10 silleteros neurodiversos del Proceso Silleteando Ando de la Corporación de Silleteros de Santa Elena (COSSE). El lema oficial 2026 fue elegido por primera vez con votación ciudadana: "Medellín te quiere y florece para ti".

📊 EN NÚMEROS
• 328.000 visitantes esperados
• 21 tablados en 16 comunas y 5 corregimientos
• +120 actividades gratuitas
• Derrama económica: \$60.6 millones USD
• El metro es GRATUITO el día del Desfile de Silleteros (9 agosto)

🌍 RECONOCIMIENTOS
National Geographic incluyó a Medellín en los 25 destinos del mundo para visitar en 2026. La Feria de las Flores es la razón número 1 por la que turistas internacionales visitan Colombia en agosto.''';

  static const _historiaEN = '''The Feria de las Flores was born in 1957 as the idea of writer and journalist Arturo Uribe Arango, inspired by the flower carnival of Nice, France. The first edition had just 40 silleteros and a few curious onlookers. Today it is Colombia's most important festival, declared National Cultural Heritage.

🌺 THE SILLETEROS
Santa Elena silletera families have been growing flowers in volcanic soils at 2,600 meters altitude for over 200 years. The tradition began when farmers walked down to sell flowers in downtown Medellín carrying them in wooden "silletas" on their backs — hence the name. Today over 500 silletera families are registered. A Monumental silleta can weigh up to 80 kilos and hold over 600 different flowers.

🏆 69TH EDITION · 2026
This year the Feria marks a historic milestone: for the first time, 10 neurodiverse silleteros from the Silleteando Ando Process of the Santa Elena Silleteros Corporation (COSSE) will participate. The 2026 official motto was chosen for the first time through citizen voting: "Medellín loves you and blooms for you".

📊 BY THE NUMBERS
• 328,000 expected visitors
• 21 stages in 16 communes and 5 districts
• 120+ free activities
• Economic impact: \$60.6 million USD
• Metro is FREE on Silleteros Parade day (August 9)

🌍 RECOGNITION
National Geographic included Medellín in the 25 world destinations to visit in 2026. The Feria de las Flores is the #1 reason international tourists visit Colombia in August.''';

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kFeriaRojo.withOpacity(0.3))),
      child: Column(children: [
        // Header siempre visible
        GestureDetector(
          onTap: () => setState(() => _expandido = !_expandido),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              const Text('📖', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('Historia & Datos de la Feria','History & Feria Facts'),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: kFeriaDorado)),
                Text(t('69 años de tradición · Patrimonio Cultural de Colombia',
                       '69 years of tradition · Colombian Cultural Heritage'),
                  style: const TextStyle(fontSize: 11, color: RDSColor.textMuted)),
              ])),
              AnimatedRotation(
                turns: _expandido ? 0.5 : 0,
                duration: const Duration(milliseconds: 250),
                child: const Icon(Icons.keyboard_arrow_down, color: kFeriaDorado, size: 20)),
            ]))),

        // Contenido expandible
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 300),
          crossFadeState: _expandido ? CrossFadeState.showFirst : CrossFadeState.showSecond,
          firstChild: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Divider(color: Colors.white12, height: 1),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 6, children: [
                _ContextChip('🌹 Fundada 1957', kFeriaRojo),
                _ContextChip('🏔️ Santa Elena 2.600m', kFeriaDorado),
                _ContextChip('👨‍👩‍👧 500+ familias', RDSColor.green),
                _ContextChip('🌸 3M flores', kFeriaRojo),
                _ContextChip('🚇 Metro GRATIS 9 ago', RDSColor.green),
              ]),
              const SizedBox(height: 12),
              // Texto con altura máxima + scroll interno — evita overflow
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Text(t(_historiaES, _historiaEN),
                    style: const TextStyle(fontSize: 12, color: RDSColor.textPrimary, height: 1.55)))),
            ])),
          secondChild: const SizedBox.shrink()),
      ]));
  }
}

class _ContextChip extends StatelessWidget {
  final String label;
  final Color color;
  const _ContextChip(this.label, this.color);
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.35))),
      child: Text(label,
        style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w700)));
  }
}

// ─── GAMIFICACIÓN EN FERIA ──────────────────────────────────────────────────────
class _FeriaGameStats extends StatelessWidget {
  const _FeriaGameStats();

  static const _niveles = [
    {'min': 0,    'emoji': '🌱', 'nombre': 'Novato Rutero',       'nombreEN': 'Rutero Novice'},
    {'min': 300,  'emoji': '🌿', 'nombre': 'Explorador Urbano',   'nombreEN': 'Urban Explorer'},
    {'min': 700,  'emoji': '⛰️', 'nombre': 'Rutero Paisa',        'nombreEN': 'Paisa Rutero'},
    {'min': 1200, 'emoji': '🦅', 'nombre': 'Aventurero MDE',      'nombreEN': 'MDE Adventurer'},
    {'min': 2000, 'emoji': '🏆', 'nombre': 'Leyenda de Medellín', 'nombreEN': 'Medellín Legend'},
  ];

  @override
  Widget build(BuildContext context) {
    if (AuthService.currentUser == null) return const SizedBox.shrink();
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
        .collection('usuarios')
        .doc(AuthService.currentUser!.uid)
        .snapshots(),
      builder: (ctx, snap) {
        final data = snap.data?.data() as Map<String, dynamic>? ?? {};
        final int puntos = (data['puntosTotal'] ?? 0) as int;
        final int sitios = (data['sitiosVisitados'] ?? 0) as int;
        final nivel = _niveles.lastWhere(
          (n) => puntos >= ((n['min'] as int?) ?? 0), orElse: () => _niveles.first);
        final int nivelIndex = _niveles.indexOf(nivel) + 1;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.55),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kFeriaDorado.withOpacity(0.25))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('Tu guía personal de Medellín', 'Your personal Medellín guide'),
              style: const TextStyle(fontSize: 11, color: kFeriaDorado,
                fontWeight: FontWeight.w700, letterSpacing: 0.5)),
            const SizedBox(height: 10),
            Row(children: [
              _GameStatCell(
                emoji: nivel['emoji']?.toString() ?? '',
                valor: 'Nivel $nivelIndex',
                label: t(nivel['nombre']?.toString() ?? '', nivel['nombreEN']?.toString() ?? ''),
                color: RDSColor.green),
              const SizedBox(width: 8),
              _GameStatCell(
                emoji: '🌸',
                valor: '$sitios',
                label: t('flores', 'flowers'),
                color: kFeriaRojo),
              const SizedBox(width: 8),
              _GameStatCell(
                emoji: '⭐',
                valor: '$puntos',
                label: t('puntos', 'points'),
                color: kFeriaDorado),
            ]),
          ]));
      });
  }
}

class _GameStatCell extends StatelessWidget {
  final String emoji, valor, label;
  final Color color;
  const _GameStatCell({required this.emoji, required this.valor,
    required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3))),
      child: Column(children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 3),
        Text(valor,
          style: TextStyle(
            fontFamily: 'SpaceGrotesk',
            fontSize: 15, fontWeight: FontWeight.w700, color: color)),
        Text(label,
          style: const TextStyle(fontSize: 9, color: RDSColor.textMuted)),
      ])));
}

class _FeriaCountdownDias extends StatelessWidget {
  final int dias;
  const _FeriaCountdownDias({required this.dias});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: kFeriaRojo.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kFeriaRojo.withOpacity(0.3))),
      child: Row(children: [
        Text('🗓️', style: const TextStyle(fontSize: 24)),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('Faltan $dias días', '$dias days to go'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: RDSColor.textPrimary)),
          Text(t('Reserva tu agenda · 31 julio – 9 agosto','Save the dates · July 31 – August 9'),
            style: TextStyle(fontSize: 11, color: RDSColor.textMuted)),
        ]),
      ]));
  }
}

class _FeriaCountdownHoy extends StatelessWidget {
  const _FeriaCountdownHoy();
  @override
  Widget build(BuildContext context) {
    final hoy = agendaHoy;
    if (hoy.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: RDSColor.green.withOpacity(0.12), borderRadius: BorderRadius.circular(12),
          border: Border.all(color: RDSColor.green.withOpacity(0.3))),
        child: Row(children: [
          Text('🌹', style: TextStyle(fontSize: 20)),
          SizedBox(width: 10),
          Text(t('¡La Feria está activa!','Festival is on!'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: RDSColor.textPrimary)),
        ]));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t('HOY EN LA FERIA','TODAY AT THE FESTIVAL'),
        style: TextStyle(fontSize: 10, color: kFeriaRojo, fontWeight: FontWeight.w700, letterSpacing: 1)),
      const SizedBox(height: 6),
      ...hoy.take(2).map((e) => Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: RDSColor.card, borderRadius: BorderRadius.circular(10),
          border: Border.all(color: kFeriaRojo.withOpacity(0.2))),
        child: Row(children: [
          Text(e['emoji']?.toString() ?? '', style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t(e['titulo']?.toString() ?? '', e['tituloEN']?.toString() ?? e['titulo']?.toString() ?? ''),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: RDSColor.textPrimary)),
            Text('${e['hora']} · ${e['lugar']}',
              style: const TextStyle(fontSize: 10, color: RDSColor.textMuted)),
          ])),
        ]))),
    ]);
  }
}

class _FeriaStatChip extends StatelessWidget {
  final String valor, label;
  final Color color;
  const _FeriaStatChip(this.valor, this.label, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withOpacity(0.25))),
    child: Column(children: [
      Text(valor, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color)),
      Text(label, style: const TextStyle(fontSize: 9, color: RDSColor.textMuted)),
    ]));
}

// ─── TABS DELEGATE ──────────────────────────────────────────────────────────────
class _FeriaTabDelegate extends SliverPersistentHeaderDelegate {
  final TabController tabController;
  const _FeriaTabDelegate({required this.tabController});
  @override double get minExtent => 48;
  @override double get maxExtent => 48;
  @override bool shouldRebuild(_) => false;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: RDSColor.base,
      child: TabBar(
        controller: tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicatorColor: kFeriaRojo,
        indicatorWeight: 2,
        labelColor: kFeriaRojo,
        unselectedLabelColor: RDSColor.textMuted,
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        tabs: [
          Tab(text: t('📅 Agenda','📅 Schedule')),
          Tab(text: t('🗺️ Rutas','🗺️ Routes')),
          Tab(text: t('🥁 Tablados','🥁 Stages')),
        ]));
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  TAB 1 — AGENDA DÍA A DÍA
// ═══════════════════════════════════════════════════════════════════════════════

class _FeriaAgendaTab extends StatefulWidget {
  @override
  State<_FeriaAgendaTab> createState() => _FeriaAgendaTabState();
}

class _FeriaAgendaTabState extends State<_FeriaAgendaTab> {
  Position? _posUsuario;
  bool _ordenarPorCercania = false;

  @override
  void initState() {
    super.initState();
    _obtenerPosicion();
    // Seleccionar hoy si estamos en la feria
    final now = DateTime.now();
    for (int i = 0; i < _dias.length; i++) {
      if (_dias[i]['mes'] == now.month && _dias[i]['dia'] == now.day) {
        _selIdx = i; break;
      }
    }
  }

  Future<void> _obtenerPosicion() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 5));
      if (mounted) setState(() => _posUsuario = pos);
    } catch (_) {}
  }

  double _distanciaKm(double lat, double lng) {
    if (_posUsuario == null) return 999;
    return Geolocator.distanceBetween(
      _posUsuario!.latitude, _posUsuario!.longitude, lat, lng) / 1000;
  }

  void _abrirMapa(double lat, double lng, String nombre) {
    final url = 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=transit';
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }
  // Días de la feria: 31jul, 1-9ago
  List<Map<String, dynamic>> get _dias => [
    {'dia': 31, 'mes': 7, 'label': t('31 Jul','Jul 31'), 'dow': t('Vie','Fri'), 'especial': t('Apertura','Opening')},
    {'dia': 1, 'mes': 8, 'label': t('1 Ago','Aug 1'), 'dow': t('Sáb','Sat'), 'especial': null},
    {'dia': 2, 'mes': 8, 'label': t('2 Ago','Aug 2'), 'dow': t('Dom','Sun'), 'especial': null},
    {'dia': 3, 'mes': 8, 'label': t('3 Ago','Aug 3'), 'dow': t('Lun','Mon'), 'especial': null},
    {'dia': 4, 'mes': 8, 'label': t('4 Ago','Aug 4'), 'dow': t('Mar','Tue'), 'especial': null},
    {'dia': 5, 'mes': 8, 'label': t('5 Ago','Aug 5'), 'dow': t('Mié','Wed'), 'especial': null},
    {'dia': 6, 'mes': 8, 'label': t('6 Ago','Aug 6'), 'dow': t('Jue','Thu'), 'especial': t('Autos','Cars')},
    {'dia': 7, 'mes': 8, 'label': t('7 Ago','Aug 7'), 'dow': t('Vie','Fri'), 'especial': t('Trova','Trova')},
    {'dia': 8, 'mes': 8, 'label': t('8 Ago','Aug 8'), 'dow': t('Sáb','Sat'), 'especial': t('Concierto','Concert')},
    {'dia': 9, 'mes': 8, 'label': t('9 Ago','Aug 9'), 'dow': t('Dom','Sun'), 'especial': t('Desfile 🌹','Parade 🌹')},
  ];

  int _selIdx = 0;

  List<Map<String, dynamic>> _eventosDia(Map<String, dynamic> d) =>
    kFeriaAgenda.where((e) => e['dia'] == d['dia'] && e['mes'] == d['mes']).toList();

  Color _colorTipo(String tipo) {
    switch (tipo) {
      case 'concierto': return kFeriaRojo;
      case 'desfile': return kFeriaDorado;
      case 'trova': return RDSColor.orchid;
      case 'tablado': return RDSColor.green;
      case 'silletera': return kFeriaVerde;
      case 'flores': return kFeriaRosa;
      case 'familiar': return const Color(0xFF5B8AD4);
      case 'especial': return RDSColor.gold;
      default: return RDSColor.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final diaActual = _dias[_selIdx];
    final eventos = _eventosDia(diaActual);
    final now = DateTime.now();
    final esHoy = diaActual['mes'] == now.month && diaActual['dia'] == now.day;

    // Ordenar eventos según toggle
    final eventosMostrar = _ordenarPorCercania
        ? (List<Map<String, dynamic>>.from(eventos)
            ..sort((a, b) {
              final da = _distanciaKm((a['lat'] as num?)?.toDouble() ?? 999, (a['lng'] as num?)?.toDouble() ?? 999);
              final db = _distanciaKm((b['lat'] as num?)?.toDouble() ?? 999, (b['lng'] as num?)?.toDouble() ?? 999);
              return da.compareTo(db);
            }))
        : eventos;

    return CustomScrollView(
      slivers: [
      SliverToBoxAdapter(child: Container(
        height: 68,
        color: RDSColor.surface,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          itemCount: _dias.length,
          itemBuilder: (_, i) {
            final d = _dias[i];
            final sel = i == _selIdx;
            final now2 = DateTime.now();
            final esHoy2 = d['mes'] == now2.month && d['dia'] == now2.day;
            final tieneEspecial = d['especial'] != null;
            return GestureDetector(
              onTap: () => setState(() => _selIdx = i),
              child: Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                decoration: BoxDecoration(
                  color: sel ? kFeriaRojo : (esHoy2 ? kFeriaRojo.withOpacity(0.15) : RDSColor.card),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: sel ? kFeriaRojo : (esHoy2 ? kFeriaRojo.withOpacity(0.4) : Colors.transparent))),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(d['dow']?.toString() ?? '',
                      style: TextStyle(fontSize: 9, color: sel ? Colors.white70 : RDSColor.textMuted)),
                    Text(d['label']?.toString() ?? '',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                        color: sel ? Colors.white : RDSColor.textPrimary)),
                    if (tieneEspecial)
                      Container(width: 4, height: 4,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: sel ? Colors.white70 : kFeriaDorado)),
                  ])));
          })),
      ),
      // Toggle cercanía
      SliverToBoxAdapter(child: Container(
        color: RDSColor.surface,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Row(children: [
          const Text('📍', style: TextStyle(fontSize: 12)),
          const SizedBox(width: 6),
          Text(_posUsuario != null ? t('Tu ubicación activa','Your location active') : t('Obteniendo ubicación...','Getting location...'),
            style: const TextStyle(fontSize: 11, color: RDSColor.textMuted)),
          const Spacer(),
          if (_posUsuario != null)
            GestureDetector(
              onTap: () => setState(() => _ordenarPorCercania = !_ordenarPorCercania),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _ordenarPorCercania ? RDSColor.green.withOpacity(0.2) : RDSColor.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _ordenarPorCercania ? RDSColor.green : RDSColor.textMuted.withOpacity(0.3))),
                child: Text(_ordenarPorCercania ? t('✅ Más cercano','✅ Nearest') : t('Por hora','By time'),
                  style: TextStyle(fontSize: 11,
                    color: _ordenarPorCercania ? RDSColor.green : RDSColor.textMuted,
                    fontWeight: FontWeight.w600)))),
        ]))),
      SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverList(delegate: SliverChildListDelegate([
            // ── Widget HOY enriquecido ──
            if (esHoy) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [kFeriaRojo.withOpacity(0.25), kFeriaDorado.withOpacity(0.15)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: kFeriaRojo.withOpacity(0.5))),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: kFeriaRojo,
                          borderRadius: BorderRadius.circular(RDSRadius.xl)),
                        child: Text(t('🟢 AHORA · FERIA EN VIVO','🟢 NOW · LIVE FERIA'),
                          style: const TextStyle(fontSize: 10, color: Colors.white,
                            fontWeight: FontWeight.w800, letterSpacing: 1))),
                      const Spacer(),
                      GestureDetector(
                        onTap: () {
                          final eventosHoy = eventosMostrar.map((e) =>
                            '${e['emoji'] ?? '🎶'} ${e['titulo']} · ${e['hora'] ?? ''} · ${e['lugar'] ?? ''}').join('\n');
                          Share.share(
                            t('🌹 Feria de las Flores 2026 · HOY\n\n$eventosHoy\n\n#FeriaDeFlores #FeriaFlores2026 #Medellín #RuteroMDE #Silleteros\nDescubrí toda la programación en Rutero MDE → rutero-mde.web.app',
                              '🌹 Feria de las Flores 2026 · TODAY\n\n$eventosHoy\n\n#FeriaDeFlores #FeriaFlores2026 #Medellin #RuteroMDE\nDiscover the full program on Rutero MDE → rutero-mde.web.app'),
                            subject: t('Feria de las Flores · Hoy en Medellín','Feria de las Flores · Today in Medellín'));
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: kFeriaDorado.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: kFeriaDorado.withOpacity(0.4))),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.share, size: 14, color: RDSColor.gold),
                            const SizedBox(width: 4),
                            Text(t('Compartir','Share'),
                              style: const TextStyle(fontSize: 11, color: RDSColor.gold, fontWeight: FontWeight.w600)),
                          ]))),
                    ]),
                    const SizedBox(height: 12),
                    Text(t('📅 Hoy hay ${eventosMostrar.length} eventos','📅 ${eventosMostrar.length} events today'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: RDSColor.textPrimary)),
                    const SizedBox(height: 8),
                    ...eventosMostrar.take(3).map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(children: [
                        Text(e['emoji']?.toString() ?? '🎶', style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(
                          '${t(e['titulo']?.toString() ?? '', e['tituloEN']?.toString() ?? e['titulo']?.toString() ?? '')} · ${e['hora'] ?? ''}',
                          style: TextStyle(fontSize: 12, color: RDSColor.textPrimary.withOpacity(0.9)),
                          maxLines: 1, overflow: TextOverflow.ellipsis)),
                        if (e['gratuito'] == true)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: RDSColor.green.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(4)),
                            child: Text(t('Gratis','Free'),
                              style: const TextStyle(fontSize: 9, color: RDSColor.green, fontWeight: FontWeight.w700))),
                      ]))),
                    if (eventosMostrar.length > 3)
                      Text(t('+ ${eventosMostrar.length - 3} eventos más abajo ↓',
                            '+ ${eventosMostrar.length - 3} more events below ↓'),
                        style: TextStyle(fontSize: 11, color: kFeriaDorado)),
                  ]))),
            ] else if (DateTime.now().isBefore(DateTime(2026, 7, 31))) ...[
              // Pre-feria: banner countdown
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: kFeriaRojo.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: kFeriaRojo.withOpacity(0.3))),
                child: Row(children: [
                  const Text('🌹', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(textoContadorFeria,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: RDSColor.textPrimary)),
                    Text(t('Explora la programación y planificá tu Feria',
                          'Explore the program and plan your Feria'),
                      style: const TextStyle(fontSize: 11, color: RDSColor.textMuted)),
                  ])),
                ])),
            ],
            if (eventosMostrar.isEmpty)
              Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(t('Sin eventos programados este día','No events scheduled for this day'),
                    style: TextStyle(color: RDSColor.textMuted)))),
            for (final e in eventosMostrar) ...[
              Builder(builder: (_) {
                final color = _colorTipo(e['tipo']?.toString() ?? '');
                final esEstrella = e['esEstrellaFeria'] == true;
                final lat = (e['lat'] as num?)?.toDouble();
                final lng = (e['lng'] as num?)?.toDouble();
                final transporte = e['transporte']?.toString();
                final distancia = (lat != null && lng != null) ? _distanciaKm(lat, lng) : null;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: esEstrella ? kFeriaRojo.withOpacity(0.12) : RDSColor.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: esEstrella ? kFeriaRojo.withOpacity(0.5) : color.withOpacity(0.2))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                    Container(
                      width: 3, height: 50, color: color,
                      margin: const EdgeInsets.only(right: 12)),
                    Text(e['emoji']?.toString() ?? '', style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t(e['titulo']?.toString() ?? '', (e['tituloEN']?.toString()) ?? e['titulo']?.toString() ?? ''),
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                              color: esEstrella ? kFeriaRojo : RDSColor.textPrimary)),
                          const SizedBox(height: 2),
                          Text('${e['hora']} · ${e['lugar']}',
                            style: const TextStyle(fontSize: 11, color: RDSColor.textMuted)),
                          if (e['artistas'] != null) ...[
                            const SizedBox(height: 4),
                            Wrap(children: [
                              const Text('🎤 ', style: TextStyle(fontSize: 11)),
                              Text(e['artistas']?.toString() ?? '',
                                style: const TextStyle(
                                  fontSize: 11, color: RDSColor.gold,
                                  fontWeight: FontWeight.w600, height: 1.4)),
                            ]),
                          ],
                          if (e['tip'] != null) ...[
                            const SizedBox(height: 6),
                            Text(t(e['tip']?.toString() ?? '', e['tipEN']?.toString() ?? e['tip']?.toString() ?? ''),
                              style: TextStyle(
                                fontSize: 11,
                                color: RDSColor.textPrimary.withOpacity(0.65),
                                height: 1.4)),
                          ],
                        ])),
                    if (e['gratuito'] == true)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: RDSColor.green.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6)),
                        child: const Text('FREE',
                          style: TextStyle(fontSize: 9, color: RDSColor.green, fontWeight: FontWeight.w700))),
                    ]),
                    // Transporte + distancia + botón mapa + compartir
                    if (transporte != null || lat != null) ...[
                      const SizedBox(height: 8),
                      const Divider(height: 1, color: Colors.white10),
                      const SizedBox(height: 8),
                      Row(children: [
                        if (transporte != null)
                          Expanded(child: textoConWhoosh(transporte,
                            fontSize: 11, baseColor: RDSColor.textMuted)),
                        if (distancia != null && distancia < 50)
                          Text(' · ${distancia.toStringAsFixed(1)} km',
                            style: TextStyle(fontSize: 11,
                              color: distancia < 1.5 ? RDSColor.green : RDSColor.textMuted,
                              fontWeight: FontWeight.w600)),
                        const SizedBox(width: 6),
                        // Botón compartir
                        GestureDetector(
                          onTap: () {
                            final titulo = t(e['titulo']?.toString() ?? '', (e['tituloEN']?.toString()) ?? e['titulo']?.toString() ?? '');
                            final hora = e['hora'] ?? '';
                            final lugar = e['lugar'] ?? '';
                            final artistas = e['artistas'] != null ? '\n🎤 ${e['artistas']}' : '';
                            Share.share(
                              '🌹 Feria de las Flores 2026\n\n${e['emoji']} $titulo\n📍 $lugar\n🕐 $hora$artistas\n\n#FeriaDeFlores #FeriaFlores2026 #Medellín #RuteroMDE #Silleteros\n¡Seguímoslo en Rutero MDE! → rutero-mde.web.app',
                              subject: 'Feria de las Flores · $titulo');
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(8)),
                            child: const Icon(Icons.share, size: 14, color: RDSColor.textMuted))),
                        const SizedBox(width: 6),
                        if (lat != null && lng != null)
                          GestureDetector(
                            onTap: () => _abrirMapa(lat, lng, e['titulo']?.toString() ?? ''),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: kFeriaRojo.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: kFeriaRojo.withOpacity(0.4))),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                Text('🗺️', style: TextStyle(fontSize: 12)),
                                SizedBox(width: 4),
                                Text(t('Cómo llegar','Get directions'),
                                  style: TextStyle(fontSize: 10, color: kFeriaRojo,
                                    fontWeight: FontWeight.w700)),
                              ]))),
                      ]),
                    ],
                  ]));
              }),
            ],
          ]))),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  TAB 2 — RUTAS GAMIFICADAS
// ═══════════════════════════════════════════════════════════════════════════════

class _FeriaRutasTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Colección especial
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [kFeriaDorado.withOpacity(0.2), kFeriaRojo.withOpacity(0.1)]),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kFeriaDorado.withOpacity(0.4))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Text('🏆', style: TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('COLECCIÓN FERIA 2026','FESTIVAL 2026 COLLECTION'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900,
                    color: kFeriaDorado, letterSpacing: 1)),
                Text(t('Completa las 2 rutas y gana la insignia especial','Complete both routes and earn the special badge'),
                  style: TextStyle(fontSize: 11, color: RDSColor.textMuted)),
              ])),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              _ColeccionDot('🌹', true),
              _ColeccionLine(),
              _ColeccionDot('🌿', false),
              _ColeccionLine(),
              _ColeccionDot('🏆', false),
            ]),
            const SizedBox(height: 8),
            Text(t('Feria Clásica → Silletera → Insignia Colección','Classic Feria → Silletera → Collection Badge'),
              style: TextStyle(fontSize: 10, color: RDSColor.textMuted)),
          ])),
        // Rutas
        ...kFeriaRutas.map((r) => _FeriaRutaCard(ruta: r)),
      ]);
  }
}

class _ColeccionDot extends StatelessWidget {
  final String emoji; final bool completa;
  const _ColeccionDot(this.emoji, this.completa);
  @override
  Widget build(BuildContext context) => Container(
    width: 32, height: 32,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: completa ? kFeriaDorado.withOpacity(0.3) : RDSColor.card,
      border: Border.all(color: completa ? kFeriaDorado : RDSColor.textMuted.withOpacity(0.3))),
    child: Center(child: Text(emoji, style: const TextStyle(fontSize: 14))));
}

class _ColeccionLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(height: 1, color: RDSColor.textMuted.withOpacity(0.2)));
}

class _FeriaRutaCard extends StatelessWidget {
  final Map<String, dynamic> ruta;
  const _FeriaRutaCard({required this.ruta});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // Buscar la ruta completa: primero en kFeriaRutasCompletas (siempre disponible),
        // luego en RutasService si está cargado
        const idToNombre = {
          'feria_clasica':    'FERIA CLÁSICA',
        };
        final nombreBuscado = idToNombre[ruta['id']?.toString() ?? ''] ?? ruta['nombre']?.toString() ?? '';
        // Buscar primero en kFeriaRutasCompletas (disponible sin esperar carga async)
        final rutaLocal = kFeriaRutasCompletas.firstWhere(
          (r) => r['nombre']?.toString() == nombreBuscado,
          orElse: () => <String, dynamic>{});
        // Si está en kFeriaRutasCompletas y tiene sitiosList → usar esa
        final localSitios = (rutaLocal['sitiosList'] as List?) ?? parseSitiosDetalle(rutaLocal['sitiosDetalle']);
        if (rutaLocal.isNotEmpty && localSitios?.isNotEmpty == true) {
          RuteroNav.push(context, RouteDetailScreen(ruta: rutaLocal));
          return;
        }
        // Fallback a RutasService (puede tener versión enriquecida desde Firestore)
        final rutaCompleta = RutasService().rutas.firstWhere(
          (r) => r['nombre']?.toString() == nombreBuscado,
          orElse: () => rutaLocal.isNotEmpty ? rutaLocal : ruta);
        final completaSitios = (rutaCompleta['sitiosList'] as List?) ?? parseSitiosDetalle(rutaCompleta['sitiosDetalle']);
        if (completaSitios?.isNotEmpty == true) {
          RuteroNav.push(context, RouteDetailScreen(ruta: rutaCompleta));
        } else {
          RuteroNav.push(context, FeriaRutaDetailScreen(rutaFeria: ruta));
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [kRutaColor(ruta['color1'], RDSColor.base), kRutaColor(ruta['color2'], const Color(0xFF050A04))]),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kRutaColor(ruta['acento'], RDSColor.gold).withOpacity(0.3))),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(ruta['emoji']?.toString() ?? '🗺️', style: const TextStyle(fontSize: 32)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t(ruta['nombre']?.toString() ?? '', ruta['nombreEN']?.toString() ?? ruta['nombre']?.toString() ?? ''),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900,
                    color: RDSColor.textPrimary, letterSpacing: 1)),
                Text(t(ruta['desc']?.toString() ?? ruta['descripcion']?.toString() ?? '', ruta['descEN']?.toString() ?? ruta['descripcionEN']?.toString() ?? ''),
                  style: const TextStyle(fontSize: 11, color: RDSColor.textMuted, height: 1.4)),
              ])),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              _RutaChip('${ruta['sitios'] ?? ''} sitios', kRutaColor(ruta['acento'], RDSColor.gold)),
              const SizedBox(width: 8),
              _RutaChip(ruta['tiempo']?.toString() ?? '', kRutaColor(ruta['acento'], RDSColor.gold)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: kRutaColor(ruta['acento'], RDSColor.gold).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: kRutaColor(ruta['acento'], RDSColor.gold).withOpacity(0.4))),
                child: Row(children: [
                  Text('${ruta['insigniaEmoji'] ?? ''} ${ruta['insignia'] ?? ''}',
                    style: const TextStyle(fontSize: 10, color: RDSColor.gold, fontWeight: FontWeight.w600)),
                ])),
            ]),
          ]))));
  }
}

class _RutaChip extends StatelessWidget {
  final String label; final Color color;
  const _RutaChip(this.label, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
    child: Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)));
}

// ═══════════════════════════════════════════════════════════════════════════════
//  TAB 3 — TABLADOS POR ZONA
// ═══════════════════════════════════════════════════════════════════════════════

// ═══════════════════════════════════════════════════════════════════════════════
//  TAB TABLADOS V2 — Por fecha → zona → barrio → info completa
// ═══════════════════════════════════════════════════════════════════════════════

class _FeriaTableadosV2 extends StatelessWidget {
  const _FeriaTableadosV2();

  static const _tablados = [
    // ── Viernes 31 julio
    {'fecha': 'Vie 31 jul', 'dia': 31, 'zona': '🏟️ Laureles Estadio',
     'nombre': 'C11 Laureles Estadio', 'lugar': 'Sector Obelisco · Av. Centenaria con Cra. 74',
     'hora': '7:00 pm', 'transporte': '🚇 Est. Suramericana (L.B) → 8 min',
     'lat': 6.257020, 'lng': -75.591759},
    // ── Sábado 1 agosto
    {'fecha': 'Sáb 1 ago', 'dia': 1, 'zona': '🌿 Corregimientos Oriente',
     'nombre': 'Corregimiento Santa Elena', 'lugar': 'Parque Principal de Santa Elena',
     'hora': '7:00 pm', 'transporte': '🚌 Bus desde Parque Berrío → 40 min',
     'lat': 6.210093, 'lng': -75.498444},
    {'fecha': 'Sáb 1 ago', 'dia': 1, 'zona': '🌇 Zona Sur',
     'nombre': 'C15 Guayabal', 'lugar': 'Cancha San Rafael, Guayabal',
     'hora': '7:00 pm', 'transporte': '🚇 Est. Industriales (L.A) → buseta 10 min',
     'lat': 6.2017, 'lng': -75.5940},
    {'fecha': 'Sáb 1 ago', 'dia': 1, 'zona': '🌄 Zona Occidente',
     'nombre': 'C13 San Javier', 'lugar': 'Cancha El Salado, San Javier',
     'hora': '7:00 pm', 'transporte': '🚇 Est. San Javier (L.B) → 10 min a pie',
     'lat': 6.253490, 'lng': -75.624122},
    // ── Domingo 2 agosto
    {'fecha': 'Dom 2 ago', 'dia': 2, 'zona': '🏔️ Zona Norte',
     'nombre': 'C4 Aranjuez', 'lugar': 'Cancha La Brasilia, Aranjuez',
     'hora': '7:00 pm', 'transporte': '🚇 Est. Caribe (L.A) → buseta Aranjuez',
     'lat': 6.285419, 'lng': -75.555903},
    {'fecha': 'Dom 2 ago', 'dia': 2, 'zona': '🌄 Corregimientos Occidente',
     'nombre': 'Corregimiento Altavista', 'lugar': 'Parque Principal de Altavista',
     'hora': '7:00 pm', 'transporte': '🚌 Bus desde el Centro → 30 min',
     'lat': 6.2050, 'lng': -75.6170},
    {'fecha': 'Dom 2 ago', 'dia': 2, 'zona': '🏔️ Corregimientos Occidente',
     'nombre': 'Corregimiento San Sebastián de Palmitas', 'lugar': 'Parque Principal de Palmitas',
     'hora': '7:00 pm', 'transporte': '🚌 Bus desde San Javier → 45 min',
     'lat': 6.3168, 'lng': -75.6622},
    // ── Lunes 3 agosto
    {'fecha': 'Lun 3 ago', 'dia': 3, 'zona': '🌄 Zona Occidente',
     'nombre': 'C12 La América', 'lugar': 'Parque La Floresta, La América',
     'hora': '7:00 pm', 'transporte': '🚇 Est. Santa Lucía (L.B) → 10 min',
     'lat': 6.255825, 'lng': -75.601519},
    {'fecha': 'Lun 3 ago', 'dia': 3, 'zona': '🏔️ Zona Norte',
     'nombre': 'C1 Popular', 'lugar': 'Cancha Granizal, Popular',
     'hora': '7:00 pm', 'transporte': '🚇 Est. Acevedo → Metro Cable J → 15 min',
     'lat': 6.291166, 'lng': -75.543920},
    // ── Martes 4 agosto
    {'fecha': 'Mar 4 ago', 'dia': 4, 'zona': '🏔️ Zona Norte',
     'nombre': 'C3 Manrique', 'lugar': 'Cancha El Jardín, Manrique',
     'hora': '7:00 pm', 'transporte': '🚇 Est. Acevedo → 15 min',
     'lat': 6.276973, 'lng': -75.545300},
    {'fecha': 'Mar 4 ago', 'dia': 4, 'zona': '🏔️ Zona Norte',
     'nombre': 'C6 Doce de Octubre', 'lugar': 'Cancha La Tinajita',
     'hora': '7:00 pm', 'transporte': '🚇 Est. Tricentenario (L.B) → 15 min',
     'lat': 6.305823, 'lng': -75.572004},
    // ── Miércoles 5 agosto
    {'fecha': 'Mié 5 ago', 'dia': 5, 'zona': '🏙️ Zona Centro-Oriente',
     'nombre': 'C9 Buenos Aires', 'lugar': 'Parque La Milagrosa',
     'hora': '7:00 pm', 'transporte': '🚌 Bus desde el Centro → 15 min',
     'lat': 6.235695, 'lng': -75.554299},
    {'fecha': 'Mié 5 ago', 'dia': 5, 'zona': '🌇 Zona Sur',
     'nombre': 'C14 El Poblado', 'lugar': 'Parque de El Poblado',
     'hora': '7:00 pm', 'transporte': '🚇 Est. El Poblado (L.A) → 5 min',
     'lat': 6.210551, 'lng': -75.570433},
    // ── Jueves 6 agosto
    {'fecha': 'Jue 6 ago', 'dia': 6, 'zona': '🌄 Zona Occidente',
     'nombre': 'C16 Belén', 'lugar': 'Carrera 70, Aeroparque Juan Pablo II',
     'hora': '7:00 pm', 'transporte': '🚇 Est. Estadio → bus Belén 15 min',
     'lat': 6.222287, 'lng': -75.592441},
    {'fecha': 'Jue 6 ago', 'dia': 6, 'zona': '🏛️ Zona Centro',
     'nombre': 'C10 La Candelaria', 'lugar': 'Parque de Boston',
     'hora': '7:00 pm', 'transporte': '🚇 Est. Prado (L.A) → 12 min',
     'lat': 6.24807, 'lng': -75.55762},
    // ── Viernes 7 agosto
    {'fecha': 'Vie 7 ago', 'dia': 7, 'zona': '🏔️ Zona Norte',
     'nombre': 'C5 Castilla', 'lugar': 'Feria de Ganado, Castilla',
     'hora': '7:00 pm', 'transporte': '🚇 Est. Tricentenario (L.B) → 15 min',
     'lat': 6.301272, 'lng': -75.563889},
    {'fecha': 'Vie 7 ago', 'dia': 7, 'zona': '🏙️ Zona Centro-Oriente',
     'nombre': 'C8 Villa Hermosa', 'lugar': 'Parque de Villa Hermosa',
     'hora': '7:00 pm', 'transporte': '🚌 Bus desde La Alpujarra → 20 min',
     'lat': 6.259027, 'lng': -75.551294},
    {'fecha': 'Vie 7 ago', 'dia': 7, 'zona': '🌄 Corregimientos Occidente',
     'nombre': 'Corregimiento San Cristóbal', 'lugar': 'Parque Principal de San Cristóbal',
     'hora': '7:00 pm', 'transporte': '🚇 Est. San Javier → bus 20 min',
     'lat': 6.277778, 'lng': -75.635208},
    // ── Sábado 8 agosto
    {'fecha': 'Sáb 8 ago', 'dia': 8, 'zona': '🌄 Zona Occidente',
     'nombre': 'C7 Robledo', 'lugar': 'Calle 73, sector universitario',
     'hora': '7:00 pm', 'transporte': '🚇 Est. Tricentenario (L.B) → 12 min',
     'lat': 6.273092, 'lng': -75.587614},
    {'fecha': 'Sáb 8 ago', 'dia': 8, 'zona': '🏔️ Zona Norte',
     'nombre': 'C2 Santa Cruz', 'lugar': 'Cancha La Frontera',
     'hora': '7:00 pm', 'transporte': '🚇 Est. Acevedo (L.A) → 15 min',
     'lat': 6.305387, 'lng': -75.554017},
    {'fecha': 'Sáb 8 ago', 'dia': 8, 'zona': '🌇 Corregimientos Sur',
     'nombre': 'Corregimiento San Antonio de Prado', 'lugar': 'Parque Principal de San Antonio de Prado',
     'hora': '7:00 pm', 'transporte': '🚌 Bus desde Itagüí → 20 min',
     'lat': 6.184931, 'lng': -75.656489},
  ];

  @override
  Widget build(BuildContext context) {
    // Agrupar por fecha
    final Map<String, List<Map<String, dynamic>>> porFecha = {};
    for (final t in _tablados) {
      final fecha = t['fecha']?.toString() ?? '';
      porFecha.putIfAbsent(fecha, () => []).add(t);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Header
        Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: RDSColor.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kFeriaDorado.withOpacity(0.3))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Text('🥁', style: TextStyle(fontSize: 28)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('21 TABLADOS · 16 COMUNAS', '21 STAGES · 16 COMMUNES'),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800,
                    color: kFeriaDorado, letterSpacing: 0.8)),
                Text(t('Un tablado diferente cada noche · 31 jul – 8 ago · Gratis',
                       'A different stage each night · Jul 31 – Aug 8 · Free'),
                  style: const TextStyle(fontSize: 11, color: RDSColor.textMuted)),
              ])),
            ]),
          ])),

        // Por fecha
        ...porFecha.entries.map((entry) {
          final fecha = entry.key;
          final tablados = entry.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header de fecha
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: kFeriaRojo.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: kFeriaRojo.withOpacity(0.4))),
                    child: Text(fecha,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                        color: kFeriaRojo, letterSpacing: 0.5))),
                  const SizedBox(width: 8),
                  Text('${tablados.length} ${tablados.length == 1 ? t("tablado","stage") : t("tablados","stages")}',
                    style: const TextStyle(fontSize: 11, color: RDSColor.textMuted)),
                ])),
              // Cards de tablados
              ...tablados.map((tab) => _TabladoCard(tablado: tab)),
              const SizedBox(height: 4),
            ]);
        }),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _TabladoCard extends StatelessWidget {
  final Map<String, dynamic> tablado;
  const _TabladoCard({required this.tablado});

  @override
  Widget build(BuildContext context) {
    final lat = (tablado['lat'] as num).toDouble();
    final lng = (tablado['lng'] as num).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: RDSColor.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: RDSColor.surface)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Emoji zona
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              color: kFeriaDorado.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10)),
            child: Center(child: Text('🪗', style: const TextStyle(fontSize: 20)))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tablado['nombre']?.toString() ?? '',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: RDSColor.textPrimary)),
            const SizedBox(height: 3),
            Text(tablado['zona']?.toString() ?? '',
              style: const TextStyle(fontSize: 11, color: kFeriaDorado, fontWeight: FontWeight.w600)),
            const SizedBox(height: 5),
            Row(children: [
              const Icon(Icons.location_on_outlined, size: 12, color: RDSColor.textMuted),
              const SizedBox(width: 3),
              Expanded(child: Text(tablado['lugar']?.toString() ?? '',
                style: const TextStyle(fontSize: 11, color: RDSColor.textMuted))),
            ]),
            const SizedBox(height: 2),
            Row(children: [
              const Icon(Icons.access_time, size: 12, color: RDSColor.textMuted),
              const SizedBox(width: 3),
              Text('${tablado['hora'] ?? ''} · ${t('Gratuito', 'Free')}',
                style: const TextStyle(fontSize: 11, color: RDSColor.textMuted)),
            ]),
            const SizedBox(height: 2),
            Row(children: [
              const Icon(Icons.directions_transit, size: 12, color: RDSColor.textMuted),
              const SizedBox(width: 3),
              Expanded(child: Text(tablado['transporte']?.toString() ?? '',
                style: const TextStyle(fontSize: 11, color: RDSColor.textMuted))),
            ]),
          ])),
          // Botón GPS
          GestureDetector(
            onTap: () => _abrirMapa(lat, lng, tablado['nombre']?.toString() ?? ''),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: kFeriaDorado.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kFeriaDorado.withOpacity(0.4))),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.navigation_outlined, size: 18, color: kFeriaDorado),
                const SizedBox(height: 2),
                Text(t('Ir','Go'),
                  style: const TextStyle(fontSize: 9, color: kFeriaDorado, fontWeight: FontWeight.w700)),
              ]))),
        ])));
  }

  void _abrirMapa(double lat, double lng, String nombre) {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=transit');
    launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _FeriaTableadosTab extends StatefulWidget {
  @override
  State<_FeriaTableadosTab> createState() => _FeriaTableadosTabState();
}

class _FeriaTableadosTabState extends State<_FeriaTableadosTab> {
  int _zonaSeleccionada = -1;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Intro
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: RDSColor.card, borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RDSColor.green.withOpacity(0.2))),
          child: Text(
            t('21 tablados musicales · GRATIS · Toda la feria. Esponsorados por Aguardiente Antioqueño y Pilsen · Una validación por zona',
              '21 free music stages · Throughout the festival. Sponsored by Aguardiente Antioqueño & Pilsen · One validation per zone'),
            style: TextStyle(fontSize: 12, color: RDSColor.textMuted, height: 1.5))),
        // Zonas
        ...kFeriaZonasTablero.asMap().entries.map((entry) {
          final i = entry.key;
          final zona = entry.value;
          final sel = i == _zonaSeleccionada;
          return GestureDetector(
            onTap: () => setState(() => _zonaSeleccionada = sel ? -1 : i),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: sel ? (zona['color'] as Color) : RDSColor.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: sel ? RDSColor.green.withOpacity(0.5) : RDSColor.textMuted.withOpacity(0.1))),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Text(zona['emoji']?.toString() ?? '', style: const TextStyle(fontSize: 24)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(zona['zona']?.toString() ?? '',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: RDSColor.textPrimary)),
                      Text('${(zona['tablados'] as List).length}' + t(' tablados · Gratis · Toda la feria',' stages · Free · All festival'),
                        style: const TextStyle(fontSize: 11, color: RDSColor.textMuted)),
                    ])),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: RDSColor.green.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6)),
                      child: const Text('GPS', style: TextStyle(fontSize: 10, color: RDSColor.green, fontWeight: FontWeight.w700))),
                    const SizedBox(width: 8),
                    Text(sel ? '▲' : '▼', style: const TextStyle(color: RDSColor.textMuted, fontSize: 12)),
                  ])),
                if (sel) ...[
                  const Divider(height: 1, color: Colors.white10),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...(zona['tablados'] as List).map<Widget>((tablado) {
                          final nombre = tablado['nombre']?.toString() ?? tablado.toString();
                          final barrio = tablado is Map ? tablado['barrio']?.toString() ?? '' : '';
                          final lugar = tablado is Map ? tablado['lugar']?.toString() ?? '' : '';
                          final lat = tablado is Map ? (tablado['lat'] as double?) : null;
                          final lng = tablado is Map ? (tablado['lng'] as double?) : null;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white.withOpacity(0.06))),
                            child: Row(children: [
                              const Text('🎶', style: TextStyle(fontSize: 18)),
                              const SizedBox(width: 10),
                              Expanded(child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(nombre,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: RDSColor.textPrimary)),
                                  if (barrio.isNotEmpty)
                                    Text(barrio,
                                      style: const TextStyle(fontSize: 10, color: RDSColor.green)),
                                  if (lugar.isNotEmpty)
                                    Text(lugar,
                                      style: const TextStyle(fontSize: 10, color: RDSColor.textMuted)),
                                ])),
                              if (lat != null && lng != null)
                                GestureDetector(
                                  onTap: () {
                                    final url = 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=transit';
                                    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: RDSColor.green.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: RDSColor.green.withOpacity(0.3))),
                                    child: const Text('📍', style: TextStyle(fontSize: 14)))),
                            ]));
                        }).toList(),
                        const SizedBox(height: 8),
                        if (zona['transporte'] != null)
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: RDSColor.card,
                              borderRadius: BorderRadius.circular(8)),
                            child: Row(children: [
                              const Text('🚇', style: TextStyle(fontSize: 14)),
                              const SizedBox(width: 8),
                              Expanded(child: Text(zona['transporte']?.toString() ?? '',
                                style: const TextStyle(fontSize: 11, color: RDSColor.textMuted))),
                            ])),
                      ])),
                ],
              ])));
        }),
      ]);
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  TAB 4 — GUÍA PRÁCTICA
// ═══════════════════════════════════════════════════════════════════════════════

class _FeriaGuiaTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final secciones = [
      {
        'titulo': t('🚇 Movilidad y transporte','🚇 Transport & Getting Around'),
        'items': [
          t('Usa el Metro — es la mejor opción durante la feria. El tráfico vehicular es caótico.',
            'Use the Metro — it is the best option during the festival. Road traffic is chaotic.'),
          t('Para el Desfile de Silleteros (9 ago): llega 2 horas antes al punto de inicio en Av. Regional.',
            'For the Silleteros Parade (Aug 9): arrive 2 hours early at the starting point on Av. Regional.'),
          t('Para Finca Silletera en Santa Elena: taxi o buseta ~30 min · \$15.000 COP.',
            'For Silletera Farm in Santa Elena: taxi or minibus ~30 min · \$15,000 COP.'),
          t('Para el Super Concierto (8 ago): evita carro. Metro hasta El Poblado + caminata.',
            'For the Super Concert (Aug 8): avoid driving. Metro to El Poblado + walk.'),
          t('Desfile Autos Clásicos (6 ago): inicia en UPB · Metro Laureles.',
            'Classic Cars Parade (Aug 6): starts at UPB · Metro Laureles.'),
        ]
      },
      {
        'titulo': t('🌹 Plazas de Flores — itinerantes','🌹 Flower Squares — itinerant'),
        'items': [
          t('Parques del Río · 4:00 pm · todos los días de feria.',
            'Parques del Río · 4:00 pm · every day of the festival.'),
          t('Ciudad del Río / MAMM · Miércoles 5 ago.',
            'Ciudad del Río / MAMM · Wednesday Aug 5.'),
          t('Juan Pablo II — Aeroparque · varios días.',
            'Juan Pablo II — Aeroparque · several days.'),
          t('Pueblito Paisa / Cerro Nutibara · consultar programación.',
            'Pueblito Paisa / Cerro Nutibara · check the schedule.'),
          t('Entrada gratuita a todas las plazas.',
            'Free admission to all flower squares.'),
        ]
      },
      {
        'titulo': t('💧 Lo que debes llevar','💧 What to bring'),
        'items': [
          t('Agua — estarás mucho tiempo al aire libre en el calor de agosto.',
            'Water — you will spend a lot of time outdoors in the August heat.'),
          t('Protector solar — los eventos son mayormente al aire libre.',
            'Sunscreen — most events are outdoors.'),
          t('Celular cargado — pero guárdalo en el bolsillo en multitudes del Desfile.',
            'Charged phone — but keep it in your pocket in the crowds during the Parade.'),
          t('Ropa cómoda para caminar — se recorren muchos km en la feria.',
            'Comfortable walking clothes — you will cover many km during the festival.'),
          t('Efectivo — algunos vendedores ambulantes no aceptan tarjeta.',
            'Cash — some street vendors do not accept cards.'),
        ]
      },
      {
        'titulo': t('📅 Eventos que no te puedes perder','📅 Must-see events'),
        'items': [
          t('🌹 Desfile de Silleteros · Dom 9 ago · 2 pm → EL evento de la feria.',
            '🌹 Silleteros Parade · Sun Aug 9 · 2 pm → THE event of the festival.'),
          t('🎸 Super Concierto · Sáb 8 ago · 7 pm · Estadio Atanasio.',
            '🎸 Super Concert · Sat Aug 8 · 7 pm · Atanasio Stadium.'),
          t('🎤 Final de la Trova · Vie 7 ago · 6 pm · Parque Gardel.',
            '🎤 Trova Festival Final · Fri Aug 7 · 6 pm · Parque Gardel.'),
          t('🚗 Desfile Autos Clásicos · Jue 6 ago · 10 am · UPB.',
            '🚗 Classic Cars Parade · Thu Aug 6 · 10 am · UPB.'),
          t('🚌 Desfile Chivas y Flores · Vie 7 ago · 2 pm · Parque Guayaquil.',
            '🚌 Chivas & Flowers Parade · Fri Aug 7 · 2 pm · Parque Guayaquil.'),
        ]
      },
      {
        'titulo': t('🌿 Experiencia silletera (única)','🌿 Silletera experience (unique)'),
        'items': [
          t('Las fincas silleteras en Santa Elena abren desde el 19 julio.',
            'The silletera farms in Santa Elena open from July 19.'),
          t('COSSE, El Pensamiento y El Cartucho son las más visitadas.',
            'COSSE, El Pensamiento and El Cartucho are the most visited farms.'),
          t('Combínala con la Ciclada Silletera en Parque Arví.',
            'Combine it with the Silletera Bike Ride at Parque Arví.'),
          t('Es una experiencia que NO encontrarás en ninguna otra app de turismo.',
            'This is an experience you will NOT find in any other tourism app.'),
          t('Solo para quienes quieren ir más allá del turismo convencional.',
            'Only for those who want to go beyond conventional tourism.'),
        ]
      },
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: secciones.map((s) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: RDSColor.card, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.05))),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t(s['titulo']?.toString() ?? '', s['tituloEN']?.toString() ?? s['titulo']?.toString() ?? ''),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: RDSColor.textPrimary)),
            const SizedBox(height: 10),
            ...(s['items'] as List<String>).map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(width: 5, height: 5, margin: const EdgeInsets.only(top: 6, right: 8),
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: kFeriaRojo)),
                Expanded(child: Text(item,
                  style: const TextStyle(fontSize: 12, color: RDSColor.textMuted, height: 1.5))),
              ]))).toList(),
          ])),
        )).toList());
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  PANTALLA DETALLE DE RUTA FERIA
// ═══════════════════════════════════════════════════════════════════════════════

class FeriaRutaDetailScreen extends StatelessWidget {
  final Map<String, dynamic> rutaFeria;
  const FeriaRutaDetailScreen({super.key, required this.rutaFeria});

  // Mapeo de id de ruta Feria → nombre en kRutasData
  static const Map<String, String> _idToNombre = {
    'feria_clasica':    'FERIA CLÁSICA',
  };

  @override
  Widget build(BuildContext context) {
    // Buscar la ruta correcta en kRutasData según el id
    final nombreBuscado = _idToNombre[rutaFeria['id']?.toString() ?? ''] ?? rutaFeria['nombre']?.toString() ?? '';
    final rutaCompleta = RutasService().rutas.firstWhere(
      (r) => r['nombre'] == nombreBuscado,
      orElse: () => rutaFeria);

    return Scaffold(
      backgroundColor: RDSColor.base,
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 200,
          backgroundColor: rutaFeria['color1'] as Color,
          leading: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.black38, shape: BoxShape.circle),
              child: const Icon(Icons.arrow_back, color: Colors.white))),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [rutaFeria['color1'] as Color, rutaFeria['color2'] as Color])),
              child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const SizedBox(height: 40),
                Text(rutaFeria['emoji']?.toString() ?? '', style: const TextStyle(fontSize: 48)),
                const SizedBox(height: 8),
                Text(t(rutaFeria['nombre']?.toString() ?? '', rutaFeria['nombreEN']?.toString() ?? ''),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900,
                    color: RDSColor.textPrimary, letterSpacing: 2)),
              ])))),
        ),
        SliverList(delegate: SliverChildListDelegate([
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Descripción
              Text(t(
                rutaFeria['desc']?.toString() ?? rutaFeria['descripcion']?.toString() ?? '',
                rutaFeria['descEN']?.toString() ?? rutaFeria['descripcionEN']?.toString() ?? ''),
                style: const TextStyle(fontSize: 14, color: RDSColor.textMuted, height: 1.6)),
              const SizedBox(height: 20),
              // Validación por fecha
              _FechaValidacionInfo(rutaId: rutaFeria['id']?.toString() ?? ''),
              const SizedBox(height: 20),
              // Botón iniciar
              GestureDetector(
                onTap: () {
                  // Navegar a RouteDetailScreen con la ruta completa
                  if (rutaCompleta.containsKey('sitiosList')) {
                    RuteroNav.push(context, RouteDetailScreen(ruta: rutaCompleta));
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: kRutaColor(rutaFeria['acento'], RDSColor.gold).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kRutaColor(rutaFeria['acento'], RDSColor.gold).withOpacity(0.5))),
                  child: Center(child: Text(
                    t('Iniciar ruta · ${rutaFeria['sitios']} sitios', 'Start route · ${rutaFeria['sitios']} sites'),
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800,
                      color: rutaFeria['acento'] as Color, letterSpacing: 1))))),
            ])),
        ])),
      ]));
  }
}

class _FechaValidacionInfo extends StatelessWidget {
  final String rutaId;
  const _FechaValidacionInfo({required this.rutaId});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> eventos;
    switch (rutaId) {
      case 'feria_clasica':
        eventos = [
          {'emoji': '🌹', 'titulo': 'Desfile de Silleteros', 'fecha': '9 ago · 2 pm', 'fechaData': kFeriaDesfile},
          {'emoji': '🎸', 'titulo': 'Super Concierto', 'fecha': '8 ago · 7 pm', 'fechaData': kFeriaConcierto},
          {'emoji': '🎤', 'titulo': 'Final de la Trova', 'fecha': '7 ago · 6 pm', 'fechaData': kFeriaTrova},
          {'emoji': '🚗', 'titulo': 'Autos Clásicos', 'fecha': '6 ago · 10 am', 'fechaData': kFeriaAutos},
          {'emoji': '🏔️', 'titulo': 'Parque Arví', 'fecha': 'Toda la feria', 'fechaData': null},
        ];
      default:
        return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: RDSColor.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kFeriaDorado.withOpacity(0.2))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('📅 VALIDACIÓN POR FECHA','📅 DATE VALIDATION'),
            style: TextStyle(fontSize: 10, color: kFeriaDorado,
              fontWeight: FontWeight.w700, letterSpacing: 1)),
          const SizedBox(height: 10),
          for (final e in eventos) ...[
            Builder(builder: (_) {
              final fechaData = e['fechaData'] as List<int>?;
              final esHoy2 = fechaData != null ? esDiaEvento(fechaData) : false;
              final diasFaltan = fechaData != null ? diasParaEvento(fechaData) : 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Text(e['emoji']?.toString() ?? '', style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t(e['titulo']?.toString() ?? '', e['tituloEN']?.toString() ?? e['titulo']?.toString() ?? ''),
                          style: const TextStyle(fontSize: 12,
                            fontWeight: FontWeight.w600, color: RDSColor.textPrimary)),
                        Text(e['fecha']?.toString() ?? '',
                          style: const TextStyle(fontSize: 10, color: RDSColor.textMuted)),
                      ])),
                  if (esHoy2)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: RDSColor.green.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6)),
                      child: Text(t('¡HOY!','TODAY!'),
                        style: TextStyle(fontSize: 9, color: RDSColor.green,
                          fontWeight: FontWeight.w800)))
                  else if (fechaData != null && diasFaltan > 0)
                    Text('en $diasFaltan días',
                      style: const TextStyle(fontSize: 10, color: RDSColor.textMuted)),
                ]));
            }),
          ],
          const Divider(color: Colors.white10, height: 16),
          Text(
            t('Los sitios de evento único solo se pueden validar en su día específico',
              'Single-event spots can only be validated on their specific day'),
            style: TextStyle(fontSize: 10, color: RDSColor.textMuted, height: 1.4)),
        ]));
  }
}


// ─────────────────────────────────────────────────────────────────────────────
//  PASAPORTES — Modelo, Servicio, Sección, Pantallas
//  GPS-first: toda validación requiere presencia física en el lugar.
//  Felo · Rutero MDE v1.0.16





// ─── Bloque Circuitos/Pasaportes extraído → lib/features/circuitos/circuitos_screen.dart ───
//  Clases públicas: PinQRScreen, PasaportesSection, PasaporteDetalleScreen, PasaporteParadaScreen
//  Clases internas al archivo: _CircuitoCardGrande, _BotonAccesoRapido, _CircuitoCardChico,
//    _PasaportesEmpty, _RankingPasaporteScreen, _MapaPasaporteScreen, _BannerSponsorCircuito,
//    _RedSocialIcono, _RedSocialBtn, _Top3RockerosPreview, _CardInfoCircuito,
//    _BarraProgresoRock, _HitoPin, _InfoFila, _PasBtnCheckIn, _LeyendaPin y más

// ─── Widgets auxiliares Sushi extraídos → features/sushi/sushi_arcade_screen.dart
//  Clases: _SushiSlider, _SushiVotoBadge, _SushiAdminParadaScreen

// ─── PAINTER FERIA ─────────────────────────────────────────────────────────────
class _FeriaPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = kFeriaRojo.withOpacity(0.04)..style = PaintingStyle.fill;
    // Pétalos decorativos
    for (double x = 0; x < size.width; x += 50) {
      for (double y = 0; y < size.height; y += 50) {
        canvas.drawCircle(Offset(x, y), 2, paint);
      }
    }
  }
  @override
  bool shouldRepaint(_) => false;
}

// ─────────────────────────────────────────
// ─────────────────────────────────────────
//  WIDGET VASO CERVEZA
// ─────────────────────────────────────────

/// CustomPainter que dibuja un vaso de cerveza llenándose según [progreso] (0.0 – 1.0).
class _VasoCervezaPainter extends CustomPainter {
  final double progreso;
  final Color colorCerveza;
  final Color colorEspuma;
  _VasoCervezaPainter({
    required this.progreso,
    this.colorCerveza = const Color(0xFFE8A020),
    this.colorEspuma = const Color(0xFFF5E6C0),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── Vaso: trapecio (más ancho arriba que abajo) ──
    final vasoPath = Path()
      ..moveTo(w * 0.12, h * 0.05)       // esquina sup-izq
      ..lineTo(w * 0.88, h * 0.05)       // esquina sup-der
      ..lineTo(w * 0.80, h * 0.95)       // esquina inf-der
      ..lineTo(w * 0.20, h * 0.95)       // esquina inf-izq
      ..close();

    // ── Clip al interior del vaso ──
    canvas.save();
    canvas.clipPath(vasoPath);

    // Fondo transparente del vaso
    canvas.drawPaint(Paint()..color = Colors.transparent);

    // Líquido (de abajo hacia arriba)
    final nivelLiquido = h * 0.95 - (h * 0.85 * progreso.clamp(0.0, 1.0));
    final liquidoRect = Rect.fromLTRB(0, nivelLiquido, w, h * 0.95);
    canvas.drawRect(
      liquidoRect,
      Paint()..color = colorCerveza.withOpacity(0.85),
    );

    // Efecto de brillo vertical en el líquido
    if (progreso > 0.05) {
      final brilloRect = Rect.fromLTRB(w * 0.14, nivelLiquido, w * 0.19, h * 0.95);
      canvas.drawRect(
        brilloRect,
        Paint()
          ..color = Colors.white.withOpacity(0.18)
          ..blendMode = BlendMode.overlay,
      );
    }

    // Espuma encima del líquido (solo si hay algo de progreso)
    if (progreso > 0.05) {
      final espumaH = h * 0.06;
      final espumaRect = Rect.fromLTRB(0, nivelLiquido - espumaH * 0.6, w, nivelLiquido + espumaH * 0.4);
      // Burbujas de espuma con path ondulado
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

    // ── Contorno del vaso ──
    final vasoStroke = Paint()
      ..color = Colors.white.withOpacity(0.55)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawPath(vasoPath, vasoStroke);

    // ── Reflejo izquierdo ──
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
  bool shouldRepaint(_VasoCervezaPainter old) => old.progreso != progreso;
}

/// Widget animado de vaso de cerveza para el pasaporte del circuito cerveza.
class _VasoCerveza extends StatefulWidget {
  final int visitadas;
  final int total;
  final Color colorAccent;

  const _VasoCerveza({
    required this.visitadas,
    required this.total,
    required this.colorAccent,
  });

  @override
  State<_VasoCerveza> createState() => _VasoCervezaState();
}

class _VasoCervezaState extends State<_VasoCerveza>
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
  void didUpdateWidget(_VasoCerveza old) {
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
    // Hitos de recompensa (cada ~25% aprox)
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
        // ── Título ──
        Row(children: [
          Text('🍺', style: const TextStyle(fontSize: 18)),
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
        // ── Vaso + hitos de recompensa ──
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          // Vaso animado
          AnimatedBuilder(
            animation: _anim,
            builder: (_, __) {
              final progresoAnimado = _anim.value * _progresoFinal;
              return SizedBox(
                width: 72,
                height: 110,
                child: CustomPaint(
                  painter: _VasoCervezaPainter(
                    progreso: progresoAnimado,
                    colorCerveza: widget.colorAccent,
                    colorEspuma: const Color(0xFFF5E6C0),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 16),
          // Hitos verticales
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
        // ── Mensaje motivador ──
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

//  PAINTERS
// ─────────────────────────────────────────

// Patrón de hojas estilizadas — identidad paisa
class _LeafPatternPainter extends CustomPainter {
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
//  _QRScannerScreen — Pantalla de escaneo QR para validación de museos
// ─────────────────────────────────────────────────────────────────────────────

class _QRScannerScreen extends StatefulWidget {
  final String nombreParada;
  final String paradaId;
  final String tipoCircuito;
  const _QRScannerScreen({
    required this.nombreParada,
    required this.paradaId,
    this.tipoCircuito = 'museo',
  });

  @override
  State<_QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<_QRScannerScreen> {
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
          // Scanner
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          // Overlay con ventana de escaneo
          CustomPaint(
            painter: _QROverlayPainter(),
            child: const SizedBox.expand(),
          ),
          // Instrucción inferior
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

// Painter del overlay con la ventana cuadrada de escaneo
class _QROverlayPainter extends CustomPainter {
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
    final radius = const Radius.circular(16);

    // Fondo oscuro con hueco
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawRect(Offset.zero & size, dimPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(window, radius), clearPaint);
    canvas.restore();

    // Borde dorado
    canvas.drawRRect(RRect.fromRectAndRadius(window, radius), borderPaint);

    // Esquinas decorativas
    const cornerLen = 24.0;
    final cp = Paint()
      ..color = RDSColor.gold
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Top-left
    canvas.drawLine(Offset(left, top + cornerLen), Offset(left, top), cp);
    canvas.drawLine(Offset(left, top), Offset(left + cornerLen, top), cp);
    // Top-right
    canvas.drawLine(Offset(left + windowSize - cornerLen, top),
        Offset(left + windowSize, top), cp);
    canvas.drawLine(Offset(left + windowSize, top),
        Offset(left + windowSize, top + cornerLen), cp);
    // Bottom-left
    canvas.drawLine(Offset(left, top + windowSize - cornerLen),
        Offset(left, top + windowSize), cp);
    canvas.drawLine(Offset(left, top + windowSize),
        Offset(left + cornerLen, top + windowSize), cp);
    // Bottom-right
    canvas.drawLine(Offset(left + windowSize - cornerLen, top + windowSize),
        Offset(left + windowSize, top + windowSize), cp);
    canvas.drawLine(Offset(left + windowSize, top + windowSize - cornerLen),
        Offset(left + windowSize, top + windowSize), cp);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
//  _TriviaMuseoScreen — Pantalla de trivia post check-in (1 intento)
// ─────────────────────────────────────────────────────────────────────────────

class _TriviaMuseoScreen extends StatefulWidget {
  final String circuitoId;
  final ParadaCircuito parada;

  const _TriviaMuseoScreen({
    required this.circuitoId,
    required this.parada,
  });

  @override
  State<_TriviaMuseoScreen> createState() => _TriviaMuseoScreenState();
}

class _TriviaMuseoScreenState extends State<_TriviaMuseoScreen> {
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

            // Header trivia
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

            // Pregunta
            Text(trivia.preguntaT,
              style: const TextStyle(
                color: RDSColor.textPrimary, fontSize: 17,
                fontWeight: FontWeight.w800, height: 1.4)),
            const SizedBox(height: 20),

            // Opciones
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

            // Explicación (aparece después de responder)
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

              // Botón continuar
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

