// ════════════════════════════════════════════════════════════════════════════
//  COLABORADORES, FEEDBACK Y SCREENS AUXILIARES
//  Extraído de main.dart — Fase 7d (4-dic-2026)
// ════════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import '../../design_system_rutero.dart' show RDSColor, RDSIcons, RDSType, RDSSpace, RDSRadius, RDSElevation;
import '../../core/constants.dart' show t, esAdmin, SesionManager, kLang;
import '../../models/sitio_mapa.dart' show SitioMapa, kSitiosMapa;
import '../../services/auth_service.dart' show AuthService;

// ═══════════════════════════════════════════════════════════════════════════
//  🆘 DIRECTORIO DE EMERGENCIA
//  Módulo estático — sin llamadas a API. Datos verificados contra fuentes
//  oficiales (Alcaldía de Medellín, Migración Colombia, hospitales, etc.)
// ═══════════════════════════════════════════════════════════════════════════

/// Un contacto/punto del directorio de emergencia
class ContactoEmergencia {
  final String nombre;
  final String nombreEN;
  final String detalle;
  final String detalleEN;
  final String telefono; // puede tener varios separados por " · "
  final String emoji;
  final String? direccionMaps; // texto de búsqueda para abrir Google Maps (Cómo llegar)
  final String? alquilerVehiculos; // ES — si el sitio renta carro/moto, útil en caso de pérdida
  final String? alquilerVehiculosEN;
  const ContactoEmergencia({
    required this.nombre,
    required this.nombreEN,
    required this.detalle,
    required this.detalleEN,
    required this.telefono,
    required this.emoji,
    this.direccionMaps,
    this.alquilerVehiculos,
    this.alquilerVehiculosEN,
  });
}

/// Una categoría del directorio (agrupa varios contactos)
class CategoriaEmergencia {
  final String titulo;
  final String tituloEN;
  final String emoji;
  final List<ContactoEmergencia> contactos;
  const CategoriaEmergencia({
    required this.titulo,
    required this.tituloEN,
    required this.emoji,
    required this.contactos,
  });
}

