// lib/models/nivel_pasaporte.dart
// NivelPasaporte — modelo de niveles de circuitos (museos, rock, sushi)
// Extraído de main.dart (Fase 2b auxiliar · 4-dic-2026)
// ════════════════════════════════════════════════════════════════════════════

import '../core/constants.dart' show kLang;

class NivelPasaporte {
  final int numero;
  final String nombre;
  final String emoji;
  final String descripcion;  // Texto de reto/provocación del nivel
  final int minMuseos;
  final int siguiente;    // sitios para el siguiente nivel (0 si es el máximo)

  const NivelPasaporte({
    required this.numero,
    required this.nombre,
    required this.emoji,
    this.descripcion = '',
    required this.minMuseos,
    required this.siguiente,
  });

  // ── Textos para mostrar según idioma ────────────────────────────────────
  // `nombre` sigue siendo la clave (pines, Firestore). Para pantalla usar
  // nombreT / descripcionT. Si un texto no está en el mapa se muestra en español.
  static const Map<String, String> _nombreEN = {
    'Curioso': 'Curious', 'Explorador': 'Explorer', 'Viajero Cultural': 'Cultural Traveler',
    'Embajador Paisa': 'Paisa Ambassador', 'Maestro del Patrimonio': 'Heritage Master',
    'Poser': 'Poser', 'Rookie': 'Rookie', 'Rockero': 'Rocker', 'Clásico': 'Classic',
    'Melómano': 'Music Lover', 'Bohemio': 'Bohemian', 'Referente': 'Scene Icon',
    'Veterano': 'Veteran', 'Pro': 'Pro', 'Leyenda del Rock MDE': 'MDE Rock Legend',
    'Aprendiz': 'Apprentice', 'Itamae': 'Itamae', 'Maestro Sushi': 'Sushi Master',
    'Leyenda del Sushi': 'Sushi Legend',
  };
  static const Map<String, String> _descEN = {
    '¿Te gusta el rock o solo usar camisetas de bandas? ¡A ver cuántos bares recorres!':
        'Do you like rock, or just wearing band t-shirts? Let us see how many bars you visit!',
    'Conoces algunos bares de rock, pero aún creo que pides que te pongan Maná (ups).':
        'You know a few rock bars, but I still think you ask them to play Maná (oops).',
    'Vas por buen recorrido, pero ponerte una chaqueta de cuero no te hace rockero.':
        'You are off to a good start, but putting on a leather jacket does not make you a rocker.',
    '¿Ya tienes bar favorito? ¿Y tu banda favorita?':
        'Do you have a favorite bar yet? And a favorite band?',
    'Ya se puede decir que conoces buenos lugares y buenas bandas, pero ¿te quedas en "lo de antes sí era rock"?':
        'You can say you know good places and good bands, but are you stuck on "the old days were real rock"?',
    'Avanzaste. ¿Encontraste nuevas bandas para escuchar? Y los conciertos de rock, ¿qué?':
        'You are moving up. Found new bands to listen to? And what about rock concerts?',
    'Parece que disfrutas de la cultura rockera. Ya debes tener tu concierto memorable. ¿Pero te vas a quedar solo en la nostalgia?':
        'Looks like you enjoy rock culture. You must already have a memorable concert. But will you stay only in nostalgia?',
    'Ya recorriste buena parte del circuito. Te pueden preguntar a dónde ir cuando se quiere rockear. ¿Y el rock local?':
        'You have covered a good part of the circuit. People could ask you where to go to rock out. What about local rock?',
    'Ya tienes kilómetros de bares encima, historia y anécdotas para contar. ¡La leyenda está cerca!':
        'You have miles of bars behind you, history and stories to tell. The legend is near!',
    'Esto ya es otro nivel. Pocos han recorrido tanto. Tienes casi todo el circuito en el bolsillo, pero todavía falta.':
        'This is another level. Few have gone this far. You have almost the whole circuit in your pocket, but not quite yet.',
    '¡Qué recorrido el suyo! Ya se ganó su lugar entre los grandes del circuito. Ahora sí puede decir que se ha tomado Medellín a punta de rock.':
        'What a journey! You have earned your place among the greats of the circuit. Now you can say you have taken Medellín by storm with rock.',
    'Diste tu primer bocado. El viaje del sushi apenas comienza.':
        'You took your first bite. The sushi journey is just beginning.',
    'Ya conoces el oficio. Tu paladar empieza a distinguir lo auténtico.':
        'You know the craft now. Your palate is starting to tell the authentic from the rest.',
    'Dominas el circuito. Pocos llegan tan lejos.':
        'You have mastered the circuit. Few get this far.',
    'Más allá del circuito. Eres parte de la historia del sushi en Medellín.':
        'Beyond the circuit. You are part of the history of sushi in Medellín.',
  };
  String get nombreT => kLang == 'en' ? (_nombreEN[nombre] ?? nombre) : nombre;
  String get descripcionT => kLang == 'en' ? (_descEN[descripcion] ?? descripcion) : descripcion;

