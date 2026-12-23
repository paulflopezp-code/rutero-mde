// ignore_for_file: use_build_context_synchronously
// lib/services/rutas_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert' show jsonDecode;
import 'package:flutter/foundation.dart' show debugPrint, VoidCallback;
import '../core/constants.dart'
    show kCiudadZonaOverride, kZonaPorRuta, kImagenPorRuta, kInsigniaPorRuta;


/// Mapeo local: nombre de ruta → datos de temporada
const Map<String, Map<String, dynamic>> kTemporadaPorRuta = {
  'FERIA DE LAS FLORES': {'temporadaMeses': [7, 8], 'temporadaInicio': [7, 31], 'temporadaFin': [8, 9]},
  // [eliminado] 'TABLADOS Y RUMBA': {'temporadaMeses': [7, 8], 'temporadaInicio': [7, 31], 'temp
  // [eliminado] 'RUTA SILLETERA': {'temporadaMeses': [7, 8], 'temporadaInicio': [7, 19], 'tempor
  'FINCAS SILLETERAS': {'temporadaMeses': [7, 8], 'temporadaInicio': [7, 19], 'temporadaFin': [8, 9]},
};

/// Rutas pausadas por nombre
const Set<String> kRutasPausadas = {
  'NOCHE EN EL POBLADO',    // pausada — sin contenido validado
  'ESTACIONES ENCICLA',     // pausada — sin sitios ni contenido validado
  'RETRO PROVENZA',         // pausada — sin sitios ni contenido validado
  'FINCAS SILLETERAS',      // temporada — solo visible jul-ago (Feria de las Flores)
};