final List<CategoriaEmergencia> kDirectorioEmergencias = [
  CategoriaEmergencia(
    titulo: 'Emergencias', tituloEN: 'Emergencies', emoji: '🚨',
    contactos: [
      ContactoEmergencia(
        nombre: 'Línea Única de Emergencias', nombreEN: 'Single Emergency Line',
        detalle: 'Policía, bomberos, salud y tránsito. Gratis, 24/7.',
        detalleEN: 'Police, fire, health and traffic. Free, 24/7.',
        telefono: '123', emoji: '🚓'),
      ContactoEmergencia(
        nombre: 'Bomberos Medellín', nombreEN: 'Medellín Fire Department',
        detalle: 'Línea directa de bomberos.',
        detalleEN: 'Direct fire department line.',
        telefono: '119', emoji: '🚒'),
      ContactoEmergencia(
        nombre: 'Salud / Línea Amiga', nombreEN: 'Health Line',
        detalle: 'Orientación en salud y urgencias médicas no vitales.',
        detalleEN: 'Health guidance and non-critical medical urgencies.',
        telefono: '125', emoji: '⚕️'),
      ContactoEmergencia(
        nombre: 'Ambulancia', nombreEN: 'Ambulance',
        detalle: 'Solicitud directa de ambulancia.',
        detalleEN: 'Direct ambulance request.',
        telefono: '132', emoji: '🚑'),
    ]),
  CategoriaEmergencia(
    titulo: 'Ayuda y denuncia', tituloEN: 'Help and reporting', emoji: '🛡️',
    contactos: [
      ContactoEmergencia(
        nombre: 'Policía de Turismo', nombreEN: 'Tourism Police',
        detalle: 'Atención a turistas. Línea de la Policía de Turismo de Medellín.',
        detalleEN: 'Assistance for tourists. Medellín Tourism Police line.',
        telefono: '+57 304 628 93 57', emoji: '🧭'),
      ContactoEmergencia(
        nombre: 'Línea de información de la Alcaldía', nombreEN: 'City Hall information line',
        detalle: 'Información turística y de la ciudad.',
        detalleEN: 'Tourist and city information.',
        telefono: '57 604 444 41 44', emoji: 'ℹ️'),
      ContactoEmergencia(
        nombre: 'Policía Nacional', nombreEN: 'National Police',
        detalle: 'Línea directa de la Policía Nacional.',
        detalleEN: 'National Police direct line.',
        telefono: '112', emoji: '👮'),
      ContactoEmergencia(
        nombre: 'Fiscalía General de la Nación', nombreEN: 'Attorney General\'s Office',
        detalle: 'Denuncias de violencia o delitos.',
        detalleEN: 'Report violence or crimes.',
        telefono: '122', emoji: '⚖️'),
      ContactoEmergencia(
        nombre: 'Gaula — extorsión o secuestro', nombreEN: 'Gaula — extortion or kidnapping',
        detalle: 'Atención de casos de extorsión o secuestro.',
        detalleEN: 'Extortion and kidnapping cases.',
        telefono: '165', emoji: '🚨'),
      ContactoEmergencia(
        nombre: 'Violencia contra las mujeres', nombreEN: 'Violence against women',
        detalle: 'Línea de atención por violencia contra las mujeres.',
        detalleEN: 'Helpline for violence against women.',
        telefono: '123', emoji: '💜'),
      ContactoEmergencia(
        nombre: 'ICBF — protección de menores', nombreEN: 'ICBF — child protection',
        detalle: 'Atención y denuncia de casos que involucren menores.',
        detalleEN: 'Care and reporting of cases involving minors.',
        telefono: '141', emoji: '🧒'),
      ContactoEmergencia(
        nombre: '¿Te sientes en riesgo? Pregunta por Ángela', nombreEN: 'Feel at risk? Ask for Ángela',
        detalle: 'En bares, restaurantes y establecimientos aliados di: "Quiero hablar con Ángela". El personal activa un protocolo de acompañamiento para ayudarte a salir de la situación de forma segura.',
        detalleEN: 'At partner bars, restaurants and venues say: "Quiero hablar con Ángela" ("I want to talk to Ángela"). Staff will start a support protocol to help you get out of the situation safely.',
        telefono: '', emoji: '🌸'),
    ]),
  CategoriaEmergencia(
    titulo: 'CAI — puntos de apoyo', tituloEN: 'CAI — support points', emoji: '🏛️',
    contactos: [
      ContactoEmergencia(
        nombre: 'CAI Poblado', nombreEN: 'CAI Poblado',
        detalle: 'El Poblado. Carrera 43A #9-09.',
        detalleEN: 'El Poblado. Carrera 43A #9-09.',
        telefono: '', emoji: '📍',
        direccionMaps: 'CAI Poblado, Carrera 43A #9-09, Medellín'),
      ContactoEmergencia(
        nombre: 'CAI Bostón', nombreEN: 'CAI Bostón',
        detalle: 'Centro. Calle 52 #39-12.',
        detalleEN: 'Downtown. Calle 52 #39-12.',
        telefono: '', emoji: '📍',
        direccionMaps: 'CAI Bostón, Calle 52 #39-12, Medellín'),
      ContactoEmergencia(
        nombre: 'CAI Parque Bolívar', nombreEN: 'CAI Parque Bolívar',
        detalle: 'Centro. Carrera 49 #54-12.',
        detalleEN: 'Downtown. Carrera 49 #54-12.',
        telefono: '', emoji: '📍',
        direccionMaps: 'CAI Parque Bolívar, Carrera 49 #54-12, Medellín'),
      ContactoEmergencia(
        nombre: 'CAI Parque San Antonio', nombreEN: 'CAI Parque San Antonio',
        detalle: 'Centro. Carrera 46 #44-109.',
        detalleEN: 'Downtown. Carrera 46 #44-109.',
        telefono: '', emoji: '📍',
        direccionMaps: 'CAI Parque San Antonio, Carrera 46 #44-109, Medellín'),
      ContactoEmergencia(
        nombre: 'CAI La Castellana', nombreEN: 'CAI La Castellana',
        detalle: 'Laureles / Estadio. Calle 32EE #83B-123.',
        detalleEN: 'Laureles / Estadio. Calle 32EE #83B-123.',
        telefono: '', emoji: '📍',
        direccionMaps: 'CAI La Castellana, Calle 32EE #83B-123, Medellín'),
      ContactoEmergencia(
        nombre: 'CAI La Macarena', nombreEN: 'CAI La Macarena',
        detalle: 'Laureles / Eventos. Carrera 63A #44-140.',
        detalleEN: 'Laureles / Events. Carrera 63A #44-140.',
        telefono: '', emoji: '📍',
        direccionMaps: 'CAI La Macarena, Carrera 63A #44-140, Medellín'),
      ContactoEmergencia(
        nombre: 'CAI San Michel', nombreEN: 'CAI San Michel',
        detalle: 'Comuna 13 / San Javier. Calle 39F #108-75.',
        detalleEN: 'Comuna 13 / San Javier. Calle 39F #108-75.',
        telefono: '', emoji: '📍',
        direccionMaps: 'CAI San Michel, Calle 39F #108-75, Medellín'),
      ContactoEmergencia(
        nombre: 'CAI Bello Oriente', nombreEN: 'CAI Bello Oriente',
        detalle: 'Comuna 3 / Manrique. Calle 86B #22B-82.',
        detalleEN: 'Comuna 3 / Manrique. Calle 86B #22B-82.',
        telefono: '', emoji: '📍',
        direccionMaps: 'CAI Bello Oriente, Calle 86B #22B-82, Medellín'),
      ContactoEmergencia(
        nombre: 'Estación de Policía Manrique', nombreEN: 'Manrique Police Station',
        detalle: 'Comuna 3 / Manrique. Carrera 36 #85B-23.',
        detalleEN: 'Comuna 3 / Manrique. Carrera 36 #85B-23.',
        telefono: '', emoji: '📍',
        direccionMaps: 'Estación de Policía Manrique, Carrera 36 #85B-23, Medellín'),
    ]),
  CategoriaEmergencia(
    titulo: 'Salud', tituloEN: 'Health', emoji: '🏥',
    contactos: [
      ContactoEmergencia(
        nombre: 'Hospital Pablo Tobón Uribe', nombreEN: 'Pablo Tobón Uribe Hospital',
        detalle: 'Cl. 78B #69-240, Robledo. Urgencias 24/7.',
        detalleEN: 'Cl. 78B #69-240, Robledo. ER open 24/7.',
        telefono: '604 445 9000', emoji: '🏨',
        direccionMaps: 'Hospital Pablo Tobón Uribe, Cl. 78B #69-240, Medellín'),
      ContactoEmergencia(
        nombre: 'San Vicente Fundación', nombreEN: 'San Vicente Foundation Hospital',
        detalle: 'Cl. 64 #51D-154. Citas y urgencias 24h.',
        detalleEN: 'Cl. 64 #51D-154. Appointments and 24h ER.',
        telefono: '604 448 2626', emoji: '🏨',
        direccionMaps: 'San Vicente Fundación, Cl. 64 #51D-154, Medellín'),
    ]),
  CategoriaEmergencia(
    titulo: 'Migración', tituloEN: 'Immigration', emoji: '🛂',
    contactos: [
      ContactoEmergencia(
        nombre: 'Migración Colombia — Antioquia', nombreEN: 'Migración Colombia — Antioquia',
        detalle: 'Cl. 19 #80A-40, Belén La Nubia. L-V 8am-12m y 1-5pm.',
        detalleEN: 'Cl. 19 #80A-40, Belén La Nubia. Mon-Fri 8am-12pm & 1-5pm.',
        telefono: '01 8000 12 86 62', emoji: '📋',
        direccionMaps: 'Migración Colombia Medellín, Cl. 19 #80A-40, Belén La Nubia'),
      ContactoEmergencia(
        nombre: 'Puesto Migratorio — Aeropuerto JMC', nombreEN: 'Immigration Desk — JMC Airport',
        detalle: 'Atención 24 horas en el Aeropuerto José María Córdova.',
        detalleEN: '24-hour service at José María Córdova Airport.',
        telefono: '604 520 8531', emoji: '✈️',
        direccionMaps: 'Aeropuerto José María Córdova, Rionegro'),
    ]),
  CategoriaEmergencia(
    titulo: 'Información Turística', tituloEN: 'Tourist Information', emoji: 'ℹ️',
    contactos: [
      ContactoEmergencia(
        nombre: 'PIT — Red oficial Alcaldía', nombreEN: 'PIT — Official City Network',
        detalle: '7 puntos en Medellín + 4 en el departamento. Incluye uno en Guatapé (acceso Piedra del Peñol, jue-dom 9am-6pm).',
        detalleEN: '7 points in Medellín + 4 across the department. Includes one in Guatapé (La Piedra access, Thu-Sun 9am-6pm).',
        telefono: '123', emoji: '📍',
        direccionMaps: 'Punto de Información Turística Parque Berrío, Medellín'),
    ]),
  CategoriaEmergencia(
    titulo: 'Aeropuertos', tituloEN: 'Airports', emoji: '✈️',
    contactos: [
      ContactoEmergencia(
        nombre: 'José María Córdova (internacional)', nombreEN: 'José María Córdova (international)',
        detalle: 'Vereda Sajonia, Rionegro.',
        detalleEN: 'Vereda Sajonia, Rionegro.',
        telefono: '604 520 8531', emoji: '🛫',
        direccionMaps: 'Aeropuerto José María Córdova, Rionegro'),
      ContactoEmergencia(
        nombre: 'Olaya Herrera (nacional/regional)', nombreEN: 'Olaya Herrera (domestic/regional)',
        detalle: 'Cra 65A #14-157, Medellín.',
        detalleEN: 'Cra 65A #14-157, Medellín.',
        telefono: '604 520 8540', emoji: '🛬',
        direccionMaps: 'Aeropuerto Olaya Herrera, Cra 65A #14-157, Medellín'),
    ]),
  CategoriaEmergencia(
    titulo: 'Consulados', tituloEN: 'Consulates', emoji: '🏛️',
    contactos: [
      ContactoEmergencia(
        nombre: 'Nota general', nombreEN: 'General note',
        detalle: 'La mayoría de embajadas están en Bogotá. Estos son los consulados honorarios activos en Medellín — confirma siempre por teléfono antes de ir, ya que cambian de sede y horario con frecuencia.',
        detalleEN: 'Most embassies are in Bogotá. These are the active honorary consulates in Medellín — always confirm by phone before going, as they change address and hours frequently.',
        telefono: '', emoji: 'ℹ️'),
      ContactoEmergencia(
        nombre: 'España', nombreEN: 'Spain',
        detalle: 'Cl. 7D #43A-99, Of. 410, Torre Almagrán, El Poblado. L-V 8:30am-12m, solo con cita previa por WhatsApp.',
        detalleEN: 'Cl. 7D #43A-99, Of. 410, Torre Almagrán, El Poblado. Mon-Fri 8:30am-12pm, appointment only via WhatsApp.',
        telefono: '604 352 3451', emoji: '🇪🇸',
        direccionMaps: 'Torre Almagrán, Calle 7D #43A-99, El Poblado, Medellín'),
      ContactoEmergencia(
        nombre: 'Países Bajos', nombreEN: 'Netherlands',
        detalle: 'Mall Palms Avenue, Cl. 18 #35-69, Nivel -3 Of. 9749, Las Palmas. L-V 9am-1pm, con cita previa.',
        detalleEN: 'Mall Palms Avenue, Cl. 18 #35-69, Level -3 Of. 9749, Las Palmas. Mon-Fri 9am-1pm, by appointment.',
        telefono: '604 366 2591', emoji: '🇳🇱',
        direccionMaps: 'Mall Palms Avenue, Calle 18 #35-69, Las Palmas, Medellín'),
      ContactoEmergencia(
        nombre: 'Suecia', nombreEN: 'Sweden',
        detalle: 'Cra. 43A #14-27, Edificio Colinas del Poblado, Local 501. Solo con cita previa.',
        detalleEN: 'Cra. 43A #14-27, Colinas del Poblado Building, Local 501. By appointment only.',
        telefono: '604 322 0520', emoji: '🇸🇪',
        direccionMaps: 'Edificio Colinas del Poblado, Carrera 43A #14-27, Medellín'),
      ContactoEmergencia(
        nombre: 'México', nombreEN: 'Mexico',
        detalle: 'Cl. 36 #66A-70, Barrio Los Conquistadores. L-V 9am-6pm. Verifica datos antes de ir — pueden haber cambiado.',
        detalleEN: 'Cl. 36 #66A-70, Los Conquistadores neighborhood. Mon-Fri 9am-6pm. Verify details before going — may have changed.',
        telefono: '604 351 4812', emoji: '🇲🇽',
        direccionMaps: 'Calle 36 #66A-70, Los Conquistadores, Medellín'),
      ContactoEmergencia(
        nombre: 'India', nombreEN: 'India',
        detalle: 'Cra. 30 #10C-228, Of. 961. Horario y teléfono no confirmados — escribe antes de ir.',
        detalleEN: 'Cra. 30 #10C-228, Of. 961. Hours and phone not confirmed — contact before going.',
        telefono: '', emoji: '🇮🇳',
        direccionMaps: 'Carrera 30 #10C-228, Medellín'),
      ContactoEmergencia(
        nombre: 'Portugal', nombreEN: 'Portugal',
        detalle: 'Existe cónsul honorario en Medellín pero sin dirección ni teléfono público confirmado. Contacta la Embajada de Portugal en Bogotá para gestiones urgentes.',
        detalleEN: 'An honorary consul exists in Medellín but no public address or phone is confirmed. Contact the Portuguese Embassy in Bogotá for urgent matters.',
        telefono: '', emoji: '🇵🇹'),
      ContactoEmergencia(
        nombre: 'Italia — CERRADO', nombreEN: 'Italy — CLOSED',
        detalle: 'El consulado honorario de Italia en Medellín fue suspendido. Ciudadanos italianos deben dirigirse a la Embajada en Bogotá.',
        detalleEN: 'The Italian honorary consulate in Medellín has been suspended. Italian citizens should contact the Embassy in Bogotá.',
        telefono: '', emoji: '🇮🇹'),
      ContactoEmergencia(
        nombre: 'Chile', nombreEN: 'Chile',
        detalle: 'Cra. 43A #7A-50, El Poblado. Confirma por teléfono antes de ir.',
        detalleEN: 'Cra. 43A #7A-50, El Poblado. Confirm by phone before going.',
        telefono: '', emoji: '🇨🇱',
        direccionMaps: 'Carrera 43A #7A-50, El Poblado, Medellín'),
      ContactoEmergencia(
        nombre: 'Perú', nombreEN: 'Peru',
        detalle: 'Cra. 43A #1 Sur-31, El Poblado. Confirma por teléfono antes de ir.',
        detalleEN: 'Cra. 43A #1 Sur-31, El Poblado. Confirm by phone before going.',
        telefono: '', emoji: '🇵🇪',
        direccionMaps: 'Carrera 43A #1 Sur-31, El Poblado, Medellín'),
      ContactoEmergencia(
        nombre: 'Panamá', nombreEN: 'Panama',
        detalle: 'Cl. 10 #42-45, El Poblado. Confirma por teléfono antes de ir.',
        detalleEN: 'Cl. 10 #42-45, El Poblado. Confirm by phone before going.',
        telefono: '', emoji: '🇵🇦',
        direccionMaps: 'Calle 10 #42-45, El Poblado, Medellín'),
      ContactoEmergencia(
        nombre: 'Venezuela', nombreEN: 'Venezuela',
        detalle: 'Cl. 42 #79-06, Laureles / Occidente. Confirma por teléfono antes de ir.',
        detalleEN: 'Cl. 42 #79-06, Laureles / West. Confirm by phone before going.',
        telefono: '', emoji: '🇻🇪',
        direccionMaps: 'Calle 42 #79-06, Medellín'),
      ContactoEmergencia(
        nombre: 'Bélgica', nombreEN: 'Belgium',
        detalle: 'Diagonal 75B #2A-120, Laureles / Occidente. Confirma por teléfono antes de ir.',
        detalleEN: 'Diagonal 75B #2A-120, Laureles / West. Confirm by phone before going.',
        telefono: '', emoji: '🇧🇪',
        direccionMaps: 'Diagonal 75B #2A-120, Medellín'),
      ContactoEmergencia(
        nombre: 'Alemania', nombreEN: 'Germany',
        detalle: 'Cra. 48 #26 Sur-181, Envigado. Confirma por teléfono antes de ir.',
        detalleEN: 'Cra. 48 #26 Sur-181, Envigado. Confirm by phone before going.',
        telefono: '', emoji: '🇩🇪',
        direccionMaps: 'Carrera 48 #26 Sur-181, Envigado'),
      ContactoEmergencia(
        nombre: 'Brasil', nombreEN: 'Brazil',
        detalle: 'Cra. 42 #54A-155, Itagüí. Confirma por teléfono antes de ir.',
        detalleEN: 'Cra. 42 #54A-155, Itagüí. Confirm by phone before going.',
        telefono: '', emoji: '🇧🇷',
        direccionMaps: 'Carrera 42 #54A-155, Itagüí'),
    ]),
];


