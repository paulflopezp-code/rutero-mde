// ════════════════════════════════════════════════════════════════════════════
//  SITIO MAPA — Modelo de sitio en mapa
//  Extraído de main.dart — Fase 7d (4-dic-2026)
// ════════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SitioMapa {
  final String nombre, emoji;
  final LatLng posicion;
  final String ruta;
  final Color color;
  final bool visitado;
  final double? radioGps; // override opcional del radio de la ruta
  const SitioMapa({required this.nombre, required this.emoji, required this.posicion,
    required this.ruta, required this.color, this.visitado = false, this.radioGps});
}

const List<SitioMapa> kSitiosMapa = [
  // Sitios migrados a Firestore — ver sitiosDetalle en cada documento de ruta
  // Migración completada: 29 jul 2026
  // Rutas eliminadas: PATRIMONIAL DEL CENTRO, CENTRO REPUBLICANO, SILLETERA, TABLADOS Y RUMBA
  // Rutas migradas: TRANSFORMACIÓN URBANA, VERDE DEL NORTE, METROCABLE & ARVÍ,
  //   MIRADORES, NOCTURNA, GUATAPÉ, TRANVÍA, DEL ORIGEN PAISA,
  //   MEMORIA Y REFLEXIÓN, VIVE LAURELES, VIVE EL POBLADO
];
