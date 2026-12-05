// ignore_for_file: use_build_context_synchronously, deprecated_member_use
// lib/features/hotels/hotels_screen.dart
//
// Módulo B2B de hoteles partner para Rutero MDE.
// Extraído de main.dart – Fase 7c.
//
// Exporta:
//   • HotelPartner          — modelo de hotel partner
//   • kHotelesPartner       — catálogo de hoteles activos
//   • HotelPartnerService   — activación/cache de código de hotel
//   • HotelBienvenidaScreen — pantalla de bienvenida al activar código
//   • HotelesPartnerScreen  — directorio de hoteles partner
//   • _HotelDetalleSheet    — bottom sheet detalle hotel
//   • kRutasMobiplab        — set de rutas Mobiplab
//   • kAliadosFinales       — mapa aliados por sitio (clave: nombre sitio)
//   • kAliadosReales        — mapa aliados reales (clave: id aliado)
//   • registrarCodigoAliado — función de registro en Firestore

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/aliado_comercial.dart';
import '../../core/constants.dart' show kLang, t;
import '../../design_system_rutero.dart'
    show RDSColor, RDSIcons, RDSRadius, RDSSpace, RDSType, RDSType3;

// ═══════════════════════════════════════════════════════════════════════════
//  MODELO B2B — CANALES DE ADQUISICIÓN POR HOTEL / ALIADO
//  Opción B: el turista ingresa un código al registrarse.
//  El hotel ve cuántos turistas usaron su código → métricas B2B.
// ═══════════════════════════════════════════════════════════════════════════

class HotelPartner {
  final String id;
  final String nombre;
  final String nombreCorto;
  final String codigo;         // Código que el hotel da al turista
  final String zona;           // Zona del hotel en Medellín
  final String? logoAsset;
  final Color colorPrimario;
  final List<String> rutasDestacadas; // Rutas que el hotel quiere promover
  final String bienvenida;     // Mensaje personalizado ES
  final String bienvenidaEN;   // Mensaje personalizado EN
  final bool activo;

  const HotelPartner({
    required this.id,
    required this.nombre,
    required this.nombreCorto,
    required this.codigo,
    required this.zona,
    this.logoAsset,
    required this.colorPrimario,
    required this.rutasDestacadas,
    required this.bienvenida,
    required this.bienvenidaEN,
    this.activo = true,
  });
}

