// ════════════════════════════════════════════════════════════════════════════
//  RUTERO PLANNER IA — Pantalla de itinerario personalizado
//  Extraído de main.dart — Fase 9 (5-dic-2026)
//
//  Clases:
//    • _PlannerBloque, _PlannerDia     — modelos de itinerario
//    • PlannerScreen                   — pantalla principal
//    • _DateSelector                   — selector de fechas
//    • _PlannerLoadingScreen           — pantalla de carga IA
//    • _PlannerResultScreen            — resultado del itinerario
//    • _PlannerChip, _ResumenStat      — widgets auxiliares
//    • _OpcionBtn, _PantallaEnviada    — widgets auxiliares
// ════════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants.dart';
import '../../core/navigation.dart';
import '../../design_system_rutero.dart';
import '../../features/hotels/hotels_screen.dart' show HotelPartnerService;
import '../../features/rutas/route_detail_screen.dart' show RouteDetailScreen;
import '../../services/pasaportes_service.dart';
import '../../services/rutas_service.dart';

// ── Widgets RDS locales (privados de main.dart, copiados para uso en Planner) ──

class _RDSButtonPrimary extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;
  const _RDSButtonPrimary({
    required this.label, required this.onTap,
    this.icon, this.isLoading = false, this.fullWidth = true,
  });
  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null && !isLoading;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        opacity: enabled ? 1.0 : 0.45, duration: RDSDuration.fast,
        child: Container(
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: RDSSpace.lg, vertical: RDSSpace.md),
          decoration: BoxDecoration(
            gradient: enabled ? const LinearGradient(colors: RDSColor.gradientPrimary) : null,
            color: enabled ? null : RDSColor.textMuted,
            borderRadius: RDSRadius.bMd,
            boxShadow: enabled ? RDSElevation.glow(color: RDSColor.green, opacity: 0.35) : null),
          child: isLoading
              ? const Center(child: SizedBox(width: 20, height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)))
              : Row(
                  mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[Icon(icon, size: 18, color: Colors.white), const SizedBox(width: RDSSpace.sm)],
                    Text(label, style: RDSType.headlineMd.copyWith(color: Colors.white, letterSpacing: 1.2)),
                  ]),
        ),
      ),
    );
  }
}

class _RDSButtonTertiary extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color? color;
  const _RDSButtonTertiary({required this.label, required this.onTap, this.color});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: RDSSpace.md, vertical: RDSSpace.sm),
      child: Text(label, style: RDSType.bodyMd.copyWith(
        color: color ?? RDSColor.textMuted,
        decoration: TextDecoration.underline,
        decorationColor: (color ?? RDSColor.textMuted).withOpacity(0.5)))));
}

class _RDSBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;
  final BoxBorder? border;
  final String? fontFamily;
  const _RDSBadge({
    required this.label, required this.color, required this.textColor,
    this.border, this.fontFamily,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: color, borderRadius: RDSRadius.bFull, border: border),
    child: Text(label, style: RDSType.labelSm.copyWith(
      color: textColor, fontFamily: fontFamily, letterSpacing: 1.5)));
}

// ═══════════════════════════════════════════════════════════════════════════
//  🗓️ RUTERO PLANNER IA
//  Itinerario personalizado generado por Claude según fechas, intereses y
//  presupuesto del viajero. Acceso gratuito durante el lanzamiento.
// ═══════════════════════════════════════════════════════════════════════════

// ── Modelo de itinerario ─────────────────────────────────────────────────
class _PlannerBloque {
  final String periodo;  // 'Mañana', 'Tarde', 'Noche'
  final String periodoEN;
  final String emoji;
  final String rutaNombre;
  final String descripcion;
  final String duracion;
  final String precio;
  final String transporte;
  const _PlannerBloque({
    required this.periodo, required this.periodoEN, required this.emoji,
    required this.rutaNombre, required this.descripcion,
    required this.duracion, required this.precio, required this.transporte,
  });
}

class _PlannerDia {
  final int numero;
  final String fecha;
  final List<_PlannerBloque> bloques;
  final bool esFeria;
  const _PlannerDia({
    required this.numero, required this.fecha,
    required this.bloques, this.esFeria = false,
  });
}

