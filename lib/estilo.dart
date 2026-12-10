import 'dart:math' as math;

import 'package:flutter/material.dart';

// El aspecto de la app: colores, letras y qué fondo se dibuja. Cada [Estilo]
// es un tema completo; las pantallas no llevan ni un color escrito a mano,
// lo piden todo aquí, así que cambiar de tema es cambiar de objeto.
//
// Los dos de siempre son [pergamino] (el claro) y [grimorio] (el oscuro).
// [arcano] fue la tercera maqueta, que no se eligió.
//
// Los temas de color (2026-12-10, los pidió el usuario: «rosas, violetas…»)
// no repiten dibujos: cada uno toma el dibujo de uno de los tres (papel,
// cuero o cristal) y lo TIÑE: gira la gama de color y ajusta la viveza y la
// luz. Los colores de letras y botones pasan por la misma cuenta, así que
// todo casa. Ver [Estilo.tenido] y [conTinte].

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
    this.giro = 0,
    this.viveza = 1,
    this.luz = 1,
    this.descripcion = '',
    this.origen,
    this.clase,
  });

  /// La clase en la que se inspira («Bardo»), o null en los de siempre.
  /// Con ella el fondo lleva los motivos de la clase (fondo_clases.dart) y
  /// los separadores su emblema.
  final String? clase;

  /// El tema del que sale este, si es teñido: los dibujos se pintan con
  /// SUS colores y luego se tiñen (si no, se teñirían dos veces).
  final Estilo? origen;

  /// Lo que se gira la gama de color de los dibujos, en grados (0 = nada).
  final double giro;

  /// Cuánto color (1 = igual, más = más vivo).
  final double viveza;

  /// Cuánta luz (1 = igual).
  final double luz;

  /// Una línea para Ajustes («Terciopelo violeta y plata»).
  final String descripcion;

  bool get esTenido => giro != 0 || viveza != 1 || luz != 1;

  /// La matriz del tinte (giro de color, viveza y luz), para los dibujos.
  List<double> get _matriz => matrizDeTinte(giro, viveza, luz);

  ColorFilter? get tinte => esTenido ? ColorFilter.matrix(_matriz) : null;

  /// Un color pasado por el mismo tinte que los dibujos.
  Color tenir(Color c) {
    if (!esTenido) return c;
    final m = _matriz;
    double canal(int fila) =>
        (m[fila * 5] * c.r * 255 +
                m[fila * 5 + 1] * c.g * 255 +
                m[fila * 5 + 2] * c.b * 255 +
                m[fila * 5 + 4])
            .clamp(0, 255)
            .toDouble();
    return Color.fromARGB(
      (c.a * 255).round(),
      canal(0).round(),
      canal(1).round(),
      canal(2).round(),
    );
  }

  /// Un tema nuevo sacado de este, teñido: los mismos dibujos con otra
  /// gama de color. [cambios] permite retocar algún color a mano después.
  Estilo tenido({
    required String id,
    required String nombre,
    required String descripcion,
    double giro = 0,
    double viveza = 1,
    double luz = 1,
    String? fTitulo,
    String? fTexto,
    String? clase,
    Map<String, Color> cambios = const {},
  }) {
    final t = Estilo(
      id: id,
      nombre: nombre,
      brillo: brillo,
      fondo: fondo,
      base: base,
      tarjeta: tarjeta,
      borde: borde,
      tinta: tinta,
      suave: suave,
      acento: acento,
      acentoTinta: acentoTinta,
      barra: barra,
      barraTinta: barraTinta,
      barraAcento: barraAcento,
      bandeja1: bandeja1,
      bandeja2: bandeja2,
      bandejaMarco: bandejaMarco,
      dado1: dado1,
      dado2: dado2,
      dadoTinta: dadoTinta,
      sombra: sombra,
      fTitulo: fTitulo ?? this.fTitulo,
      fTexto: fTexto ?? this.fTexto,
      radio: radio,
      giro: giro,
      viveza: viveza,
      luz: luz,
      descripcion: descripcion,
    );
    Color x(String k, Color c) => cambios[k] ?? t.tenir(c);
    return Estilo(
      id: id,
      nombre: nombre,
      brillo: brillo,
      fondo: fondo,
      base: x('base', base),
      tarjeta: x('tarjeta', tarjeta),
      borde: x('borde', borde),
      tinta: x('tinta', tinta),
      suave: x('suave', suave),
      acento: x('acento', acento),
      acentoTinta: x('acentoTinta', acentoTinta),
      barra: x('barra', barra),
      barraTinta: x('barraTinta', barraTinta),
      barraAcento: x('barraAcento', barraAcento),
      bandeja1: x('bandeja1', bandeja1),
      bandeja2: x('bandeja2', bandeja2),
      bandejaMarco: x('bandejaMarco', bandejaMarco),
      dado1: x('dado1', dado1),
      dado2: x('dado2', dado2),
      dadoTinta: x('dadoTinta', dadoTinta),
      sombra: x('sombra', sombra),
      fTitulo: t.fTitulo,
      fTexto: t.fTexto,
      radio: radio,
      giro: giro,
      viveza: viveza,
      luz: luz,
      descripcion: descripcion,
      origen: origen ?? this,
      clase: clase,
    );
  }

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