/// Catálogo de hoteles partner — se activan con código al registrarse
const Map<String, HotelPartner> kHotelesPartner = {

  // ── METROPOLITAN LIVING BY HOUSY (San Diego / Centro) ──
  'METROPOLITAN2026': HotelPartner(
    id: 'metropolitan_housy',
    nombre: 'Metropolitan Living by HOUSY',
    nombreCorto: 'Metropolitan HOUSY',
    codigo: 'METROPOLITAN2026',
    zona: 'San Diego',
    colorPrimario: Color(0xFF1A3A5C),
    rutasDestacadas: [
      'DEL ORIGEN PAISA A LA MEDELLÍN MODERNA',
      'RUTA PATRIMONIAL DEL CENTRO',
      'HUELLAS VIVAS DE EL POBLADO',
      'RUTA GUATAPÉ & LA PIEDRA',
    ],
    bienvenida: '¡Bienvenido a Medellín! Desde Metropolitan HOUSY tenés todo el Centro al alcance. ValentINA te guía.',
    bienvenidaEN: 'Welcome to Medellín! From Metropolitan HOUSY the whole city is within reach. BenjamINT is your guide.',
  ),

  // ── THE CHARLEE HOTEL (El Poblado) ──
  'CHARLEE2026': HotelPartner(
    id: 'the_charlee',
    nombre: 'The Charlee Hotel',
    nombreCorto: 'The Charlee',
    codigo: 'CHARLEE2026',
    zona: 'El Poblado',
    logoAsset: 'assets/images/servicios/hotel_charlee.png',
    colorPrimario: Color(0xFFC9A84C),
    rutasDestacadas: [
      'HUELLAS VIVAS DE EL POBLADO',
      'NOCHE EN EL POBLADO',
      'SABORES DE EL POBLADO',
    ],
    bienvenida: '¡Bienvenido, huésped de The Charlee! Tenemos rutas especiales en El Poblado para vos.',
    bienvenidaEN: 'Welcome, Charlee Hotel guest! We have special routes in El Poblado for you.',
  ),

  // ── PERGAMINO CAFÉ (Laureles) ──
  'PERGAMINO2026': HotelPartner(
    id: 'pergamino',
    nombre: 'Pergamino Café',
    nombreCorto: 'Pergamino',
    codigo: 'PERGAMINO2026',
    zona: 'Laureles',
    logoAsset: 'assets/images/servicios/pergamino.png',
    colorPrimario: Color(0xFF8B5E3C),
    rutasDestacadas: [
      'VIVE LAURELES',
      'NOCHE EN LAURELES',
      'ENTRE SABORES RISAS Y MIL COLORES',
    ],
    bienvenida: '¡Hola! Gracias por venir a Pergamino. Explorá Laureles con Rutero MDE.',
    bienvenidaEN: 'Hello! Thanks for visiting Pergamino. Explore Laureles with Rutero MDE.',
  ),

  // ── CASA PATIO MEDELLÍN (El Poblado — demo) ──
  'CASAPATIO2026': HotelPartner(
    id: 'casa_patio',
    nombre: 'Hotel Casa Patio Medellín',
    nombreCorto: 'Casa Patio',
    codigo: 'CASAPATIO2026',
    zona: 'El Poblado',
    colorPrimario: Color(0xFF2D5A3D),
    rutasDestacadas: [
      'HUELLAS VIVAS DE EL POBLADO',
      'ENTRE SABORES RISAS Y MIL COLORES',
      'METROCABLE COMUNAS',
      'NOCHE EN EL POBLADO',
      'VIVE LAURELES',
    ],
    bienvenida: '¡Bienvenido a Casa Patio! Medellín tiene mucho por descubrir — te armamos las mejores rutas. Pregúntanos en recepción.',
    bienvenidaEN: 'Welcome to Casa Patio! Medellín is yours to explore — we\'ve picked the best routes for you. Ask us at the front desk.',
  ),

  // ── SLOT LIBRE — para siguiente aliado confirmado ──
};


class HotelPartnerService {
  static const String _keyHotelCode = 'rutero_hotel_code';
  static const String _keyHotelId   = 'rutero_hotel_id';

  // Cache en memoria — evita releer SharedPreferences en cada FutureBuilder
  static HotelPartner? _cache;

  /// Guarda el código del hotel en SharedPreferences y Firestore
  static Future<bool> activarCodigo(String codigo) async {
    if (codigo.trim().isEmpty) return false;
    final hotel = kHotelesPartner[codigo.trim().toUpperCase()];
    if (hotel == null || !hotel.activo) return false;

    // Guardar localmente
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyHotelCode, codigo.toUpperCase());
    await prefs.setString(_keyHotelId, hotel.id);