// ── Cómo Llegar por ruta — fallback para rutas de Firestore sin este campo ──────────
const Map<String, String> kComoLlegarPorRuta = {
  'VIVE MANRIQUE':
    '🚇 Metro L.A → Est. Acevedo\n🚌 Buseta hacia Calle 45\n🕐 ~20 min desde el centro',
  'MANRIQUE CULTURA Y VIDA':
    '🚇 Metro L.A → Est. Acevedo\n🚌 Buseta hacia Manrique · UVA de la Armonía\n🕐 ~25 min desde el centro',
  'VIVE EL POBLADO':
    '🚇 Metro L.A → Est. Poblado\n🚶 5 min caminando al Parque El Poblado\n🚕 Taxi desde cualquier punto',
  'HUELLAS VIVAS DE EL POBLADO':
    '🚇 Metro L.A → Est. Poblado\n🚶 5 min al Parque El Poblado\n🕐 ~15 min desde el centro',
  'EL POBLADO VERDE':
    '🚇 Metro L.A → Est. Poblado\n🚶 8 min al Parque Lineal La Presidenta\n🕐 ~15 min desde el centro',
  'EL POBLADO CREATIVO':
    '🚇 Metro L.A → Est. Poblado\n🚶 10 min hacia Provenza y Calle 10\n🕐 ~15 min desde el centro',
  'SABORES DE EL POBLADO':
    '🚇 Metro L.A → Est. Poblado\n🚶 5 min al Parque Lleras y zona gastronómica\n🕐 ~15 min desde el centro',
  'NOCHE EN EL POBLADO':
    '🚇 Metro L.A → Est. Poblado\n🚶 5 min al Parque Lleras\n🚕 Taxi de regreso — metro cierra a medianoche',
  'VIVE LAURELES':
    '🚇 Metro L.A → Est. Estadio\n🚶 10 min al Segundo Parque de Laureles\n🕐 ~12 min desde el centro',
  // [eliminado] VIVE EL CENTRO

  'TRANVÍA CULTURAL':
    '🚃 Tranvía de Ayacucho → cualquier estación\n🚇 Metro L.A → Est. Parque Berrío → transbordo Tranvía\n🕐 5 min a pie desde el centro',
  'DEL ORIGEN PAISA A LA MEDELLÍN MODERNA':
    '🚇 Metro L.A → Est. Parque Berrío\n🚶 Caminata al Parque Bolívar — ruta recorre varios barrios\n🕐 ~10 min desde El Poblado',
  'RUTA TRANSFORMACIÓN URBANA':
    '🚇 Metro L.A → Est. Acevedo\n🚡 Metrocable L.K → Est. La Aurora (España)\n🕐 ~25 min desde el centro',
  'RUTA MEMORIA Y REFLEXIÓN':
    '🚇 Metro L.B → Est. Floresta\n🚶 Caminata corta entre los sitios de la ruta\n🕐 ~15 min desde el centro',
  'RUTA VERDE DEL NORTE':
    '🚇 Metro L.A → Est. Universidad\n🚶 5 min al Jardín Botánico y Parque Explora\n🕐 ~15 min desde El Poblado',
  'RUTA DEL METROCABLE & ARVÍ':
    '🚇 Metro L.A → Est. Acevedo\n🚡 Metrocable L.K → Santo Domingo → L.L → Parque Arví\n🕐 ~1h trayecto completo desde el centro',
  'RUTA DE LOS MIRADORES':
    '🚇 Metro L.A → Est. Acevedo\n🚡 Metrocable L.K → Est. Mirador 13 de Noviembre\n🕐 ~30 min desde el centro',

  'RUTA GUATAPÉ & LA PIEDRA':
    '🚌 Bus desde Terminal Norte → Guatapé (2h)\n🚕 Taxi desde Medellín (~1h 45min)\n🕐 Salir antes de las 8am',
  'FINCAS SILLETERAS':
    '🚇 Metro L.A → Est. Acevedo\n🚡 Metrocable L.L → Parque Arví\n🚕 Taxi colectivo a Santa Elena (~\$8.000 COP)\n🕐 ~1h 20min en total',
  'FINCAS AGROTURÍSTICAS':
    '🚕 Taxi hacia la vereda de destino\n🚌 Bus colectivo desde Terminal Norte según finca\n📍 Coordinar ubicación exacta con cada finca',
  'TURISMO CREATIVO':
    '🚇 Metro según el espacio creativo elegido\n📍 Mayoría en El Poblado y Laureles\n🕐 Verificar ubicación exacta con cada espacio',
  'TRANSFORMACIÓN MEMORIA E HISTORIA':
    '🚇 Metro L.A → Est. Acevedo\n🚡 Metrocable L.K → Santo Domingo o La Aurora\n🕐 ~25 min desde el centro',
  'DISEÑO MODA Y COMPRAS':
    '🚇 Metro L.A → Est. Industriales\n🚶 5 min a Plaza Mayor y Calle Provenza\n🕐 ~10 min desde el centro',
  'RUTA SANTA FE DE ANTIOQUIA':
    '🚌 Terminal Norte (Metro Est. Caribe) → buses frecuentes toda la mañana\n🚗 Vía Túnel de Occidente: Medellín → 80 km → ~1h 20min\n🕐 Primer bus: 5:30am · Último regreso: 7:00pm\n📍 Llegar al Parque Principal — todo está a pie desde ahí',
  'JOYA COLONIAL OCULTA — CONCEPCIÓN':
    '🚌 Terminal Norte (Metro Est. Caribe) → bus directo a Concepción\n🚗 Autopista Medellín-Bogotá → peaje Marinilla → desvío Concepción (~75 km)\n🕐 Primer bus: 6:00am · Último regreso: 5:00pm\n⏱️ Tiempo total: ~2h 30min en bus · ~1h 45min en carro\n📍 Bajarse en el Parque Principal — todo se hace a pie',
  'FERIA DE LAS FLORES':
    '🚇 Metro + sistema integrado — cada evento tiene su estación\n📍 Desfile Silleteros: Est. Industriales · Av. El Río\n📍 Santa Elena: Metrocable L.L → Arví → taxi colectivo\n🗺️ Consultá el Tab Feria para cada evento',
  'CENTRO ALTERNATIVO':
    '🚇 Metro L.A → Est. Parque Berrío o Cisneros\n🚶 Caminata por el centro histórico\n🕐 ~10 min desde El Poblado',
  'ENTRE JUEGOS Y PALABRAS':
    '🚇 Metro L.B → Est. Estadio o Suramericana\n🚶 10 min al Primer Parque de Laureles\n🕐 ~12 min desde el centro',
  'ENTRE SABORES RISAS Y MIL COLORES':
    '🚇 Metro L.B → Est. Estadio o Suramericana\n🚶 10 min a la Carrera 70\n🕐 ~12 min desde el centro',
  'NOCHE EN LAURELES':
    '🚇 Metro L.B → Est. Estadio\n🚶 10 min a la Carrera 70 y Segundo Parque\n🌙 Taxi de regreso — metro cierra a medianoche',
  'OTROS CAMINOS LAURELES':
    '🚇 Metro L.B → Est. Suramericana o Estadio\n🚶 Caminata por el barrio\n🕐 ~12 min desde el centro',
  'RINCONES ESCONDIDOS DE EL POBLADO':
    '🚇 Metro L.A → Est. El Poblado\n🚶 10 min hacia Provenza y Manila\n🕐 ~15 min desde el centro',
  'SABORES DE LA 70':
    '🚇 Metro L.B → Est. Suramericana\n🚶 8 min a la Carrera 70\n🍽️ El corredor gastronómico más famoso de Medellín',
  'SABORES DEL CENTRO':
    '🚇 Metro L.A → Est. Parque Berrío o Alpujarra\n🚶 Caminata por el centro histórico\n🕐 ~10 min desde El Poblado',
  'FERIA CLÁSICA':
    '🚇 Cada evento tiene punto de encuentro diferente\n📍 Desfile Silleteros: Est. Industriales · Av. El Río\n🚲 Feria a Ritmo de Bicicleta: sale desde Parque Luces\n🎤 Concierto Inaugural: Obelisco · Av. 33 con El Río',

};


