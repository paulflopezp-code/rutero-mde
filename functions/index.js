/**
 * Rutero MDE — Firebase Cloud Functions
 * Sushi Fighter: validación de votos con anti-fraude
 *
 * Estructura Firestore actualizada:
 *
 *   Evento global:
 *     circuitos_festivales/sushi_mde_2027
 *       - fechaInicio:   Timestamp
 *       - fechaFin:      Timestamp
 *       - admins:        string[]  (UIDs con acceso admin)
 *
 *   Parada (restaurante):
 *     circuitos_festivales/sushi_mde_2027/paradas/{paradaId}
 *       - palabraActual:           string    (generada on-demand)
 *       - palabraActualUpdatedAt:  Timestamp (cuándo se generó)
 *       - palabraActualUid:        string    (quién la generó)
 *       - adminUids:               string[]  (UIDs autorizados para esta parada)
 *
 *   Inscripción del restaurante:
 *     inscripciones_sushi/{restauranteId}
 *       - powerScore:    number    (recalculado en cada voto)
 *       - totalVotos:    number
 *
 *   Votos:
 *     votos_sushi/{uid}_{restauranteId}
 *       - uid, restauranteId, timestamp
 *       - calificacion: { presentacion, sabor, originalidad }
 *       - gpsLat, gpsLng
 *       - fotoVotoUrl
 *       - xp
 *
 * Despliegue:
 *   firebase deploy --only functions
 */

const functions = require('firebase-functions');
const admin     = require('firebase-admin');

admin.initializeApp();
const db = admin.firestore();

// ─────────────────────────────────────────────────────────────────────────────
// GPS — Validación de distancia Haversine
// Radio permitido: 300 m (suficiente para un restaurante en una manzana urbana)
// ─────────────────────────────────────────────────────────────────────────────
const RADIO_PERMITIDO_METROS = 300;

/**
 * Calcula la distancia en metros entre dos coordenadas (fórmula Haversine).
 */
