// lib/services/pasaportes_service.dart
// PasaportesService — lógica de circuitos y progreso de pasaportes
// Extraído de main.dart (Fase 2b · 4-dic-2026)
// ════════════════════════════════════════════════════════════════════════════

import 'dart:async' show unawaited, TimeoutException;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import '../core/constants.dart' show kInsigniaPorRuta, RuteroAnalytics;
import '../models/circuito.dart';
import '../models/nivel_pasaporte.dart';

class PasaportesService {
  static final _cache = <String, List<CircuitoFestival>>{};
  static final _cacheTs = <String, DateTime>{};
  static const _ttl = Duration(minutes: 10);

  static Future<List<CircuitoFestival>> obtenerPorCiudad(String ciudad) async {
    final ahora = DateTime.now();
    if (_cache.containsKey(ciudad) &&
        ahora.difference(_cacheTs[ciudad]!) < _ttl) {
      return _cache[ciudad]!;
    }
    try {
      final snap = await FirebaseFirestore.instance
          .collection('circuitos_festivales')
          .where('ciudad', isEqualTo: ciudad)
          .where('estado', whereIn: ['activo', 'proximo'])
          // NOTA: NO filtrar por pausado==false aquí — documentos sin el campo
          // quedarían excluidos. El filtro se aplica en Dart para manejar null→false.
          .get();

      final circuitos = <CircuitoFestival>[];
      for (final doc in snap.docs) {
        final d = doc.data();
        // Filtro Dart — excluir pausados (null se trata como false → incluir)
        if (d['pausado'] == true) continue;
        final paradasSnap = await FirebaseFirestore.instance
            .collection('circuitos_festivales')
            .doc(doc.id)
            .collection('paradas')
            .orderBy('orden')
            .get();
        final paradas = paradasSnap.docs
            .map((p) => ParadaCircuito.fromFirestore(p.id, p.data()))
            .toList();
        circuitos.add(CircuitoFestival.fromFirestore(doc.id, d, paradas));
      }
      circuitos.sort((a, b) {
        // 1. Activos antes que próximos
        if (a.esActivo && !b.esActivo) return -1;
        if (!a.esActivo && b.esActivo) return 1;
        // 2. Dentro del mismo estado: ordenDisplay (campo Firestore, 1 = primero)
        final porOrden = a.ordenDisplay.compareTo(b.ordenDisplay);
        if (porOrden != 0) return porOrden;
        // 3. Desempate: fechaInicio
        return a.fechaInicio.compareTo(b.fechaInicio);
      });
      _cache[ciudad] = circuitos;
      _cacheTs[ciudad] = ahora;
      return circuitos;
    } catch (e) {
      debugPrint('[PasaportesService] Error: $e');
      return _cache[ciudad] ?? [];
    }
  }

  static Future<Map<String, bool>> progresoCircuito(
      String uid, String circuitoId) async {
    try {
      // Ruta debe coincidir exactamente con registrarCheckIn:
      // usuarios/{uid}/pasaportes/{circuitoId}/paradas/
      final snap = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(uid)
          .collection('pasaportes')
          .doc(circuitoId)
          .collection('paradas')
          .get();
      return {for (final d in snap.docs) d.id: true};
    } catch (_) { return {}; }
  }

  /// true si el último registro tardó más de 15 s en confirmarse (red lenta o sin red).
  /// El dato queda en cola y se sincroniza solo cuando vuelva la conexión.
  /// La pantalla lo lee para avisar al usuario y lo vuelve a poner en false.
  static bool ultimaEscrituraPendienteRed = false;