// ── Pantalla principal del Planner ────────────────────────────────────────
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});
  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  int _paso = 0;
  Map<String, dynamic>? _itinerarioPrevio;
  int _diasPrevio = 1;
  bool _cargandoPrevio = true;

  @override
  void initState() {
    super.initState();
    unawaited(RuteroAnalytics.pantallaVista('planner'));
    _cargarItinerarioPrevio();
  }

  Future<void> _cargarItinerarioPrevio() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString('planner_ultimo_itinerario');
      final dias = prefs.getInt('planner_ultimo_dias') ?? 1;
      if (json != null && mounted) {
        setState(() {
          _itinerarioPrevio = jsonDecode(json) as Map<String, dynamic>;
          _diasPrevio = dias;
        });
      }
    } catch (e) {
      debugPrint('Planner previo: $e');
    } finally {
      if (mounted) setState(() => _cargandoPrevio = false);
    }
  }

  Future<void> _guardarItinerario(Map<String, dynamic> data, int dias) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('planner_ultimo_itinerario', jsonEncode(data));
      await prefs.setInt('planner_ultimo_dias', dias);
    } catch (e) { debugPrint('Planner guardar: $e'); }
  }

  Future<void> _borrarItinerarioPrevio() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('planner_ultimo_itinerario');
      await prefs.remove('planner_ultimo_dias');
      if (mounted) setState(() => _itinerarioPrevio = null);
    } catch (_) {}
  }

  // ── Estado del formulario ──────────────────────────────────────────
  // _paso: 0-3 = form, 4 = resumen

  // Paso 0 — Cuándo y cuánto
  int _dias = 1;
  DateTime _llegada = DateTime.now();
  DateTime _salida  = DateTime.now().add(const Duration(days: 1));
  String _horaLlegada = 'Mañana';
  String _horaSalida  = 'No sé aún';

  // Paso 1 — Dónde y cómo te movés
  String _zonaHotel   = 'El Poblado';
  String _alojamiento = 'Hotel';
  String _transporte  = 'Mix';
  String _ritmo       = 'Moderado';

  // Paso 2 — Qué querés vivir
  final Set<String> _intereses = {};
  String _tipoExperiencia  = 'Turista clásico';
  String _horarioPreferido = 'Mañanero';

  // Paso 3 — Quién sos como viajero
  String _compania    = 'Solo';
  String _presupuesto = 'Medio';
  bool   _primeraVez  = true;
  String _descuento   = 'Ninguno';

  // ── Opciones ───────────────────────────────────────────────────────
  final List<String> _zonasHotel = ['El Poblado', 'Laureles', 'Centro', 'Otro'];

  final List<Map<String, String>> _interesesOpts = [
    {'emoji': '🏛️', 'label': 'Cultura',       'labelEN': 'Culture'},
    {'emoji': '🍽️', 'label': 'Gastronomía',   'labelEN': 'Food'},
    {'emoji': '🌿', 'label': 'Naturaleza',     'labelEN': 'Nature'},
    {'emoji': '🎨', 'label': 'Arte',           'labelEN': 'Art'},
    {'emoji': '🌙', 'label': 'Vida nocturna',  'labelEN': 'Nightlife'},
    {'emoji': '⚡', 'label': 'Aventura',       'labelEN': 'Adventure'},
    {'emoji': '📸', 'label': 'Fotografía',     'labelEN': 'Photography'},
    {'emoji': '🛍️', 'label': 'Compras',        'labelEN': 'Shopping'},
  ];

  // ── Helpers ────────────────────────────────────────────────────────
  bool get _esFeria {
    final inicio = DateTime(kFeriaAno, 7, 31);
    final fin    = DateTime(kFeriaAno, 8, 9, 23, 59);
    return _llegada.isAfter(inicio.subtract(const Duration(days: 1))) &&
           _llegada.isBefore(fin);
  }

  String _formatFecha(DateTime d) {
    final meses = kLang == 'en'
      ? ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec']
      : ['ene','feb','mar','abr','may','jun','jul','ago','sep','oct','nov','dic'];
    return '${d.day} ${meses[d.month - 1]}';
  }

  int get _totalPasos => 5;

  void _siguiente() {
    if (_paso == 2 && _intereses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t('Elige al menos un interés', 'Choose at least one interest')),
        backgroundColor: RDSColor.accent));
      return;
    }
    if (_paso < 4) setState(() => _paso++);
    else _generarItinerario();
  }

  void _anterior() {
    if (_paso > 0) setState(() => _paso--);
    else Navigator.pop(context);
  }

  // ── Generación ─────────────────────────────────────────────────────
  /// Traduce un valor del Planner de ES a EN para la pantalla de resumen
  String _plannerValorEN(String valorES) {
    const Map<String, String> _mapa = {
      // Hora llegada
      'Mañana': 'Morning', 'Tarde': 'Afternoon', 'Noche': 'Night',
      'No sé aún': 'Not sure yet',
      // Hora salida
      'Antes del mediodía': 'Before noon', 'Después del mediodía': 'After noon',
      'Noche (después de las 8pm)': 'Night (after 8pm)',
      // Ritmo
      'Relajado': 'Relaxed', 'Moderado': 'Moderate', 'Intenso': 'Intense',
      // Tipo experiencia
      'Turista clásico': 'Classic tourist', 'Aventurero': 'Adventurer',
      'Cultural': 'Cultural', 'Gastronómico': 'Gastronomic',
      'Nocturno': 'Nightlife', 'Familiar': 'Family', 'Naturaleza': 'Nature',
      'Mochilero': 'Backpacker', 'Fotógrafo': 'Photographer',
      // Horario preferido
      'Mañanero': 'Early bird', 'Vespertino': 'Afternoon person',
      'Nocturno/a': 'Night owl', 'Flexible': 'Flexible',
      // Compañía
      'Solo': 'Solo', 'Pareja': 'Couple', 'Amigos': 'Friends',
      'Familia': 'Family', 'Grupo': 'Group',
      // Presupuesto
      'Bajo': 'Low', 'Medio': 'Medium', 'Alto': 'High',
      // Transporte
      'Metro': 'Metro', 'A pie': 'Walking', 'Mix': 'Mix',
      'Taxi/Uber': 'Taxi/Uber', 'Bicicleta': 'Bicycle',
      // Descuento
      'Estudiante': 'Student', 'Adulto mayor': 'Senior',
      'Discapacidad': 'Disability', 'Ninguno': 'None',
      // Alojamiento
      'Hotel': 'Hotel', 'Hostal': 'Hostel', 'Airbnb': 'Airbnb',
      'Casa familiar': 'Family home', 'No tengo': 'None',
    };
    return _mapa[valorES] ?? valorES;
  }

  Future<void> _generarItinerario() async {
    Future.microtask(() async {
      try {
        final uid    = FirebaseAuth.instance.currentUser?.uid ?? 'anonimo';
        final nombre = FirebaseAuth.instance.currentUser?.displayName ?? 'Viajero';
        await FirebaseFirestore.instance.collection('planner_metricas').add({
          'uid': uid, 'nombre': nombre,
          'timestamp': FieldValue.serverTimestamp(),
          'dias': _dias,
          'llegada': _formatFecha(_llegada), 'salida': _formatFecha(_salida),
          'horaLlegada': _horaLlegada,       'horaSalida': _horaSalida,
          'zonaHotel': _zonaHotel,           'alojamiento': _alojamiento,
          'transporte': _transporte,          'ritmo': _ritmo,
          'intereses': _intereses.toList(),
          'tipoExperiencia': _tipoExperiencia,
          'horarioPreferido': _horarioPreferido,
          'compania': _compania,              'presupuesto': _presupuesto,
          'primeraVez': _primeraVez,          'descuento': _descuento,
          'idioma': kLang,                    'esFeria': _esFeria,
        });
      } catch (_) {}
    });

    final rutasDisponibles = RutasService().rutas
      .where((r) => r['activa'] != false && r['pausada'] != true)
      .map((r) {
        final presupuesto = r['presupuesto'] != null ? ', presupuesto:${r['presupuesto']}' : '';
        final familiar = r['familiar'] == true ? ', familiar:sí' : '';
        final tipo = r['tipoExperiencia'] != null ? ', tipo:${r['tipoExperiencia']}' : '';
        return '- ${r['nombre']}: ${r['subtitulo'] ?? ''} (${r['tiempo'] ?? ''}, ${r['zona'] ?? ''}$presupuesto$familiar$tipo)';
      })
      .take(30).join('\n');

    // ── Bares y restaurantes de circuitos activos ─────────────────────────
    String lugaresCircuitosStr = '';
    try {
      final circuitos = await PasaportesService.obtenerPorCiudad('Medellín');
      final activos = circuitos.where((c) => c.esActivo && !c.esProspecto).toList();
      if (activos.isNotEmpty) {
        final buffer = StringBuffer();
        for (final c in activos) {
          if (c.paradas.isEmpty) continue;
          final tipoLabel = c.tipo == 'musico' ? 'bar/rock' : c.tipo == 'gastronomico' ? 'restaurante' : 'lugar';
          buffer.writeln('Circuito ${c.nombre} (${c.tipo}):');
          for (final p in c.paradas) {
            final barrio = p.barrio.isNotEmpty ? ', ${p.barrio}' : '';
            final horario = p.horario.isNotEmpty ? ', horario:${p.horario}' : '';
            buffer.writeln('  - ${p.nombre} ($tipoLabel$barrio$horario)');
          }
        }
        lugaresCircuitosStr = buffer.toString().trim();
      }
    } catch (_) {}

    final circuitosPromptES = lugaresCircuitosStr.isNotEmpty
      ? '\n\nLugares reales de circuitos activos en Medellín (bares, restaurantes — puedes incluirlos como actividades de noche o gastronomía):\n$lugaresCircuitosStr'
      : '';
    final circuitosPromptEN = lugaresCircuitosStr.isNotEmpty
      ? '\n\nReal venues from active circuits in Medellín (bars, restaurants — include them as nightlife or gastronomy activities):\n$lugaresCircuitosStr'
      : '';

    // ── Contexto del usuario: rutas completadas, circuitos en curso, zona preferida ──
    String _contextoUsuarioES = '';
    String _contextoUsuarioEN = '';
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        // 1. Rutas ya completadas por el usuario
        final snapCompletadas = await FirebaseFirestore.instance
            .collection('usuarios').doc(uid)
            .collection('rutasCompletadas').get();
        final nombresCompletadas = snapCompletadas.docs.map((d) => d.id).toList();

        // 2. Circuitos activos con su progreso real
        final bufferCircuitosUsuario = StringBuffer();
        try {
          final todosCircuitos = await PasaportesService.obtenerPorCiudad('Medellín');
          for (final c in todosCircuitos) {
            final progreso = await PasaportesService.progresoCircuito(uid, c.id);
            if (progreso.isEmpty) continue; // nunca inició este circuito
            final visitadas = progreso.length;
            final total     = c.paradasParaPremio > 0 ? c.paradasParaPremio
                            : c.paradasTotal     > 0 ? c.paradasTotal
                            : c.paradas.length;
            bufferCircuitosUsuario.writeln('- ${c.nombre}: $visitadas/$total paradas visitadas');
          }
        } catch (_) {}
        final circuitosEnCurso = bufferCircuitosUsuario.toString().trim();

        // 3. Zona preferida: inferida del último planner guardado en Firestore
        String zonaFavorita = '';
        try {
          final snapPlanner = await FirebaseFirestore.instance
              .collection('planner_metricas')
              .where('uid', isEqualTo: uid)
              .orderBy('timestamp', descending: true)
              .limit(1).get();
          if (snapPlanner.docs.isNotEmpty) {
            zonaFavorita = snapPlanner.docs.first.data()['zonaHotel']?.toString() ?? '';
          }
        } catch (_) {}

        // Construir contexto ES
        final bufES = StringBuffer();
        if (nombresCompletadas.isNotEmpty) {
          bufES.writeln('\n\n--- Contexto del usuario (usuario registrado con historial) ---');
          bufES.writeln('Rutas que el usuario YA COMPLETÓ (NO repetir en el itinerario; ofrecer alternativas similares si coincide su interés):');
          for (final n in nombresCompletadas) bufES.writeln('  ✓ $n');
        }
        if (circuitosEnCurso.isNotEmpty) {
          if (bufES.isEmpty) bufES.writeln('\n\n--- Contexto del usuario ---');
          bufES.writeln('Circuitos que el usuario tiene EN CURSO (considerar recomendarlos para completar si coincide con sus intereses):');
          bufES.write(circuitosEnCurso.split('\n').map((l) => '  $l').join('\n'));
        }
        if (zonaFavorita.isNotEmpty) {
          if (bufES.isEmpty) bufES.writeln('\n\n--- Contexto del usuario ---');
          bufES.writeln('Zona donde el usuario suele alojarse: $zonaFavorita (usar como orientación geográfica si no especificó otra).');
        }
        _contextoUsuarioES = bufES.toString().trimRight();

        // Construir contexto EN
        final bufEN = StringBuffer();
        if (nombresCompletadas.isNotEmpty) {
          bufEN.writeln('\n\n--- User context (registered user with history) ---');
          bufEN.writeln('Routes the user has ALREADY COMPLETED (do NOT repeat; offer similar alternatives if interest overlaps):');
          for (final n in nombresCompletadas) bufEN.writeln('  ✓ $n');
        }
        if (circuitosEnCurso.isNotEmpty) {
          if (bufEN.isEmpty) bufEN.writeln('\n\n--- User context ---');
          bufEN.writeln('Circuits IN PROGRESS (consider recommending to complete if interests match):');
          bufEN.write(circuitosEnCurso.split('\n').map((l) => '  $l').join('\n'));
        }
        if (zonaFavorita.isNotEmpty) {
          if (bufEN.isEmpty) bufEN.writeln('\n\n--- User context ---');
          bufEN.writeln('Preferred area: $zonaFavorita (use as geographic reference if none specified).');
        }
        _contextoUsuarioEN = bufEN.toString().trimRight();
      }
    } catch (_) {} // Si falla, el planner sigue funcionando sin contexto

    final interesesStr   = _intereses.join(', ');
    final feriaStr       = _esFeria ? '\n- Las fechas coinciden con la Feria de las Flores 2026 (31 jul – 9 ago). Incluir eventos de Feria relevantes.' : '';
    // Hotel partner — priorizar rutas del hotel en ValentINA
    final hotelPartner = await HotelPartnerService.getHotelActivo();
    final hotelStr = hotelPartner != null
      ? '\n- El turista se hospeda en ${hotelPartner.nombre} (zona ${hotelPartner.zona}). Priorizar rutas cercanas a su zona: ${hotelPartner.rutasDestacadas.join(", ")}.'
      : '';

    final familiarStr    = _compania == 'Familia'
      ? '\n- VIAJA CON FAMILIA Y NIÑOS: priorizar rutas marcadas como familiares. Evitar vida nocturna, bares y actividades largas. Incluir pausas cada 2 horas. Máx 2-3 sitios por bloque. Preferir Metrocable & Arví, Fincas, Parques, Transformación Urbana, Guatapé, Santa Fe de Antioquia, museos interactivos.'
      : '';
    final descuentoStr   = _descuento != 'Ninguno' ? '\n- Descuento aplicable: $_descuento.' : '';
    final horarioStr     = '\n- Horario preferido: $_horarioPreferido.';
    final ritmoStr       = '\n- Ritmo: $_ritmo. ${_ritmo == 'Relajado' ? 'Máx 2 actividades/día.' : _ritmo == 'Intenso' ? 'Aprovechar cada franja.' : 'Balance actividad-pausa.'}';
    final transporteStr  = '\n- Transporte preferido: $_transporte.';
    final experienciaStr = '\n- Tipo de experiencia: $_tipoExperiencia.';

    final promptES = '''
Sos ValentINA, la IA de turismo de Medellín, Colombia.
Crea un itinerario personalizado de $_dias día(s) para un viajero con estos datos:
- Llegada: ${_formatFecha(_llegada)}, Salida: ${_formatFecha(_salida)}, Hora llegada: $_horaLlegada, Hora salida último día: $_horaSalida
- Zona alojamiento: $_zonaHotel, Tipo: $_alojamiento
- Intereses: $interesesStr
- Viaja: $_compania
- Presupuesto: $_presupuesto (${_presupuesto == 'Bajo' ? r'$40K-120K COP/día' : _presupuesto == 'Medio' ? r'$120K-320K COP/día' : r'+$320K COP/día'}). Seleccionar rutas cuyo campo "presupuesto" coincida con este nivel. Presupuesto Bajo: rutas gratuitas o económicas. Medio: restaurantes y actividades pagadas. Alto: experiencias premium.
- Primera vez en Medellín: ${_primeraVez ? 'SÍ' : 'NO'}$hotelStr$feriaStr$familiarStr$descuentoStr$horarioStr$ritmoStr$transporteStr$experienciaStr
${_horaSalida != 'No sé aún' ? '- Hora salida último día: $_horaSalida. Ajustá actividades para llegar a tiempo.' : ''}
${_primeraVez ? '\nIMPORTANTE: incluir íconos de Medellín mapeados a rutas Rutero: Provenza=HUELLAS VIVAS DE EL POBLADO, Pueblito Paisa=DEL ORIGEN PAISA A LA MEDELLIN MODERNA, Escaleras=RUTA TRANSFORMACION URBANA, Botero=DEL ORIGEN PAISA A LA MEDELLIN MODERNA. Si 2+ días incluir RUTA GUATAPE.' : ''}

Rutas disponibles:
$rutasDisponibles$circuitosPromptES$_contextoUsuarioES

Respondé SOLO con JSON válido (sin markdown):
{"saludo":"...","saludoEN":"...","dias":[{"numero":1,"fecha":"...","esFeria":false,"bloques":[{"periodo":"Mañana","periodoEN":"Morning","emoji":"🌅","rutaNombre":"NOMBRE EXACTO","descripcion":"...","descripcionEN":"...","duracion":"2-3 horas","precio":"Gratis","transporte":"Metro L.A → Est. Acevedo"}]}],"resumen":{"rutas":3,"horasTotales":"6-8 horas","costoEstimado":"~40.000 COP","puntosPosibles":350,"insignias":["Explorador Urbano"]},"tip":"...","tipEN":"..."}
''';

    final promptEN = '''
You are BenjamINT, the tourism AI for Medellín, Colombia.
Create a personalized ${_dias}-day itinerary for a traveler:
- Arrival: ${_formatFecha(_llegada)}, Departure: ${_formatFecha(_salida)}, Arrival time: $_horaLlegada, Departure time last day: $_horaSalida
- Accommodation zone: $_zonaHotel, Type: $_alojamiento
- Interests: $interesesStr
- Traveling: $_compania
- Budget: $_presupuesto (${_presupuesto == 'Bajo' ? r'USD 10-30/day' : _presupuesto == 'Medio' ? r'USD 30-80/day' : r'over USD 80/day'}). Select routes whose "presupuesto" field matches this level. Low: free or budget routes. Medium: paid restaurants and activities. High: premium experiences.
- First time in Medellín: ${_primeraVez ? 'YES' : 'NO'}$hotelStr$feriaStr$familiarStr$descuentoStr$horarioStr$ritmoStr$transporteStr$experienciaStr
${_horaSalida != 'No sé aún' ? '- Departure time last day: $_horaSalida. Adjust activities accordingly.' : ''}
${_primeraVez ? '\nIMPORTANT: include Medellín icons mapped to routes: Provenza=HUELLAS VIVAS DE EL POBLADO, Pueblito Paisa=DEL ORIGEN PAISA A LA MEDELLIN MODERNA, Comuna 13=RUTA TRANSFORMACION URBANA, Botero=DEL ORIGEN PAISA A LA MEDELLIN MODERNA. If 2+ days add RUTA GUATAPE.' : ''}

Available routes:
$rutasDisponibles$circuitosPromptEN$_contextoUsuarioEN

Respond ONLY with valid JSON (no markdown):
{"saludoEN":"...","saludo":"...","dias":[{"numero":1,"fecha":"...","esFeria":false,"bloques":[{"periodo":"Morning","periodoEN":"Morning","emoji":"🌅","rutaNombre":"EXACT NAME","descripcion":"...","descripcionEN":"...","duracion":"2-3 hours","precio":"Free","transporte":"Metro L.A → Est. Acevedo"}]}],"resumen":{"rutas":3,"horasTotales":"6-8 hours","costoEstimado":"~40,000 COP","puntosPosibles":350,"insignias":["Urban Explorer"]},"tip":"...","tipEN":"..."}
''';

    final prompt = kLang == 'en' ? promptEN : promptES;

    if (!mounted) return;
    final result = await Navigator.of(context).push<Map<String, dynamic>?>(
      MaterialPageRoute(builder: (_) => _PlannerLoadingScreen(prompt: prompt)));

    if (result != null && mounted) {
      await _guardarItinerario(result, _dias);
      // Analytics: planner generado exitosamente
      final diasResult = result['dias'] as List<dynamic>? ?? [];
      unawaited(RuteroAnalytics.plannerGenerado(
        duracion: '$_dias días',
        zona: _zonaHotel,
        tieneContexto: lugaresCircuitosStr.isNotEmpty,
        rutasSugeridas: diasResult.fold<int>(0, (acc, d) {
          final bloques = (d['bloques'] as List<dynamic>?) ?? [];
          return acc + bloques.length;
        }),
      ));
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => _PlannerResultScreen(data: result, dias: _dias)));
    }
  }

  // ── Build principal ────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final pasoLabels = [
      t('Cuándo', 'When'), t('Cómo', 'How'), t('Qué', 'What'),
      t('Quién', 'Who'), t('Resumen', 'Summary'),
    ];

    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Column(children: [
        // ── Header conversacional — pregunta como protagonista ──────────
        Container(
          color: RDSColor.base,
          child: SafeArea(bottom: false, child: Padding(
            padding: const EdgeInsets.fromLTRB(
              RDSSpace.lg, RDSSpace.sm + 4, RDSSpace.lg, RDSSpace.md),
            child: Column(children: [
              Row(children: [
                // Botón atrás
                GestureDetector(
                  onTap: _anterior,
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: RDSColor.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: RDSColor.borderSubtle)),
                    child: const Icon(RDSIcons.back,
                      color: RDSColor.textPrimary, size: 18))),
                const SizedBox(width: RDSSpace.md),
                // Tag + nombre planner
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  Text(t('✦ VALENTINA', '✦ BENJAMINT'),
                    style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2.0, color: RDSColor.textMuted).copyWith(
                      color: RDSColor.gold, letterSpacing: 2.5)),
                  const SizedBox(height: 2),
                  Text(t('Tu aventura en Medellín',
                         'Your Medellín adventure'),
                    style: RDSType.bodyMd),
                ])),
                // Paso actual — compacto
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: RDSSpace.sm + 4, vertical: RDSSpace.xs + 2),
                  decoration: BoxDecoration(
                    color: RDSColor.gold.withOpacity(0.1),
                    borderRadius: RDSRadius.bFull,
                    border: Border.all(
                      color: RDSColor.gold.withOpacity(0.3))),
                  child: Text('${_paso + 1}/$_totalPasos',
                    style: RDSType.labelSm.copyWith(
                      color: RDSColor.gold))),
              ]),
              const SizedBox(height: RDSSpace.md),
              // Barra de progreso — 5 segmentos
              Row(children: List.generate(_totalPasos, (i) =>
                Expanded(child: AnimatedContainer(
                  duration: RDSDuration.fast, height: 2,
                  margin: EdgeInsets.only(
                    right: i < _totalPasos - 1 ? RDSSpace.xs : 0),
                  decoration: BoxDecoration(
                    color: i < _paso
                      ? RDSColor.gold
                      : i == _paso
                        ? RDSColor.gold.withOpacity(0.6)
                        : RDSColor.borderSubtle,
                    borderRadius: RDSRadius.bFull))))),
            ])))),

        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(RDSSpace.lg),
          child: Column(children: [

            // ── Banner itinerario previo ──────────────────────────────
            // ── Banner itinerario previo — compacto y limpio ────────────
            if (!_cargandoPrevio && _itinerarioPrevio != null)
              GestureDetector(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => _PlannerResultScreen(
                    data: _itinerarioPrevio!, dias: _diasPrevio))),
                child: Container(
                  margin: const EdgeInsets.only(bottom: RDSSpace.lg),
                  padding: const EdgeInsets.all(RDSSpace.md),
                  decoration: BoxDecoration(
                    color: RDSColor.surface,
                    borderRadius: RDSRadius.bLg,
                    border: Border.all(
                      color: RDSColor.gold.withOpacity(0.3))),
                  child: Row(children: [
                    Icon(Icons.calendar_today_rounded,
                      color: RDSColor.gold, size: 20),
                    const SizedBox(width: RDSSpace.md),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                      Text(t('ValentINA guardó un plan para ti',
                             'BenjamINT saved a plan for you'),
                        style: RDSType.headlineMd.copyWith(
                          color: RDSColor.gold)),
                      Text(t('Toca para verlo', 'Tap to view it'),
                        style: RDSType.bodySm),
                    ])),
                    GestureDetector(
                      onTap: _borrarItinerarioPrevio,
                      child: Padding(
                        padding: const EdgeInsets.all(RDSSpace.sm),
                        child: Icon(RDSIcons.close,
                          color: RDSColor.textMuted, size: 16))),
                    Icon(RDSIcons.actionExplore,
                      color: RDSColor.gold, size: 16),
                  ]))),

            AnimatedSwitcher(
              duration: RDSDuration.fast,
              child: _paso == 0 ? _buildPaso0() :
                     _paso == 1 ? _buildPaso1() :
                     _paso == 2 ? _buildPaso2() :
                     _paso == 3 ? _buildPaso3() : _buildResumen()),
          ]))),

        Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          decoration: BoxDecoration(
            color: RDSColor.base,
            border: Border(top: BorderSide(color: Colors.white.withOpacity(0.06)))),
          child: _RDSButtonPrimary(
            label: _paso == 0
              ? t('CONTINUAR', 'CONTINUE')
              : _paso == 1
                ? t('CONTINUAR', 'CONTINUE')
                : _paso == 2
                  ? t('CONTINUAR', 'CONTINUE')
                  : _paso == 3
                    ? t('VER MI RESUMEN', 'SEE MY SUMMARY')
                    : t('✦ PREGUNTALE A VALENTINA', '✦ ASK BENJAMINT'),
            onTap: _siguiente)),
      ]),
    );
  }

  // ── PASO 0 — Cuándo y cuánto ────────────────────────────────────
  Widget _buildPaso0() {
    final horasLlegada = [
      {'valor': 'Mañana', 'emoji': '🌅', 'label': 'Mañana',  'labelEN': 'Morning',   'sub': 'Antes del mediodía', 'subEN': 'Before noon'},
      {'valor': 'Tarde',  'emoji': '☀️', 'label': 'Tarde',   'labelEN': 'Afternoon', 'sub': '12pm – 6pm',         'subEN': '12pm – 6pm'},
      {'valor': 'Noche',  'emoji': '🌙', 'label': 'Noche',   'labelEN': 'Evening',   'sub': 'Después de las 6pm', 'subEN': 'After 6pm'},
    ];
    return Column(key: const ValueKey(0), crossAxisAlignment: CrossAxisAlignment.start, children: [
      // ── Pregunta conversacional ──────────────────────────────────────
      Text(t('¿Cuándo llegás?', 'When are you arriving?'),
        style: RDSType3.displayXl.copyWith(fontSize: 28, height: 1.1)),
      const SizedBox(height: RDSSpace.xs),
      Text(t('ValentINA arma tu itinerario completo · Gratis durante el lanzamiento',
             'BenjamINT builds your full itinerary · Free during launch'),
        style: RDSType.bodySm.copyWith(color: RDSColor.gold)),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿Cuántos días en Medellín?',
             'How many days in Medellín?'),
        style: RDSType.headlineLg),
      const SizedBox(height: RDSSpace.md),
      ...List.generate(4, (i) {
        final n = i + 1; final sel = _dias == n;
        return GestureDetector(
          onTap: () => setState(() { _dias = n; _salida = _llegada.add(Duration(days: n)); }),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            margin: const EdgeInsets.only(bottom: RDSSpace.sm),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: sel ? RDSColor.gold.withOpacity(0.12) : RDSColor.card,
              borderRadius: RDSRadius.bMd,
              border: Border.all(color: sel ? RDSColor.gold : Colors.white.withOpacity(0.06), width: sel ? 1.5 : 1)),
            child: Row(children: [
              Text(n == 1 ? '☀️' : n == 2 ? '🌅🌅' : n == 3 ? '🌄🌄🌄' : '🗓️',
                style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(n == 1 ? t('1 día','1 day') : n == 2 ? t('2 días','2 days') :
                     n == 3 ? t('3 días','3 days') : t('4 días','4 days'),
                  style: RDSType.headlineMd.copyWith(color: sel ? RDSColor.gold : RDSColor.textPrimary)),
                Text(n == 1 ? t('Un día perfecto en Medellín','A perfect day') :
                     n == 2 ? t('El clásico fin de semana','The classic weekend') :
                     n == 3 ? t('Explora lo mejor','Explore the best') :
                              t('Experiencia completa','Full experience'),
                  style: RDSType.bodySm),
              ])),
              if (sel) ...[
                const SizedBox(width: 8),
                Container(width: 22, height: 22,
                  decoration: const BoxDecoration(color: RDSColor.gold, shape: BoxShape.circle),
                  child: const Center(child: Text('✓',
                    style: TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.w900)))),
              ],
            ])));
      }),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿Cuándo llegás?', 'When do you arrive?'), style: RDSType.headlineMd),
      const SizedBox(height: RDSSpace.md),
      _DateSelector(label: t('Llegada','Arrival'), emoji: '✈️', fecha: _llegada,
        onChanged: (d) => setState(() { _llegada = d; _salida = d.add(Duration(days: _dias)); })),
      const SizedBox(height: RDSSpace.sm),
      _DateSelector(label: t('Salida','Departure'), emoji: '🏠', fecha: _salida,
        onChanged: (d) => setState(() => _salida = d)),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿A qué hora llegás?', 'What time do you arrive?'), style: RDSType.headlineMd),
      const SizedBox(height: RDSSpace.md),
      Row(children: horasLlegada.map((h) {
        final sel = _horaLlegada == h['valor'];
        return Expanded(child: GestureDetector(
          onTap: () => setState(() => _horaLlegada = h['valor']!),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            margin: EdgeInsets.only(right: h['valor'] != 'Noche' ? 8 : 0),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: sel ? RDSColor.gold.withOpacity(0.12) : RDSColor.card,
              borderRadius: RDSRadius.bMd,
              border: Border.all(color: sel ? RDSColor.gold : Colors.white.withOpacity(0.08), width: sel ? 1.5 : 1)),
            child: Column(children: [
              Text(h['emoji']!, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 6),
              Text(t(h['label']!, h['labelEN']!),
                style: RDSType.labelSm.copyWith(color: sel ? RDSColor.gold : RDSColor.textPrimary)),
              const SizedBox(height: 2),
              Text(t(h['sub']!, h['subEN']!), textAlign: TextAlign.center, style: RDSType.caption),
            ]))));
      }).toList()),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿A qué hora salís el último día?', 'What time do you leave on your last day?'), style: RDSType.headlineMd),
      const SizedBox(height: RDSSpace.xs),
      Text(t('El planner ajusta las actividades para que llegués a tiempo',
             'The planner adjusts activities so you make it on time'), style: RDSType.bodySm),
      const SizedBox(height: RDSSpace.md),
      Wrap(spacing: 10, runSpacing: 10, children: [
        {'valor': 'Antes de las 10am', 'emoji': '🌅', 'es': 'Antes 10am',  'en': 'Before 10am'},
        {'valor': 'Entre 10am y 2pm',  'emoji': '☀️', 'es': '10am–2pm',   'en': '10am–2pm'},
        {'valor': 'Entre 2pm y 6pm',   'emoji': '🌤️', 'es': '2pm–6pm',    'en': '2pm–6pm'},
        {'valor': 'Después de las 6pm','emoji': '🌙', 'es': 'Después 6pm', 'en': 'After 6pm'},
        {'valor': 'No sé aún',         'emoji': '❓', 'es': 'No sé aún',   'en': 'Not sure yet'},
      ].map((op) {
        final sel = _horaSalida == op['valor'];
        return GestureDetector(
          onTap: () => setState(() => _horaSalida = op['valor']!),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: sel ? RDSColor.accent.withOpacity(0.15) : RDSColor.card,
              borderRadius: RDSRadius.bFull,
              border: Border.all(color: sel ? RDSColor.accent : Colors.white.withOpacity(0.08), width: sel ? 1.5 : 1)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(op['emoji']!, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Text(kLang == 'en' ? op['en']! : op['es']!,
                style: RDSType.bodySm.copyWith(
                  color: sel ? RDSColor.accent : RDSColor.textPrimary,
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
            ])));
      }).toList()),
      if (_esFeria) ...[
        const SizedBox(height: RDSSpace.lg),
        Container(
          padding: const EdgeInsets.all(RDSSpace.md),
          decoration: BoxDecoration(
            color: kFeriaRojo.withOpacity(0.1), borderRadius: RDSRadius.bMd,
            border: Border.all(color: kFeriaRojo.withOpacity(0.4))),
          child: Row(children: [
            const Text('🌹', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(child: Text(
              t('¡Tu visita coincide con la Feria de las Flores!',
                'Your visit coincides with Feria de las Flores!'),
              style: RDSType.bodySm.copyWith(color: RDSColor.textPrimary))),
          ])),
      ],
    ]);
  }

  // ── PASO 1 — Dónde y cómo te movés ─────────────────────────────
  Widget _buildPaso1() {
    final alojOpts = [
      {'valor': 'Hotel',            'emoji': '🏨'},
      {'valor': 'Airbnb',           'emoji': '🏠'},
      {'valor': 'Hostal',           'emoji': '🛏️'},
      {'valor': 'Casa de familiar', 'emoji': '👨‍👩‍👧'},
    ];
    final transporteOpts = [
      {'valor': 'Metro',     'emoji': '🚇', 'es': 'Metro',     'en': 'Metro',    'sub': 'Rápido y económico',       'subEN': 'Fast & affordable'},
      {'valor': 'Uber/Taxi', 'emoji': '🚗', 'es': 'Uber/Taxi', 'en': 'Uber/Taxi','sub': 'Puerta a puerta',          'subEN': 'Door-to-door'},
      {'valor': 'A pie',     'emoji': '🚶', 'es': 'A pie',     'en': 'Walking',  'sub': 'Exploras cada detalle',    'subEN': 'Explore every detail'},
      {'valor': 'Mix',       'emoji': '🔀', 'es': 'Mix',       'en': 'Mix',      'sub': 'Combino según necesite',   'subEN': 'Mix as needed'},
    ];
    final ritmoOpts = [
      {'valor': 'Relajado', 'emoji': '🌊', 'es': 'Relajado', 'en': 'Relaxed',  'sub': 'Máx 2 actividades/día', 'subEN': 'Max 2 activities/day'},
      {'valor': 'Moderado', 'emoji': '🚶', 'es': 'Moderado', 'en': 'Moderate', 'sub': 'Balance actividad-pausa','subEN': 'Activity-rest balance'},
      {'valor': 'Intenso',  'emoji': '⚡', 'es': 'Intenso',  'en': 'Intense',  'sub': 'Aprovechar cada hora',  'subEN': 'Make the most of every hour'},
    ];

    return Column(key: const ValueKey(1), crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t('¿Dónde y cómo te movés?', 'Where are you staying and how do you move?'), style: RDSType.displayMd),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿En qué zona está tu alojamiento?', 'What zone is your accommodation in?'), style: RDSType.headlineMd),
      const SizedBox(height: RDSSpace.md),
      Wrap(spacing: 10, runSpacing: 10, children: _zonasHotel.map((zona) {
        final sel = _zonaHotel == zona;
        return GestureDetector(
          onTap: () => setState(() => _zonaHotel = zona),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: sel ? RDSColor.green.withOpacity(0.15) : RDSColor.card,
              borderRadius: RDSRadius.bFull,
              border: Border.all(color: sel ? RDSColor.green : Colors.white.withOpacity(0.08), width: sel ? 1.5 : 1)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(zona == 'El Poblado' ? '🌴' : zona == 'Laureles' ? '🏟️' :
                   zona == 'Centro' ? '🏛️' : '📍', style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Text(zona, style: RDSType.bodySm.copyWith(
                color: sel ? RDSColor.green : RDSColor.textPrimary,
                fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
            ])));
      }).toList()),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿Qué tipo de alojamiento tienes?', 'What type of accommodation do you have?'), style: RDSType.headlineMd),
      const SizedBox(height: RDSSpace.md),
      Wrap(spacing: 10, runSpacing: 10, children: alojOpts.map((a) {
        final sel = _alojamiento == a['valor'];
        return GestureDetector(
          onTap: () => setState(() => _alojamiento = a['valor']!),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: sel ? RDSColor.orchid.withOpacity(0.12) : RDSColor.card,
              borderRadius: RDSRadius.bFull,
              border: Border.all(color: sel ? RDSColor.orchid : Colors.white.withOpacity(0.08), width: sel ? 1.5 : 1)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(a['emoji']!, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Text(a['valor']!, style: RDSType.bodySm.copyWith(
                color: sel ? RDSColor.orchid : RDSColor.textPrimary,
                fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
            ])));
      }).toList()),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿Cómo preferís moverte?', 'How do you prefer to get around?'), style: RDSType.headlineMd),
      const SizedBox(height: RDSSpace.md),
      GridView.count(
        crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 2.4,
        children: transporteOpts.map((op) {
          final sel = _transporte == op['valor'];
          return GestureDetector(
            onTap: () => setState(() => _transporte = op['valor']!),
            child: AnimatedContainer(
              duration: RDSDuration.fast,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: sel ? RDSColor.gold.withOpacity(0.12) : RDSColor.card,
                borderRadius: RDSRadius.bMd,
                border: Border.all(color: sel ? RDSColor.gold : Colors.white.withOpacity(0.08), width: sel ? 1.5 : 1)),
              child: Row(children: [
                Text(op['emoji']!, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(t(op['es']!, op['en']!),
                    style: RDSType.labelSm.copyWith(color: sel ? RDSColor.gold : RDSColor.textPrimary)),
                  Text(t(op['sub']!, op['subEN']!),
                    style: const TextStyle(fontSize: 9, color: RDSColor.textMuted)),
                ])),
              ])));
        }).toList()),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿A qué ritmo viajás?', 'What\'s your travel pace?'), style: RDSType.headlineMd),
      const SizedBox(height: RDSSpace.md),
      Row(children: ritmoOpts.map((op) {
        final sel = _ritmo == op['valor'];
        return Expanded(child: GestureDetector(
          onTap: () => setState(() => _ritmo = op['valor']!),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            margin: EdgeInsets.only(right: op['valor'] != 'Intenso' ? 8 : 0),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: sel ? RDSColor.green.withOpacity(0.12) : RDSColor.card,
              borderRadius: RDSRadius.bMd,
              border: Border.all(color: sel ? RDSColor.green : Colors.white.withOpacity(0.08), width: sel ? 1.5 : 1)),
            child: Column(children: [
              Text(op['emoji']!, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 6),
              Text(t(op['es']!, op['en']!),
                style: RDSType.labelSm.copyWith(color: sel ? RDSColor.green : RDSColor.textPrimary)),
              const SizedBox(height: 2),
              Text(t(op['sub']!, op['subEN']!), textAlign: TextAlign.center, style: RDSType.caption),
            ]))));
      }).toList()),
    ]);
  }

  // ── PASO 2 — Qué querés vivir ────────────────────────────────────
  Widget _buildPaso2() {
    final tipoExpOpts = [
      {'valor': 'Turista clásico',  'emoji': '🗺️', 'es': 'Turista clásico',  'en': 'Classic tourist',    'sub': 'Los imperdibles de Medellín',  'subEN': 'Medellín must-sees'},
      {'valor': 'Off-the-beaten',   'emoji': '🔭', 'es': 'Off-the-beaten',   'en': 'Off-the-beaten',     'sub': 'Lugares que no conoce nadie',  'subEN': 'Hidden gems'},
      {'valor': 'Gastrónomo',       'emoji': '🍽️', 'es': 'Gastrónomo',       'en': 'Food lover',         'sub': 'Comer bien es el plan',        'subEN': 'Eating well is the plan'},
      {'valor': 'Fotógrafo urbano', 'emoji': '📸', 'es': 'Fotógrafo urbano', 'en': 'Urban photographer', 'sub': 'Cada rincón es una foto',      'subEN': 'Every corner is a shot'},
    ];
    final horarioOpts = [
      {'valor': 'Mañanero',   'emoji': '🌅', 'es': 'Mañanero',   'en': 'Early bird', 'sub': '7am – 2pm',       'subEN': '7am – 2pm'},
      {'valor': 'Tardero',    'emoji': '☀️', 'es': 'Tardero',    'en': 'Afternoon',  'sub': '12pm – 8pm',      'subEN': '12pm – 8pm'},
      {'valor': 'Noctámbulo', 'emoji': '🌙', 'es': 'Noctámbulo', 'en': 'Night owl',  'sub': '4pm en adelante', 'subEN': '4pm onwards'},
    ];

    return Column(key: const ValueKey(2), crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t('¿Qué querés vivir?', 'What do you want to experience?'),
        style: RDSType3.displayXl.copyWith(fontSize: 28, height: 1.1)),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿Qué te interesa?', 'What are you into?'), style: RDSType.headlineMd),
      Text(t('Elige todos los que quieras', 'Choose as many as you like'), style: RDSType.bodySm),
      const SizedBox(height: RDSSpace.md),
      Wrap(spacing: 10, runSpacing: 10, children: _interesesOpts.map((op) {
        final label = kLang == 'en' ? op['labelEN']! : op['label']!;
        final sel = _intereses.contains(op['label']);
        return GestureDetector(
          onTap: () => setState(() => sel ? _intereses.remove(op['label']) : _intereses.add(op['label']!)),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: sel ? RDSColor.gold.withOpacity(0.15) : RDSColor.card,
              borderRadius: RDSRadius.bFull,
              border: Border.all(color: sel ? RDSColor.gold : Colors.white.withOpacity(0.08), width: sel ? 1.5 : 1)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(op['emoji']!, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Text(label, style: RDSType.bodySm.copyWith(
                color: sel ? RDSColor.gold : RDSColor.textPrimary,
                fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
            ])));
      }).toList()),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿Qué tipo de viajero sos?', 'What type of traveler are you?'), style: RDSType.headlineMd),
      const SizedBox(height: RDSSpace.md),
      ...tipoExpOpts.map((op) {
        final sel = _tipoExperiencia == op['valor'];
        return GestureDetector(
          onTap: () => setState(() => _tipoExperiencia = op['valor']!),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            margin: const EdgeInsets.only(bottom: RDSSpace.sm),
            padding: const EdgeInsets.all(RDSSpace.md),
            decoration: BoxDecoration(
              color: sel ? RDSColor.green.withOpacity(0.12) : RDSColor.card,
              borderRadius: RDSRadius.bMd,
              border: Border.all(color: sel ? RDSColor.green : Colors.white.withOpacity(0.06), width: sel ? 1.5 : 1)),
            child: Row(children: [
              Text(op['emoji']!, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: RDSSpace.md),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t(op['es']!, op['en']!),
                  style: RDSType.headlineMd.copyWith(color: sel ? RDSColor.green : RDSColor.textPrimary)),
                Text(t(op['sub']!, op['subEN']!), style: RDSType.bodySm),
              ])),
              if (sel) const Icon(RDSIcons.check, color: RDSColor.green, size: 18),
            ])));
      }),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿En qué horario preferís salir?', 'When do you prefer to go out?'), style: RDSType.headlineMd),
      const SizedBox(height: RDSSpace.md),
      Row(children: horarioOpts.map((op) {
        final sel = _horarioPreferido == op['valor'];
        return Expanded(child: GestureDetector(
          onTap: () => setState(() => _horarioPreferido = op['valor']!),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            margin: EdgeInsets.only(right: op['valor'] != 'Noctámbulo' ? 8 : 0),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: sel ? RDSColor.accent.withOpacity(0.12) : RDSColor.card,
              borderRadius: RDSRadius.bMd,
              border: Border.all(color: sel ? RDSColor.accent : Colors.white.withOpacity(0.08), width: sel ? 1.5 : 1)),
            child: Column(children: [
              Text(op['emoji']!, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 6),
              Text(t(op['es']!, op['en']!),
                style: RDSType.labelSm.copyWith(color: sel ? RDSColor.accent : RDSColor.textPrimary)),
              const SizedBox(height: 2),
              Text(t(op['sub']!, op['subEN']!), textAlign: TextAlign.center, style: RDSType.caption),
            ]))));
      }).toList()),
    ]);
  }

  // ── PASO 3 — Quién sos como viajero ─────────────────────────────
  Widget _buildPaso3() {
    final descuentoOpts = [
      {'valor': 'Ninguno',      'emoji': '👤', 'es': 'Ninguno',      'en': 'None'},
      {'valor': 'Estudiante',   'emoji': '🎓', 'es': 'Estudiante',   'en': 'Student'},
      {'valor': 'Adulto mayor', 'emoji': '🌿', 'es': 'Adulto mayor', 'en': 'Senior'},
    ];
    return Column(key: const ValueKey(3), crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t('¿Quién sos como viajero?', 'Who are you as a traveler?'), style: RDSType.displayMd),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿Con quién viajás?', 'Who are you traveling with?'), style: RDSType.headlineMd),
      const SizedBox(height: RDSSpace.md),
      Row(children: [
        {'v': 'Solo',   'e': '🧍', 'es': 'Solo/a',  'en': 'Solo'},
        {'v': 'Pareja', 'e': '👫', 'es': 'Pareja',  'en': 'Couple'},
        {'v': 'Familia','e': '👨‍👩‍👧','es': 'Familia','en': 'Family'},
        {'v': 'Grupo',  'e': '👥', 'es': 'Grupo',   'en': 'Group'},
      ].map((op) {
        final sel = _compania == op['v'];
        return Expanded(child: GestureDetector(
          onTap: () => setState(() => _compania = op['v']!),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: sel ? RDSColor.green.withOpacity(0.15) : RDSColor.card,
              borderRadius: RDSRadius.bMd,
              border: Border.all(color: sel ? RDSColor.green : Colors.white.withOpacity(0.06), width: sel ? 1.5 : 1)),
            child: Column(children: [
              Text(op['e']!, style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 4),
              Text(kLang == 'en' ? op['en']! : op['es']!,
                style: RDSType.caption.copyWith(
                  color: sel ? RDSColor.green : RDSColor.textMuted,
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w400)),
            ]))));
      }).toList()),
      const SizedBox(height: RDSSpace.xl),
      Text(kLang == 'en' ? 'Daily budget (USD)' : 'Presupuesto diario', style: RDSType.headlineMd),
      const SizedBox(height: RDSSpace.xs),
      Text(kLang == 'en' ? 'Includes meals, transport and entry fees' :
           'Incluye comidas, transporte y entradas', style: RDSType.bodySm),
      const SizedBox(height: RDSSpace.md),
      Row(children: [
        {'v': 'Bajo',  'es': 'Mochilero', 'en': 'Budget',  'subEN': r'$10-30 USD', 'subES': r'$40K-120K', 'c': '🟢'},
        {'v': 'Medio', 'es': 'Confort',   'en': 'Mid',     'subEN': r'$30-80 USD', 'subES': r'$120K-320K','c': '🟡'},
        {'v': 'Alto',  'es': 'Premium',   'en': 'Premium', 'subEN': r'+$80 USD',   'subES': r'+$320K',     'c': '🟠'},
      ].map((op) {
        final sel = _presupuesto == op['v'];
        return Expanded(child: GestureDetector(
          onTap: () => setState(() => _presupuesto = op['v']!),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: sel ? RDSColor.gold.withOpacity(0.12) : RDSColor.card,
              borderRadius: RDSRadius.bMd,
              border: Border.all(color: sel ? RDSColor.gold : Colors.white.withOpacity(0.06), width: sel ? 1.5 : 1)),
            child: Column(children: [
              Text(op['c']!, style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 4),
              Text(kLang == 'en' ? op['en']! : op['es']!,
                style: RDSType.labelSm.copyWith(color: sel ? RDSColor.gold : RDSColor.textPrimary)),
              Text(kLang == 'en' ? op['subEN']! : op['subES']!, style: RDSType.caption),
            ]))));
      }).toList()),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿Es tu primera vez en Medellín?', 'Is this your first time in Medellín?'), style: RDSType.headlineMd),
      const SizedBox(height: RDSSpace.md),
      Row(children: [
        {'val': true,  'emoji': '🌟', 'es': 'Primera vez',   'en': 'First time',       'sub': 'Quiero ver los clásicos', 'subEN': 'I want the classics'},
        {'val': false, 'emoji': '🔁', 'es': 'Ya la conozco', 'en': 'Been here before', 'sub': 'Busco algo diferente',    'subEN': 'Looking for something new'},
      ].map((op) {
        final sel = _primeraVez == (op['val'] as bool);
        return Expanded(child: GestureDetector(
          onTap: () => setState(() => _primeraVez = op['val'] as bool),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            margin: EdgeInsets.only(right: op['val'] == true ? 8 : 0),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: sel ? RDSColor.green.withOpacity(0.12) : RDSColor.card,
              borderRadius: RDSRadius.bMd,
              border: Border.all(color: sel ? RDSColor.green : Colors.white.withOpacity(0.06), width: sel ? 1.5 : 1)),
            child: Column(children: [
              Text(op['emoji'] as String, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 6),
              Text(kLang == 'en' ? op['en'] as String : op['es'] as String,
                style: RDSType.labelSm.copyWith(color: sel ? RDSColor.green : RDSColor.textPrimary)),
              const SizedBox(height: 2),
              Text(kLang == 'en' ? op['subEN'] as String : op['sub'] as String,
                textAlign: TextAlign.center, style: RDSType.caption),
            ]))));
      }).toList()),
      const SizedBox(height: RDSSpace.xl),
      Text(t('¿Tienes algún descuento especial?', 'Do you have any special discount?'), style: RDSType.headlineMd),
      const SizedBox(height: RDSSpace.xs),
      Text(t('Te buscamos tarifas diferenciales en museos y atracciones',
             'We\'ll find differential rates at museums and attractions'), style: RDSType.bodySm),
      const SizedBox(height: RDSSpace.md),
      Row(children: descuentoOpts.map((op) {
        final sel = _descuento == op['valor'];
        return Expanded(child: GestureDetector(
          onTap: () => setState(() => _descuento = op['valor']!),
          child: AnimatedContainer(
            duration: RDSDuration.fast,
            margin: EdgeInsets.only(right: op['valor'] != 'Adulto mayor' ? 8 : 0),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: sel ? RDSColor.orchid.withOpacity(0.12) : RDSColor.card,
              borderRadius: RDSRadius.bMd,
              border: Border.all(color: sel ? RDSColor.orchid : Colors.white.withOpacity(0.06), width: sel ? 1.5 : 1)),
            child: Column(children: [
              Text(op['emoji']!, style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 4),
              Text(t(op['es']!, op['en']!),
                style: RDSType.caption.copyWith(
                  color: sel ? RDSColor.orchid : RDSColor.textMuted,
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w400)),
            ]))));
      }).toList()),
    ]);
  }

  // ── PASO 4 — Resumen ─────────────────────────────────────────────
  Widget _buildResumen() {
    Widget fila(String emoji, String label, String valor, Color color) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: RDSType.bodySm)),
          Text(valor, style: RDSType.labelSm.copyWith(color: color)),
        ]));

    return Column(key: const ValueKey(4), crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t('¿Todo listo?', 'Ready to go?'), style: RDSType.displayMd),
      const SizedBox(height: RDSSpace.xs),
      Text(t('Revisa tu itinerario antes de generarlo', 'Review your itinerary before generating it'),
        style: RDSType.bodySm),
      const SizedBox(height: RDSSpace.xl),
      Container(
        padding: const EdgeInsets.all(RDSSpace.lg),
        decoration: BoxDecoration(
          color: RDSColor.card,
          borderRadius: RDSRadius.bLg,
          border: Border.all(color: RDSColor.gold.withOpacity(0.25))),
        child: Column(children: [
          Row(children: [
            const Text('✨', style: TextStyle(fontSize: 24)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('Tu itinerario', 'Your itinerary'),
                style: RDSType.headlineLg.copyWith(color: RDSColor.gold)),
              Text('$_dias ${t(_dias == 1 ? "día en Medellín" : "días en Medellín", _dias == 1 ? "day in Medellín" : "days in Medellín")}',
                style: RDSType.bodySm),
            ])),
          ]),
          Divider(height: 24, color: RDSColor.borderSubtle),
          fila('📅', t('Fechas','Dates'), '${_formatFecha(_llegada)} → ${_formatFecha(_salida)}', RDSColor.textPrimary),
          fila('🕐', t('Llegada','Arrival'), t(_horaLlegada, _plannerValorEN(_horaLlegada)), RDSColor.textPrimary),
          fila('🕐', t('Salida','Departure'), t(_horaSalida, _plannerValorEN(_horaSalida)), RDSColor.textPrimary),
          fila('📍', t('Zona','Zone'), '$_zonaHotel · $_alojamiento', RDSColor.green),
          fila('🚇', t('Transporte','Transport'), t(_transporte, _plannerValorEN(_transporte)), RDSColor.gold),
          fila('⚡', t('Ritmo','Pace'), t(_ritmo, _plannerValorEN(_ritmo)), RDSColor.gold),
          fila('🎯', t('Experiencia','Experience'), t(_tipoExperiencia, _plannerValorEN(_tipoExperiencia)), RDSColor.orchid),
          fila('🕐', t('Horario','Schedule'), t(_horarioPreferido, _plannerValorEN(_horarioPreferido)), RDSColor.orchid),
          fila('👤', t('Viaja','Traveling'), t(_compania, _plannerValorEN(_compania)), RDSColor.textPrimary),
          fila('💰', t('Presupuesto','Budget'), t(_presupuesto, _plannerValorEN(_presupuesto)), RDSColor.gold),
          fila('🌟', t('Primera vez','First time'), _primeraVez ? t('Sí','Yes') : t('No','No'), RDSColor.green),
          if (_descuento != 'Ninguno')
            fila('🎓', t('Descuento','Discount'), t(_descuento, _plannerValorEN(_descuento)), RDSColor.orchid),
          if (_intereses.isNotEmpty) ...[
            Divider(height: 24, color: RDSColor.borderSubtle),
            Align(alignment: Alignment.centerLeft,
              child: Text(t('Intereses','Interests'), style: RDSType.bodySm)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: _intereses.map((i) =>
              _RDSBadge(label: i, color: RDSColor.gold.withOpacity(0.12), textColor: RDSColor.gold)
            ).toList()),
          ],
        ])),
      if (_esFeria) ...[
        const SizedBox(height: RDSSpace.md),
        Container(
          padding: const EdgeInsets.all(RDSSpace.md),
          decoration: BoxDecoration(
            color: kFeriaRojo.withOpacity(0.1), borderRadius: RDSRadius.bMd,
            border: Border.all(color: kFeriaRojo.withOpacity(0.4))),
          child: Row(children: [
            const Text('🌹', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(child: Text(
              t('¡Tu visita incluye la Feria de las Flores!', 'Your visit includes Feria de las Flores!'),
              style: RDSType.bodySm.copyWith(color: RDSColor.textPrimary))),
          ])),
      ],
      const SizedBox(height: RDSSpace.md),
      Center(child: _RDSButtonTertiary(
        label: t('Editar algo', 'Edit something'),
        onTap: () => setState(() => _paso = 0),
        color: RDSColor.textMuted)),
    ]);
  }
}