class Colaborador {
  final String nombre;
  final String handle;
  final String plataforma;
  final String descripcion;
  final String descripcionEN;
  final String emoji;
  final String? logoAsset;
  final String urlCanal;
  final String? urlInstagram;
  final String? urlFacebook;
  final String rutaVinculada;
  final String rutaVinculadaEN;
  final Color color;
  const Colaborador({
    required this.nombre, required this.handle,
    required this.plataforma,
    required this.descripcion, required this.descripcionEN,
    required this.emoji,
    this.logoAsset,
    required this.urlCanal,
    this.urlInstagram,
    this.urlFacebook,
    required this.rutaVinculada, required this.rutaVinculadaEN,
    required this.color,
  });
}

const List<Colaborador> kColaboradores = [
  Colaborador(
    nombre: 'Santiago Vargas',
    handle: '@TequesucaTravels',
    plataforma: 'YouTube · Instagram · Facebook',
    descripcion: 'DJ, productor y motoviajero colombiano. Tequesuca Travels es un proyecto de exploración y divulgación que invita a descubrir Colombia a través de sus carreteras, paisajes, historia y riqueza cultural. En cada recorrido rescata las historias de las comunidades, explora lugares con valor histórico y patrimonial, y visibiliza tradiciones locales. La ruta de Guatapé en Rutero MDE fue co-creada con él.',
    descripcionEN: 'DJ, producer and Colombian motovlogger. Tequesuca Travels is an exploration and storytelling project that invites people to discover Colombia through its roads, landscapes, history and cultural richness. Every journey uncovers community stories, heritage sites and local traditions. The Guatapé route on Rutero MDE was co-created with him.',
    emoji: '🏍️',
    logoAsset: 'assets/images/colaboradores/logo_tequesuca.png',
    urlCanal: 'https://www.youtube.com/@TequesucaTravels',
    urlInstagram: 'https://www.instagram.com/tequesuca_travels/',
    urlFacebook: 'https://web.facebook.com/profile.php?id=61577390962430',
    rutaVinculada: 'Ruta Guatapé — La Piedra del Peñol',
    rutaVinculadaEN: 'Guatapé Route — La Piedra del Peñol',
    color: Color(0xFF2D5A1B)),
];

class ColaboradoresScreen extends StatelessWidget {
  const ColaboradoresScreen({super.key});

  Future<void> _abrirCanal(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Column(children: [
        Container(
          decoration: BoxDecoration(
            color: RDSColor.base,
            border: Border(bottom: BorderSide(color: RDSColor.gold.withOpacity(0.1)))),
          child: SafeArea(bottom: false, child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Row(children: [
              GestureDetector(onTap: () => Navigator.pop(context),
                child: Container(width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06), shape: BoxShape.circle,
                    border: Border.all(color: RDSColor.gold.withOpacity(0.2))),
                  child: const Center(child: Text('←',
                    style: TextStyle(color: RDSColor.textPrimary, fontSize: 16))))),
              const SizedBox(width: 12),
              Expanded(child: Text(t('Colaboradores', 'Collaborators'),
                style: const TextStyle(fontFamily: 'PlayfairDisplay',
                  fontSize: 19, fontWeight: FontWeight.w900, color: RDSColor.textPrimary))),
              const Text('🎬', style: TextStyle(fontSize: 20)),
            ])))),
        Expanded(child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            Text(t('Creadores que exploran contigo', 'Creators who explore with you'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900,
                color: RDSColor.textMuted, letterSpacing: 1.5)),
            const SizedBox(height: 4),
            Text(t('Personas reales que muestran Medellín en terreno — con cámara, con moto, con pasión.',
                'Real people showing Medellín in the field — with camera, with motorcycle, with passion.'),
              style: TextStyle(color: RDSColor.textMuted.withOpacity(0.6), fontSize: 11, height: 1.4)),
            const SizedBox(height: 16),

            // Leer colaboradores de Firestore con fallback a hardcodeados
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                .collection('colaboradores')
                .where('activo', isEqualTo: true)
                .snapshots(),
              builder: (ctx, snap) {
                final List<Colaborador> lista;
                if (snap.hasData && snap.data!.docs.isNotEmpty) {
                  lista = snap.data!.docs.map((doc) {
                    final d = doc.data() as Map<String, dynamic>;
                    Color color = RDSColor.green;
                    try { color = Color(int.parse((d['color']?.toString() ?? '#2D5A1B').replaceAll('#', '0xFF'))); } catch (_) {}
                    return Colaborador(
                      nombre: d['nombre']?.toString() ?? '',
                      handle: d['handle']?.toString() ?? '',
                      plataforma: d['plataforma']?.toString() ?? 'YouTube',
                      descripcion: d['descripcion']?.toString() ?? '',
                      descripcionEN: d['descripcionEN']?.toString() ?? '',
                      emoji: d['emoji']?.toString() ?? '🎬',
                      urlCanal: d['urlCanal']?.toString() ?? '',
                      rutaVinculada: d['rutaVinculada']?.toString() ?? '',
                      rutaVinculadaEN: d['rutaVinculadaEN']?.toString() ?? '',
                      color: color,
                    );
                  }).toList();
                } else {
                  lista = kColaboradores;
                }
                return Column(children: lista.map((c) =>
                  _ColaboradorCard(colaborador: c, onAbrirCanal: _abrirCanal)).toList());
              }),

            // Placeholder próximo colaborador
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: RDSColor.card, borderRadius: BorderRadius.circular(16),
                border: Border.all(color: RDSColor.gold.withOpacity(0.15), style: BorderStyle.solid)),
              child: Column(children: [
                Text('🎥', style: TextStyle(fontSize: 28, color: RDSColor.textMuted.withOpacity(0.3))),
                const SizedBox(height: 8),
                Text(t('¿Eres creador de contenido?', 'Are you a content creator?'),
                  style: TextStyle(color: RDSColor.textMuted.withOpacity(0.5),
                    fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(t('Escríbenos a paulflopezp@gmail.com',
                    'Write us at paulflopezp@gmail.com'),
                  style: TextStyle(color: RDSColor.textMuted.withOpacity(0.4), fontSize: 11)),
              ])),
          ])),
      ]));
  }
}

class _ColaboradorCard extends StatelessWidget {
  final Colaborador colaborador;
  final Future<void> Function(String) onAbrirCanal;
  const _ColaboradorCard({required this.colaborador, required this.onAbrirCanal});

  @override
  Widget build(BuildContext context) {
    final c = colaborador;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: RDSColor.card, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.color.withOpacity(0.25))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Banner superior
        Container(
          height: 80,
          decoration: BoxDecoration(
            color: RDSColor.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
            gradient: LinearGradient(
              colors: [c.color.withOpacity(0.3), const Color(0xFF050A04)],
              begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: c.color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.color.withOpacity(0.4))),
                child: Text('COLABORADOR', style: TextStyle(
                  color: c.color, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1))),
              const Spacer(),
              Text(c.plataforma, style: TextStyle(color: RDSColor.textMuted.withOpacity(0.5), fontSize: 11)),
            ]))),
        // Contenido
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: c.color.withOpacity(0.4), width: 2),
                  boxShadow: [BoxShadow(color: c.color.withOpacity(0.2), blurRadius: 8)]),
                child: ClipOval(child: c.logoAsset != null
                  ? Image.asset(c.logoAsset!, fit: BoxFit.cover, width: 56, height: 56)
                  : Center(child: Text(c.emoji, style: const TextStyle(fontSize: 24))))),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.nombre, style: const TextStyle(color: RDSColor.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
                Text(c.handle, style: TextStyle(color: c.color, fontSize: 11, fontWeight: FontWeight.w700)),
              ]),
            ]),
            const SizedBox(height: 12),
            Text(t(c.descripcion, c.descripcionEN),
              style: TextStyle(color: RDSColor.textMuted.withOpacity(0.85), fontSize: 12, height: 1.5)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: RDSColor.surface, borderRadius: BorderRadius.circular(10),
                border: Border.all(color: RDSColor.gold.withOpacity(0.2))),
              child: Row(children: [
                const Text('🗺️', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t('Ruta en Rutero MDE', 'Route on Rutero MDE'),
                    style: const TextStyle(color: RDSColor.gold, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1)),
                  const SizedBox(height: 2),
                  Text(t(c.rutaVinculada, c.rutaVinculadaEN),
                    style: const TextStyle(color: RDSColor.textPrimary, fontSize: 12, fontWeight: FontWeight.w700)),
                ])),
              ])),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () => onAbrirCanal(c.urlCanal),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: c.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.color.withOpacity(0.4))),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('▶', style: TextStyle(color: c.color, fontSize: 14)),
                  const SizedBox(width: 8),
                  Text(t('Ver canal en YouTube', 'View YouTube channel'),
                    style: TextStyle(color: c.color, fontSize: 13, fontWeight: FontWeight.w800)),
                ]))),
            // Botones Instagram y Facebook si existen
            if (c.urlInstagram != null || c.urlFacebook != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                if (c.urlInstagram != null)
                  Expanded(child: GestureDetector(
                    onTap: () => onAbrirCanal(c.urlInstagram!),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE1306C).withOpacity(0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE1306C).withOpacity(0.35))),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Text('📸', style: TextStyle(fontSize: 13)),
                        const SizedBox(width: 6),
                        const Text('Instagram',
                          style: TextStyle(color: Color(0xFFE1306C), fontSize: 12, fontWeight: FontWeight.w700)),
                      ])))),
                if (c.urlInstagram != null && c.urlFacebook != null)
                  const SizedBox(width: 8),
                if (c.urlFacebook != null)
                  Expanded(child: GestureDetector(
                    onTap: () => onAbrirCanal(c.urlFacebook!),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1877F2).withOpacity(0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF1877F2).withOpacity(0.35))),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Text('👍', style: TextStyle(fontSize: 13)),
                        const SizedBox(width: 6),
                        const Text('Facebook',
                          style: TextStyle(color: Color(0xFF1877F2), fontSize: 12, fontWeight: FontWeight.w700)),
                      ])))),
              ]),
            ],
          ])),
      ]));
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  CAPTURA DE CAMPO (04/07/2026)
//  Solo para admin — toma fotos en sitios reales con GPS,
//  detecta el sitio y ruta más cercanos, y guarda con marca de agua.
// ════════════════════════════════════════════════════════════════════════════
class CapturasDeCampoScreen extends StatefulWidget {
  const CapturasDeCampoScreen({super.key});
  @override
  State<CapturasDeCampoScreen> createState() => _CapturasDeCampoScreenState();
}

