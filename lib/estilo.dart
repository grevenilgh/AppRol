import 'package:flutter/material.dart';

// El aspecto de la app: colores, letras y qué fondo se dibuja. Cada [Estilo]
// es un tema completo; las pantallas no llevan ni un color escrito a mano,
// lo piden todo aquí, así que cambiar de tema es cambiar de objeto.
//
// Hay dos temas: [pergamino] (el claro) y [grimorio] (el oscuro). [arcano]
// fue la tercera maqueta; el usuario eligió las otras dos y no se ofrece en
// Ajustes, pero sigue aquí por si algún día se quiere un tercer tema.

enum Fondo { pergamino, cuero, noche }

class Estilo {
  const Estilo({
    required this.id,
    required this.nombre,
    required this.brillo,
    required this.fondo,
    required this.base,
    required this.tarjeta,
    required this.borde,
    required this.tinta,
    required this.suave,
    required this.acento,
    required this.acentoTinta,
    required this.barra,
    required this.barraTinta,
    required this.barraAcento,
    required this.bandeja1,
    required this.bandeja2,
    required this.bandejaMarco,
    required this.dado1,
    required this.dado2,
    required this.dadoTinta,
    required this.sombra,
    required this.fTitulo,
    required this.fTexto,
    this.radio = 6,
  });

  final String id;
  final String nombre;
  final Brightness brillo;
  final Fondo fondo;

  /// El color liso de debajo, por si el fondo dibujado tarda.
  final Color base;
  final Color tarjeta;
  final Color borde;

  /// La letra normal y la de los rótulos pequeños.
  final Color tinta;
  final Color suave;

  /// Lo que se puede tocar o está elegido, y la letra que va encima.
  final Color acento;
  final Color acentoTinta;

  /// La barra de abajo, su letra y la del sitio en el que se está.
  final Color barra;
  final Color barraTinta;
  final Color barraAcento;

  /// La bandeja de los dados y los dados.
  final Color bandeja1;
  final Color bandeja2;
  final Color bandejaMarco;
  final Color dado1;
  final Color dado2;
  final Color dadoTinta;

  final Color sombra;

  /// Las familias de letra, que van dentro de la app (assets/fonts).
  final String fTitulo;
  final String fTexto;
  final double radio;

  TextStyle titulo(double size, {Color? c, FontWeight w = FontWeight.w700}) =>
      TextStyle(
        fontFamily: fTitulo,
        fontFamilyFallback: const ['Georgia', 'serif'],
        fontSize: size,
        color: c ?? tinta,
        fontWeight: w,
        letterSpacing: 0.4,
        height: 1.15,
        decoration: TextDecoration.none,
      );

  TextStyle texto(
    double size, {
    Color? c,
    FontWeight w = FontWeight.w500,
    FontStyle? fs,
  }) => TextStyle(
    fontFamily: fTexto,
    fontFamilyFallback: const ['Georgia', 'serif'],
    fontSize: size,
    color: c ?? tinta,
    fontWeight: w,
    fontStyle: fs,
    height: 1.2,
    decoration: TextDecoration.none,
  );
}

/// El tema claro: papel viejo, tinta sepia y lacre rojo.
const pergamino = Estilo(
  id: 'a',
  nombre: 'Pergamino',
  brillo: Brightness.light,
  fondo: Fondo.pergamino,
  base: Color(0xFFE9D9B0),
  tarjeta: Color(0xFFF7EED4),
  borde: Color(0xFFB2925A),
  tinta: Color(0xFF33200F),
  suave: Color(0xFF6A4B2C),
  acento: Color(0xFF8C1C13),
  acentoTinta: Color(0xFFFBF3DC),
  barra: Color(0xFF5B3A1C),
  barraTinta: Color(0xFFE9D9B0),
  barraAcento: Color(0xFFF8E19A),
  bandeja1: Color(0xFF376B44),
  bandeja2: Color(0xFF1C3D26),
  bandejaMarco: Color(0xFF5B3A1C),
  dado1: Color(0xFFFFF8E3),
  dado2: Color(0xFFD3BE8C),
  dadoTinta: Color(0xFF33200F),
  sombra: Color(0x33402810),
  fTitulo: 'Cinzel',
  fTexto: 'EB Garamond',
  radio: 4,
);

/// El tema oscuro: cuero con filetes y letras de oro.
const grimorio = Estilo(
  id: 'b',
  nombre: 'Grimorio',
  brillo: Brightness.dark,
  fondo: Fondo.cuero,
  base: Color(0xFF1B110B),
  tarjeta: Color(0xFF2C1D13),
  borde: Color(0xFFA9853B),
  tinta: Color(0xFFEFE2C0),
  suave: Color(0xFFC2AD84),
  acento: Color(0xFFDDB85C),
  acentoTinta: Color(0xFF1B110B),
  barra: Color(0xFF120A06),
  barraTinta: Color(0xFFC2AD84),
  barraAcento: Color(0xFFDDB85C),
  bandeja1: Color(0xFF6B1A26),
  bandeja2: Color(0xFF35090F),
  bandejaMarco: Color(0xFFA9853B),
  dado1: Color(0xFFF1D27A),
  dado2: Color(0xFF9A7220),
  dadoTinta: Color(0xFF24160A),
  sombra: Color(0x66000000),
  fTitulo: 'Cinzel Decorative',
  fTexto: 'Cormorant Garamond',
  radio: 3,
);

/// La maqueta que no se eligió: noche de mago, runas y cristal.
const arcano = Estilo(
  id: 'c',
  nombre: 'Arcano',
  brillo: Brightness.dark,
  fondo: Fondo.noche,
  base: Color(0xFF0C0A22),
  tarjeta: Color(0xE61A1742),
  borde: Color(0xFF6F5FE0),
  tinta: Color(0xFFECE9FF),
  suave: Color(0xFFB3ADE2),
  acento: Color(0xFF6BE4E8),
  acentoTinta: Color(0xFF0C0A22),
  barra: Color(0xFF070516),
  barraTinta: Color(0xFFB3ADE2),
  barraAcento: Color(0xFF6BE4E8),
  bandeja1: Color(0xFF241C66),
  bandeja2: Color(0xFF0A0826),
  bandejaMarco: Color(0xFF6BE4E8),
  dado1: Color(0xFFC9B4FF),
  dado2: Color(0xFF4A2FB5),
  dadoTinta: Color(0xFFFFFFFF),
  sombra: Color(0x556F5FE0),
  fTitulo: 'Cinzel',
  fTexto: 'EB Garamond',
  radio: 12,
);