class _DateSelector extends StatelessWidget {
  final String label;
  final String emoji;
  final DateTime fecha;
  final ValueChanged<DateTime> onChanged;
  const _DateSelector({
    required this.label, required this.emoji,
    required this.fecha, required this.onChanged,
  });
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: fecha,
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 365)),
          builder: (ctx, child) => Theme(
            data: Theme.of(ctx).copyWith(
              colorScheme: ColorScheme.dark(
                primary: RDSColor.gold, onPrimary: Colors.black,
                surface: RDSColor.card, onSurface: RDSColor.textPrimary)),
            child: child!));
        if (picked != null) onChanged(picked);
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: RDSColor.card, borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.08))),
        child: Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 10, color: RDSColor.textMuted, letterSpacing: 1)),
            Text(
              '${fecha.day}/${fecha.month}/${fecha.year}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: RDSColor.textPrimary)),
          ]),
          const Spacer(),
          Icon(Icons.calendar_today_outlined, color: RDSColor.gold.withOpacity(0.7), size: 18),
        ])));
  }
}

// ── Pantalla de carga ─────────────────────────────────────────────────────
class _PlannerLoadingScreen extends StatefulWidget {
  final String prompt;
  const _PlannerLoadingScreen({required this.prompt});
  @override
  State<_PlannerLoadingScreen> createState() => _PlannerLoadingScreenState();
}