// ── Override definitivo: ciudad y zona garantizados para rutas críticas ───────
// Estos valores SE APLICAN SIEMPRE (override), no solo cuando el campo es null.
// Necesario porque el caché SQLite de Firestore persiste valores incorrectos
// incluso después de limpiar el caché de la app desde Configuración Android.



// ─────────────────────────────────────────────────────────────────────────
//  RUTAS SERVICE — Carga rutas desde Firestore con fallback a hardcode
// ─────────────────────────────────────────────────────────────────────────

/// Rutas completas de la Feria — se agregan a kRutasData en tiempo de ejecución
final List<Map<String, dynamic>> kFeriaRutasCompletas = [
  // ── Rutas completas de Feria cargadas desde Firestore (Admin) para Feria 2027 ──
  // ── Estructura de ejemplo:
  // { 'nombre': 'FERIA CLÁSICA', 'zona': 'Temporada', 'ciudad': 'Medellín', ... }
];

// ─────────────────────────────────────────

class RutasService {
  static final RutasService _instance = RutasService._internal();
  factory RutasService() => _instance;
  RutasService._internal();

  List<Map<String, dynamic>> _rutas = [];
  bool _cargado = false;
  bool get cargado => _cargado;

  /// Rutas actuales — Firestore + rutas locales que no estén en Firestore
  /// Las rutas que están en Firestore (aunque se borren) NO se reinyectan desde local.
  List<Map<String, dynamic>> get rutas {
    if (!_cargado || _rutas.isEmpty) {
      try { return [...kFeriaRutasCompletas]; } catch (_) { return []; }
    }
    // Merge: rutas de Firestore + rutas locales que Firestore no tiene
    // EXCLUIR rutas locales que ya fueron migradas a Firestore (para evitar zombis)
    final nombresFirestore = _rutas.map((r) => r['nombre']?.toString() ?? '').toSet();
    const migradasAFirestore = {
      // ── Rutas Ciudad originales ──────────────────────────────────────
      'VIVE EL POBLADO',
      'DISEÑO MODA Y COMPRAS',
      'HUELLAS VIVAS DE EL POBLADO',
      'EL POBLADO VERDE',
      'EL POBLADO CREATIVO',
      'SABORES DE EL POBLADO',
      'NOCHE EN EL POBLADO',
      'VIVE LAURELES',
      'CENTRO PATRIMONIAL',
      'RUTA GUATAPÉ & LA PIEDRA',
      'VIVE MANRIQUE',
      'MANRIQUE CULTURA Y VIDA',
      'CENTRO ALTERNATIVO',
      'RINCONES ESCONDIDOS DE EL POBLADO',
      // ── Rutas en Firestore Y en kRutasData → usar versión Firestore ──
      'RUTA MEMORIA Y REFLEXIÓN',
      'RUTA TRANSFORMACIÓN URBANA',
      'RUTA VERDE DEL NORTE',
      'RUTA DEL METROCABLE & ARVÍ',
      'RUTA DE LOS MIRADORES',
      'DEL ORIGEN PAISA A LA MEDELLÍN MODERNA',
      'TRANVÍA CULTURAL',
      'TRANSFORMACIÓN MEMORIA E HISTORIA',
      // ── Comida Urbana ────────────────────────────────────────────────
      'SABORES DE LA 70',
      'SABORES DEL CENTRO',
      'SABOR PAISA PROFUNDO — ENVIGADO',
      'SABOR URBANO — MERCADO DEL RÍO',
      // ── Temporada ────────────────────────────────────────────────────
      'FERIA DE LAS FLORES',
      'COLOMBIAMODA — MODA & DISEÑO',
      'FESTIVAL INTERNACIONAL DE TANGO',
      'FERIA DE LA ANTIOQUEÑIDAD',
      'MEDEÍJAZZ — FESTIVAL DE JAZZ',
      'SEMANA SANTA PATRIMONIAL',
      'FIESTA DEL LIBRO Y LA CULTURA',
      'NOCHE EN LAURELES',
      'BARRIO PRADO — CULTURA Y BOHEMIA',
      'MEMORIA Y DERECHOS HUMANOS',
      'LA BOHEMIA DEL CENTRO',
      'TEATROS Y ESCENA DEL CENTRO',
      'RUTA CENTRO REPUBLICANO',
      'RUTA PATRIMONIAL DEL CENTRO',
      'ENTRE JUEGOS Y PALABRAS',
      'ENTRE SABORES RISAS Y MIL COLORES',
      'OTROS CAMINOS LAURELES',
      'FINCAS SILLETERAS',
      'FINCAS AGROTURÍSTICAS',
      // ── Alrededores ──────────────────────────────────────────────────
      'RUTA SANTA FE DE ANTIOQUIA',
      'JOYA COLONIAL OCULTA — CONCEPCIÓN',
      'FINCA Y FONDA',
      'GUARDIANES DE LA SILLETA',
      'SENDEROS EN FLOR',
      'VEREDAS DE SANTA ELENA',
    };
    final soloLocales = kRutasData.where((r) {
      final nombre = r['nombre']?.toString() ?? '';
      if (nombresFirestore.contains(nombre)) return false;
      if (migradasAFirestore.contains(nombre)) return false;
      return true;
    }).toList();
    // Agregar rutas completas de Feria que no estén ya en Firestore o locales
    final nombresTodos = {...nombresFirestore, ...soloLocales.map((r) => r['nombre']?.toString() ?? '')};
    final feriaExtras = kFeriaRutasCompletas.where((r) => !nombresTodos.contains(r['nombre']?.toString() ?? '')).toList();
    return [..._rutas, ...soloLocales, ...feriaExtras];
  }