    // Registrar en Firestore para métricas B2B
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance
        .collection('hotel_activaciones').add({
          'uid': user.uid,
          'hotelId': hotel.id,
          'hotelNombre': hotel.nombre,
          'codigo': codigo.toUpperCase(),
          'timestamp': FieldValue.serverTimestamp(),
          'plataforma': 'android',
        });
    }
    _cache = hotel; // Guardar en cache
    return true;
  }

  /// Obtiene el hotel activo — primero desde cache, luego SharedPreferences
  static Future<HotelPartner?> getHotelActivo() async {
    if (_cache != null) return _cache; // Cache hit — instantáneo
    final prefs = await SharedPreferences.getInstance();
    final codigo = prefs.getString(_keyHotelCode);
    if (codigo == null) return null;
    _cache = kHotelesPartner[codigo];
    return _cache;
  }

  /// Acceso síncrono al cache — solo disponible después de primera carga
  static HotelPartner? get hotelActivoSync => _cache;

  /// Limpia el hotel activo
  static Future<void> limpiar() async {
    _cache = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyHotelCode);
    await prefs.remove(_keyHotelId);
    await prefs.remove('rutero_hotel_bienvenida_mostrada');
  }

  /// Verificar si ya se mostró la bienvenida
  static Future<bool> bienvenidaYaMostrada() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('rutero_hotel_bienvenida_mostrada') ?? false;
  }

  /// Marcar bienvenida como mostrada
  static Future<void> marcarBienvenidaMostrada() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('rutero_hotel_bienvenida_mostrada', true);
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  PANTALLA DE BIENVENIDA DEL HOTEL
//  Aparece una sola vez cuando el turista activa el código del hotel
// ══════════════════════════════════════════════════════════════════════════════
class HotelBienvenidaScreen extends StatelessWidget {
  final HotelPartner hotel;
  final VoidCallback onContinuar;
  const HotelBienvenidaScreen({
    super.key, required this.hotel, required this.onContinuar});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Stack(
        children: [
          // Fondo con color del hotel
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topCenter,
                  radius: 1.5,
                  colors: [
                    hotel.colorPrimario.withOpacity(0.2),
                    RDSColor.base,
                  ],
                ),
              ),
            ),
          ),
          // Contenido
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(RDSSpace.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),
                  // Logo del hotel o ícono
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: hotel.colorPrimario.withOpacity(0.15),
                      borderRadius: RDSRadius.bLg,
                      border: Border.all(
                        color: hotel.colorPrimario.withOpacity(0.4),
                      ),
                    ),
                    child: Icon(Icons.hotel_rounded,
                      color: hotel.colorPrimario, size: 32),
                  ),
                  const SizedBox(height: RDSSpace.xl),
                  // Bienvenida
                  Text(
                    kLang == 'en'
                      ? 'Welcome to Medellín'
                      : 'Bienvenido a Medellín',
                    style: RDSType.caption.copyWith(
                      color: hotel.colorPrimario, letterSpacing: 2.0),
                  ),
                  const SizedBox(height: RDSSpace.sm),
                  Text(
                    kLang == 'en'
                      ? 'Guest of ${hotel.nombre}'
                      : 'Huésped de ${hotel.nombre}',
                    style: RDSType3.displayXl.copyWith(height: 1.1),
                  ),
                  const SizedBox(height: RDSSpace.lg),
                  // Mensaje personalizado
                  Text(
                    kLang == 'en'
                      ? hotel.bienvenidaEN
                      : hotel.bienvenida,
                    style: RDSType.bodyMd.copyWith(height: 1.6),
                  ),
                  const SizedBox(height: RDSSpace.xl),
                  // Rutas destacadas
                  Text(
                    kLang == 'en'
                      ? 'RECOMMENDED ROUTES'
                      : 'RUTAS RECOMENDADAS',
                    style: const TextStyle(
                      fontFamily: 'SpaceGrotesk',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.0,
                      color: RDSColor.textMuted,
                    ),
                  ),
                  const SizedBox(height: RDSSpace.md),
                  ...hotel.rutasDestacadas.take(3).map((ruta) => Padding(
                    padding: const EdgeInsets.only(bottom: RDSSpace.sm),
                    child: Row(
                      children: [
                        Icon(Icons.route_rounded,
                          color: hotel.colorPrimario, size: 16),
                        const SizedBox(width: RDSSpace.sm),
                        Expanded(
                          child: Text(ruta, style: RDSType.headlineMd),
                        ),
                      ],
                    ),
                  )),
                  const Spacer(),
                  // Botón continuar
                  GestureDetector(
                    onTap: () async {
                      await HotelPartnerService.marcarBienvenidaMostrada();
                      onContinuar();
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: RDSSpace.md + 2),
                      decoration: BoxDecoration(
                        color: hotel.colorPrimario,
                        borderRadius: RDSRadius.bMd,
                      ),
                      child: Text(
                        kLang == 'en'
                          ? 'START EXPLORING'
                          : 'EMPEZAR A EXPLORAR',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'SpaceGrotesk',
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: RDSSpace.md),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  PANTALLA: HOTELES PARTNER
//  Directorio de hoteles aliados — el turista busca su hotel y solicita el código
// ══════════════════════════════════════════════════════════════════════════════
class HotelesPartnerScreen extends StatefulWidget {
  const HotelesPartnerScreen({super.key});

  @override
  State<HotelesPartnerScreen> createState() => _HotelesPartnerScreenState();
}

class _HotelesPartnerScreenState extends State<HotelesPartnerScreen> {
  String _busqueda = '';
  HotelPartner? _hotelActivo;

  @override
  void initState() {
    super.initState();
    HotelPartnerService.getHotelActivo().then((h) {
      if (mounted) setState(() => _hotelActivo = h);
    }).catchError((_) {});
  }

  List<HotelPartner> get _hotelesFiltrados {
    final todos = kHotelesPartner.values.where((h) => h.activo).toList();
    if (_busqueda.isEmpty) return todos;
    final q = _busqueda.toLowerCase();
    return todos.where((h) =>
      h.nombre.toLowerCase().contains(q) ||
      h.zona.toLowerCase().contains(q)
    ).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      appBar: AppBar(
        backgroundColor: RDSColor.base,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: RDSColor.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          t('Hoteles Partner', 'Partner Hotels'),
          style: RDSType.headlineMd,
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          // ── Barra de búsqueda ──────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(RDSSpace.lg, 0, RDSSpace.lg, RDSSpace.md),
            child: Container(
              decoration: BoxDecoration(
                color: RDSColor.card,
                borderRadius: RDSRadius.bMd,
                border: Border.all(color: Colors.white.withOpacity(0.07)),
              ),
              child: TextField(
                onChanged: (v) => setState(() => _busqueda = v),
                style: RDSType.bodyMd,
                decoration: InputDecoration(
                  hintText: t('Buscar hotel o zona…', 'Search hotel or area…'),
                  hintStyle: TextStyle(color: RDSColor.textMuted, fontSize: 14),
                  prefixIcon: const Icon(Icons.search_rounded, color: RDSColor.textMuted, size: 20),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),

          // ── Hotel activo (si tiene uno) ────────────────────────────
          if (_hotelActivo != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(RDSSpace.lg, 0, RDSSpace.lg, RDSSpace.md),
              child: Container(
                padding: const EdgeInsets.all(RDSSpace.md),
                decoration: BoxDecoration(
                  color: _hotelActivo!.colorPrimario.withOpacity(0.12),
                  borderRadius: RDSRadius.bMd,
                  border: Border.all(color: _hotelActivo!.colorPrimario.withOpacity(0.35)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.hotel_rounded, color: _hotelActivo!.colorPrimario, size: 22),
                    const SizedBox(width: RDSSpace.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('Tu hotel activo', 'Your active hotel'),
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
                              letterSpacing: 1.2, color: _hotelActivo!.colorPrimario),
                          ),
                          Text(_hotelActivo!.nombre, style: RDSType.headlineMd),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () async {
                        await HotelPartnerService.limpiar();
                        if (mounted) setState(() => _hotelActivo = null);
                      },
                      child: Icon(Icons.close_rounded, color: RDSColor.textMuted, size: 18),
                    ),
                  ],
                ),
              ),
            ),

          // ── Lista de hoteles ───────────────────────────────────────
          Expanded(
            child: _hotelesFiltrados.isEmpty
              ? Center(
                  child: Text(
                    t('Sin resultados', 'No results'),
                    style: TextStyle(color: RDSColor.textMuted),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    RDSSpace.lg, 0, RDSSpace.lg, RDSSpace.xl),
                  itemCount: _hotelesFiltrados.length + 1,
                  itemBuilder: (ctx, i) {
                    if (i == _hotelesFiltrados.length) {
                      // Pie de lista — CTA para nuevos hoteles
                      return Padding(
                        padding: const EdgeInsets.only(top: RDSSpace.xl),
                        child: Column(
                          children: [
                            Container(
                              width: 40, height: 1,
                              color: Colors.white.withOpacity(0.08),
                              margin: const EdgeInsets.only(bottom: RDSSpace.lg),
                            ),
                            Icon(Icons.business_rounded,
                              color: RDSColor.textMuted, size: 28),
                            const SizedBox(height: RDSSpace.sm),
                            Text(
                              t('¿Tu hotel no está aquí?', 'Is your hotel not listed?'),
                              style: RDSType.headlineMd,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              t(
                                'Pedile a recepción que se sume a Rutero.',
                                'Ask the front desk to join Rutero.',
                              ),
                              style: TextStyle(
                                color: RDSColor.textMuted, fontSize: 13),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: RDSSpace.md),
                            GestureDetector(
                              onTap: () async {
                                final uri = Uri.parse(
                                  'https://wa.me/573194840611?text=${Uri.encodeComponent(
                                    t(
                                      'Hola, quiero sumarme como hotel partner de Rutero MDE',
                                      'Hi, I want to join as a hotel partner of Rutero MDE',
                                    )
                                  )}'
                                );
                                // ignore: deprecated_member_use
                                await launchUrl(uri, mode: LaunchMode.externalApplication);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: RDSSpace.lg, vertical: RDSSpace.sm + 2),
                                decoration: BoxDecoration(
                                  border: Border.all(color: RDSColor.gold.withOpacity(0.5)),
                                  borderRadius: RDSRadius.bMd,
                                ),
                                child: Text(
                                  t('CONTACTAR A RUTERO', 'CONTACT RUTERO'),
                                  style: const TextStyle(
                                    fontFamily: 'SpaceGrotesk',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.4,
                                    color: RDSColor.gold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final hotel = _hotelesFiltrados[i];
                    final esActivo = _hotelActivo?.id == hotel.id;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: RDSSpace.sm),
                      child: GestureDetector(
                        onTap: () => _mostrarDetalleHotel(hotel),
                        child: Container(
                          padding: const EdgeInsets.all(RDSSpace.md),
                          decoration: BoxDecoration(
                            color: esActivo
                              ? hotel.colorPrimario.withOpacity(0.1)
                              : RDSColor.card,
                            borderRadius: RDSRadius.bMd,
                            border: Border.all(
                              color: esActivo
                                ? hotel.colorPrimario.withOpacity(0.4)
                                : Colors.white.withOpacity(0.06),
                            ),
                          ),
                          child: Row(
                            children: [
                              // Ícono / avatar del hotel
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: hotel.colorPrimario.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.hotel_rounded,
                                  color: hotel.colorPrimario,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: RDSSpace.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(hotel.nombre,
                                      style: RDSType.headlineMd,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Icon(Icons.location_on_rounded,
                                          size: 11, color: RDSColor.textMuted),
                                        const SizedBox(width: 3),
                                        Text(hotel.zona,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: RDSColor.textMuted)),
                                        if (esActivo) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: hotel.colorPrimario.withOpacity(0.2),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              t('ACTIVO', 'ACTIVE'),
                                              style: TextStyle(
                                                fontSize: 9, fontWeight: FontWeight.w700,
                                                letterSpacing: 0.8,
                                                color: hotel.colorPrimario),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    // Rutas destacadas (chips pequeños)
                                    Wrap(
                                      spacing: 4, runSpacing: 4,
                                      children: hotel.rutasDestacadas.take(2).map((r) =>
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.05),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            r,
                                            style: const TextStyle(
                                              fontSize: 9, color: RDSColor.textMuted,
                                              fontWeight: FontWeight.w500),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ).toList(),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: RDSSpace.sm),
                              Icon(Icons.chevron_right_rounded,
                                color: RDSColor.textMuted, size: 20),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }

  void _mostrarDetalleHotel(HotelPartner hotel) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _HotelDetalleSheet(
        hotel: hotel,
        esActivo: _hotelActivo?.id == hotel.id,
        onActivar: () async {
          final exito = await HotelPartnerService.activarCodigo(hotel.codigo);
          if (!exito || !mounted) return;
          final h = await HotelPartnerService.getHotelActivo();
          if (!mounted) return;
          setState(() => _hotelActivo = h);
          Navigator.pop(context); // Cierra el sheet
          // Mostrar bienvenida
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('rutero_hotel_bienvenida_mostrada');
          if (!mounted) return;
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => HotelBienvenidaScreen(
              hotel: hotel,
              onContinuar: () => Navigator.pop(context),
            ),
          ));
        },
      ),
    );
  }
}

// ── Bottom sheet de detalle de hotel ─────────────────────────────────────────
class _HotelDetalleSheet extends StatelessWidget {
  final HotelPartner hotel;
  final bool esActivo;
  final VoidCallback onActivar;

  const _HotelDetalleSheet({
    required this.hotel,
    required this.esActivo,
    required this.onActivar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: RDSColor.base,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(RDSSpace.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 36, height: 4,
                  margin: const EdgeInsets.only(bottom: RDSSpace.lg),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Header
              Row(
                children: [
                  Container(
                    width: 56, height: 56,
                    decoration: BoxDecoration(
                      color: hotel.colorPrimario.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.hotel_rounded,
                      color: hotel.colorPrimario, size: 28),
                  ),
                  const SizedBox(width: RDSSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(hotel.nombre, style: RDSType.displayMd),
                        Row(
                          children: [
                            Icon(Icons.location_on_rounded,
                              size: 12, color: RDSColor.textMuted),
                            const SizedBox(width: 3),
                            Text(hotel.zona,
                              style: TextStyle(
                                fontSize: 13, color: RDSColor.textMuted)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: RDSSpace.lg),
              // Mensaje de bienvenida
              Container(
                padding: const EdgeInsets.all(RDSSpace.md),
                decoration: BoxDecoration(
                  color: hotel.colorPrimario.withOpacity(0.08),
                  borderRadius: RDSRadius.bMd,
                  border: Border.all(color: hotel.colorPrimario.withOpacity(0.2)),
                ),
                child: Text(
                  kLang == 'en' ? hotel.bienvenidaEN : hotel.bienvenida,
                  style: RDSType.bodyMd.copyWith(height: 1.55),
                ),
              ),
              const SizedBox(height: RDSSpace.lg),
              // Rutas destacadas
              Text(
                t('RUTAS RECOMENDADAS', 'RECOMMENDED ROUTES'),
                style: const TextStyle(
                  fontFamily: 'SpaceGrotesk',
                  fontSize: 10, fontWeight: FontWeight.w700,
                  letterSpacing: 1.8, color: RDSColor.textMuted),
              ),
              const SizedBox(height: RDSSpace.sm),
              ...hotel.rutasDestacadas.map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Icon(Icons.route_rounded,
                      color: hotel.colorPrimario, size: 15),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(r,
                        style: RDSType.bodyMd.copyWith(fontSize: 13))),
                  ],
                ),
              )),
              const SizedBox(height: RDSSpace.xl),
              // Botón activar
              if (esActivo)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: RDSRadius.bMd,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_rounded,
                        color: hotel.colorPrimario, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        t('Hotel activo', 'Hotel active'),
                        style: TextStyle(
                          fontFamily: 'SpaceGrotesk',
                          fontSize: 13, fontWeight: FontWeight.w700,
                          color: hotel.colorPrimario, letterSpacing: 1),
                      ),
                    ],
                  ),
                )
              else
                GestureDetector(
                  onTap: onActivar,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: hotel.colorPrimario,
                      borderRadius: RDSRadius.bMd,
                    ),
                    child: Text(
                      t('ACTIVAR ESTE HOTEL', 'ACTIVATE THIS HOTEL'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'SpaceGrotesk',
                        fontSize: 13, fontWeight: FontWeight.w900,
                        color: Colors.white, letterSpacing: 1.5),
                    ),
                  ),
                ),
              const SizedBox(height: RDSSpace.sm),
            ],
          ),
        ),
      ),
    );
  }
}