class _CapturasDeCampoScreenState extends State<CapturasDeCampoScreen> {
  // Solo disponible para el correo admin
  static const String _adminEmail = 'paulflopezp@gmail.com';

  bool get _esAdmin {
    final user = FirebaseAuth.instance.currentUser;
    return user?.email == _adminEmail;
  }

  String _estado = '';
  String _sitioDetectado = '';
  String _rutaDetectada = '';
  bool _buscandoGPS = false;
  List<Map<String, dynamic>> _capturas = [];

  // Encuentra el sitio más cercano a la posición actual
  Map<String, dynamic>? _encontrarSitioCercano(double lat, double lng) {
    SitioMapa? sitioCercano;
    double distanciaMinima = double.infinity;

    for (final sitio in kSitiosMapa) {
      final dLat = sitio.posicion.latitude - lat;
      final dLng = sitio.posicion.longitude - lng;
      final distancia = math.sqrt(dLat * dLat + dLng * dLng) * 111000;
      if (distancia < distanciaMinima) {
        distanciaMinima = distancia;
        sitioCercano = sitio;
      }
    }

    if (distanciaMinima <= 800 && sitioCercano != null) {
      return {'nombre': sitioCercano.nombre, 'ruta': sitioCercano.ruta, 'lat': sitioCercano.posicion.latitude, 'lng': sitioCercano.posicion.longitude};
    }
    return null;
  }

  Future<void> _detectarSitio() async {
    setState(() { _buscandoGPS = true; _estado = t('Obteniendo ubicación...', 'Getting location...'); });
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)));
      final sitio = _encontrarSitioCercano(pos.latitude, pos.longitude);
      if (sitio != null) {
        setState(() {
          _sitioDetectado = sitio['nombre']?.toString() ?? '';
          _rutaDetectada = sitio['ruta']?.toString() ?? '';
          _estado = t('📍 Sitio detectado', '📍 Site detected');
        });
      } else {
        setState(() { _estado = t('⚠️ Ningún sitio en los 800m cercanos', '⚠️ No site within 800m'); _sitioDetectado = ''; _rutaDetectada = ''; });
      }
    } catch (e) {
      setState(() { _estado = t('Error de GPS: $e', 'GPS error: $e'); });
    } finally {
      setState(() { _buscandoGPS = false; });
    }
  }

  Future<void> _tomarFoto() async {
    if (_sitioDetectado.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: Colors.orange,
        content: Text(t('Primero detecta el sitio con GPS', 'First detect the site with GPS'))));
      return;
    }
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 90);
    if (picked == null) return;

    // Dibujar marca de agua con datos del sitio sobre la imagen
    String pathFinal = picked.path;
    try {
      final bytes = await File(picked.path).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final img = frame.image;
      final w = img.width.toDouble();
      final h = img.height.toDouble();

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      // Dibujar imagen original
      canvas.drawImage(img, Offset.zero, Paint());

      // Fondo oscuro semitransparente en la parte inferior
      final bannerH = h * 0.12;
      canvas.drawRect(
        Rect.fromLTWH(0, h - bannerH, w, bannerH),
        Paint()..color = const Color(0xCC000000));

      // Logo Rutero MDE
      final paintLogo = TextPainter(
        text: TextSpan(text: '🗺️ RUTERO MDE',
          style: TextStyle(color: const Color(0xFF5BAD6F), fontSize: w * 0.028, fontWeight: FontWeight.w900)),
        textDirection: TextDirection.ltr);
      paintLogo.layout();
      paintLogo.paint(canvas, Offset(w * 0.03, h - bannerH + bannerH * 0.08));

      // Nombre del sitio
      final paintSitio = TextPainter(
        text: TextSpan(text: _sitioDetectado,
          style: TextStyle(color: Colors.white, fontSize: w * 0.032, fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr);
      paintSitio.layout(maxWidth: w * 0.94);
      paintSitio.paint(canvas, Offset(w * 0.03, h - bannerH + bannerH * 0.32));

      // Nombre de la ruta
      final paintRuta = TextPainter(
        text: TextSpan(text: _rutaDetectada,
          style: TextStyle(color: const Color(0xFFE8C96A), fontSize: w * 0.022)),
        textDirection: TextDirection.ltr);
      paintRuta.layout(maxWidth: w * 0.94);
      paintRuta.paint(canvas, Offset(w * 0.03, h - bannerH + bannerH * 0.58));

      // Fecha
      final fecha = DateTime.now();
      final fechaStr = '${fecha.day}/${fecha.month}/${fecha.year}  ${fecha.hour.toString().padLeft(2,'0')}:${fecha.minute.toString().padLeft(2,'0')}';
      final paintFecha = TextPainter(
        text: TextSpan(text: fechaStr,
          style: TextStyle(color: Colors.white60, fontSize: w * 0.020)),
        textDirection: TextDirection.ltr);
      paintFecha.layout();
      paintFecha.paint(canvas, Offset(w * 0.03, h - bannerH + bannerH * 0.76));

      // Convertir a bytes PNG
      final picture = recorder.endRecording();
      final imgFinal = await picture.toImage(img.width, img.height);
      final byteData = await imgFinal.toByteData(format: ui.ImageByteFormat.png);
      if (byteData != null) {
        // Directorio persistente (no temporal — el SO puede limpiar getTemporaryDirectory)
        final docsDir = await getApplicationDocumentsDirectory();
        final ruteroDir = Directory('${docsDir.path}/RuteroMDE');
        if (!await ruteroDir.exists()) await ruteroDir.create(recursive: true);
        final tempFile = File('${ruteroDir.path}/rutero_${DateTime.now().millisecondsSinceEpoch}.png');
        await tempFile.writeAsBytes(byteData.buffer.asUint8List());
        pathFinal = tempFile.path;
      }
    } catch (e) {
      debugPrint('⚠️ No se pudo aplicar marca de agua: $e');
    }

    // Guardar en galería del celular
    bool guardadaEnGaleria = false;
    try {
      // Android 14+ requiere solicitar acceso antes de escribir en galería
      final tieneAcceso = await Gal.hasAccess(toAlbum: true);
      if (!tieneAcceso) await Gal.requestAccess(toAlbum: true);
      await Gal.putImage(pathFinal, album: 'Rutero MDE');
      guardadaEnGaleria = true;
    } catch (e) {
      debugPrint('⚠️ No se pudo guardar en galería: $e');
    }

    setState(() {
      _capturas.insert(0, {
        'path': pathFinal,
        'sitio': _sitioDetectado,
        'ruta': _rutaDetectada,
        'fecha': DateTime.now().toIso8601String(),
      });
      _estado = guardadaEnGaleria
        ? t('✅ Foto guardada en galería con marca de agua', '✅ Photo saved to gallery with watermark')
        : t('✅ Foto registrada (sin acceso a galería)', '✅ Photo registered (no gallery access)');
    });

    if (mounted && guardadaEnGaleria) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: RDSColor.green,
        content: Text(t(
          '📸 Foto guardada en álbum "Rutero MDE" con datos del sitio',
          '📸 Photo saved to "Rutero MDE" album with site data'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_esAdmin) {
      return Scaffold(
        backgroundColor: RDSColor.overlay,
        appBar: AppBar(backgroundColor: RDSColor.overlay, title: Text(t('Captura de campo', 'Field capture'))),
        body: Center(child: Text(t('Solo disponible para administradores', 'Only available for admins'),
          style: const TextStyle(color: RDSColor.textMuted))));
    }

    return Scaffold(
      backgroundColor: RDSColor.overlay,
      appBar: AppBar(
        backgroundColor: RDSColor.card,
        title: Text(t('📸 Captura de campo', '📸 Field capture'),
          style: const TextStyle(color: RDSColor.textPrimary, fontWeight: FontWeight.w800)),
        leading: IconButton(icon: const Icon(RDSIcons.back, color: RDSColor.textPrimary), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Info
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: RDSColor.green.withOpacity(0.08), borderRadius: BorderRadius.circular(12),
              border: Border.all(color: RDSColor.green.withOpacity(0.25))),
            child: Text(
              t('Detecta tu ubicación → la app identifica el sitio más cercano (máx. 800m) → toma la foto → queda registrada con el nombre del sitio y la ruta.',
                'Detect your location → the app identifies the nearest site (max. 800m) → take the photo → saved with site name and route.'),
              style: const TextStyle(color: RDSColor.textMuted, fontSize: 12, height: 1.5))),

          const SizedBox(height: 20),

          // Sitio detectado
          if (_sitioDetectado.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: RDSColor.card, borderRadius: BorderRadius.circular(12),
                border: Border.all(color: RDSColor.green.withOpacity(0.4))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('📍 $_sitioDetectado',
                  style: const TextStyle(color: RDSColor.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(_rutaDetectada, style: const TextStyle(color: RDSColor.green, fontSize: 11)),
              ])),
            const SizedBox(height: 12),
          ],

          // Estado
          if (_estado.isNotEmpty)
            Text(_estado, style: TextStyle(color: _estado.contains('⚠️') ? Colors.orange : RDSColor.green, fontSize: 12)),

          const SizedBox(height: 20),

          // Botones
          Row(children: [
            Expanded(child: GestureDetector(
              onTap: _buscandoGPS ? null : _detectarSitio,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: RDSColor.card, borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: RDSColor.green.withOpacity(0.4))),
                child: Center(child: _buscandoGPS
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: RDSColor.green))
                  : Text(t('📍 Detectar sitio', '📍 Detect site'),
                    style: const TextStyle(color: RDSColor.green, fontWeight: FontWeight.w700)))))),
            const SizedBox(width: 12),
            Expanded(child: GestureDetector(
              onTap: _tomarFoto,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [RDSColor.green, RDSColor.green.withOpacity(0.7)]),
                  borderRadius: BorderRadius.circular(12)),
                child: Center(child: Text(t('📸 Tomar foto', '📸 Take photo'),
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800)))))),
          ]),

          const SizedBox(height: 28),

          // Galería de capturas de esta sesión
          if (_capturas.isNotEmpty) ...[
            Text(t('Capturas de esta sesión', 'This session captures'),
              style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ..._capturas.map((c) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: RDSColor.card, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(File(c['path']?.toString() ?? ''),
                    width: 60, height: 60, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(width: 60, height: 60, color: RDSColor.green.withOpacity(0.2),
                      child: const Icon(Icons.image, color: RDSColor.green)))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c['sitio']?.toString() ?? '', style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(c['ruta']?.toString() ?? '', style: const TextStyle(color: RDSColor.green, fontSize: 10)),
                  Text((c['fecha']?.toString() ?? '').substring(0, 16).replaceAll('T', ' '),
                    style: const TextStyle(color: RDSColor.textMuted, fontSize: 10)),
                ])),
              ]))).toList(),
          ],
        ]),
      ),
    );
  }
}