  /// Lanza carga en background sin bloquear el arranque de la app.
  /// Llamar sin await en main() — la app abre instantáneamente.
  final List<VoidCallback> _listeners = [];

  void addListener(VoidCallback cb) => _listeners.add(cb);
  void removeListener(VoidCallback cb) => _listeners.remove(cb);
  void _notificar() { for (final cb in List.of(_listeners)) { cb(); } }

  /// Busca un sitio en sitiosDetalle de Firestore por nombre.
  /// Retorna el Map del sitio o null si no existe.
  Map<String, dynamic>? buscarSitioDetalle(String sitioNombre) {
    for (final ruta in _rutas) {
      final detalle = parseSitiosDetalle(ruta['sitiosDetalle']);
      for (final sitio in detalle) {
        if (sitio is Map && sitio['nombre']?.toString() == sitioNombre) {
          final m = Map<String, dynamic>.from(sitio);
          // Limpiar precios individuales de descripciones — política general
          if (m['descripcion'] is String) m['descripcion'] = limpiarPrecioSitio(m['descripcion']?.toString() ?? '');
          if (m['descripcionEN'] is String) m['descripcionEN'] = limpiarPrecioSitio(m['descripcionEN']?.toString() ?? '');
          if (m['tip'] is String) m['tip'] = limpiarPrecioSitio(m['tip']?.toString() ?? '');
          if (m['tipEN'] is String) m['tipEN'] = limpiarPrecioSitio(m['tipEN']?.toString() ?? '');
          return m;
        }
      }
    }
    return null;
  }

  /// Retorna curiosidad de sitiosDetalle como Map {'es': ..., 'en': ...}
  Map<String, String>? getCuriosidad(String sitioNombre) {
    final s = buscarSitioDetalle(sitioNombre);
    if (s == null || (s['curiosidad'] == null && s['curiosidadEN'] == null)) return null;
    return {'es': s['curiosidad'] ?? '', 'en': s['curiosidadEN'] ?? ''};
  }