/// La matriz de color (5×4, la de [ColorFilter.matrix]) que gira la gama
/// [giro] grados, multiplica la viveza por [viveza] y la luz por [luz].
/// Es la cuenta de los filtros de color de la web (feColorMatrix).
List<double> matrizDeTinte(double giro, double viveza, double luz) {
  final a = giro * math.pi / 180;
  final co = math.cos(a);
  final se = math.sin(a);
  final h = [
    0.213 + co * 0.787 - se * 0.213,
    0.715 - co * 0.715 - se * 0.715,
    0.072 - co * 0.072 + se * 0.928,
    0.213 - co * 0.213 + se * 0.143,
    0.715 + co * 0.285 + se * 0.140,
    0.072 - co * 0.072 - se * 0.283,
    0.213 - co * 0.213 - se * 0.787,
    0.715 - co * 0.715 + se * 0.715,
    0.072 + co * 0.928 + se * 0.072,
  ];
  final v = viveza;
  final sa = [
    0.213 + 0.787 * v,
    0.715 - 0.715 * v,
    0.072 - 0.072 * v,
    0.213 - 0.213 * v,
    0.715 + 0.285 * v,
    0.072 - 0.072 * v,
    0.213 - 0.213 * v,
    0.715 - 0.715 * v,
    0.072 + 0.928 * v,
  ];
  final m = List<double>.filled(9, 0);
  for (var i = 0; i < 3; i++) {
    for (var j = 0; j < 3; j++) {
      var x = 0.0;
      for (var k = 0; k < 3; k++) {
        x += sa[i * 3 + k] * h[k * 3 + j];
      }
      m[i * 3 + j] = x * luz;
    }
  }
  return [
    m[0],
    m[1],
    m[2],
    0,
    0,
    m[3],
    m[4],
    m[5],
    0,
    0,
    m[6],
    m[7],
    m[8],
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];
}

/// Pinta [pintar] con el tinte del tema [e] (si lo tiene). La usan todos los
/// dibujos que cambian con el tema: fondo, marcos, placas, sellos, barra…
/// Las monedas y el corazón no: su color dice algo (oro, plata, la vida).
void conTinte(Canvas c, Size s, Estilo e, void Function() pintar) {
  final t = e.tinte;
  if (t == null) {
    pintar();
    return;
  }
  c.saveLayer((Offset.zero & s).inflate(40), Paint()..colorFilter = t);
  pintar();
  c.restore();
}

