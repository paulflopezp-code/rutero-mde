// lib/services/auth_service.dart
// AuthService â€” autenticaciÃ³n Firebase (email, Google, anÃ³nimo)
// ExtraÃ­do de main.dart (Fase 2c Â· 4-dic-2026)
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../core/constants.dart' show kInsigniaPorRuta, kModoDemoNotifier, t;

// Servicio de autenticaciÃ³n global
class AuthService {
  static FirebaseAuth get _auth => FirebaseAuth.instance;
  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    serverClientId: '300771058852-5d53fguf8gsinvj24719m0tkmnh5k7h4.apps.googleusercontent.com',
  );

  static User? get currentUser => _auth.currentUser;
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Login con Google
  static Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final userCred = await _auth.signInWithCredential(credential)
        .timeout(const Duration(seconds: 15), onTimeout: () {
          throw FirebaseAuthException(code: 'network-request-failed');
        });
      await _guardarUsuario(userCred.user!);
      return userCred;
    } catch (e) {
      debugPrint('ðŸ”´ Google Sign-In error: $e');
      return null;
    }
  }

  // Login con email y contraseÃ±a
  static Future<UserCredential?> signInWithEmail(String email, String password) async {
    _ultimoError = null;
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email, password: password)
        .timeout(const Duration(seconds: 15), onTimeout: () {
          throw FirebaseAuthException(code: 'network-request-failed');
        });
      return cred;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        _ultimoError = t('Email o contraseÃ±a incorrectos.','Incorrect email or password.');
      } else if (e.code == 'network-request-failed') {
        _ultimoError = t('Sin conexiÃ³n o servidor lento. Intenta de nuevo.','No connection or slow server. Try again.');
      } else if (e.code == 'too-many-requests') {
        _ultimoError = t('Demasiados intentos. Espera unos minutos.','Too many attempts. Wait a few minutes.');
      } else {
        _ultimoError = 'Error: ${e.message}';
      }
      return null;
    } catch (e) {
      _ultimoError = 'Error inesperado.';
      return null;
    }
  }

  // Registro con email
  static String? _ultimoError;
  static String? get ultimoError => _ultimoError;

  static Future<UserCredential?> registerWithEmail(String nombre, String email, String password) async {
    _ultimoError = null;
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
      await cred.user!.updateDisplayName(nombre);
      await _guardarUsuario(cred.user!);
      cred.user!.sendEmailVerification().catchError(
        (e) => debugPrint('âš ï¸ sendEmailVerification: $e'));
      return cred;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        _ultimoError = t('Este email ya estÃ¡ registrado. Intenta iniciar sesiÃ³n.','This email is already registered. Try signing in.');
      } else if (e.code == 'weak-password') {
        _ultimoError = t('La contraseÃ±a es muy dÃ©bil. Usa mÃ­nimo 8 caracteres.','Password is too weak. Use at least 8 characters.');
      } else if (e.code == 'invalid-email') {
        _ultimoError = t('El email no es vÃ¡lido.','The email is not valid.');
      } else if (e.code == 'network-request-failed') {
        _ultimoError = t('Sin conexiÃ³n a internet. Verifica tu red.','No internet connection. Check your network.');
      } else {
        _ultimoError = 'Error: ${e.message}';
      }
      return null;
    } catch (e) {
      _ultimoError = t('Error inesperado. Intenta de nuevo.','Unexpected error. Please try again.');
      return null;
    }
  }

  // Cerrar sesiÃ³n
  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
    // Limpiar modo demo al cerrar sesiÃ³n para que no persista en usuarios normales
    kModoDemoNotifier.value = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('modo_demo_admin', false);
  }

  /// Sign in with Apple â€” requerido por Apple Guideline 4.8
  static Future<UserCredential?> loginConApple() async {
    try {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ]);
      final oauthCredential = OAuthProvider('apple.com').credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode);
      final result = await _auth.signInWithCredential(oauthCredential);
      if (result.additionalUserInfo?.isNewUser == true) {
        final nombre = [
          appleCredential.givenName ?? '',
          appleCredential.familyName ?? '',
        ].where((n) => n.isNotEmpty).join(' ');
        if (nombre.isNotEmpty) await result.user?.updateDisplayName(nombre);
        await _guardarUsuario(result.user!);
      }
      return result;
    } catch (e) {
      debugPrint('Error Sign in with Apple: $e');
      _ultimoError = 'Apple: ${e.toString()}';
      return null;
    }
  }

  // Guardar/actualizar usuario en Firestore
  static Future<void> _guardarUsuario(User user) async {
    final ref = _db.collection('usuarios').doc(user.uid);
    final doc = await ref.get();
    if (!doc.exists) {
      await ref.set({
        'nombre': user.displayName ?? 'Rutero',
        'email': user.email,
        'foto': user.photoURL,
        'fechaRegistro': FieldValue.serverTimestamp(),
        'puntosTotal': 0,
        'rutasCompletadas': 0,
        'sitiosVisitados': 0,
      });
    }
  }

  // Guardar progreso de ruta
  // FIX A: Incrementa contadores POR CADA sitio validado (no solo al completar la ruta)
  // - sitiosVisitados: +1 cada vez que se llama
  // - puntosTotal: +30 puntos por sitio individual
  // - rutasCompletadas: +1 solo al completar la ruta entera
  // - puntosTotal extra: +50 puntos de BONO al completar ruta (incentivo completista)
  static Future<void> guardarProgreso(String rutaNombre, int sitiosCompletados, int totalSitios, {String? sitioNombre, String? rutaEmoji, String? rutaInsigniaNombre}) async {
    if (currentUser == null) return;
    final docRef = _db.collection('usuarios').doc(currentUser!.uid);

    // FIX OFFLINE (sep 2026): Los writes de Firestore se lanzan sin await.
    // Con persistenceEnabled:true, Firestore encola los writes localmente
    // y los sincroniza automÃ¡ticamente cuando vuelve la conexiÃ³n.
    // Antes: los await bloqueaban indefinidamente sin internet â†’ sitio no validado en UI.
    // Ahora: fire-and-forget â†’ la UI avanza inmediatamente, Firestore sincroniza solo.

    // 1. Guardar progreso especÃ­fico de esta ruta
    docRef.collection('progreso').doc(rutaNombre).set({
      'sitiosCompletados': sitiosCompletados,
      'totalSitios': totalSitios,
      'ultimaActividad': FieldValue.serverTimestamp(),
      'completada': sitiosCompletados >= totalSitios,
    }, SetOptions(merge: true)).catchError((e) =>
      debugPrint('âš ï¸ guardarProgreso [progreso]: $e'));

    // 1b. Guardar nombre del sitio validado para persistencia individual
    if (sitioNombre != null && sitioNombre.isNotEmpty) {
      debugPrint('ðŸ’¾ Guardando sitio: $sitioNombre en ruta: $rutaNombre');
      docRef.collection('progreso').doc(rutaNombre)
        .collection('sitios').doc(sitioNombre).set({
          'validado': true,
          'fecha': FieldValue.serverTimestamp(),
        }).catchError((e) =>
          debugPrint('âš ï¸ guardarProgreso [sitio]: $e'));
    }

    // 2. Incrementar contadores globales del usuario por CADA sitio validado
    docRef.set({
      'sitiosVisitados': FieldValue.increment(1),
      'puntosTotal': FieldValue.increment(30),
    }, SetOptions(merge: true)).catchError((e) =>
      debugPrint('âš ï¸ guardarProgreso [contadores]: $e'));

    // 3. Bono extra al completar la ruta entera (+1 ruta completa, +50 puntos bono)
    if (sitiosCompletados >= totalSitios) {
      docRef.set({
        'rutasCompletadas': FieldValue.increment(1),
        'puntosTotal': FieldValue.increment(50),
      }, SetOptions(merge: true)).catchError((e) =>
        debugPrint('âš ï¸ guardarProgreso [bono]: $e'));
      // Guardar en colecciÃ³n 'rutasCompletadas' para que el mapa pueda desbloquear la ruta
      docRef.collection('rutasCompletadas').doc(rutaNombre).set({
        'fechaCompletada': FieldValue.serverTimestamp(),
        'totalSitios': totalSitios,
      }, SetOptions(merge: true)).catchError((e) =>
        debugPrint('âš ï¸ guardarProgreso [rutasCompletadas]: $e'));
      // 4. Desbloquear insignia en collection('insignias')
      docRef.collection('insignias').doc(rutaNombre).set({
        'rutaNombre': rutaNombre,
        'nombre': rutaInsigniaNombre ?? rutaNombre,
        'emoji': rutaEmoji ?? 'ðŸ…',
        'insigniaImg': kInsigniaPorRuta[rutaNombre] ?? '',
        'puntos': (totalSitios * 30) + 50,
        'fechaDesbloqueada': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).catchError((e) =>
        debugPrint('âš ï¸ guardarProgreso [insignia]: $e'));
    }
  }

  // Guardar cÃ³digo de premio
  static Future<void> guardarPremio(String codigo, Map<String, dynamic> ruta) async {
    if (currentUser == null) return;
    await _db.collection('usuarios').doc(currentUser!.uid)
      .collection('premios').doc(codigo).set({
        'codigo': codigo,
        'rutaNombre': ruta['nombre'],
        'premio': ruta['premio'],
        'insignia': ruta['insignia'],
        'insigniaImg': ruta['insigniaImg'],
        'emoji': ruta['emoji'],
        'fecha': FieldValue.serverTimestamp(),
        'canjeado': false,
      });
  }

  // Guardar insignia de circuito/festival al completarlo
  static Future<void> guardarInsigniaCircuito(
      String circuitoId, String nombre, String emoji) async {
    if (currentUser == null) return;
    final img = kInsigniaPorRuta[circuitoId] ?? '';
    await _db.collection('usuarios').doc(currentUser!.uid)
      .collection('insignias').doc(circuitoId).set({
        'rutaNombre':        circuitoId,
        'nombre':            nombre,
        'emoji':             emoji,
        'insigniaImg':       img,
        'puntos':            350,
        'fechaDesbloqueada': FieldValue.serverTimestamp(),
        'tipo':              'circuito',
      }, SetOptions(merge: true));
  }

  // Obtener progreso de una ruta
  static Future<int> obtenerProgreso(String rutaNombre) async {
    if (currentUser == null) return 0;
    final doc = await _db.collection('usuarios').doc(currentUser!.uid)
      .collection('progreso').doc(rutaNombre).get();
    if (!doc.exists) return 0;
    return doc.data()?['sitiosCompletados'] ?? 0;
  }

  // Obtener lista de sitios validados individualmente
  static Future<List<String>> obtenerSitiosValidados(String rutaNombre) async {
    if (currentUser == null) return [];
    try {
      final snap = await _db.collection('usuarios').doc(currentUser!.uid)
        .collection('progreso').doc(rutaNombre)
        .collection('sitios').get();
      return snap.docs.map((d) => d.id).toList();
    } catch (_) { return []; }
  }

  // Eliminar cuenta completa (Google y Apple)
  static Future<void> eliminarCuenta() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No hay usuario activo');
    final uid = user.uid;

    // 1. Re-autenticar PRIMERO (Firebase exige sesiÃ³n reciente para delete)
    final proveedores = user.providerData.map((p) => p.providerId).toList();
    if (proveedores.contains('google.com')) {
      try {
        // Intentar silencioso primero, si falla forzar interactivo
        GoogleSignInAccount? googleUser = await _googleSignIn.signInSilently();
        googleUser ??= await _googleSignIn.signIn();
        if (googleUser == null) throw Exception('Re-autenticaciÃ³n cancelada');
        final googleAuth = await googleUser.authentication;
        final cred = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken);
        await user.reauthenticateWithCredential(cred);
      } catch (e) {
        if (e.toString().contains('cancelada')) rethrow;
        // Si falla re-autenticaciÃ³n, intentar delete directo (sesiÃ³n reciente)
        debugPrint('âš ï¸ Re-auth Google fallÃ³: $e â€” intentando delete directo');
      }
    } else if (proveedores.contains('apple.com')) {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName]);
      final oauthCred = OAuthProvider('apple.com').credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode);
      await user.reauthenticateWithCredential(oauthCred);
    }

    // 2. Borrar subcolecciones de Firestore
    final docRef = _db.collection('usuarios').doc(uid);
    for (final sub in ['progreso', 'insignias', 'premios', 'rutasCompletadas']) {
      final snap = await docRef.collection(sub).get();
      for (final doc in snap.docs) {
        if (sub == 'progreso') {
          final sitios = await doc.reference.collection('sitios').get();
          for (final s in sitios.docs) { await s.reference.delete(); }
        }
        await doc.reference.delete();
      }
    }
    await docRef.delete();

    // 3. Eliminar cuenta de Firebase Auth
    await user.delete();
    await _auth.signOut();
    try {
      final gs = GoogleSignIn();
      await gs.signOut();
      await gs.disconnect();
    } catch (_) {} // ignorar si no hay sesiÃ³n Google activa
  }
}