class _PlannerLoadingScreenState extends State<_PlannerLoadingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;
  int _msgIdx = 0;
  final List<String> _msgs = [
    'ValentINA está revisando tus preferencias...',
    'Calculando distancias desde tu hospedaje...',
    'Eligiendo las mejores rutas para ti...',
    'ValentINA está armando tu plan...',
  ];
  final List<String> _msgsEN = [
    'BenjamINT is checking your preferences...',
    'Calculating distances from your stay...',
    'Picking the best routes for you...',
    'BenjamINT is building your plan...',
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
    _anim = Tween<double>(begin: 0, end: 1).animate(_ctrl);
    _cycleMessages();
    _callClaude();
  }

  void _cycleMessages() {
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) {
        setState(() => _msgIdx = (_msgIdx + 1) % _msgs.length);
        _cycleMessages();
      }
    });
  }

  Future<void> _callClaude() async {
    try {
      final response = await http.post(
        Uri.parse('https://planneriav2-u2yk2c4v7a-uc.a.run.app'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'prompt': widget.prompt}),
      ).timeout(const Duration(seconds: 90));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['result'] as String;
        debugPrint('plannerIA raw (primeros 500): ${text.substring(0, text.length > 500 ? 500 : text.length)}');
        // Extraer JSON robusto: buscar primer { y último }
        final start = text.indexOf('{');
        final end = text.lastIndexOf('}');
        if (start == -1 || end == -1 || end <= start) throw FormatException('No JSON found — texto: ${text.substring(0, text.length > 200 ? 200 : text.length)}');
        final clean = text.substring(start, end + 1);
        final parsed = jsonDecode(clean) as Map<String, dynamic>;
        if (mounted) Navigator.of(context).pop(parsed);
      } else {
        if (mounted) {
          Navigator.of(context).pop(null);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t('Error generando itinerario. Intenta de nuevo.',
              'Error generating itinerary. Please try again.')),
            backgroundColor: Colors.red));
        }
      }
    } catch (e) {
      debugPrint('plannerIA error: $e');
      if (mounted) {
        Navigator.of(context).pop(null);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('Sin conexión. Verificá tu internet.',
            'No connection. Check your internet.')),
          backgroundColor: Colors.red));
      }
    }
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Stack(children: [
        // Fondo radial — profundidad
        Positioned.fill(child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topCenter, radius: 1.5,
              colors: [
                RDSColor.gold.withOpacity(0.08),
                RDSColor.base,
              ])))),
        // Contenido centrado
        SafeArea(child: Center(child: Padding(
          padding: const EdgeInsets.all(RDSSpace.xxl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
            // Ícono giratorio — más elegante
            AnimatedBuilder(
              animation: _anim,
              builder: (_, __) => Container(
                width: 88, height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: RDSColor.gold.withOpacity(0.06),
                  border: Border.all(
                    color: RDSColor.gold.withOpacity(
                      0.3 + 0.3 * _anim.value)),
                  boxShadow: RDSElevation.glow(
                    color: RDSColor.gold,
                    opacity: 0.15 + 0.15 * _anim.value)),
                child: const Center(child: Icon(
                  RDSIcons.planner,
                  color: RDSColor.gold, size: 36)))),
            const SizedBox(height: RDSSpace.xxl),
            // Título editorial
            Text(
              t('ValentINA está pensando tu plan', 'BenjamINT is thinking your plan'),
              style: RDSType3.displayXl.copyWith(
                fontSize: 28, height: 1.1),
              textAlign: TextAlign.center),
            const SizedBox(height: RDSSpace.sm),
            Text(
              t('Conoce Medellín desde 2008',
                'Exploring Medellín since 2008'),
              style: RDSType.bodyMd),
            const SizedBox(height: RDSSpace.xxl),
            // Mensaje rotativo
            AnimatedSwitcher(
              duration: RDSDuration.normal,
              transitionBuilder: (child, anim) =>
                FadeTransition(opacity: anim, child: child),
              child: Text(
                kLang == 'en'
                  ? _msgsEN[_msgIdx]
                  : _msgs[_msgIdx],
                key: ValueKey(_msgIdx),
                textAlign: TextAlign.center,
                style: RDSType.headlineMd.copyWith(
                  color: RDSColor.textPrimary.withOpacity(0.8),
                  height: 1.5))),
            const SizedBox(height: RDSSpace.xl),
            // Barra de progreso dorada
            ClipRRect(
              borderRadius: RDSRadius.bFull,
              child: const LinearProgressIndicator(
                backgroundColor: Color(0xFF1A2010),
                valueColor: AlwaysStoppedAnimation<Color>(
                  RDSColor.gold),
                minHeight: 2)),
          ]))))]),
    );
  }
}