  /// Retorna reto de sitiosDetalle como Map compatible con kRetosPorSitio
  Map<String, dynamic>? getReto(String sitioNombre) {
    final s = buscarSitioDetalle(sitioNombre);
    if (s == null || (s['reto'] == null && s['retoEN'] == null)) return null;
    return {
      'emoji': s['emoji'] ?? '🎯',
      'reto_es': s['reto'] ?? '',
      'reto_en': s['retoEN'] ?? '',
      'puntos': s['puntosReto'] ?? 10,
    };
  }

  /// Retorna tip de sitiosDetalle como Map {'es': ..., 'en': ..., 'emoji': ...}
  Map<String, String>? getTip(String sitioNombre) {
    final s = buscarSitioDetalle(sitioNombre);
    if (s == null || (s['tip'] == null && s['tipEN'] == null)) return null;
    return {'es': s['tip'] ?? '', 'en': s['tipEN'] ?? '', 'emoji': s['emoji'] ?? '✨'};
  }

  /// Retorna misionEpica de la ruta de Firestore
  Map<String, dynamic>? getMisionEpica(String rutaNombre) {
    for (final ruta in _rutas) {
      if (ruta['nombre']?.toString() == rutaNombre && ruta['misionEpica'] != null) {
        return {
          'nombre_es': ruta['personaje'] ?? ruta['nombre'] ?? '',
          'nombre_en': ruta['nombreEN'] ?? '',
          'descripcion_es': ruta['misionEpica'] ?? '',
          'descripcion_en': ruta['misionEpicaEN'] ?? '',
          'recompensa_es': ruta['premio'] ?? 'Insignia',
          'recompensa_en': ruta['premio'] ?? 'Badge',
          'objetivo': ruta['sitios'] ?? 5,
          'puntos': 500,
          'emoji': ruta['personaje'] ?? '🏆',
        };
      }
    }
    return null;
  }