  static const List<NivelPasaporte> niveles = [
    NivelPasaporte(numero: 1, nombre: 'Curioso',              emoji: '🌱', minMuseos: 1,  siguiente: 5),
    NivelPasaporte(numero: 2, nombre: 'Explorador',           emoji: '🥉', minMuseos: 5,  siguiente: 11),
    NivelPasaporte(numero: 3, nombre: 'Viajero Cultural',     emoji: '🥈', minMuseos: 11, siguiente: 22),
    NivelPasaporte(numero: 4, nombre: 'Embajador Paisa',      emoji: '🥇', minMuseos: 22, siguiente: 33),
    NivelPasaporte(numero: 5, nombre: 'Maestro del Patrimonio', emoji: '🏆', minMuseos: 33, siguiente: 0),
  ];

  /// Fallback local — solo si Firestore no responde.
  /// Los niveles reales vienen de: configuracion/niveles_rock (campo "niveles")
  /// Para agregar un bar: cambia totalBares en Firestore, sin tocar el main.
  static const List<NivelPasaporte> nivelesRock = [
    // minMuseos: 1 → el nivel se obtiene al visitar el 1er bar.
    // Con 0 visitas el usuario no tiene nivel y no aparece en el ranking.
    NivelPasaporte(numero:  1, nombre: 'Poser',      emoji: '😏', minMuseos: 1,
      descripcion: '¿Te gusta el rock o solo usar camisetas de bandas? ¡A ver cuántos bares recorres!',
      siguiente: 2),
    NivelPasaporte(numero:  2, nombre: 'Explorador', emoji: '🗺️', minMuseos: 2,
      descripcion: 'Conoces algunos bares de rock, pero aún creo que pides que te pongan Maná (ups).',
      siguiente: 3),
    NivelPasaporte(numero:  3, nombre: 'Rookie',     emoji: '🎒', minMuseos: 3,
      descripcion: 'Vas por buen recorrido, pero ponerte una chaqueta de cuero no te hace rockero.',
      siguiente: 4),
    NivelPasaporte(numero:  4, nombre: 'Rockero',    emoji: '🎸', minMuseos: 4,
      descripcion: '¿Ya tienes bar favorito? ¿Y tu banda favorita?',
      siguiente: 5),
    NivelPasaporte(numero:  5, nombre: 'Clásico',    emoji: '🎵', minMuseos: 5,
      descripcion: 'Ya se puede decir que conoces buenos lugares y buenas bandas, pero ¿te quedas en "lo de antes sí era rock"?',
      siguiente: 6),
    NivelPasaporte(numero:  6, nombre: 'Melómano',   emoji: '🎧', minMuseos: 6,
      descripcion: 'Avanzaste. ¿Encontraste nuevas bandas para escuchar? Y los conciertos de rock, ¿qué?',
      siguiente: 7),
    NivelPasaporte(numero:  7, nombre: 'Bohemio',    emoji: '🕯️', minMuseos: 7,
      descripcion: 'Parece que disfrutas de la cultura rockera. Ya debes tener tu concierto memorable. ¿Pero te vas a quedar solo en la nostalgia?',
      siguiente: 8),
    NivelPasaporte(numero:  8, nombre: 'Referente',  emoji: '🤟', minMuseos: 8,
      descripcion: 'Ya recorriste buena parte del circuito. Te pueden preguntar a dónde ir cuando se quiere rockear. ¿Y el rock local?',
      siguiente: 9),
    NivelPasaporte(numero:  9, nombre: 'Veterano',   emoji: '🔥', minMuseos: 9,
      descripcion: 'Ya tienes kilómetros de bares encima, historia y anécdotas para contar. ¡La leyenda está cerca!',
      siguiente: 10),
    // Pro: solo alcanzable cuando totalBares ≥ 11. Con 10 bares, Leyenda (minMuseos=10) lo supera.
    NivelPasaporte(numero: 10, nombre: 'Pro',        emoji: '⚡', minMuseos: 10,
      descripcion: 'Esto ya es otro nivel. Pocos han recorrido tanto. Tienes casi todo el circuito en el bolsillo, pero todavía falta.',
      siguiente: 11),
    // Leyenda: minMuseos se sobreescribe dinámicamente con totalBares desde Firestore.
    // En el fallback local usamos 10 (valor actual de totalBares).
    NivelPasaporte(numero: 11, nombre: 'Leyenda del Rock MDE', emoji: '💀', minMuseos: 10,
      descripcion: '¡Qué recorrido el suyo! Ya se ganó su lugar entre los grandes del circuito. Ahora sí puede decir que se ha tomado Medellín a punta de rock.',
      siguiente: 0),
  ];