// ── Pantalla de resultado ─────────────────────────────────────────────────
class _PlannerResultScreen extends StatefulWidget {
  final Map<String, dynamic> data;
  final int dias;
  const _PlannerResultScreen({required this.data, required this.dias});

  @override
  State<_PlannerResultScreen> createState() => _PlannerResultScreenState();
}

class _PlannerResultScreenState extends State<_PlannerResultScreen> {
  // visitados[diaIdx][bloqueIdx] = true/false
  Map<String, bool> _visitados = {};

  @override
  void initState() {
    super.initState();
    _cargarVisitados();
  }

  String _keyVisitado(int diaIdx, int bloqueIdx) => 'planner_visitado_${diaIdx}_$bloqueIdx';

  Future<void> _cargarVisitados() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final diasList = (widget.data['dias'] as List? ?? []).cast<Map<String, dynamic>>();
      final Map<String, bool> v = {};
      for (int d = 0; d < diasList.length; d++) {
        final bloques = (diasList[d]['bloques'] as List? ?? []);
        for (int b = 0; b < bloques.length; b++) {
          final key = _keyVisitado(d, b);
          v[key] = prefs.getBool(key) ?? false;
        }
      }
      if (mounted) setState(() => _visitados = v);
    } catch (e) {
      debugPrint('Planner visitados: $e');
    }
  }

  Future<void> _toggleVisitado(int diaIdx, int bloqueIdx) async {
    final key = _keyVisitado(diaIdx, bloqueIdx);
    final nuevo = !(_visitados[key] ?? false);
    setState(() => _visitados[key] = nuevo);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, nuevo);
    } catch (e) {
      debugPrint('Planner toggle: $e');
    }
  }

  int _visitadosEnDia(int diaIdx, int totalBloques) {
    int count = 0;
    for (int b = 0; b < totalBloques; b++) {
      if (_visitados[_keyVisitado(diaIdx, b)] == true) count++;
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final saludo = kLang == 'en'
        ? (widget.data['saludoEN']?.toString() ?? widget.data['saludo']?.toString() ?? '')
        : (widget.data['saludo']?.toString() ?? '');
    final diasList = (widget.data['dias'] as List? ?? []).cast<Map<String, dynamic>>();
    final resumen = widget.data['resumen'] as Map<String, dynamic>? ?? {};
    final tip = kLang == 'en'
        ? (widget.data['tipEN']?.toString() ?? widget.data['tip']?.toString() ?? '')
        : (widget.data['tip']?.toString() ?? '');

    // Progreso total
    int totalLugares = 0;
    int totalVisitados = 0;
    for (int d = 0; d < diasList.length; d++) {
      final bloques = (diasList[d]['bloques'] as List? ?? []);
      totalLugares += bloques.length;
      totalVisitados += _visitadosEnDia(d, bloques.length);
    }

    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Column(children: [
        // Header resultado
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0A1A08), Color(0xFF0F2010)],
              begin: Alignment.topLeft, end: Alignment.bottomRight),
            border: Border(bottom: BorderSide(color: RDSColor.gold.withOpacity(0.2)))),
          child: SafeArea(bottom: false, child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
                  child: Container(width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.06), shape: BoxShape.circle,
                      border: Border.all(color: RDSColor.gold.withOpacity(0.2))),
                    child: const Center(child: Icon(Icons.arrow_back_ios_new_rounded,
                      color: RDSColor.textPrimary, size: 18)))),
                const SizedBox(width: 12),
                Expanded(child: Text(t('MI ITINERARIO', 'MY ITINERARY'),
                  style: const TextStyle(fontFamily: 'PlayfairDisplay',
                    fontSize: 18, fontWeight: FontWeight.w900, color: RDSColor.gold))),
                GestureDetector(
                  onTap: () {
                    final texto = '🗓️ ${t("Mi itinerario en Medellín", "My Medellín itinerary")}\n\n'
                      + diasList.map((d) {
                          final bloques = (d['bloques'] as List? ?? []).cast<Map>();
                          return '📅 ${d['fecha']}\n' + bloques.map((b) =>
                            '  ${b['emoji']} ${b['rutaNombre']} · ${b['duracion']}').join('\n');
                        }).join('\n\n')
                      + '\n\n#RuteroMDE #Medellín #TurismoMedellín #DescubreMedellín\n'
                      + '🌿 Rutero MDE → rutero-mde.web.app';
                    Share.share(texto);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: RDSColor.gold.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: RDSColor.gold.withOpacity(0.4))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.share_outlined, color: RDSColor.gold, size: 14),
                      const SizedBox(width: 5),
                      Text(t('Compartir', 'Share'),
                        style: const TextStyle(color: RDSColor.gold, fontSize: 12,
                          fontWeight: FontWeight.w700)),
                    ]))),
              ]),

              // Barra de progreso total
              if (totalLugares > 0) ...[
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: totalVisitados / totalLugares,
                      backgroundColor: Colors.white.withOpacity(0.07),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        totalVisitados == totalLugares ? RDSColor.gold : RDSColor.green),
                      minHeight: 3))),
                  const SizedBox(width: 10),
                  Text('$totalVisitados/$totalLugares ${t("lugares", "spots")}',
                    style: const TextStyle(fontSize: 10, color: RDSColor.textMuted,
                      fontWeight: FontWeight.w600)),
                ]),
              ],

              if (saludo.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(saludo,
                  style: const TextStyle(fontSize: 12, color: RDSColor.textPrimary, height: 1.4)),
              ],
            ])))),

        // Lista de días
        Expanded(child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            ...diasList.asMap().entries.map((diaEntry) {
              final diaIdx = diaEntry.key;
              final dia = diaEntry.value;
              final esFeria = dia['esFeria'] == true;
              final bloques = (dia['bloques'] as List? ?? []).cast<Map<String, dynamic>>();
              final visitadosHoy = _visitadosEnDia(diaIdx, bloques.length);
              final diaCompleto = bloques.isNotEmpty && visitadosHoy == bloques.length;

              return Container(
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: RDSColor.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: diaCompleto
                      ? RDSColor.gold.withOpacity(0.5)
                      : esFeria
                        ? kFeriaRojo.withOpacity(0.4)
                        : RDSColor.gold.withOpacity(0.15))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // Header del día
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: BoxDecoration(
                      color: diaCompleto
                        ? RDSColor.gold.withOpacity(0.12)
                        : esFeria
                          ? kFeriaRojo.withOpacity(0.1)
                          : RDSColor.gold.withOpacity(0.07),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
                    child: Row(children: [
                      Icon(
                        diaCompleto ? Icons.check_circle_rounded : Icons.calendar_today_rounded,
                        color: diaCompleto ? RDSColor.gold : esFeria ? kFeriaRojo : RDSColor.gold,
                        size: 18),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${t("DÍA", "DAY")} ${dia['numero']}',
                          style: TextStyle(fontSize: 10,
                            color: esFeria ? kFeriaRojo : RDSColor.gold,
                            fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                        Text(dia['fecha']?.toString() ?? '',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                            color: RDSColor.textPrimary)),
                      ])),
                      // Progreso del día
                      if (bloques.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: diaCompleto
                              ? RDSColor.gold.withOpacity(0.15)
                              : Colors.white.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(10)),
                          child: Text('$visitadosHoy/${bloques.length}',
                            style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w800,
                              color: diaCompleto ? RDSColor.gold : RDSColor.textMuted))),
                    ])),

                  // Bloques del día
                  ...bloques.asMap().entries.map((entry) {
                    final bloqueIdx = entry.key;
                    final b = entry.value;
                    final isLast = bloqueIdx == bloques.length - 1;
                    final visitado = _visitados[_keyVisitado(diaIdx, bloqueIdx)] ?? false;
                    final rutaNombre = b['rutaNombre']?.toString() ?? '';
                    final todasRutas = RutasService().rutas;
                    Map<String, dynamic> rutaReal = todasRutas.firstWhere(
                      (r) => r['nombre']?.toString() == rutaNombre,
                      orElse: () => <String, dynamic>{});
                    if (rutaReal.isEmpty && rutaNombre.isNotEmpty) {
                      rutaReal = todasRutas.firstWhere(
                        (r) => (r['nombre']?.toString() ?? '').toLowerCase()
                               .contains(rutaNombre.toLowerCase().substring(0,
                                 rutaNombre.length > 8 ? 8 : rutaNombre.length)),
                        orElse: () => <String, dynamic>{});
                    }
                    return Column(children: [
                      InkWell(
                        onTap: rutaReal.isNotEmpty ? () =>
                          RuteroNav.push(context, RouteDetailScreen(ruta: rutaReal)) : null,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            // Checkbox visitado
                            GestureDetector(
                              onTap: () => _toggleVisitado(diaIdx, bloqueIdx),
                              child: Container(
                                width: 24, height: 24, margin: const EdgeInsets.only(top: 2, right: 12),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: visitado ? RDSColor.green : Colors.transparent,
                                  border: Border.all(
                                    color: visitado ? RDSColor.green : Colors.white.withOpacity(0.2),
                                    width: 1.5)),
                                child: visitado
                                  ? const Icon(Icons.check_rounded, color: Colors.white, size: 14)
                                  : null)),
                            // Periodo / emoji
                            Column(children: [
                              Text(b['emoji']?.toString() ?? '📍',
                                style: const TextStyle(fontSize: 20)),
                              const SizedBox(height: 3),
                              Text(
                                t(b['periodo']?.toString() ?? '',
                                  b['periodoEN']?.toString() ?? b['periodo']?.toString() ?? ''),
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 8, color: RDSColor.textMuted, height: 1.2)),
                            ]),
                            const SizedBox(width: 12),
                            Expanded(child: Opacity(
                              opacity: visitado ? 0.5 : 1.0,
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(rutaNombre,
                                  style: TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w800,
                                    color: RDSColor.textPrimary,
                                    decoration: visitado ? TextDecoration.lineThrough : null)),
                                const SizedBox(height: 4),
                                Text(kLang == 'en'
                                  ? (b['descripcionEN']?.toString() ?? b['descripcion']?.toString() ?? '')
                                  : (b['descripcion']?.toString() ?? ''),
                                  style: const TextStyle(fontSize: 12, color: RDSColor.textMuted, height: 1.4)),
                                const SizedBox(height: 8),
                                Wrap(spacing: 6, runSpacing: 6, children: [
                                  _PlannerChip('⏱️ ${b['duracion'] ?? ''}', RDSColor.gold),
                                  _PlannerChip('💵 ${b['precio'] ?? ''}', RDSColor.green),
                                ]),
                                if (b['transporte'] != null) ...[
                                  const SizedBox(height: 6),
                                  Row(children: [
                                    const Icon(Icons.directions_subway_rounded,
                                      size: 11, color: RDSColor.textMuted),
                                    const SizedBox(width: 4),
                                    Expanded(child: Text(b['transporte']!,
                                      style: const TextStyle(fontSize: 11, color: RDSColor.textMuted))),
                                  ]),
                                ],
                                if (rutaReal.isNotEmpty && !visitado)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Row(children: [
                                      const Icon(Icons.arrow_forward_rounded,
                                        size: 12, color: RDSColor.green),
                                      const SizedBox(width: 4),
                                      Text(t('Ver ruta completa', 'See full route'),
                                        style: const TextStyle(fontSize: 11, color: RDSColor.green,
                                          fontWeight: FontWeight.w700)),
                                    ])),
                              ]))),
                          ]))),
                      if (!isLast)
                        Padding(
                          padding: const EdgeInsets.only(left: 52),
                          child: Container(height: 1, color: Colors.white.withOpacity(0.05))),
                    ]);
                  }),
                ]));
            }),

            // Resumen final
            if (resumen.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [RDSColor.gold.withOpacity(0.1), RDSColor.green.withOpacity(0.08)]),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: RDSColor.gold.withOpacity(0.3))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t('RESUMEN DE TU VIAJE', 'TRIP SUMMARY'),
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900,
                      color: RDSColor.gold, letterSpacing: 1.5)),
                  const SizedBox(height: 14),
                  Row(children: [
                    _ResumenStat('🗺️', '${resumen['rutas'] ?? 0}', t('rutas', 'routes')),
                    _ResumenStat('⏱️', '${resumen['horasTotales'] ?? ''}', t('tiempo', 'time')),
                    _ResumenStat('💵', '${resumen['costoEstimado'] ?? ''}', t('costo est.', 'est. cost')),
                    _ResumenStat('⭐', '${resumen['puntosPosibles'] ?? 0}', t('puntos', 'points')),
                  ]),
                  if (resumen['insignias'] != null) ...[
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8,
                      children: (resumen['insignias'] as List).map<Widget>((ins) =>
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: RDSColor.gold.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: RDSColor.gold.withOpacity(0.4))),
                          child: Text('🏅 $ins',
                            style: const TextStyle(fontSize: 11, color: RDSColor.gold,
                              fontWeight: FontWeight.w700)))).toList()),
                  ],
                ])),

            // Tip final
            if (tip.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: RDSColor.card, borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: RDSColor.green.withOpacity(0.3))),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.lightbulb_rounded, color: RDSColor.green, size: 20),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t('Consejo de Rutero', 'Rutero Tip'),
                      style: const TextStyle(fontSize: 10, color: RDSColor.green,
                        fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                    const SizedBox(height: 4),
                    Text(tip, style: const TextStyle(fontSize: 13, color: RDSColor.textPrimary, height: 1.4)),
                  ])),
                ])),

            // CTA ajustar
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: RDSColor.card, borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: RDSColor.gold.withOpacity(0.3))),
                child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.edit_rounded, color: RDSColor.gold, size: 14),
                  const SizedBox(width: 6),
                  Text(t('Ajustar itinerario', 'Adjust itinerary'),
                    style: const TextStyle(color: RDSColor.gold, fontSize: 13,
                      fontWeight: FontWeight.w700)),
                ])))),
          ])),
      ]),
    );
  }
}