  void cargarEnBackground() {
    Future.microtask(() async {
      QuerySnapshot<Map<String, dynamic>> snap;
      try {
        // serverAndCache: retorna caché inmediata si existe, luego sincroniza
        // con servidor en background. Evita el timeout de 15s que dejaba
        // la colección vacía cuando la red era lenta al arrancar.
        snap = await FirebaseFirestore.instance
            .collection('rutas')
            .get(const GetOptions(source: Source.serverAndCache))
            .timeout(const Duration(seconds: 20));
      } catch (e) {
        debugPrint('⚠️ RutasService: server falló, intentando caché. ' + e.toString());
        try {
          snap = await FirebaseFirestore.instance
              .collection('rutas')
              .get(const GetOptions(source: Source.cache))
              .timeout(const Duration(seconds: 60));
        } catch (e2) {
          debugPrint('⚠️ RutasService: fallback hardcode. ' + e2.toString());
          // Sin red ni caché — marcar cargado para evitar spinner infinito
          _cargado = true;
          _notificar();
          return;
        }
      }
      try {
        if (snap.docs.isNotEmpty) {
          _rutas = snap.docs.map((d) {
            final data = d.data() as Map<String, dynamic>;
            final ruta = <String, dynamic>{'id': d.id, ...data};
            final nombre = ruta['nombre']?.toString() ?? '';
            // Override definitivo: ciudad + zona para rutas con historial de caché incorrecto.
            // Se aplica SIEMPRE (no ??=) para garantizar valores correctos sin importar
            // lo que el caché SQLite de Firestore tenga almacenado.
            final override = kCiudadZonaOverride[nombre];
            if (override != null) {
              ruta['ciudad'] = override['ciudad'];
              ruta['zona']   = override['zona'];
            }
            // Enriquecer con imagen local (override Firestore paths que no existen localmente)
            final imagenLocal = kImagenPorRuta[nombre];
            if (imagenLocal != null) ruta['imagen'] = imagenLocal;

            ruta['insigniaImg'] ??= kInsigniaPorRuta[nombre];
            // Enriquecer zona — siempre usar kZonaPorRuta como fuente de verdad
            // (sobreescribe Firestore si trae null, "" o valor incorrecto como 'ciudad' minúscula)
            final zonaLocal = kZonaPorRuta[nombre];
            if (zonaLocal != null) ruta['zona'] = zonaLocal;
            // Enriquecer con campos locales que Firestore normalmente no almacena
            // (consejos, momentoClave, descripciones, hooks, colores, etc.)
            final localData = kRutasData.firstWhere(
              (r) => r['nombre']?.toString() == nombre, orElse: () => {});
            if (localData.isNotEmpty) {
              ruta['consejos']       ??= localData['consejos'];
              ruta['consejosEN']     ??= localData['consejosEN'];
              ruta['momentoClave']   ??= localData['momentoClave'];
              ruta['momentoClaveEN'] ??= localData['momentoClaveEN'];
              ruta['hook']           ??= localData['hook'];
              ruta['hookEN']         ??= localData['hookEN'];
              ruta['descripcion']    ??= localData['descripcion'];
              ruta['descripcionEN']  ??= localData['descripcionEN'];
              ruta['mejorHora']      ??= localData['mejorHora'];
              ruta['tipoExperiencia']   ??= localData['tipoExperiencia'];
              ruta['tipoExperienciaEN'] ??= localData['tipoExperienciaEN'];
              ruta['misionEpica']    ??= localData['misionEpica'];
              ruta['misionEpicaEN']  ??= localData['misionEpicaEN'];
              ruta['color1']         ??= localData['color1'];
              ruta['color2']         ??= localData['color2'];
              ruta['acento']         ??= localData['acento'];
              ruta['tag']            ??= localData['tag'];
              ruta['antesDeSalir']   ??= localData['antesDeSalir'];
              // transporte siempre desde local — Firestore puede tener versión desactualizada
              if (localData['transporte'] != null) ruta['transporte'] = localData['transporte'];
            }
            // Enriquecer con datos de temporada local
            final tempData = kTemporadaPorRuta[nombre];
            if (tempData != null) {
              ruta['temporadaMeses'] ??= tempData['temporadaMeses'];
              ruta['temporadaInicio'] ??= tempData['temporadaInicio'];
              ruta['temporadaFin'] ??= tempData['temporadaFin'];
            }
            // Marcar rutas pausadas
            if (kRutasPausadas.contains(nombre)) {
              ruta['pausada'] ??= true;
            }
            return ruta;
          }).toList();
          // Deduplicar por nombre — si hay docs duplicados en Firestore, tomar el primero
          final seenNombres = <String>{};
          _rutas = _rutas.where((r) {
            final n = r['nombre']?.toString() ?? '';
            if (n.isEmpty || seenNombres.contains(n)) return false;
            seenNombres.add(n);
            return true;
          }).toList();
          debugPrint('✅ RutasService: ${_rutas.length} rutas cargadas de Firestore');
          debugPrint('   Zonas: ${_rutas.map((r) => r["zona"]).toSet()}');
          debugPrint('   Ciudades: ${_rutas.map((r) => r["ciudad"]).toSet()}');
          debugPrint('   Ciudad rutas: ${_rutas.where((r) => r["zona"] == "Ciudad").length}');
          debugPrint('   Alrededores rutas: ${_rutas.where((r) => r["zona"] == "Alrededores").length}');
          _cargado = true;
          _notificar(); // Avisar a la UI que hay datos nuevos
        } else {
          // Firestore respondió pero sin docs — marcar como cargado igual
          // para que el spinner no quede infinito
          debugPrint('⚠️ RutasService: Firestore respondió con 0 docs en colección rutas');
          _cargado = true;
          _notificar();
        }
      } catch (e) {
        debugPrint('⚠️ RutasService: fallback hardcode. ' + e.toString());
        // Marcar como cargado aunque falle para evitar spinner infinito
        _cargado = true;
        _notificar();
      }
    });
  }

  /// Recarga forzada
  void recargar() { _cargado = false; cargarEnBackground(); }

  // ── Helpers de parseo ───────────────────────────────────────────────────

  /// Convierte el campo `sitiosDetalle` de Firestore (que puede ser un JSON
  /// codificado como String o ya una List) en List<dynamic>.
  static List<dynamic> parseSitiosDetalle(dynamic raw) {
    if (raw == null) return [];
    if (raw is List) return raw;
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) return decoded;
      } catch (_) {}
    }
    return [];
  }

  /// Elimina precios concretos del texto de descripción/tip de un sitio.
  static String limpiarPrecioSitio(String texto) {
    String r = texto.replaceAll(RegExp(r'\$[\s]?\d[\d.,]*'), '');
    r = r.replaceAll(RegExp(r'COP[\s]?\d[\d.,]*', caseSensitive: false), '');
    r = r.replaceAll(RegExp(r'\d[\d.,]*[\s]?pesos', caseSensitive: false), '');
    return r.replaceAll(RegExp(r'  +'), ' ').trim();
  }
}