  static Future<bool> registrarCheckIn({
    required String uid,
    required String circuitoId,
    required String paradaId,
    required bool esConsumo,
    required double latUsuario,
    required double lngUsuario,
    String metodo = 'gps',
    int puntosCheckin = 50,
  }) async {
    try {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();

      // 1. Registrar visita a la parada específica
      final paradaRef = db.collection('usuarios').doc(uid)
          .collection('pasaportes').doc(circuitoId)
          .collection('paradas').doc(paradaId);
      batch.set(paradaRef, {
        'visitado': !esConsumo,
        'consumo': esConsumo,
        'timestamp': FieldValue.serverTimestamp(),
        'metodo': metodo,
        'lat': latUsuario,
        'lng': lngUsuario,
        'puntosCheckin': puntosCheckin,
      }, SetOptions(merge: true));

      // 2. Acumular puntos en el doc del circuito (para ranking del circuito)
      final circuitoRef = db.collection('usuarios').doc(uid)
          .collection('pasaportes').doc(circuitoId);
      batch.set(circuitoRef, {
        'puntosTotal': FieldValue.increment(puntosCheckin),
        'uid': uid,
        'circuitoId': circuitoId,
        'ultimaActividad': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 3. Sumar al perfil global del usuario — mismo esquema que guardarProgreso()
      //    Cada parada del circuito cuenta como un sitio visitado en la app
      final usuarioRef = db.collection('usuarios').doc(uid);
      batch.set(usuarioRef, {
        'sitiosVisitados': FieldValue.increment(1),
        'puntosTotal':     FieldValue.increment(puntosCheckin),
      }, SetOptions(merge: true));

      // 4. Contadores desnormalizados en la parada del circuito — para métricas y reporte mensual
      //    visitasTotal:     total acumulado de check-ins en esta parada
      //    visitantesMes:    mapa {YYYY-MM: N} — visitas por mes calendario
      //    ultimaVisita:     timestamp de la última visita
      //    uidsMes:          array con UIDs del mes actual (para visitantes únicos)
      //    La Cloud Function del reporte lee estos campos directamente sin
      //    necesidad de recorrer subcollecciones de usuarios.
      final mesActual = '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}';
      final paradaCircuitoRef = db
          .collection('circuitos_festivales').doc(circuitoId)
          .collection('paradas').doc(paradaId);
      batch.set(paradaCircuitoRef, {
        'visitasTotal':              FieldValue.increment(1),
        'visitasMes.$mesActual':     FieldValue.increment(1),
        'ultimaVisita':              FieldValue.serverTimestamp(),
        'uidsMes.$mesActual':        FieldValue.arrayUnion([uid]),
      }, SetOptions(merge: true));

      ultimaEscrituraPendienteRed = false;
      try {
        await batch.commit().timeout(const Duration(seconds: 15));
      } on TimeoutException {
        // No se reintenta: la escritura queda en cola y se sincroniza sola.
        // Reintentar duplicaría los puntos.
        ultimaEscrituraPendienteRed = true;
        debugPrint('⚠️ registrarCheckIn: sin confirmación en 15 s — queda en cola');
      }

      // 📊 Analytics — check-in exitoso
      unawaited(RuteroAnalytics.checkinExitoso(
        circuitoId: circuitoId,
        paradaId: paradaId,
        metodo: metodo,
        paradaNumero: 0, // 0 = posición desconocida en este punto; se enriquece desde la UI si se necesita
      ));

      return true;
    } catch (_) { return false; }
  }

  // Completar circuito: insignia + bono global + rutasCompletadas
  static Future<void> completarCircuito({
    required String uid,
    required String circuitoId,
    required String nombreCircuito,
    required String emojiCircuito,
  }) async {
    try {
      final db  = FirebaseFirestore.instance;
      final ref = db.collection('usuarios').doc(uid);

      // Bono global al completar (mismo esquema que completar una ruta)
      await ref.set({
        'rutasCompletadas': FieldValue.increment(1),
        'puntosTotal':      FieldValue.increment(50),
      }, SetOptions(merge: true));

      // Marcar circuito como completado (para mapa y logros)
      await ref.collection('rutasCompletadas').doc(circuitoId).set({
        'fechaCompletada': FieldValue.serverTimestamp(),
        'tipo': 'circuito',
      }, SetOptions(merge: true));

      // Desbloquear insignia del circuito
      final img = kInsigniaPorRuta[circuitoId] ?? '';
      await ref.collection('insignias').doc(circuitoId).set({
        'rutaNombre':        circuitoId,
        'nombre':            nombreCircuito,
        'emoji':             emojiCircuito,
        'insigniaImg':       img,
        'puntos':            350,
        'fechaDesbloqueada': FieldValue.serverTimestamp(),
        'tipo':              'circuito',
      }, SetOptions(merge: true));

      debugPrint('🏆 Circuito $circuitoId completado — insignia + bono global otorgados');
    } catch (e) {
      debugPrint('⚠️ completarCircuito error: $e');
    }
  }

  // Ranking: top 20 exploradores de un circuito
  static Future<List<Map<String, dynamic>>> rankingCircuito(
      String circuitoId) async {
    try {
      final db = FirebaseFirestore.instance;
      final ranking = <Map<String, dynamic>>[];

      // 1) Intentar collectionGroup — requiere índice en Firestore
      bool collGroupOk = false;
      try {
        final snap = await db.collectionGroup('pasaportes')
            .where('circuitoId', isEqualTo: circuitoId)
            .orderBy('puntosTotal', descending: true)
            .limit(20)
            .get();
        for (final doc in snap.docs) {
          final data = doc.data();
          final uid = data['uid']?.toString().trim().isNotEmpty == true
              ? data['uid'] as String
              : doc.reference.parent.parent?.id ?? '';
          if (uid.isEmpty) continue;
          final userDoc = await db.collection('usuarios').doc(uid).get();
          final userData = userDoc.data() ?? {};
          final nombre = _nombreUsuario(userData);
          ranking.add({
            'uid': uid,
            'nombre': nombre,
            'foto': userData['foto']?.toString() ?? userData['photoURL']?.toString() ?? '',
            'puntosTotal': (data['puntosTotal'] as num?)?.toInt() ?? 0,
          });
        }
        collGroupOk = ranking.isNotEmpty || snap.docs.isNotEmpty;
      } catch (e) {
        debugPrint('ℹ️ collectionGroup no disponible, usando fallback: $e');
      }

      // 2) Fallback: recorrer usuarios y buscar el pasaporte directamente
      if (!collGroupOk) {
        final usuariosSnap = await db.collection('usuarios').limit(100).get();
        final futures = usuariosSnap.docs.map((uDoc) async {
          try {
            final pasDoc = await db
                .collection('usuarios').doc(uDoc.id)
                .collection('pasaportes').doc(circuitoId).get();
            if (!pasDoc.exists) return null;
            final data = pasDoc.data()!;
            final userData = uDoc.data();
            final nombre = _nombreUsuario(userData);
            return {
              'uid': uDoc.id,
              'nombre': nombre,
              'foto': userData['foto']?.toString() ?? userData['photoURL']?.toString() ?? '',
              'puntosTotal': (data['puntosTotal'] as num?)?.toInt() ?? 0,
            };
          } catch (_) { return null; }
        });
        final results = await Future.wait(futures);
        for (final r in results) {
          if (r != null) ranking.add(r);
        }
      }

      ranking.sort((a, b) =>
          (b['puntosTotal'] as int).compareTo(a['puntosTotal'] as int));
      return ranking.take(20).toList();
    } catch (e) {
      debugPrint('⚠️ rankingCircuito error: $e');
      return [];
    }
  }

  /// Posición del usuario en el ranking de un circuito, aunque esté fuera del top 20.
  /// Usa conteos (count) sobre el mismo índice del ranking: no descarga usuarios.
  /// Devuelve null si no hay pasaporte, si no hay datos suficientes o si falla
  /// (la pantalla usa entonces su cálculo anterior con el top 20).
  /// Claves: posicion, puntos, total, ptsSiguiente (null si es #1).
  static Future<Map<String, dynamic>?> miPosicionRanking(
      String circuitoId, String uid) async {
    try {
      final db = FirebaseFirestore.instance;
      final miDoc = await db.collection('usuarios').doc(uid)
          .collection('pasaportes').doc(circuitoId).get();
      if (!miDoc.exists) return null;
      final misPuntos = (miDoc.data()?['puntosTotal'] as num?)?.toInt() ?? 0;

      final base = db.collectionGroup('pasaportes')
          .where('circuitoId', isEqualTo: circuitoId);
      final totalSnap = await base.count().get();
      final total = totalSnap.count ?? 0;
      if (total == 0) return null;
      final arribaSnap = await base
          .where('puntosTotal', isGreaterThan: misPuntos).count().get();
      final arriba = arribaSnap.count ?? 0;

      int? ptsSiguiente;
      if (arriba > 0) {
        final sig = await base
            .where('puntosTotal', isGreaterThan: misPuntos)
            .orderBy('puntosTotal')
            .limit(1)
            .get();
        if (sig.docs.isNotEmpty) {
          ptsSiguiente = (sig.docs.first.data()['puntosTotal'] as num?)?.toInt();
        }
      }
      return {
        'posicion': arriba + 1,
        'puntos': misPuntos,
        'total': total < arriba + 1 ? arriba + 1 : total,
        'ptsSiguiente': ptsSiguiente,
      };
    } catch (e) {
      debugPrint('ℹ️ miPosicionRanking no disponible: $e');
      return null;
    }
  }

  static String _nombreUsuario(Map<String, dynamic> data) {
    final n = (data['nombre'] as String?)?.trim() ?? '';
    if (n.isNotEmpty) return n;
    final d = (data['displayName'] as String?)?.trim() ?? '';
    if (d.isNotEmpty) return d;
    final e = (data['email'] as String?)?.trim() ?? '';
    if (e.isNotEmpty) return e.split('@').first;
    return 'Rutero';
  }

  static Future<bool> registrarTrivia({
    required String uid,
    required String circuitoId,
    required String paradaId,
    required bool acertada,
    required int opcionElegida,
    required int puntosBonus,
  }) async {
    try {
      final ref = FirebaseFirestore.instance
          .collection('usuarios')
          .doc(uid)
          .collection('pasaportes')
          .doc(circuitoId)
          .collection('paradas')
          .doc(paradaId);
      await ref.set({
        'trivia': {
          'acertada': acertada,
          'opcionElegida': opcionElegida,
          'puntosBonus': acertada ? puntosBonus : 0,
          'timestamp': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));
      // Actualizar puntos totales del usuario en el circuito
      final circuitoRef = FirebaseFirestore.instance
          .collection('usuarios')
          .doc(uid)
          .collection('pasaportes')
          .doc(circuitoId);
      await circuitoRef.set({
        'puntosTotal': FieldValue.increment(acertada ? puntosBonus : 0),
      }, SetOptions(merge: true));
      return true;
    } catch (_) { return false; }
  }

  // ── Notificaciones FCM por circuito ────────────────────────────────────────

  /// Suscribe al topic FCM del circuito.
  /// Topic: 'circuito-{circuitoId}' — ej: 'circuito-rock-mde-2026'
  static Future<void> suscribirFCMCircuito(String circuitoId) async {
    try {
      final topic = 'circuito-${circuitoId.replaceAll('_', '-')}';
      await FirebaseMessaging.instance.subscribeToTopic(topic);
      debugPrint('✅ FCM: suscrito a $topic');
    } catch (e) {
      debugPrint('⚠️ FCM subscribeToTopic error: $e');
    }
  }

  /// Desuscribe del topic FCM del circuito.
  static Future<void> desuscribirFCMCircuito(String circuitoId) async {
    try {
      final topic = 'circuito-${circuitoId.replaceAll('_', '-')}';
      await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
      debugPrint('✅ FCM: desuscrito de $topic');
    } catch (e) {
      debugPrint('⚠️ FCM unsubscribeFromTopic error: $e');
    }
  }

  // ── Niveles Rock desde Firestore ───────────────────────────────────────────

  /// Caché en memoria de los niveles Rock (se recarga si tiene > 30 min).
  /// Documento Firestore: configuracion/niveles_rock
  /// Campos:
  ///   niveles: [ { numero, nombre, emoji, minBares, siguiente, descripcion } ]
  ///   totalBares: int  (para hacer que "Leyenda" sea siempre el total actual)
  static List<NivelPasaporte>? _nivelesRockCache;
  static DateTime? _nivelesRockCacheTs;
  static const _nivelesRockTTL = Duration(minutes: 30);

  static Future<List<NivelPasaporte>> obtenerNivelesRock() async {
    final ahora = DateTime.now();
    if (_nivelesRockCache != null &&
        _nivelesRockCacheTs != null &&
        ahora.difference(_nivelesRockCacheTs!) < _nivelesRockTTL) {
      return _nivelesRockCache!;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('configuracion')
          .doc('niveles_rock')
          .get();
      if (!doc.exists) {
        _nivelesRockCache = NivelPasaporte.nivelesRock;
        _nivelesRockCacheTs = ahora;
        return _nivelesRockCache!;
      }
      final data = doc.data()!;
      final totalBares = (data['totalBares'] as num?)?.toInt() ?? 10;
      final rawLista = data['niveles'] as List<dynamic>? ?? [];
      if (rawLista.isEmpty) {
        _nivelesRockCache = NivelPasaporte.nivelesRock;
        _nivelesRockCacheTs = ahora;
        return _nivelesRockCache!;
      }
      final lista = rawLista.map((e) {
        final m = e as Map<String, dynamic>;
        final numero = (m['numero'] as num).toInt();
        // El último nivel siempre usa totalBares como umbral (Leyenda dinámica)
        final minBares = (m['minBares'] as num?)?.toInt() ??
            (m['minMuseos'] as num?)?.toInt() ?? 0;
        final esFinal = (m['siguiente'] as num?)?.toInt() == 0;
        return NivelPasaporte(
          numero: numero,
          nombre: m['nombre'] as String? ?? 'Nivel $numero',
          emoji: m['emoji'] as String? ?? '🎸',
          descripcion: m['descripcion'] as String? ?? '',
          minMuseos: esFinal ? totalBares : minBares,
          siguiente: (m['siguiente'] as num?)?.toInt() ?? 0,
        );
      }).toList();
      lista.sort((a, b) => a.numero.compareTo(b.numero));
      _nivelesRockCache = lista;
      _nivelesRockCacheTs = ahora;
      debugPrint('✅ Niveles Rock cargados desde Firestore (${lista.length} niveles, totalBares=$totalBares)');
      return lista;
    } catch (e) {
      debugPrint('⚠️ obtenerNivelesRock error: $e — usando fallback local');
      _nivelesRockCache = NivelPasaporte.nivelesRock;
      _nivelesRockCacheTs = ahora;
      return _nivelesRockCache!;
    }
  }

  /// Calcula el nivel Rock de un usuario dado el número de bares visitados.
  /// Llama a [obtenerNivelesRock] para usar la lista dinámica de Firestore.
  static Future<NivelPasaporte> calcularNivelRock(int baresVisitados) async {
    final niveles = await obtenerNivelesRock();
    NivelPasaporte actual = niveles.first;
    for (final n in niveles) {
      if (baresVisitados >= n.minMuseos) actual = n;
    }
    return actual;
  }

  // ── Niveles Sushi desde Firestore ─────────────────────────────────────────

  /// Caché en memoria de los niveles Sushi (se recarga si tiene > 30 min).
  /// Documento Firestore: configuracion/niveles_sushi
  /// Campos:
  ///   niveles: [ { numero, nombre, emoji, minBares, siguiente, descripcion } ]
  static List<NivelPasaporte>? _nivelesSushiCache;
  static DateTime? _nivelesSushiCacheTs;
  static const _nivelesSushiTTL = Duration(minutes: 30);

  static Future<List<NivelPasaporte>> obtenerNivelesSushi() async {
    final ahora = DateTime.now();
    if (_nivelesSushiCache != null &&
        _nivelesSushiCacheTs != null &&
        ahora.difference(_nivelesSushiCacheTs!) < _nivelesSushiTTL) {
      return _nivelesSushiCache!;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('configuracion')
          .doc('niveles_sushi')
          .get();
      if (!doc.exists) {
        _nivelesSushiCache = NivelPasaporte.nivelesSushi;
        _nivelesSushiCacheTs = ahora;
        return _nivelesSushiCache!;
      }
      final data = doc.data()!;
      final rawLista = data['niveles'] as List<dynamic>? ?? [];
      if (rawLista.isEmpty) {
        _nivelesSushiCache = NivelPasaporte.nivelesSushi;
        _nivelesSushiCacheTs = ahora;
        return _nivelesSushiCache!;
      }
      final lista = rawLista.map((e) {
        final m = e as Map<String, dynamic>;
        final numero = (m['numero'] as num).toInt();
        final minBares = (m['minBares'] as num?)?.toInt() ??
            (m['minMuseos'] as num?)?.toInt() ?? 0;
        return NivelPasaporte(
          numero: numero,
          nombre: m['nombre'] as String? ?? 'Nivel $numero',
          emoji: m['emoji'] as String? ?? '🍣',
          descripcion: m['descripcion'] as String? ?? '',
          minMuseos: minBares,
          siguiente: (m['siguiente'] as num?)?.toInt() ?? 0,
        );
      }).toList();
      lista.sort((a, b) => a.numero.compareTo(b.numero));
      _nivelesSushiCache = lista;
      _nivelesSushiCacheTs = ahora;
      debugPrint('✅ Niveles Sushi cargados desde Firestore (${lista.length} niveles)');
      return lista;
    } catch (e) {
      debugPrint('⚠️ obtenerNivelesSushi error: $e — usando fallback local');
      _nivelesSushiCache = NivelPasaporte.nivelesSushi;
      _nivelesSushiCacheTs = ahora;
      return _nivelesSushiCache!;
    }
  }

  /// Calcula el nivel Sushi de un usuario dado el número de restaurantes visitados.
  /// Llama a [obtenerNivelesSushi] para usar la lista dinámica de Firestore.
  static Future<NivelPasaporte> calcularNivelSushi(int restaurantesVisitados) async {
    final niveles = await obtenerNivelesSushi();
    NivelPasaporte actual = niveles.first;
    for (final n in niveles) {
      if (restaurantesVisitados >= n.minMuseos) actual = n;
    }
    return actual;
  }

  // ── Sistema de pines físicos Rock ─────────────────────────────────────────
  //
  // Niveles que habilitan un pin físico (nombre exacto del nivel en NivelPasaporte):
  //   'Rockero'            → Pin Rocker  🎸
  //   'Referente'          → Pin Referente 🤟
  //   'Leyenda del Rock MDE' → Pin Leyenda 💀
  //
  // Firestore: usuarios/{uid}/pines_rock/{nivelNombre}
  //   canjeado:    bool   → si ya se entregó el pin
  //   tokenId:     String → ID del documento de tokens usado
  //   paradaId:    String → bar donde se escaneó
  //   circuitoId:  String → circuito (siempre 'rock_mde')
  //   timestamp:   Timestamp → momento del canje
  //   bartenderId: String → uid del bartender que escaneó

  /// Nombres de niveles que otorgan pin físico (en orden de escala).
  static const List<String> nivelesConPin = [
    'Rockero',
    'Referente',
    'Leyenda del Rock MDE',
  ];

  /// Proporciones fijas de cada pin respecto al total de bares del circuito.
  /// Leyenda siempre es 100% (totalBares).
  static const Map<String, double> _proporcionPin = {
    'Rockero':              0.40,
    'Referente':            0.80,
    'Leyenda del Rock MDE': 1.00,
  };

  /// Emoji y descripción base de cada pin.
  static const Map<String, Map<String, String>> infoPines = {
    'Rockero':              {'emoji': '🎸', 'pin': 'Pin Rocker',   'desc': 'Visitaste el 40% del Circuito Rock MDE'},
    'Referente':            {'emoji': '🤟', 'pin': 'Pin Referente','desc': 'Visitaste el 80% del Circuito Rock MDE'},
    'Leyenda del Rock MDE': {'emoji': '💀', 'pin': 'Pin Leyenda',  'desc': 'Completaste el Circuito Rock MDE 🤘'},
  };

  /// Calcula el umbral de bares necesarios para cada pin dado el total actual.
  /// Siempre redondea hacia arriba para que sea exigente, excepto Leyenda = exacto.
  static int umbralPin(String nivelNombre, int totalBares) {
    if (totalBares <= 0) return 1;
    final prop = _proporcionPin[nivelNombre] ?? 1.0;
    if (prop >= 1.0) return totalBares; // Leyenda = totalidad
    return (totalBares * prop).ceil().clamp(1, totalBares - 1);
  }

  /// Devuelve true si el usuario (con [baresVisitados]) ya tiene derecho
  /// al pin [nivelNombre], teniendo en cuenta el total actual de bares.
  static bool pinDesbloqueado(String nivelNombre, int baresVisitados, int totalBares) {
    return baresVisitados >= umbralPin(nivelNombre, totalBares);
  }

  /// Descripción dinámica del pin con el umbral actual.
  static String descPin(String nivelNombre, int totalBares) {
    if (nivelNombre == 'Leyenda del Rock MDE') return 'Completaste el Circuito Rock MDE 🤘';
    final u = umbralPin(nivelNombre, totalBares);
    return 'Visitaste $u de $totalBares bares del Circuito Rock MDE';
  }

  /// Lee el estado de los pines del usuario.
  /// Retorna un Map: { nivelNombre → { canjeado, tokenId, paradaId, timestamp } }
  static Future<Map<String, Map<String, dynamic>>> estadoPinesRock(String uid) async {
    final resultado = <String, Map<String, dynamic>>{};
    if (uid.isEmpty) return resultado;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('usuarios').doc(uid)
          .collection('pines_rock')
          .get();
      for (final doc in snap.docs) {
        resultado[doc.id] = doc.data();
      }
    } catch (e) {
      debugPrint('⚠️ estadoPinesRock error: $e');
    }
    return resultado;
  }

  /// Genera (o recupera) el token QR para un nivel específico.
  /// Crea el doc en:  tokens_pines/{tokenId}
  ///   uid:         String
  ///   nivel:       String  (nombre del nivel, ej. 'Rockero')
  ///   circuitoId:  String
  ///   canjeado:    bool (false)
  ///   creadoEn:    Timestamp
  ///   expiresAt:   Timestamp (24h desde creación)
  ///
  /// Si el pin ya fue canjeado, retorna null.
  /// Si ya hay un token válido y no expirado, lo retorna.
  static Future<String?> obtenerTokenPin({
    required String uid,
    required String nivel,
    required String circuitoId,
    String paradaId = '',      // bar donde se genera el QR (para mostrar en validar-pin.html)
    int totalBares = 10,       // se pasa desde _PinQRScreen para guardar en el token
    int baresVisitados = 0,
  }) async {
    if (uid.isEmpty || !nivelesConPin.contains(nivel)) return null;
    final db = FirebaseFirestore.instance;
    try {
      // Verificar si el pin ya fue canjeado
      final estadoDoc = await db
          .collection('usuarios').doc(uid)
          .collection('pines_rock').doc(nivel)
          .get();
      if (estadoDoc.exists && estadoDoc.data()?['canjeado'] == true) return null;

      // Buscar token existente no expirado y no canjeado
      // Nota: no filtramos 'canjeado' en la query para evitar requerir índice compuesto.
      // El filtro se aplica en memoria junto con la validación de expiresAt.
      final ahora = Timestamp.now();
      final snap = await db
          .collection('tokens_pines')
          .where('uid', isEqualTo: uid)
          .where('nivel', isEqualTo: nivel)
          .limit(5)
          .get();

      for (final doc in snap.docs) {
        final data = doc.data();
        if (data['canjeado'] == true) continue; // ya canjeado → ignorar
        final exp = data['expiresAt'] as Timestamp?;
        if (exp != null && exp.compareTo(ahora) > 0) {
          return doc.id; // token válido existente
        }
      }

      // Crear nuevo token — incluye snapshot del umbral en el momento del canje
      final nuevoRef = db.collection('tokens_pines').doc();
      await nuevoRef.set({
        'uid':           uid,
        'nivel':         nivel,
        'circuitoId':    circuitoId,
        if (paradaId.isNotEmpty) 'paradaId': paradaId,
        'canjeado':      false,
        'creadoEn':      FieldValue.serverTimestamp(),
        'expiresAt':     Timestamp.fromDate(
            DateTime.now().add(const Duration(hours: 24))),
        // Auditoría: estado del circuito cuando se generó el QR
        'totalBares':    totalBares,
        'baresVisitados': baresVisitados,
        'umbralAlGenerar': umbralPin(nivel, totalBares),
      });
      debugPrint('✅ Token pin creado: ${nuevoRef.id} para $nivel '
          '($baresVisitados/$totalBares bares, umbral ${umbralPin(nivel, totalBares)})');
      return nuevoRef.id;
    } catch (e) {
      debugPrint('⚠️ obtenerTokenPin error: $e');
      return null;
    }
  }
}