// Rutas del Centro que activan el descuento Mobiplab al completarse
const Set<String> kRutasMobiplab = {
  'DEL ORIGEN PAISA A LA MEDELLÍN MODERNA',
  'CENTRO ALTERNATIVO',
  'TEATROS Y ESCENA DEL CENTRO',
  'BARRIO PRADO — CULTURA Y BOHEMIA',
  'LA BOHEMIA DEL CENTRO',
  'MEMORIA Y DERECHOS HUMANOS',
  'SABORES DEL CENTRO',
};

const Map<String, AliadoComercial> kAliadosFinales = {

  // ── RUTA TRANSFORMACIÓN URBANA (Comuna 13) ──
  'Tienda de artesanos locales (Aliado)': AliadoComercial(
    id: 'comuna13_tienda_artesanal',
    nombre: 'Tienda de artesanos locales',
    tipo: 'tienda_artesania',
    ubicacion: 'Final de las Escaleras Eléctricas, Comuna 13',
    beneficio: '15% descuento + souvenir de cortesía',
    comisionPct: 10,
    emoji: '🎨',
    notas: 'Aliado por confirmar — sitio reservado para futura alianza',
    activo: false,  // Pendiente confirmar aliado real
  ),

  // ── RUTA VERDE DEL NORTE ──
  'Centro Comercial (Aliado)': AliadoComercial(
    id: 'norte_centro_comercial',
    nombre: 'Centro Comercial Aliado',
    tipo: 'comercio',
    ubicacion: 'Zona Norte (cerca a Universidad)',
    beneficio: '10% descuento en comercios participantes',
    comisionPct: 8,
    emoji: '🛒',
    notas: 'Aliado por confirmar',
    activo: false,
  ),

  'Restaurante local (Aliado)': AliadoComercial(
    id: 'laureles_restaurante',
    nombre: 'Restaurante local',
    tipo: 'restaurante',
    ubicacion: 'Zona Laureles (cerca a parque)',
    beneficio: '10% descuento en almuerzo',
    comisionPct: 8,
    emoji: '🍽️',
    notas: 'Aliado por confirmar',
    activo: false,
  ),
};