// ─────────────────────────────────────────────────────────────────────────
//  ALIADOS SERVICE — Carga aliados desde Firestore
// ─────────────────────────────────────────────────────────────────────────
class AliadosService {
  static final AliadosService _instance = AliadosService._internal();
  factory AliadosService() => _instance;
  AliadosService._internal();

  List<Map<String, dynamic>> _aliados = [];
  bool _cargado = false;

  void cargarEnBackground() {
    Future.microtask(() async {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('aliados')
            .where('activo', isEqualTo: true)
            .get()
            .timeout(const Duration(seconds: 30));
        if (snap.docs.isNotEmpty) {
          _aliados = snap.docs
              .map((d) { final data = d.data() as Map<String, dynamic>; return <String, dynamic>{'id': d.id, ...data}; })
              .toList();
          _cargado = true;
        }
      } catch (e) {
        debugPrint('⚠️ AliadosService: fallback. ' + e.toString());
      }
    });
  }

  /// Filtra aliados por ciudad activa — evita que aliados de MDE aparezcan en BTA o PPN
  /// Regla: si el aliado tiene campo 'ciudad', solo se muestra si coincide con la ciudad activa.
  /// Si no tiene campo 'ciudad', se considera global (visible en todas).
  List<Map<String, dynamic>> filtradosPorCiudad(String? ciudadActiva) {
    if (!_cargado) return [];
    if (ciudadActiva == null || ciudadActiva.isEmpty) return _aliados;
    return _aliados.where((a) {
      final ciudadAliado = a['ciudad']?.toString().trim() ?? '';
      if (ciudadAliado.isEmpty) return true; // global — visible en todas
      return ciudadAliado.toLowerCase() == ciudadActiva.toLowerCase();
    }).toList();
  }

  /// Busca el aliado asociado a una ruta por nombre
  /// Aliado general de la ruta (sin sitio específico)
  Map<String, dynamic>? aliadoParaRuta(String nombreRuta, {String? ciudadActiva}) {
    final lista = filtradosPorCiudad(ciudadActiva);
    try {
      return lista.firstWhere((a) {
        final sitio = a['sitio']?.toString().trim() ?? '';
        if (sitio.isNotEmpty) return false;
        final rutas = a['rutas'];
        if (rutas is List) {
          return rutas.any((r) => r.toString().trim().toUpperCase() == nombreRuta.trim().toUpperCase());
        }
        return false;
      });
    } catch (_) { return null; }
  }

  /// Aliados asociados a un sitio específico dentro de una ruta
  List<Map<String, dynamic>> aliadosParaSitio(String nombreRuta, String nombreSitio, {String? ciudadActiva}) {
    final lista = filtradosPorCiudad(ciudadActiva);
    return _aliados.where((a) {
      final sitio = a['sitio']?.toString().trim() ?? '';
      if (sitio.isEmpty) return false;
      // Verificar que el aliado pertenece a esta ruta
      final rutas = a['rutas'];
      bool enRuta = false;
      if (rutas is List) {
        enRuta = rutas.any((r) => r.toString().trim().toUpperCase() == nombreRuta.trim().toUpperCase());
      }
      if (!enRuta) return false;
      // Verificar que el sitio coincide
      return sitio.toUpperCase().contains(nombreSitio.trim().toUpperCase()) ||
             nombreSitio.trim().toUpperCase().contains(sitio.toUpperCase());
    }).toList();
  }
}

// Lista global de rutas — accesible desde MapScreen y RouteDetailScreen
// ignore: non_constant_identifier_names
final List<Map<String, dynamic>> kRutasData = [
  // ── Todas las rutas migradas a Firestore (22 jul 2026) ──────────────────
  // Las 15 rutas que estaban aquí fueron migradas y están bloqueadas
  // en migradasAFirestore. Se mantiene la lista vacía para compatibilidad.
  // Para agregar rutas nuevas usar admin.html → Método B o Método E.
  ];