class EmergenciaScreen extends StatelessWidget {
  const EmergenciaScreen({super.key});

  Future<void> _llamar(String telefono) async {
    final numeroLimpio = telefono.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri(scheme: 'tel', path: numeroLimpio);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _comoLlegar(String query) async {
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Column(children: [
        Container(
          decoration: BoxDecoration(
            color: RDSColor.base,
            border: Border(bottom: BorderSide(color: RDSColor.gold.withOpacity(0.1)))),
          child: SafeArea(bottom: false, child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Row(children: [
              GestureDetector(onTap: () => Navigator.pop(context),
                child: Container(width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    shape: BoxShape.circle,
                    border: Border.all(color: RDSColor.gold.withOpacity(0.2))),
                  child: const Center(child: Text('←',
                    style: TextStyle(color: RDSColor.textPrimary, fontSize: 16))))),
              const SizedBox(width: 12),
              Expanded(child: Text(t('Directorio de emergencia','Emergency directory'),
                style: const TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 19, fontWeight: FontWeight.w900,
                  color: RDSColor.textPrimary, letterSpacing: 0.3))),
              const Text('🆘', style: TextStyle(fontSize: 20)),
            ])))),
        Expanded(child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          itemCount: kDirectorioEmergencias.length,
          itemBuilder: (ctx, i) {
            final cat = kDirectorioEmergencias[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(cat.emoji, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text(t(cat.titulo, cat.tituloEN),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900,
                      color: RDSColor.textMuted, letterSpacing: 1.5)),
                ]),
                const SizedBox(height: 10),
                ...cat.contactos.map((c) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: RDSColor.card, borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.08))),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.emoji, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t(c.nombre, c.nombreEN),
                        style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(t(c.detalle, c.detalleEN),
                        style: TextStyle(color: RDSColor.textMuted.withOpacity(0.85), fontSize: 11.5, height: 1.4)),
                      if (c.telefono.isNotEmpty || c.direccionMaps != null) ...[
                        const SizedBox(height: 8),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          if (c.telefono.isNotEmpty)
                            GestureDetector(
                              onTap: () => _llamar(c.telefono),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: RDSColor.green.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: RDSColor.green.withOpacity(0.3))),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  const Text('📞', style: TextStyle(fontSize: 12)),
                                  const SizedBox(width: 6),
                                  Text(c.telefono,
                                    style: const TextStyle(color: RDSColor.green, fontSize: 12, fontWeight: FontWeight.w700)),
                                ]))),
                          if (c.direccionMaps != null)
                            GestureDetector(
                              onTap: () => _comoLlegar(c.direccionMaps!),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: RDSColor.gold.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: RDSColor.gold.withOpacity(0.3))),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  const Text('🧭', style: TextStyle(fontSize: 12)),
                                  const SizedBox(width: 6),
                                  Text(t('Cómo llegar','Get directions'),
                                    style: const TextStyle(color: RDSColor.gold, fontSize: 12, fontWeight: FontWeight.w700)),
                                ]))),
                        ]),
                      ],
                    ])),
                  ]))),
              ]));
          })),
      ]));
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  💱 CONVERSOR DE MONEDA + 🗣️ DICCIONARIO PAISA
//  Conversor: 1 llamada http a API gratuita, cacheada en shared_preferences.
//  Diccionario: lista estática, mismo patrón que kCuriosidadesPorSitio.
// ═══════════════════════════════════════════════════════════════════════════

/// Una palabra del diccionario paisa
class _PalabraPaisa {
  final String palabra;
  final String significado;
  final String significadoEN;
  final String ejemplo;
  final String ejemploEN;
  const _PalabraPaisa({
    required this.palabra,
    required this.significado,
    required this.significadoEN,
    required this.ejemplo,
    required this.ejemploEN,
  });
}

const List<_PalabraPaisa> kDiccionarioPaisa = [
  _PalabraPaisa(
    palabra: 'BERRACO',
    significado: 'Valiente, capaz, o que hace algo muy bien.',
    significadoEN: 'Brave, capable, or someone who does something really well.',
    ejemplo: '"Subir los 740 escalones de La Piedra del Peñol sin parar — ¡qué berraco!"',
    ejemploEN: '"Climbing all 740 steps of La Piedra del Peñol without stopping — what a berraco!"'),
  _PalabraPaisa(
    palabra: 'PARCERO/A',
    significado: 'Amigo, amiga, compañero cercano.',
    significadoEN: 'Friend, buddy, close companion.',
    ejemplo: '"Vamos pa\' la Comuna 13, parcero."',
    ejemploEN: '"Let\'s go to Comuna 13, parcero (buddy)."'),
  _PalabraPaisa(
    palabra: 'ESO ES UN PARCHE',
    significado: 'Un plan, una reunión informal con amigos.',
    significadoEN: 'A plan, an informal hangout with friends.',
    ejemplo: '"El parche de hoy es subir al Cerro El Salvador."',
    ejemploEN: '"Today\'s parche (plan) is climbing Cerro El Salvador."'),
  _PalabraPaisa(
    palabra: '¡QUÉ CHIMBA!',
    significado: 'Expresión de asombro o aprobación — ¡qué genial!',
    significadoEN: 'Expression of amazement or approval — how awesome!',
    ejemplo: '"¡Qué chimba de vista desde Guatapé!"',
    ejemploEN: '"What an awesome view from Guatapé!"'),
  _PalabraPaisa(
    palabra: 'BACANO/A',
    significado: 'Algo bueno, agradable, que vale la pena.',
    significadoEN: 'Something good, pleasant, worthwhile.',
    ejemplo: '"Esta ruta por el Centro está muy bacana."',
    ejemploEN: '"This downtown route is really bacana (cool)."'),
  _PalabraPaisa(
    palabra: 'ARRIADO/A',
    significado: 'Cansado, agotado físicamente.',
    significadoEN: 'Tired, physically exhausted.',
    ejemplo: '"Después de subir al Peñol quedé arriado."',
    ejemploEN: '"After climbing El Peñol I was arriado (wiped out)."'),
  _PalabraPaisa(
    palabra: 'ABRIRSE',
    significado: 'Irse, marcharse de un lugar.',
    significadoEN: 'To leave, to head out.',
    ejemplo: '"Ya nos vamos a abrir, se hizo tarde."',
    ejemploEN: '"We\'re heading out now, it got late."'),
  _PalabraPaisa(
    palabra: 'CAMELLAR',
    significado: 'Trabajar.',
    significadoEN: 'To work.',
    ejemplo: '"Los artesanos de la Comuna 13 camellan duro todos los días."',
    ejemploEN: '"The artisans of Comuna 13 camellan (work) hard every day."'),
];

// ─────────────────────────────────────────────────────────────────────────
//  PANTALLA — Moneda + Jerga Paisa
// ─────────────────────────────────────────────────────────────────────────
class _Moneda {
  final String code, flag, es, en;
  const _Moneda(this.code, this.flag, this.es, this.en);
}

const List<_Moneda> _kMonedas = [
  _Moneda('USD', '🇺🇸', 'Dólar estadounidense', 'US dollar'),
  _Moneda('EUR', '🇪🇺', 'Euro', 'Euro'),
  _Moneda('GBP', '🇬🇧', 'Libra esterlina', 'British pound'),
  _Moneda('CAD', '🇨🇦', 'Dólar canadiense', 'Canadian dollar'),
  _Moneda('AUD', '🇦🇺', 'Dólar australiano', 'Australian dollar'),
  _Moneda('BRL', '🇧🇷', 'Real brasileño', 'Brazilian real'),
  _Moneda('MXN', '🇲🇽', 'Peso mexicano', 'Mexican peso'),
  _Moneda('ARS', '🇦🇷', 'Peso argentino', 'Argentine peso'),
  _Moneda('CLP', '🇨🇱', 'Peso chileno', 'Chilean peso'),
  _Moneda('PEN', '🇵🇪', 'Sol peruano', 'Peruvian sol'),
  _Moneda('CHF', '🇨🇭', 'Franco suizo', 'Swiss franc'),
  _Moneda('JPY', '🇯🇵', 'Yen japonés', 'Japanese yen'),
];

class MonedaYJergaScreen extends StatefulWidget {
  const MonedaYJergaScreen({super.key});
  @override
  State<MonedaYJergaScreen> createState() => _MonedaYJergaScreenState();
}

class _MonedaYJergaScreenState extends State<MonedaYJergaScreen> {
  // TRM oficial (Superfinanciera, datos.gov.co): COP por 1 USD
  double? _trmCop;
  DateTime? _fechaTrm;
  // Tasas de mercado USD → X (para las demás monedas y como respaldo de la TRM)
  Map<String, double> _tasasUsd = {};
  DateTime? _fechaMercado;
  bool _cargando = true;
  bool _esOffline = false;
  String _moneda = 'USD';
  bool _haciaCop = true; // true: moneda → COP · false: COP → moneda
  final TextEditingController _montoCtrl = TextEditingController(text: '1');
  Set<String> _palabrasAprendidas = {};

