// lib/models/nivel_pasaporte.dart
// NivelPasaporte — modelo de niveles de circuitos (museos, rock, sushi)
// Extraído de main.dart (Fase 2b auxiliar · 4-dic-2026)
// ════════════════════════════════════════════════════════════════════════════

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