/// Aliados reales ya confirmados con relación comercial activa.
/// Sprint 2 los integra como "Aliados Mientras" en sitios específicos.
/// Por ahora los listamos para referencia y para el panel admin.
const Map<String, AliadoComercial> kAliadosReales = {
  'artesanias_mi_pueblo': AliadoComercial(
    id: 'artesanias_mi_pueblo',
    nombre: 'Artesanías de mi Pueblo',
    tipo: 'tienda_artesania',
    ubicacion: 'Réplica del Viejo Peñol, Guatapé',
    beneficio: '10% descuento + recuerdo de cortesía',
    comisionPct: 10,
    emoji: '🎨',
    notas: '💰 Revenue validado — pagó comisión voluntaria',
    activo: true,
  ),
  'balcon_paisa': AliadoComercial(
    id: 'balcon_paisa',
    nombre: 'El Balcón Paisa',
    tipo: 'restaurante',
    ubicacion: 'Plaza Guatapé',
    beneficio: '15% descuento + bebida cortesía',
    comisionPct: 8,
    emoji: '🍽️',
    notas: '🤝 Trust validado — almuerzo cortesía aceptado',
    activo: true,
  ),
  'alto_chocho': AliadoComercial(
    id: 'alto_chocho',
    nombre: 'El Alto del Chocho',
    tipo: 'restaurante',
    ubicacion: 'Mirador El Peñol',
    beneficio: '10% descuento + cóctel paisa',
    comisionPct: 8,
    emoji: '🍽️',
    notas: 'Sitio 1 de Ruta Guatapé',
    activo: true,
  ),
  'museo_pablo_escobar': AliadoComercial(
    id: 'museo_pablo_escobar',
    nombre: 'Museo Pablo Escobar',
    tipo: 'museo_atraccion',
    ubicacion: 'Piedra del Peñol',
    beneficio: '15% descuento entrada',
    comisionPct: 12,
    emoji: '🏛️',
    notas: 'Categoría sensible — manejar con respeto',
    activo: true,
  ),
  'mobiplab': AliadoComercial(
    id: 'mobiplab',
    nombre: 'Mobiplab',
    tipo: 'reparacion_celulares',
    ubicacion: 'Calle 50 N° 55-50 piso 2, Centro de Medellín',
    beneficio: '20% descuento en mano de obra · Reparación iPhone · Repuestos por cuenta del cliente',
    comisionPct: 0,
    emoji: '🔧',
    whatsapp: '+573001852758',
    notas: 'ALIADO PILOTO — modelo B2B Rutero MDE. Repuestos por cuenta del cliente.',
    activo: true,
  ),

  'aquaxtreme': AliadoComercial(
    id: 'aquaxtreme',
    nombre: 'Aquaxtreme',
    tipo: 'tour_experiencia',
    ubicacion: 'Malecón Guatapé',
    beneficio: '10% descuento + foto cortesía',
    comisionPct: 12,
    emoji: '🌊',
    notas: 'Felipe — jet skis premium',
    activo: true,
  ),
  'nautik_pro': AliadoComercial(
    id: 'nautik_pro',
    nombre: 'Nautik Pro',
    tipo: 'transporte',
    ubicacion: 'Malecón Guatapé',
    beneficio: '10% descuento alquiler de lanchas',
    comisionPct: 10,
    emoji: '⛵',
    notas: 'Primer en responder sondeo inicial',
    activo: true,
  ),
};