  @override
  void initState() {
    super.initState();
    _cargarTasa();
    _cargarPalabrasAprendidas();
  }

  Future<void> _cargarPalabrasAprendidas() async {
    final prefs = await SharedPreferences.getInstance();
    final lista = prefs.getStringList('palabras_paisa_aprendidas') ?? [];
    if (mounted) setState(() => _palabrasAprendidas = lista.toSet());
  }

  Future<void> _marcarAprendida(String palabra) async {
    final prefs = await SharedPreferences.getInstance();
    _palabrasAprendidas.add(palabra);
    await prefs.setStringList('palabras_paisa_aprendidas', _palabrasAprendidas.toList());
    if (mounted) setState(() {});
  }

  Future<void> _cargarTasa() async {
    final prefs = await SharedPreferences.getInstance();
    double? trm;
    DateTime? fTrm;
    final Map<String, double> rates = {};
    DateTime? fMer;

    // 1) TRM oficial (Superfinanciera) — datos abiertos del Gobierno de Colombia
    try {
      final hoy = DateTime.now();
      String d2(int n) => n.toString().padLeft(2, '0');
      final tope = '${hoy.year}-${d2(hoy.month)}-${d2(hoy.day)}T23:59:59';
      final uri = Uri.https('www.datos.gov.co', '/resource/32sa-8pi3.json', {
        '\$where': "vigenciadesde <= '$tope'",
        '\$order': 'vigenciadesde DESC',
        '\$limit': '1',
      });
      final r = await http.get(uri).timeout(const Duration(seconds: 7));
      if (r.statusCode == 200) {
        final lista = json.decode(r.body);
        if (lista is List && lista.isNotEmpty && lista.first is Map) {
          trm = double.tryParse('${lista.first['valor']}');
          final desde = '${lista.first['vigenciadesde']}';
          if (desde.length >= 10) fTrm = DateTime.tryParse(desde.substring(0, 10));
        }
      }
    } catch (e) {
      debugPrint('⚠️ TRM oficial: $e');
    }

    // 2) Tasas de mercado (todas las monedas) — fuente principal
    try {
      final r = await http
          .get(Uri.parse('https://open.er-api.com/v6/latest/USD'))
          .timeout(const Duration(seconds: 7));
      if (r.statusCode == 200) {
        final m = json.decode(r.body)['rates'];
        if (m is Map) {
          m.forEach((k, v) { if (v is num) rates[k.toString()] = v.toDouble(); });
          if (rates.isNotEmpty) fMer = DateTime.now();
        }
      }
    } catch (e) {
      debugPrint('⚠️ Tasas de mercado (principal): $e');
    }

    // 3) Respaldo si la fuente principal falla
    if (rates.isEmpty) {
      try {
        final r = await http
            .get(Uri.parse('https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/usd.json'))
            .timeout(const Duration(seconds: 7));
        if (r.statusCode == 200) {
          final m = json.decode(r.body)['usd'];
          if (m is Map) {
            m.forEach((k, v) { if (v is num) rates[k.toString().toUpperCase()] = v.toDouble(); });
            if (rates.isNotEmpty) fMer = DateTime.now();
          }
        }
      } catch (e) {
        debugPrint('⚠️ Tasas de mercado (respaldo): $e');
      }
    }

    final huboDatosEnVivo = trm != null || rates.isNotEmpty;

    // Guardar en el celular lo que sí llegó
    if (huboDatosEnVivo) {
      try {
        await prefs.setString('monedas_cache_v2', json.encode({
          'trm': trm,
          'fTrm': fTrm?.toIso8601String(),
          'rates': rates.isEmpty ? null : rates,
          'fMer': fMer?.toIso8601String(),
        }));
      } catch (_) {}
    }

    // Completar con lo guardado lo que haya faltado (sin conexión, por ejemplo)
    try {
      final raw = prefs.getString('monedas_cache_v2');
      if (raw != null) {
        final c = json.decode(raw) as Map<String, dynamic>;
        if (trm == null && c['trm'] is num) {
          trm = (c['trm'] as num).toDouble();
          fTrm = DateTime.tryParse('${c['fTrm']}');
        }
        if (rates.isEmpty && c['rates'] is Map) {
          (c['rates'] as Map).forEach((k, v) { if (v is num) rates[k.toString()] = v.toDouble(); });
          fMer = DateTime.tryParse('${c['fMer']}');
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _trmCop = trm;
      _fechaTrm = fTrm;
      _tasasUsd = rates;
      _fechaMercado = fMer;
      _esOffline = !huboDatosEnVivo;
      _cargando = false;
    });
  }

  /// COP por 1 USD: TRM oficial; si no hay, la tasa de mercado.
  double? get _copPorUsd => _trmCop ?? _tasasUsd['COP'];

  /// COP por 1 unidad de [code]. Parte de la TRM y la cruza con la tasa de mercado.
  double? _copPorUnidad(String code) {
    final usd = _copPorUsd;
    if (usd == null) return null;
    if (code == 'USD') return usd;
    final r = _tasasUsd[code];
    if (r == null || r == 0) return null;
    return usd / r;
  }

  double _montoIngresado() =>
      double.tryParse(_montoCtrl.text.trim().replaceAll(',', '.')) ?? 0;

  String _fmt(double v, {int dec = 0}) {
    final neg = v < 0;
    final fijo = v.abs().toStringAsFixed(dec);
    final partes = fijo.split('.');
    final ent = partes[0];
    final buf = StringBuffer();
    for (int i = 0; i < ent.length; i++) {
      if (i > 0 && (ent.length - i) % 3 == 0) buf.write('.');
      buf.write(ent[i]);
    }
    return '${neg ? '-' : ''}$buf${dec > 0 ? ',${partes[1]}' : ''}';
  }

  String _fechaCorta(DateTime d) {
    const es = ['ene','feb','mar','abr','may','jun','jul','ago','sep','oct','nov','dic'];
    const en = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final mes = (kLang == 'en' ? en : es)[d.month - 1];
    return '${d.day} $mes ${d.year}';
  }

  Widget _buildConversor() {
    final cpu = _copPorUnidad(_moneda);
    final monto = _montoIngresado();
    double? resultado;
    if (cpu != null) resultado = _haciaCop ? monto * cpu : monto / cpu;
    final textoResultado = resultado == null
        ? '—'
        : (_haciaCop
            ? '\$${_fmt(resultado)} COP'
            : '${_fmt(resultado, dec: 2)} $_moneda');
    final infoMoneda = _kMonedas.firstWhere((m) => m.code == _moneda);
    final fechaOficial = _fechaTrm;
    final fechaMercado = _fechaMercado;

    String fuente;
    if (_trmCop != null && fechaOficial != null) {
      fuente = _moneda == 'USD'
          ? t('TRM oficial (Superfinanciera) · ${_fechaCorta(fechaOficial)}',
              'Official TRM (Superfinanciera) · ${_fechaCorta(fechaOficial)}')
          : t('Basado en la TRM oficial del ${_fechaCorta(fechaOficial)} y tasas de mercado',
              'Based on the official TRM of ${_fechaCorta(fechaOficial)} and market rates');
    } else if (fechaMercado != null) {
      fuente = t('Tasa de mercado · ${_fechaCorta(fechaMercado)}',
                 'Market rate · ${_fechaCorta(fechaMercado)}');
    } else {
      fuente = t('Tasa de referencia', 'Reference rate');
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Selector de moneda
      SizedBox(height: 36, child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _kMonedas.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final m = _kMonedas[i];
          final sel = m.code == _moneda;
          return GestureDetector(
            onTap: () => setState(() => _moneda = m.code),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: sel ? RDSColor.gold.withOpacity(0.15) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: sel ? RDSColor.gold : Colors.white.withOpacity(0.12))),
              child: Text('${m.flag} ${m.code}',
                style: TextStyle(
                  color: sel ? RDSColor.gold : RDSColor.textMuted,
                  fontSize: 12, fontWeight: sel ? FontWeight.w800 : FontWeight.w500))));
        })),
      const SizedBox(height: 4),
      Text(t(infoMoneda.es, infoMoneda.en),
        style: TextStyle(color: RDSColor.textMuted.withOpacity(0.7), fontSize: 11)),
      const SizedBox(height: 12),
      // Monto + invertir dirección
      Row(children: [
        Expanded(child: TextField(
          controller: _montoCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 22, fontWeight: FontWeight.w700),
          decoration: InputDecoration(
            prefixText: '${_haciaCop ? _moneda : 'COP'} \$ ',
            prefixStyle: const TextStyle(color: RDSColor.gold, fontSize: 16, fontWeight: FontWeight.w700),
            border: InputBorder.none),
          onChanged: (_) => setState(() {}))),
        GestureDetector(
          onTap: () => setState(() => _haciaCop = !_haciaCop),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: RDSColor.gold.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: RDSColor.gold.withOpacity(0.35))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.swap_vert_rounded, color: RDSColor.gold, size: 18),
              const SizedBox(width: 4),
              Text(_haciaCop ? '→ COP' : '→ $_moneda',
                style: const TextStyle(color: RDSColor.gold, fontSize: 11, fontWeight: FontWeight.w800)),
            ]))),
      ]),
      Padding(padding: const EdgeInsets.symmetric(vertical: 10),
        child: Container(height: 1, color: Colors.white.withOpacity(0.08))),
      Text(t('Equivale a', 'Equals'),
        style: const TextStyle(color: RDSColor.textMuted, fontSize: 12)),
      const SizedBox(height: 4),
      Text(textoResultado,
        style: const TextStyle(color: RDSColor.green, fontSize: 26, fontWeight: FontWeight.w900)),
      const SizedBox(height: 10),
      if (cpu != null) ...[
        Text('1 $_moneda ≈ \$${_fmt(cpu, dec: 2)} COP',
          style: TextStyle(color: RDSColor.textMuted.withOpacity(0.8), fontSize: 11)),
        const SizedBox(height: 6),
        Text(fuente,
          style: TextStyle(color: RDSColor.textMuted.withOpacity(0.6), fontSize: 10)),
      ] else
        Text(t('No se pudo obtener la tasa. Revisa tu conexión y toca actualizar.',
            'Could not fetch the rate. Check your connection and tap refresh.'),
          style: const TextStyle(color: Colors.orange, fontSize: 11)),
      const SizedBox(height: 8),
      Row(children: [
        if (_esOffline)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.15),
              borderRadius: BorderRadius.circular(6)),
            child: Text(t('Sin conexión · último valor guardado', 'Offline · last saved value'),
              style: const TextStyle(color: Colors.orange, fontSize: 9, fontWeight: FontWeight.w700))),
        const Spacer(),
        GestureDetector(
          onTap: () { setState(() => _cargando = true); _cargarTasa(); },
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.refresh_rounded, color: RDSColor.gold, size: 16),
            const SizedBox(width: 4),
            Text(t('Actualizar', 'Refresh'),
              style: const TextStyle(color: RDSColor.gold, fontSize: 11, fontWeight: FontWeight.w700)),
          ])),
      ]),
      const SizedBox(height: 8),
      Text(t('Valor de referencia. Bancos y casas de cambio aplican su propia tasa.',
          'Reference value. Banks and exchange offices apply their own rate.'),
        style: TextStyle(color: RDSColor.textMuted.withOpacity(0.5), fontSize: 9, fontStyle: FontStyle.italic)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Column(children: [
        Container(
          decoration: BoxDecoration(
            color: RDSColor.base,
            border: Border(bottom: BorderSide(color: RDSColor.gold.withOpacity(0.1)))),
          child: SafeArea(bottom: false, child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Row(children: [
              GestureDetector(onTap: () => Navigator.pop(context),
                child: Container(width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    shape: BoxShape.circle,
                    border: Border.all(color: RDSColor.gold.withOpacity(0.2))),
                  child: const Center(child: Text('←',
                    style: TextStyle(color: RDSColor.textPrimary, fontSize: 16))))),
              const SizedBox(width: 12),
              Expanded(child: Text(t('Moneda y jerga paisa','Currency & paisa slang'),
                style: const TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 18, fontWeight: FontWeight.w900,
                  color: RDSColor.textPrimary, letterSpacing: 0.2))),
              const Text('💱', style: TextStyle(fontSize: 20)),
            ])))),
        Expanded(child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            Text(t('Conversor de moneda','Currency converter'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900,
                color: RDSColor.textMuted, letterSpacing: 1.5)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: RDSColor.card, borderRadius: BorderRadius.circular(16),
                border: Border.all(color: RDSColor.gold.withOpacity(0.25))),
              child: _cargando
                ? const Center(child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: CircularProgressIndicator(color: RDSColor.gold, strokeWidth: 2)))
                : _buildConversor()),

            const SizedBox(height: 28),

            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(t('Diccionario paisa','Paisa dictionary'),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900,
                  color: RDSColor.textMuted, letterSpacing: 1.5)),
              Text('${_palabrasAprendidas.length}/${kDiccionarioPaisa.length} ${t("aprendidas","learned")}',
                style: const TextStyle(color: RDSColor.gold, fontSize: 11, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 4),
            Text(t('Toca una palabra para marcarla como aprendida','Tap a word to mark it as learned'),
              style: TextStyle(color: RDSColor.textMuted.withOpacity(0.6), fontSize: 11)),
            const SizedBox(height: 16),

            // ── Palabra del día ──
            Builder(builder: (_) {
              final hoy = DateTime.now();
              final idx = (hoy.year * 365 + hoy.month * 30 + hoy.day) % kDiccionarioPaisa.length;
              final p = kDiccionarioPaisa[idx];
              return Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [RDSColor.gold.withOpacity(0.15), RDSColor.gold.withOpacity(0.05)]),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: RDSColor.gold.withOpacity(0.4))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('⭐', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 6),
                    Text(t('Palabra del día', 'Word of the day'),
                      style: const TextStyle(color: RDSColor.gold, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                  ]),
                  const SizedBox(height: 8),
                  Text(p.palabra, style: const TextStyle(color: RDSColor.gold, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  const SizedBox(height: 4),
                  Text(t(p.significado, p.significadoEN), style: TextStyle(color: RDSColor.textMuted.withOpacity(0.9), fontSize: 13, height: 1.4)),
                  const SizedBox(height: 6),
                  Text(t(p.ejemplo, p.ejemploEN), style: TextStyle(color: RDSColor.textMuted.withOpacity(0.6), fontSize: 11, fontStyle: FontStyle.italic)),
                ]));
            }),

            const SizedBox(height: 4),
            ...kDiccionarioPaisa.map((p) {
              final aprendida = _palabrasAprendidas.contains(p.palabra);
              return GestureDetector(
                onTap: () => _marcarAprendida(p.palabra),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: RDSColor.card, borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: aprendida ? RDSColor.gold.withOpacity(0.4) : Colors.white.withOpacity(0.08))),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(width: 30, height: 30,
                      decoration: BoxDecoration(shape: BoxShape.circle,
                        color: aprendida ? RDSColor.gold.withOpacity(0.15) : const Color(0xFF050A04)),
                      child: Center(child: Text(aprendida ? '✅' : '🗣️',
                        style: const TextStyle(fontSize: 14)))),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.palabra,
                        style: TextStyle(color: aprendida ? RDSColor.gold : RDSColor.textPrimary,
                          fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                      const SizedBox(height: 4),
                      Text(t(p.significado, p.significadoEN),
                        style: TextStyle(color: RDSColor.textMuted.withOpacity(0.9), fontSize: 12, height: 1.4)),
                      const SizedBox(height: 6),
                      Text(t(p.ejemplo, p.ejemploEN),
                        style: TextStyle(color: RDSColor.textMuted.withOpacity(0.6), fontSize: 11,
                          fontStyle: FontStyle.italic, height: 1.4)),
                    ])),
                  ])));
            }),
          ])),
      ]));
  }

  @override
  void dispose() {
    _montoCtrl.dispose();
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  🆘 BOTÓN SOS
//  Configuración de contacto de emergencia (shared_preferences) +
//  obtención de GPS (mismo patrón de MapScreen) + envío por WhatsApp.
//  Sin backend nuevo, sin costo adicional.
// ═══════════════════════════════════════════════════════════════════════════

class SOSConfigScreen extends StatefulWidget {
  const SOSConfigScreen({super.key});
  @override
  State<SOSConfigScreen> createState() => _SOSConfigScreenState();
}

class _SOSConfigScreenState extends State<SOSConfigScreen> {
  final _nombreCtrl = TextEditingController();
  final _numeroCtrl = TextEditingController();
  bool _cargando = true;
  bool _guardando = false;
  bool _enviandoSOS = false;

  @override
  void initState() {
    super.initState();
    _cargarContacto();
  }

  Future<void> _cargarContacto() async {
    final prefs = await SharedPreferences.getInstance();
    _nombreCtrl.text = prefs.getString('sos_contacto_nombre') ?? '';
    _numeroCtrl.text = prefs.getString('sos_contacto_numero') ?? '';
    if (mounted) setState(() => _cargando = false);
  }

  Future<void> _guardarContacto() async {
    if (_nombreCtrl.text.trim().isEmpty || _numeroCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t('Completa nombre y número','Fill in name and number')),
        backgroundColor: Colors.orange));
      return;
    }
    setState(() => _guardando = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sos_contacto_nombre', _nombreCtrl.text.trim());
    await prefs.setString('sos_contacto_numero', _numeroCtrl.text.trim());
    if (mounted) {
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t('✅ Contacto de emergencia guardado','✅ Emergency contact saved')),
        backgroundColor: RDSColor.green));
    }
  }

  Future<void> _enviarSOS() async {
    final numero = _numeroCtrl.text.trim();
    if (numero.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t('Configura un contacto primero','Set up a contact first')),
        backgroundColor: Colors.orange));
      return;
    }
    setState(() => _enviandoSOS = true);
    try {
      LocationPermission p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.deniedForever || p == LocationPermission.denied) {
        if (mounted) {
          setState(() => _enviandoSOS = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t('Activa el permiso de ubicación para enviar SOS',
                'Enable location permission to send SOS')),
            backgroundColor: Colors.orange));
        }
        return;
      }
      Position pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        ).timeout(const Duration(seconds: 8));
      } catch (_) {
        // Fallback: precisión media, más rápida si el GPS de alta precisión tarda
        pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
        ).timeout(const Duration(seconds: 6));
      }
      final mapsLink = 'https://maps.google.com/?q=${pos.latitude},${pos.longitude}';
      final mensaje = Uri.encodeComponent(
        t('🆘 Necesito ayuda. Esta es mi ubicación actual: $mapsLink — Enviado desde Rutero MDE.',
          '🆘 I need help. This is my current location: $mapsLink — Sent from Rutero MDE.'));
      final numeroLimpio = numero.replaceAll(RegExp(r'[^\d+]'), '');
      final whatsappUri = Uri.parse('https://wa.me/$numeroLimpio?text=$mensaje');
      final abierto = await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
      if (!abierto && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('No se pudo abrir WhatsApp. ¿Está instalado?','Could not open WhatsApp. Is it installed?')),
          backgroundColor: Colors.red));
      }
    } catch (e) {
      debugPrint('🔴 Error enviando SOS: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('No se pudo obtener tu ubicación a tiempo. Verifica que el GPS esté activado e intenta de nuevo.',
              'Could not get your location in time. Make sure GPS is enabled and try again.')),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4)));
      }
    } finally {
      if (mounted) setState(() => _enviandoSOS = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RDSColor.base,
      body: Column(children: [
        Container(
          decoration: BoxDecoration(
            color: RDSColor.base,
            border: Border(bottom: BorderSide(color: RDSColor.gold.withOpacity(0.1)))),
          child: SafeArea(bottom: false, child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Row(children: [
              GestureDetector(onTap: () => Navigator.pop(context),
                child: Container(width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    shape: BoxShape.circle,
                    border: Border.all(color: RDSColor.gold.withOpacity(0.2))),
                  child: const Center(child: Text('←',
                    style: TextStyle(color: RDSColor.textPrimary, fontSize: 16))))),
              const SizedBox(width: 12),
              Expanded(child: Text(t('Botón SOS','SOS Button'),
                style: const TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 19, fontWeight: FontWeight.w900,
                  color: RDSColor.textPrimary, letterSpacing: 0.3))),
              const Text('🆘', style: TextStyle(fontSize: 20)),
            ])))),
        Expanded(child: _cargando
          ? const Center(child: CircularProgressIndicator(color: RDSColor.gold))
          : ListView(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 40 + MediaQuery.of(context).padding.bottom),
              children: [
                GestureDetector(
                  onTap: _enviandoSOS ? null : _enviarSOS,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 22),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.red.withOpacity(0.5), width: 1.5)),
                    child: _enviandoSOS
                      ? const Center(child: CircularProgressIndicator(color: Colors.red, strokeWidth: 2))
                      : Column(children: [
                          const Text('🆘', style: TextStyle(fontSize: 38)),
                          const SizedBox(height: 8),
                          Text(t('ENVIAR SOS','SEND SOS'),
                            style: const TextStyle(color: Colors.red, fontSize: 16,
                              fontWeight: FontWeight.w900, letterSpacing: 1)),
                          const SizedBox(height: 4),
                          Text(t('Envía tu ubicación por WhatsApp','Send your location via WhatsApp'),
                            style: TextStyle(color: Colors.red.withOpacity(0.7), fontSize: 11)),
                        ]))),

                const SizedBox(height: 28),

                Text(t('Contacto de emergencia','Emergency contact'),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900,
                    color: RDSColor.textMuted, letterSpacing: 1.5)),
                const SizedBox(height: 4),
                Text(t('Se usará para enviar tu ubicación cuando presiones SOS',
                    'Used to send your location when you press SOS'),
                  style: TextStyle(color: RDSColor.textMuted.withOpacity(0.6), fontSize: 11)),
                const SizedBox(height: 14),

                Container(
                  decoration: BoxDecoration(color: RDSColor.surface, borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withOpacity(0.1))),
                  child: TextField(
                    controller: _nombreCtrl,
                    style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: t('Nombre del contacto','Contact name'),
                      hintStyle: const TextStyle(color: RDSColor.textMuted),
                      prefixIcon: const Padding(padding: EdgeInsets.all(12),
                        child: Text('👤', style: TextStyle(fontSize: 16))),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14)))),

                const SizedBox(height: 10),

                Container(
                  decoration: BoxDecoration(color: RDSColor.surface, borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withOpacity(0.1))),
                  child: TextField(
                    controller: _numeroCtrl,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(color: RDSColor.textPrimary, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: t('Número con indicativo (ej: +57 300 1234567)',
                          'Number with country code (e.g: +57 300 1234567)'),
                      hintStyle: const TextStyle(color: RDSColor.textMuted, fontSize: 12),
                      prefixIcon: const Padding(padding: EdgeInsets.all(12),
                        child: Text('📱', style: TextStyle(fontSize: 16))),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14)))),

                const SizedBox(height: 16),

                GoldButton(
                  label: _guardando
                    ? t('GUARDANDO...','SAVING...')
                    : t('GUARDAR CONTACTO','SAVE CONTACT'),
                  onTap: _guardando ? () {} : _guardarContacto),

                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: RDSColor.gold.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: RDSColor.gold.withOpacity(0.15))),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('💡', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(
                      t('El botón SOS abre WhatsApp con tu ubicación exacta lista para enviar a tu contacto de confianza.',
                        'The SOS button opens WhatsApp with your exact location ready to send to your trusted contact.'),
                      style: TextStyle(color: RDSColor.textMuted.withOpacity(0.8), fontSize: 11.5, height: 1.4))),
                  ])),
              ])),
      ]));
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _numeroCtrl.dispose();
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  💬 FEEDBACK BETA SCREEN
//  Formulario de opiniones → Firebase feedback_beta
// ═══════════════════════════════════════════════════════════════════════════
class FeedbackBetaScreen extends StatefulWidget {
  const FeedbackBetaScreen({super.key});
  @override
  State<FeedbackBetaScreen> createState() => _FeedbackBetaScreenState();
}