  /// Fallback local — solo si Firestore no responde.
  /// Los niveles reales vienen de: configuracion/niveles_sushi (campo "niveles")
  /// Para ajustar rangos: cambiar en Firestore, sin tocar el main.
  static const List<NivelPasaporte> nivelesSushi = [
    NivelPasaporte(numero: 1, nombre: 'Aprendiz',          emoji: '🍣', minMuseos: 1,
      descripcion: 'Diste tu primer bocado. El viaje del sushi apenas comienza.',
      siguiente: 4),
    NivelPasaporte(numero: 2, nombre: 'Itamae',            emoji: '🔪', minMuseos: 4,
      descripcion: 'Ya conoces el oficio. Tu paladar empieza a distinguir lo auténtico.',
      siguiente: 8),
    NivelPasaporte(numero: 3, nombre: 'Maestro Sushi',     emoji: '👑', minMuseos: 8,
      descripcion: 'Dominas el circuito. Pocos llegan tan lejos.',
      siguiente: 11),
    NivelPasaporte(numero: 4, nombre: 'Leyenda del Sushi', emoji: '⚡', minMuseos: 11,
      descripcion: 'Más allá del circuito. Eres parte de la historia del sushi en Medellín.',
      siguiente: 0),
  ];

  /// Devuelve el nivel activo para [visitados] sitios, o null si aún no alcanzó ninguno.
  /// Usa [esRock] para elegir la tabla de niveles correcta.
  /// [totalSitios] se usa en el circuito Rock para calcular el umbral del nivel Leyenda.
  static NivelPasaporte? actual(int visitados, {bool esRock = false, int totalSitios = 999}) {
    final lista = _listaEfectiva(esRock, totalSitios);
    NivelPasaporte? resultado;
    for (final n in lista) {
      if (visitados >= n.minMuseos) resultado = n;
    }
    return resultado;
  }

  /// Devuelve el próximo nivel no alcanzado, o null si ya es el máximo.
  static NivelPasaporte? proximo(int visitados, {bool esRock = false, int totalSitios = 999}) {
    final lista = _listaEfectiva(esRock, totalSitios);
    for (final n in lista) {
      if (visitados < n.minMuseos) return n;
    }
    return null;
  }

  /// Reemplaza el umbral 999 (Leyenda) por el total real del circuito.
  /// Si [listaRock] / [listaSushi] es provisto (cargado desde Firestore), lo usa en vez del fallback.
  static List<NivelPasaporte> _listaEfectiva(bool esRock, int totalSitios,
      {List<NivelPasaporte>? listaRock,
       List<NivelPasaporte>? listaSushi,
       bool esSushi = false}) {
    if (esSushi) {
      final base = listaSushi ?? nivelesSushi;
      if (totalSitios <= 0) return base;
      return base.map((n) =>
        n.siguiente == 0 && n.minMuseos != totalSitios
            ? NivelPasaporte(numero: n.numero, nombre: n.nombre, emoji: n.emoji,
                descripcion: n.descripcion, minMuseos: totalSitios, siguiente: 0)
            : n
      ).toList();
    }
    if (!esRock) return niveles;
    final base = listaRock ?? nivelesRock;
    // Solo ajustar el nivel final si totalSitios es un valor real (> 0)
    if (totalSitios <= 0) return base;
    return base.map((n) =>
      n.siguiente == 0 && n.minMuseos != totalSitios
          ? NivelPasaporte(numero: n.numero, nombre: n.nombre, emoji: n.emoji,
              descripcion: n.descripcion, minMuseos: totalSitios, siguiente: 0)
          : n
    ).toList();
  }

  static NivelPasaporte? actualConLista(int visitados,
      {bool esRock = false,
       bool esSushi = false,
       int totalSitios = 999,
       List<NivelPasaporte>? listaRock,
       List<NivelPasaporte>? listaSushi}) {
    final lista = _listaEfectiva(esRock, totalSitios,
        listaRock: listaRock, listaSushi: listaSushi, esSushi: esSushi);
    NivelPasaporte? resultado;
    for (final n in lista) {
      if (visitados >= n.minMuseos) resultado = n;
    }
    return resultado;
  }

  static NivelPasaporte? proximoConLista(int visitados,
      {bool esRock = false,
       bool esSushi = false,
       int totalSitios = 999,
       List<NivelPasaporte>? listaRock,
       List<NivelPasaporte>? listaSushi}) {
    final lista = _listaEfectiva(esRock, totalSitios,
        listaRock: listaRock, listaSushi: listaSushi, esSushi: esSushi);
    for (final n in lista) {
      if (visitados < n.minMuseos) return n;
    }
    return null;
  }
}