class _PlannerChip extends StatelessWidget {
  final String label;
  final Color color;
  const _PlannerChip(this.label, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withOpacity(0.3))),
    child: Text(label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)));
}

class _ResumenStat extends StatelessWidget {
  final String emoji;
  final String valor;
  final String label;
  const _ResumenStat(this.emoji, this.valor, this.label);
  @override
  Widget build(BuildContext context) => Expanded(child: Column(children: [
    Text(emoji, style: const TextStyle(fontSize: 18)),
    const SizedBox(height: 4),
    Text(valor, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: RDSColor.textPrimary)),
    Text(label, style: const TextStyle(fontSize: 9, color: RDSColor.textMuted)),
  ]));
}

// ═══════════════════════════════════════════════════════════════════════════
//  🎬 COLABORADORES
//  Creadores de contenido aliados que muestran Medellín en terreno real.
// ═══════════════════════════════════════════════════════════════════════════


class _OpcionBtn extends StatelessWidget {
  final String texto, emoji;
  final bool seleccionado;
  final VoidCallback onTap;
  const _OpcionBtn({required this.texto, required this.emoji,
    required this.seleccionado, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: seleccionado ? RDSColor.green.withOpacity(0.15) : RDSColor.base,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: seleccionado ? RDSColor.green : RDSColor.green.withOpacity(0.2),
          width: seleccionado ? 1.5 : 1)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 6),
        Text(texto, style: TextStyle(color: seleccionado ? RDSColor.green : RDSColor.textMuted,
          fontSize: 12, fontWeight: FontWeight.w600)),
      ])));
}

class _PantallaEnviada extends StatelessWidget {
  const _PantallaEnviada();
  @override
  Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('🌿', style: TextStyle(fontSize: 64)),
      const SizedBox(height: 20),
      Text(t('¡Gracias!','Thank you!'),
        style: const TextStyle(color: RDSColor.textPrimary, fontSize: 28, fontWeight: FontWeight.w900)),
      const SizedBox(height: 12),
      Text(t('Tu opinión nos ayuda a construir la mejor app de turismo de Medellín.',
             'Your feedback helps us build the best tourism app in Medellín.'),
        style: const TextStyle(color: RDSColor.textMuted, fontSize: 14, height: 1.6),
        textAlign: TextAlign.center),
      const SizedBox(height: 32),
      GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
          decoration: BoxDecoration(color: RDSColor.green, borderRadius: BorderRadius.circular(14)),
          child: Text(t('Volver','Back'),
            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)))),
    ])));
}