class _FeedbackBetaScreenState extends State<FeedbackBetaScreen> {
  int _estrellas = 0;
  bool? _recomendaria;
  final _comentarioCtrl = TextEditingController();
  final _nombreCtrl = TextEditingController();
  bool _enviando = false;
  bool _enviado = false;

  @override
  void dispose() { _comentarioCtrl.dispose(); _nombreCtrl.dispose(); super.dispose(); }

  Future<void> _enviar() async {
    if (_estrellas == 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t('Por favor califica tu experiencia', 'Please rate your experience')),
        backgroundColor: RDSColor.orchid));
      return;
    }
    setState(() => _enviando = true);
    try {
      await FirebaseFirestore.instance.collection('feedback_beta').add({
        'estrellas': _estrellas,
        'comentario': _comentarioCtrl.text.trim(),
        'nombre': _nombreCtrl.text.trim().isEmpty ? t('Anónimo','Anonymous') : _nombreCtrl.text.trim(),
        'recomendaria': _recomendaria,
        'uid': AuthService.currentUser?.uid ?? 'anonimo',
        'email': AuthService.currentUser?.email ?? '',
        'fecha': FieldValue.serverTimestamp(),
        'version': 'beta-1.0',
      });
      if (mounted) setState(() { _enviado = true; _enviando = false; });
    } catch (_) {
      if (mounted) {
        setState(() => _enviando = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('Error al enviar. Intenta de nuevo.', 'Error sending. Please try again.')),
          backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: RDSColor.overlay,
    appBar: AppBar(
      backgroundColor: RDSColor.base,
      title: Text(t('Tu opinión', 'Your feedback'),
        style: const TextStyle(color: RDSColor.textPrimary, fontWeight: FontWeight.w800)),
      leading: IconButton(
        icon: const Icon(RDSIcons.back, color: RDSColor.textPrimary),
        onPressed: () => Navigator.pop(context))),
    body: _enviado ? _PantallaEnviada() : SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: RDSColor.green.withOpacity(0.08), borderRadius: BorderRadius.circular(14),
            border: Border.all(color: RDSColor.green.withOpacity(0.25))),
          child: Row(children: [
            const Text('🧪', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(child: Text(
              t('Tu experiencia mejora Rutero MDE para todos',
                'Your experience improves Rutero MDE for everyone'),
              style: const TextStyle(color: RDSColor.textMuted, fontSize: 12, height: 1.4))),
          ])),
        const SizedBox(height: 28),
        Text(t('¿Cómo fue tu experiencia?', 'How was your experience?'),
          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Row(children: List.generate(5, (i) => GestureDetector(
          onTap: () => setState(() => _estrellas = i + 1),
          child: Padding(padding: const EdgeInsets.only(right: 8),
            child: Icon(i < _estrellas ? Icons.star_rounded : Icons.star_outline_rounded,
              color: RDSColor.gold, size: 36))))),
        const SizedBox(height: 28),
        Text(t('¿Recomendarías Rutero MDE?', 'Would you recommend Rutero MDE?'),
          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Row(children: [
          _OpcionBtn(texto: t('Sí, claro','Yes!'), emoji: '👍',
            seleccionado: _recomendaria == true,
            onTap: () => setState(() => _recomendaria = true)),
          const SizedBox(width: 10),
          _OpcionBtn(texto: t('Todavía no','Not yet'), emoji: '🤔',
            seleccionado: _recomendaria == false,
            onTap: () => setState(() => _recomendaria = false)),
        ]),
        const SizedBox(height: 28),
        Text(t('Tu nombre (opcional)', 'Your name (optional)'),
          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        _campo(_nombreCtrl, t('Anónimo si prefieres','Anonymous if you prefer'), 1),
        const SizedBox(height: 20),
        Text(t('Comentarios o sugerencias', 'Comments or suggestions'),
          style: const TextStyle(color: RDSColor.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        _campo(_comentarioCtrl,
          t('¿Qué te gustó? ¿Qué mejorarías?','What did you like? What would you improve?'), 4),
        const SizedBox(height: 32),
        GestureDetector(
          onTap: _enviando ? null : _enviar,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: _enviando ? RDSColor.textMuted : RDSColor.green,
              borderRadius: BorderRadius.circular(16)),
            child: _enviando
              ? const Center(child: SizedBox(width: 20, height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
              : Text(t('Enviar mi opinión','Send my feedback'),
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center))),
        const SizedBox(height: 20),
      ])));

  Widget _campo(TextEditingController ctrl, String hint, int lines) => TextField(
    controller: ctrl, maxLines: lines,
    style: const TextStyle(color: RDSColor.textPrimary, fontSize: 13),
    decoration: InputDecoration(
      hintText: hint, hintStyle: const TextStyle(color: RDSColor.textMuted),
      filled: true, fillColor: RDSColor.base,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: RDSColor.green.withOpacity(0.2))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: RDSColor.green.withOpacity(0.2))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: RDSColor.green))));
}