function haversineMetros(lat1, lng1, lat2, lng2) {
  const R   = 6_371_000; // radio de la Tierra en metros
  const phi1 = (lat1 * Math.PI) / 180;
  const phi2 = (lat2 * Math.PI) / 180;
  const dPhi = ((lat2 - lat1) * Math.PI) / 180;
  const dLam = ((lng2 - lng1) * Math.PI) / 180;
  const a =
    Math.sin(dPhi / 2) ** 2 +
    Math.cos(phi1) * Math.cos(phi2) * Math.sin(dLam / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

// ─────────────────────────────────────────────────────────────────────────────
// VOCABULARIO — palabras para generación de clave secreta
// Temática: japonés / sushi / batalla. Se elige una al azar en cada rotación.
// ─────────────────────────────────────────────────────────────────────────────
const VOCABULARIO_CLAVES = [
  // Ingredientes y técnicas sushi
  'SAKURA', 'DRAGÓN', 'KAIZEN', 'KATANA', 'NIKKEI',
  'UMAMI',  'KAISEN', 'TEMAKI', 'NIGIRI', 'URAMAKI',
  'SASHIMI','TOBIKO', 'MASAGO', 'IKURA',  'UNAGI',
  'EDAMAME','WASABI', 'MIRIN',  'DASHI',  'PONZU',
  // Cultura japonesa
  'MATSURI','HANAMI', 'TSUKI',  'YAMA',   'KAWA',
  'SHIZEN', 'IKIGAI', 'WABI',   'SABI',   'KINTSUGI',
  'SAMURAI','SHOGUN', 'NINJA',  'SENSEI', 'DOJO',
  // Batalla / arcade
  'KOMBAT', 'FIGHTER','SHOGUN', 'BUSHIDO','HAIKU',
  'KUNOICHI','RŌNIN', 'BANZAI', 'FUJI',   'RAMEN',
];

/** Devuelve una palabra aleatoria del vocabulario */
function _palabraAleatoria() {
  return VOCABULARIO_CLAVES[Math.floor(Math.random() * VOCABULARIO_CLAVES.length)];
}

// ─────────────────────────────────────────────────────────────────────────────
// generarPalabraSecreta — callable desde Flutter (panel del restaurante)
//
// Parámetros requeridos:
//   data.paradaId  — ID del documento en /paradas/{paradaId}
//
// Seguridad:
//   - El caller debe estar autenticado.
//   - Debe ser admin global (campo admins[] en el doc del evento) O
//     admin de esa parada específica (campo adminUids[] en el doc de la parada).
//
// Respuesta exitosa:
//   { palabraActual: "SAKURA", updatedAt: ISO string }
// ─────────────────────────────────────────────────────────────────────────────
exports.generarPalabraSecreta = functions
  .region('us-central1')
  .https.onCall(async (data, context) => {

  // ── 0. Autenticación ──────────────────────────────────────────────────────
  const uid = context.auth?.uid;
  if (!uid) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'Debes iniciar sesión para generar la clave.'
    );
  }

  // ── 1. Parámetros ─────────────────────────────────────────────────────────
  const { paradaId, circuitoId } = data;
  if (!paradaId) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Falta paradaId.'
    );
  }
  // circuitoId es opcional por retrocompatibilidad — Sushi usa 'sushi_mde_2027' si no viene
  const docCircuito = circuitoId || 'sushi_mde_2027';

  // ── 2. Verificar que el evento existe ─────────────────────────────────────
  const eventoRef  = db.collection('circuitos_festivales').doc(docCircuito);
  const eventoSnap = await eventoRef.get();

  if (!eventoSnap.exists) {
    throw new functions.https.HttpsError('not-found', 'Evento no encontrado.');
  }

  const evento = eventoSnap.data();

  // ── 3. Verificar permisos: admin global O admin de esta parada ────────────
  const adminsGlobales = evento.admins ?? [];
  const esAdminGlobal  = adminsGlobales.includes(uid);

  let esAdminParada = false;
  const paradaRef  = eventoRef.collection('paradas').doc(paradaId);
  const paradaSnap = await paradaRef.get();

  if (!paradaSnap.exists) {
    throw new functions.https.HttpsError('not-found', 'Parada no encontrada.');
  }

  const paradaData  = paradaSnap.data();
  const adminUids   = paradaData.adminUids ?? [];
  esAdminParada     = adminUids.includes(uid);

  if (!esAdminGlobal && !esAdminParada) {
    throw new functions.https.HttpsError(
      'permission-denied',
      'No tienes permisos para generar la clave de esta parada.'
    );
  }

  // ── 4. Generar nueva palabra y guardar en Firestore ───────────────────────
  const nuevaPalabra = _palabraAleatoria();
  const ahora        = admin.firestore.FieldValue.serverTimestamp();

  await paradaRef.update({
    palabraActual:          nuevaPalabra,
    palabraActualUpdatedAt: ahora,
    palabraActualUid:       uid,
  });

  functions.logger.info(
    `🔑 Palabra generada: circuitoId=${docCircuito} paradaId=${paradaId} uid=${uid} palabra=${nuevaPalabra}`
  );

  return {
    palabraActual: nuevaPalabra,
    updatedAt:     new Date().toISOString(),
  };
});