/// Genera código único para validar canje en aliado.
/// Formato: RUTA-ALIADO-USUARIOID-FECHA
/// Ejemplo: GTPE-ART-A1B2-26042026
String generarCodigoAliado({
  required String rutaNombre,
  required String aliadoId,
  required String userId,
}) {
  // Extraer prefijo de ruta (3-4 letras)
  final rutaPrefix = rutaNombre
    .toUpperCase()
    .replaceAll('RUTA ', '')
    .replaceAll(RegExp(r'[^A-Z]'), '')
    .substring(0, rutaNombre.length >= 4 ? 4 : rutaNombre.length).padRight(4, 'X');

  // Prefijo de aliado (3 letras)
  final aliadoPrefix = aliadoId
    .toUpperCase()
    .replaceAll('_', '')
    .substring(0, aliadoId.length >= 3 ? 3 : aliadoId.length).padRight(3, 'X');

  // Sufijo de usuario (4 caracteres)
  final userSuffix = userId.length >= 4
    ? userId.substring(0, 4).toUpperCase()
    : userId.toUpperCase().padRight(4, 'X');

  // Fecha en formato DDMMYYYY
  final now = DateTime.now();
  final fecha = '${now.day.toString().padLeft(2, '0')}'
                '${now.month.toString().padLeft(2, '0')}'
                '${now.year}';

  return '$rutaPrefix-$aliadoPrefix-$userSuffix-$fecha';
}

/// Registra el código de aliado generado en Firestore.
/// Se guarda como "consumo pendiente" — el aliado lo confirma después
/// con el monto real consumido en su panel web.
Future<void> registrarCodigoAliado({
  required String codigo,
  required AliadoComercial aliado,
  required String rutaNombre,
}) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  try {
    await FirebaseFirestore.instance
      .collection('consumos_aliados')
      .add({
        'codigo': codigo,
        'aliadoId': aliado.id,
        'aliadoNombre': aliado.nombre,
        'aliadoTipo': aliado.tipo,
        'turistaId': user.uid,
        'turistaNombre': user.displayName ?? user.email?.split('@').first ?? 'Rutero',
        'turistaEmail': user.email,
        'ruta': rutaNombre,
        'comisionPct': aliado.comisionPct,
        'monto': null,           // lo llena el aliado al confirmar
        'comisionMonto': null,   // se calcula cuando el aliado confirma
        'fechaGeneracion': FieldValue.serverTimestamp(),
        'fechaConfirmacion': null,
        'estado': 'generado',    // generado → confirmado → pagado
      });
  } catch (e) {
    debugPrint('⚠️ Error registrando código aliado: $e');
  }
}