// ════════════════════════════════════════════════════════════════════════════
//  WIDGETS LOCALES — Extraídos de main.dart (Fase 7d)
// ════════════════════════════════════════════════════════════════════════════

// ─── _RDSButtonPrimary — botón primario con gradiente ────────────────────────
class RDSButtonPrimary extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;

  const RDSButtonPrimary({
    required this.label,
    required this.onTap,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
  });

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null && !isLoading;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        opacity: enabled ? 1.0 : 0.45,
        duration: const Duration(milliseconds: 150),
        child: Container(
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: BoxDecoration(
            gradient: enabled
                ? const LinearGradient(colors: RDSColor.gradientPrimary)
                : null,
            color: enabled ? null : RDSColor.textMuted,
            borderRadius: BorderRadius.circular(14),
            boxShadow: enabled
                ? RDSElevation.glow(color: RDSColor.green, opacity: 0.35)
                : null),
          child: isLoading
              ? const Center(
                  child: SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white)))
              : Row(
                  mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 18, color: Colors.white),
                      const SizedBox(width: 8),
                    ],
                    Text(label,
                      style: RDSType.headlineMd.copyWith(
                        color: Colors.white, letterSpacing: 1.2)),
                  ]),
        ),
      ),
    );
  }
}

// ─── _GoldButton — botón dorado alias de _RDSButtonPrimary ───────────────────
class GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const GoldButton({required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) =>
      RDSButtonPrimary(label: label, onTap: onTap);
}

// ─── _OpcionBtn — botón de opción seleccionable ───────────────────────────────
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

// ─── _PantallaEnviada — pantalla de confirmación de envío ────────────────────
class _PantallaEnviada extends StatelessWidget {
  const _PantallaEnviada();
  @override
  Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('🌿', style: TextStyle(fontSize: 64)),
      const SizedBox(height: 20),
      Text(t('¡Gracias!', 'Thank you!'),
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
          child: Text(t('Volver', 'Back'),
            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)))),
    ])));
}