/// Los doce temas de clase (2026-12-10: el usuario pidió quitar la división
/// «de color» / «de clase»: los de siempre más uno por clase, con detalles
/// propios). Los de color que gustaban se quedaron en la clase que les pega:
/// Rosal → Bardo, Aquelarre → Brujo, Amatista → Hechicero, Lavanda → Mago.
/// Seis claros y seis oscuros. Su [Estilo.nombre] es el de la clase tal cual
/// lo pone la hoja (para «Según el personaje»).
final temasDeClase = [
  grimorio.tenido(
    id: 'k1',
    nombre: 'Bárbaro',
    clase: 'Bárbaro',
    descripcion: 'Cuero rojo sangre, zarpazos y hierro',
    giro: -22,
    viveza: 1.4,
    luz: 0.92,
    fTitulo: 'Cinzel',
  ),
  pergamino.tenido(
    id: 'k2',
    nombre: 'Bardo',
    clase: 'Bardo',
    descripcion: 'Papel de rosas, partituras y lacre fucsia',
    giro: -55,
    viveza: 1.25,
    luz: 1.02,
    fTitulo: 'Cinzel Decorative',
  ),
  arcano.tenido(
    id: 'k3',
    nombre: 'Brujo',
    clase: 'Brujo',
    descripcion: 'Noche de aquelarre y el ojo de tu patrón',
    giro: 70,
    viveza: 1.2,
    fTitulo: 'Cinzel Decorative',
  ),
  pergamino.tenido(
    id: 'k4',
    nombre: 'Clérigo',
    clase: 'Clérigo',
    descripcion: 'Mármol blanco, oro sagrado y luz',
    giro: 8,
    viveza: 0.55,
    luz: 1.07,
    fTitulo: 'Cinzel',
  ),
  grimorio.tenido(
    id: 'k5',
    nombre: 'Druida',
    clase: 'Druida',
    descripcion: 'Musgo, esmeralda y enredaderas',
    giro: 100,
    viveza: 1.05,
  ),
  pergamino.tenido(
    id: 'k6',
    nombre: 'Explorador',
    clase: 'Explorador',
    descripcion: 'Mapa de cazador: curvas de nivel y huellas',
    giro: 55,
    viveza: 0.9,
  ),
  grimorio.tenido(
    id: 'k7',
    nombre: 'Guerrero',
    clase: 'Guerrero',
    descripcion: 'Acero pavonado con remaches',
    giro: 190,
    viveza: 0.75,
    luz: 1.08,
    fTitulo: 'Cinzel',
  ),
  grimorio.tenido(
    id: 'k8',
    nombre: 'Hechicero',
    clase: 'Hechicero',
    descripcion: 'Escamas de dragón violeta y ascuas',
    giro: 255,
    viveza: 1.15,
    fTitulo: 'Cinzel Decorative',
  ),
  pergamino.tenido(
    id: 'k9',
    nombre: 'Mago',
    clase: 'Mago',
    descripcion: 'Lavanda, tinta índigo y carta de estrellas',
    giro: 215,
    viveza: 0.95,
    luz: 1.02,
  ),
  pergamino.tenido(
    id: 'k10',
    nombre: 'Monje',
    clase: 'Monje',
    descripcion: 'Papel de arroz, azafrán y bambú',
    giro: -8,
    viveza: 1.45,
    luz: 1.04,
    fTitulo: 'Cinzel',
  ),
  pergamino.tenido(
    id: 'k11',
    nombre: 'Paladín',
    clase: 'Paladín',
    descripcion: 'Plata bruñida y sol de juramento',
    giro: 190,
    viveza: 0.6,
    luz: 1.04,
    fTitulo: 'Cinzel Decorative',
  ),
  grimorio.tenido(
    id: 'k12',
    nombre: 'Pícaro',
    clase: 'Pícaro',
    descripcion: 'Sombra, luna y dagas',
    viveza: 0.12,
    luz: 0.72,
  ),
];

/// El tema de una clase («Bardo»), o null.
Estilo? temaDeClase(String clase) =>
    temasDeClase.where((t) => t.clase == clase).firstOrNull;

/// Elegir «Según el personaje» en Ajustes: el tema de su clase.
const segunPersonaje = 'clase';

/// Los temas de color que hubo antes (sus `id`), y el de clase que los
/// sustituye, para quien ya tenía uno elegido.
const temasAntiguos = {'e': 'k2', 'g': 'k3', 'd': 'k8', 'f': 'k9', 'h': 'k5'};

/// Todos los que se pueden elegir en Ajustes, en orden.
final temas = [pergamino, grimorio, ...temasDeClase];