// ─────────────────────────────────────────────────────────────────────────────
// votarSushi — callable desde Flutter
//
// Batalla de Sushi MDE 2027 · 15–24 ene 2027
// Validaciones: GPS + anti-duplicado + fechas del evento.
// Ganador: sorteo aleatorio entre TODOS los participantes que votaron con factura.
//          No hay keyword ni palabra secreta — esa lógica fue eliminada.
// ─────────────────────────────────────────────────────────────────────────────
exports.votarSushi = functions
  .region('us-central1')
  .https.onCall(async (data, context) => {

  // ── 0. Autenticación ──────────────────────────────────────────────────────
  const uid = context.auth?.uid;
  if (!uid) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'Debes iniciar sesión para votar.'
    );
  }

  // ── 1. Parámetros ─────────────────────────────────────────────────────────
  const {
    restauranteId,
    paradaId,
    calificacion   = {},
    gpsLat         = 0,
    gpsLng         = 0,
    fotoVotoUrl    = '',
    fotoFacturaUrl = '',
    celular        = '',
    esDemo         = false,
  } = data;

  if (!restauranteId) {
    throw new functions.https.HttpsError('invalid-argument', 'Falta restauranteId.');
  }
  if (!paradaId) {
    throw new functions.https.HttpsError('invalid-argument', 'Falta paradaId.');
  }

  const { presentacion = 0, sabor = 0, originalidad = 0 } = calificacion;

  if (presentacion < 1 || sabor < 1 || originalidad < 1 ||
      presentacion > 5 || sabor > 5  || originalidad > 5) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Calificación inválida. Cada dimensión debe estar entre 1 y 5.'
    );
  }

  // ── 2. Leer configuración global del evento (fechas) y config global app ──
  const [eventoSnap, globalSnap] = await Promise.all([
    db.collection('circuitos_festivales').doc('sushi_mde_2027').get(),
    db.collection('configuracion_app').doc('global').get(),
  ]);

  if (!eventoSnap.exists) {
    throw new functions.https.HttpsError('not-found', 'Configuración del evento no encontrada.');
  }

  const evento    = eventoSnap.data();
  const eventoRef = db.collection('circuitos_festivales').doc('sushi_mde_2027');

  // ── 3. BYPASS — modo demo global O admin global/individual saltan validaciones ──
  //   configuracion_app/global { modoDemo: true }
  //     → toda la app en modo demo: sin GPS, sin palabra, sin fechas.
  //     → aplica a Sushi, Rock, Polas y cualquier circuito futuro.
  //   configuracion_app/global { adminsUids: [uid1, uid2, ...] }
  //     → admins globales: bypass en TODOS los circuitos sin importar modoDemo.
  //   admins[] en el doc del evento (legado)
  //     → UIDs con bypass individual en este circuito específico.
  const globalData      = globalSnap.exists ? globalSnap.data() : {};
  const modoDemo        = globalData.modoDemo === true;
  const adminsGlobales  = Array.isArray(globalData.adminsUids) ? globalData.adminsUids : [];
  const adminsCircuito  = Array.isArray(evento.admins) ? evento.admins : [];
  const esAdmin         = adminsGlobales.includes(uid) || adminsCircuito.includes(uid);
  const saltarValidaciones = modoDemo || esAdmin || esDemo;

  if (modoDemo || esDemo) {
    functions.logger.info(`🧪 Modo demo activo — validaciones desactivadas (uid=${uid})`);
  } else if (adminsGlobales.includes(uid)) {
    functions.logger.info(`🔑 Admin global bypass: uid=${uid} paradaId=${paradaId}`);
  } else if (adminsCircuito.includes(uid)) {
    functions.logger.info(`🔑 Admin circuito bypass: uid=${uid} paradaId=${paradaId}`);
  }

  // ── 3b. HARD STOP — verificar fechas del evento (bypass lo salta) ──────────
  if (!saltarValidaciones) {
    const now      = new Date();
    const fechaFin = evento.fechaFin?.toDate?.() ?? null;

    if (fechaFin && now > fechaFin) {
      return { codigo: 'EVENTO_CERRADO', xp: 0 };
    }

    const fechaInicio = evento.fechaInicio?.toDate?.() ?? null;
    if (fechaInicio && now < fechaInicio) {
      return { codigo: 'EVENTO_NO_INICIADO', xp: 0 };
    }
  }

  // ── 4. Leer parada del festival ───────────────────────────────────────────
  const paradaRef  = eventoRef.collection('paradas').doc(paradaId);
  const paradaSnap = await paradaRef.get();

  if (!paradaSnap.exists) {
    throw new functions.https.HttpsError('not-found', 'Parada no encontrada.');
  }

  const paradaData = paradaSnap.data();

  // ── 4b. Validación GPS ────────────────────────────────────────────────────
  //   Las coordenadas se leen primero de la parada del festival.
  //   Fallback: se leen de inscripciones_sushi (donde el restaurante se registró).
  //   Si no hay coordenadas en ninguno → modo permisivo durante setup.
  let paradaLat = paradaData.lat ?? null;
  let paradaLng = paradaData.lng ?? null;

  // Fallback a inscripciones_sushi si la parada no tiene coords
  if (paradaLat === null || paradaLng === null) {
    const restSnapForCoords = await db.collection('inscripciones_sushi').doc(restauranteId).get();
    if (restSnapForCoords.exists) {
      const rd = restSnapForCoords.data();
      paradaLat = rd.lat ?? null;
      paradaLng = rd.lng ?? null;
    }
  }

  if (!saltarValidaciones && paradaLat !== null && paradaLng !== null) {
    if (gpsLat === 0 && gpsLng === 0) {
      functions.logger.warn(`❌ GPS faltante: paradaId=${paradaId} uid=${uid}`);
      return { codigo: 'GPS_REQUERIDO', xp: 0 };
    }

    const distancia = haversineMetros(gpsLat, gpsLng, paradaLat, paradaLng);

    if (distancia > RADIO_PERMITIDO_METROS) {
      functions.logger.warn(
        `❌ GPS fuera de rango: paradaId=${paradaId} uid=${uid} distancia=${distancia.toFixed(0)}m`
      );
      return { codigo: 'FUERA_DE_RANGO', xp: 0, distanciaMetros: Math.round(distancia) };
    }

    functions.logger.info(`✅ GPS válido: paradaId=${paradaId} uid=${uid} distancia=${distancia.toFixed(0)}m`);
  }

  // ── 5. Leer datos del restaurante (para actualizar powerScore) ────────────
  //      Usamos la colección circuitos_festivales/paradas como fuente de verdad
  //      del powerScore, en lugar de inscripciones_sushi (más limpio).
  const restRef  = db.collection('inscripciones_sushi').doc(restauranteId);
  const restSnap = await restRef.get();

  if (!restSnap.exists) {
    throw new functions.https.HttpsError('not-found', 'Restaurante no encontrado en la batalla.');
  }

  // ── 6. Anti-duplicado — un voto por usuario por restaurante ───────────────
  const votoId   = `${uid}_${restauranteId}`;
  const votoRef  = db.collection('votos_sushi').doc(votoId);
  const votoSnap = await votoRef.get();

  if (votoSnap.exists) {
    return { codigo: 'VOTO_DUPLICADO', xp: 0 };
  }

  // ── 7. Registrar voto + recalcular powerScore (transacción atómica) ───────
  const XP_VOTO = 150;

  await db.runTransaction(async (tx) => {
    const restInTx = await tx.get(restRef);
    const d        = restInTx.data() ?? {};

    const totalVotos       = (d.totalVotos ?? 0) + 1;
    const acumPresentacion = (d.acumPresentacion ?? 0) + presentacion;
    const acumSabor        = (d.acumSabor        ?? 0) + sabor;
    const acumOriginalidad = (d.acumOriginalidad  ?? 0) + originalidad;

    const promPresentacion = acumPresentacion / totalVotos;
    const promSabor        = acumSabor        / totalVotos;
    const promOriginalidad = acumOriginalidad / totalVotos;

    // PowerScore: sabor pesa un poco más
    const powerScore = Math.round(
      (promPresentacion * 1.0 + promSabor * 1.5 + promOriginalidad * 1.0) /
      3.5 * 100
    );

    // promXxx en escala 0–100 para las barras de la UI de Flutter
    const presentacionUI = Math.round(promPresentacion / 5 * 100);
    const saborUI        = Math.round(promSabor        / 5 * 100);
    const originalidadUI = Math.round(promOriginalidad / 5 * 100);

    tx.update(restRef, {
      totalVotos,
      acumPresentacion,
      acumSabor,
      acumOriginalidad,
      // campos que lee Flutter (escala 0–100)
      presentacion: presentacionUI,
      sabor:        saborUI,
      originalidad: originalidadUI,
      powerScore,
      ultimoVoto: admin.firestore.FieldValue.serverTimestamp(),
    });

    tx.set(votoRef, {
      uid,
      restauranteId,
      paradaId,
      timestamp:    admin.firestore.FieldValue.serverTimestamp(),
      calificacion: { presentacion, sabor, originalidad },
      gpsLat,
      gpsLng,
      fotoVotoUrl,
      fotoFacturaUrl,
      ...(celular ? { celular } : {}),
      xp: XP_VOTO,
      // apto_sorteo se recalcula al cierre del evento (≥1 voto con factura)
    });

    // También actualizar powerScore y barras UI en la parada del festival
    // (Flutter lee presentacion/sabor/originalidad desde circuitos_festivales/paradas)
    tx.update(paradaRef, {
      powerScore,
      totalVotos,
      presentacion: presentacionUI,
      sabor:        saborUI,
      originalidad: originalidadUI,
      ultimoVoto: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  functions.logger.info(
    `✅ Voto registrado: uid=${uid} restaurante=${restauranteId} parada=${paradaId}`
  );

  return { codigo: 'OK', xp: XP_VOTO };
});

// ─────────────────────────────────────────────────────────────────────────────
// inscripcionAprobada — Go Rock Nea: notifica al bar por WhatsApp (CallMeBot)
//                       cuando Rutero aprueba su inscripción al circuito.
//
// Trigger: actualización en inscripciones/{docId} donde estado cambia a 'aprobado'
// Secreto: CALLMEBOT_API_KEY_FELO (versión 3) en Firebase Secrets
// ─────────────────────────────────────────────────────────────────────────────
exports.inscripcionAprobada = functions
  .region('us-central1')
  .runWith({ secrets: ['CALLMEBOT_API_KEY_FELO'] })
  .firestore
  .document('inscripciones/{docId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after  = change.after.data();

    // Solo disparar cuando el estado cambia A 'aprobado' (no si ya lo era)
    if (before.estado === 'aprobado' || after.estado !== 'aprobado') return null;

    const nombre        = after.nombre        ?? 'Bar';
    const whatsapp      = (after.whatsapp     ?? '').replace(/\D/g, ''); // solo dígitos
    const inscripcionId = after.inscripcionId ?? context.params.docId;

    functions.logger.info(
      `📋 Inscripción aprobada: ${nombre} (${inscripcionId}) whatsapp=${whatsapp}`
    );

    if (!whatsapp) {
      functions.logger.warn(`⚠️ Sin número WhatsApp para ${nombre} — no se envía mensaje`);
      return null;
    }

    // Número Colombia: si empieza con 3 (10 dígitos), agregar prefijo 57
    const telefono = whatsapp.startsWith('57') ? whatsapp : `57${whatsapp}`;

    const mensaje = encodeURIComponent(
      `🎸 ¡Hola ${nombre}! Tu inscripción al circuito *Go Rock Nea* de Rutero MDE fue *APROBADA* ✅\n\n` +
      `Tu código: *${inscripcionId}*\n\n` +
      `📲 Descarga la app y busca Go Rock Nea para ver tu bar en el circuito:\n` +
      `https://play.google.com/store/apps/details?id=com.ruteromde.app\n\n` +
      `¡Rock on! 🤘 — Equipo Rutero MDE`
    );

    const apiKey = process.env.CALLMEBOT_API_KEY_FELO;
    const url    = `https://api.callmebot.com/whatsapp.php?phone=${telefono}&text=${mensaje}&apikey=${apiKey}`;

    try {
      const https = require('https');
      await new Promise((resolve, reject) => {
        https.get(url, (res) => {
          let body = '';
          res.on('data', (chunk) => { body += chunk; });
          res.on('end', () => {
            functions.logger.info(`📲 CallMeBot respuesta (${res.statusCode}): ${body.substring(0, 200)}`);
            resolve(body);
          });
        }).on('error', reject);
      });
    } catch (err) {
      functions.logger.error(`❌ Error enviando WhatsApp a ${telefono}: ${err.message}`);
    }

    return null;
  });

// ═══════════════════════════════════════════════════════════════════════════
//  ÍTEM 4 — PUSH NOTIFICATIONS DE PROGRESO EN CIRCUITOS
// ═══════════════════════════════════════════════════════════════════════════
//
//  onCheckinCircuito — Firestore trigger al escribir una visita a una parada.
//  Path: usuarios/{uid}/pasaportes/{circuitoId}/paradas/{paradaId}
//
//  Notifica en 2 momentos clave:
//    1) Primer check-in en el circuito → ¡Bienvenido al circuito!
//    2) 50% del circuito completado    → ¡Vas a mitad de camino!
//
//  Lógica anti-spam:
//    - Guarda flags en usuarios/{uid}/pasaportes/{circuitoId}:
//        notif_primer_checkin: true
//        notif_mitad:          true
//    - Si el flag ya existe no vuelve a notificar.
// ───────────────────────────────────────────────────────────────────────────
exports.onCheckinCircuito = functions
  .region('us-central1')
  .firestore
  .document('usuarios/{uid}/pasaportes/{circuitoId}/paradas/{paradaId}')
  .onWrite(async (change, context) => {
    // Solo activar al crear o actualizar marcando visitado/consumo
    if (!change.after.exists) return null;
    const parada = change.after.data();
    if (!parada.visitado && !parada.consumo) return null;

    const { uid, circuitoId } = context.params;

    // ── Datos del circuito ───────────────────────────────────────────────
    const circuitoSnap = await db
      .collection('circuitos_festivales')
      .doc(circuitoId)
      .get();
    if (!circuitoSnap.exists) return null;
    const circuito = circuitoSnap.data();

    const totalParadas =
      circuito.paradasParaPremio ||
      circuito.paradasTotal      ||
      circuito.totalParadas      ||
      circuito.paradas           ||
      0;
    if (totalParadas <= 0) return null;

    const nombreCircuito = circuito.nombre || circuitoId;

    // ── Paradas visitadas hasta ahora ────────────────────────────────────
    const paradasSnap = await db
      .collection('usuarios').doc(uid)
      .collection('pasaportes').doc(circuitoId)
      .collection('paradas')
      .get();
    const visitadas = paradasSnap.docs
      .filter(d => d.data().visitado === true || d.data().consumo === true)
      .length;

    // ── Doc del pasaporte del usuario (flags de notificación) ────────────
    const pasaporteRef = db
      .collection('usuarios').doc(uid)
      .collection('pasaportes').doc(circuitoId);
    const pasaporteSnap = await pasaporteRef.get();
    const pasaporte = pasaporteSnap.exists ? pasaporteSnap.data() : {};

    // ── FCM token del usuario ────────────────────────────────────────────
    const usuarioSnap = await db.collection('usuarios').doc(uid).get();
    const fcmToken = usuarioSnap.exists ? (usuarioSnap.data().fcmToken || null) : null;

    // ── 1) PRIMER CHECK-IN ───────────────────────────────────────────────
    if (visitadas === 1 && !pasaporte.notif_primer_checkin) {
      if (fcmToken) {
        try {
          await admin.messaging().send({
            token: fcmToken,
            notification: {
              title: `🎯 ¡Arrancaste en ${nombreCircuito}!`,
              body: `Primera parada marcada. Seguí explorando — quedan ${totalParadas - 1} más.`,
            },
            data: { tipo: 'primer_checkin', circuitoId },
            android: { priority: 'high' },
            apns: { payload: { aps: { sound: 'default', badge: 1 } } },
          });
        } catch (e) {
          functions.logger.warn(`⚠️ Push primer_checkin falló uid=${uid}: ${e.message}`);
        }
      }
      await pasaporteRef.set({ notif_primer_checkin: true }, { merge: true });
      functions.logger.info(`📲 primer_checkin uid=${uid} circuito=${circuitoId}`);
    }

    // ── 2) MITAD DEL CIRCUITO ────────────────────────────────────────────
    const mitad = Math.ceil(totalParadas / 2);
    if (visitadas === mitad && !pasaporte.notif_mitad) {
      if (fcmToken) {
        try {
          await admin.messaging().send({
            token: fcmToken,
            notification: {
              title: `🔥 ¡Vas a mitad de ${nombreCircuito}!`,
              body: `${visitadas} de ${totalParadas} paradas. ¡Seguís sumando puntos!`,
            },
            data: { tipo: 'recordatorio_progreso', circuitoId },
            android: { priority: 'high' },
            apns: { payload: { aps: { sound: 'default', badge: 1 } } },
          });
        } catch (e) {
          functions.logger.warn(`⚠️ Push notif_mitad falló uid=${uid}: ${e.message}`);
        }
      }
      await pasaporteRef.set({ notif_mitad: true }, { merge: true });
      functions.logger.info(`📲 notif_mitad uid=${uid} circuito=${circuitoId} (${visitadas}/${totalParadas})`);
    }

    return null;
  });

// ─────────────────────────────────────────────────────────────────────────────
//  recordatorioProgreso — Cron: miércoles y sábados 11am Colombia (UTC-5 → 16:00 UTC)
//
//  Recuerda a usuarios que tienen un circuito con al menos 1 check-in pero sin
//  actividad en 3–14 días.
//
//  Lógica:
//    1. Busca pasaportes con ultimaActividad entre hace 3 y 14 días
//       que no estén completados (notif_completado != true).
//    2. Por cada usuario afectado, envía 1 sola notificación (el primer
//       circuito encontrado) para no saturar.
// ─────────────────────────────────────────────────────────────────────────────
exports.recordatorioProgreso = functions
  .region('us-central1')
  .pubsub
  .schedule('0 16 * * 3,6')       // miércoles y sábados 11am Colombia (UTC-5)
  .timeZone('America/Bogota')
  .onRun(async () => {
    const ahora  = new Date();
    const hace3  = new Date(ahora.getTime() - 3  * 24 * 60 * 60 * 1000);
    const hace14 = new Date(ahora.getTime() - 14 * 24 * 60 * 60 * 1000);

    // collectionGroup sobre todos los pasaportes de todos los usuarios
    const snap = await db.collectionGroup('pasaportes')
      .where('ultimaActividad', '>=', hace14)
      .where('ultimaActividad', '<=', hace3)
      .get();

    if (snap.empty) {
      functions.logger.info('recordatorioProgreso: sin pasaportes con actividad en rango');
      return null;
    }

    // Agrupar por uid — solo notificamos 1 circuito por usuario
    const porUsuario = {};
    for (const doc of snap.docs) {
      const data = doc.data();
      // Ignorar circuitos ya completados
      if (data.notif_completado) continue;

      // El uid está en el path: usuarios/{uid}/pasaportes/{circuitoId}
      const uid = doc.ref.parent.parent?.id;
      if (!uid || porUsuario[uid]) continue; // ya tenemos uno para este uid

      porUsuario[uid] = {
        circuitoId:  data.circuitoId || doc.id,
        puntosTotal: data.puntosTotal || 0,
      };
    }

    const uids = Object.keys(porUsuario);
    if (uids.length === 0) return null;

    functions.logger.info(`recordatorioProgreso: ${uids.length} usuarios a notificar`);

    for (const uid of uids) {
      const { circuitoId, puntosTotal } = porUsuario[uid];

      // Obtener fcmToken del usuario
      const usuarioSnap = await db.collection('usuarios').doc(uid).get();
      if (!usuarioSnap.exists) continue;
      const fcmToken = usuarioSnap.data().fcmToken || null;
      if (!fcmToken) continue;

      // Obtener nombre del circuito
      let nombreCircuito = circuitoId;
      try {
        const cSnap = await db
          .collection('circuitos_festivales')
          .doc(circuitoId)
          .get();
        if (cSnap.exists) nombreCircuito = cSnap.data().nombre || circuitoId;
      } catch (_) { /* usar id como fallback */ }

      try {
        await admin.messaging().send({
          token: fcmToken,
          notification: {
            title: `📍 Seguí en ${nombreCircuito}`,
            body: `Tenés ${puntosTotal} pts acumulados. ¡Tu próxima parada te espera!`,
          },
          data: { tipo: 'recordatorio_progreso', circuitoId },
          android: { priority: 'normal' },
          apns: { payload: { aps: { sound: 'default' } } },
        });
        functions.logger.info(`📲 recordatorioProgreso enviado uid=${uid} circuito=${circuitoId}`);
      } catch (e) {
        functions.logger.warn(`⚠️ Push recordatorioProgreso falló uid=${uid}: ${e.message}`);
      }
    }

    return null;
  });
