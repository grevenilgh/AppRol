import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'modelo.dart';
import 'partida.dart';

// La ficha del personaje en un PDF con el aire de la app: pergamino, cinta
// con el nombre, escudo, corazón, medallones… Para imprimir o mandar.
//
// Como la ficha de la app, NO calcula nada: cada dato sale tal como está
// escrito. No es la hoja oficial y no se puede volver a importar.

/// Las letras de la app, ya cargadas (en la app salen de los assets; en los
/// tests, de los ficheros).
class LetrasPdf {
  LetrasPdf({
    required this.titulo,
    required this.nombre,
    required this.texto,
    required this.cursiva,
    required this.negrita,
  });

  /// Carga las letras con [leer], que da los bytes de un fichero de
  /// `assets/fonts/`.
  static Future<LetrasPdf> cargar(
    Future<ByteData> Function(String fichero) leer,
  ) async {
    Future<pw.Font> f(String n) async => pw.Font.ttf(await leer(n));
    return LetrasPdf(
      titulo: await f('Cinzel-700.ttf'),
      nombre: await f('CinzelDecorative-700.ttf'),
      texto: await f('EBGaramond-500.ttf'),
      cursiva: await f('EBGaramond-500i.ttf'),
      negrita: await f('EBGaramond-700.ttf'),
    );
  }

  final pw.Font titulo;
  final pw.Font nombre;
  final pw.Font texto;
  final pw.Font cursiva;
  final pw.Font negrita;
}

// Los colores del tema Pergamino.
final _papel = PdfColor.fromInt(0xFFF4E8C8);
final _papelOscuro = PdfColor.fromInt(0xFFE6D3A3);
final _tarjeta = PdfColor.fromInt(0xFFFAF3DE);
final _borde = PdfColor.fromInt(0xFFB2925A);
final _tinta = PdfColor.fromInt(0xFF33200F);
final _suave = PdfColor.fromInt(0xFF6A4B2C);
final _rojo = PdfColor.fromInt(0xFF8C1C13);
final _rojoOscuro = PdfColor.fromInt(0xFF5E120C);
final _crema = PdfColor.fromInt(0xFFFBF3DC);
final _oro = PdfColor.fromInt(0xFFC9A04E);

const _atributos = [
  ('Fuerza', 'FUE'),
  ('Destreza', 'DES'),
  ('Constitución', 'CON'),
  ('Inteligencia', 'INT'),
  ('Sabiduría', 'SAB'),
  ('Carisma', 'CAR'),
];

/// Los bloques que tienen su sitio en la primera hoja o en su sección.
const _colocados = [
  'Identidad',
  'Combate',
  'Atributos',
  'Tiradas de salvación',
  'Habilidades',
  'Ataques',
  'Conjuros',
  'Competencias e idiomas',
  'Personalidad',
  'Aspecto',
  'Historia',
  'Rasgos y atributos',
];

const _fijosDeCombate = [
  'Clase de armadura',
  'Iniciativa',
  'Velocidad',
  'Dados de golpe',
  'Bonificador por competencia',
  'Percepción pasiva',
  inspiracion,
  pgMaximos,
  pgActuales,
  pgTemporales,
  exitosMuerte,
  fallosMuerte,
];

/// La ficha de [p] en PDF. [conConjuros] y [conEquipo] añaden esas
/// secciones al final.
Future<Uint8List> fichaIlustrada(
  Partida partida,
  Personaje p,
  LetrasPdf letras, {
  bool conConjuros = true,
  bool conEquipo = true,
}) {
  final f = _Ficha(partida, p, letras);
  final doc = pw.Document(
    title: 'Ficha de ${p.nombre}',
    author: 'Grimorio',
    theme: pw.ThemeData.withFont(
      base: letras.texto,
      bold: letras.negrita,
      italic: letras.cursiva,
    ),
  );
  doc.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(42, 40, 42, 40),
        buildBackground: (_) => pw.FullPage(
          ignoreMargins: true,
          child: pw.CustomPaint(painter: _fondo),
        ),
      ),
      footer: (ctx) => pw.Container(
        alignment: pw.Alignment.center,
        margin: const pw.EdgeInsets.only(top: 6),
        child: pw.Text(
          '${p.nombre} · ${ctx.pageNumber} de ${ctx.pagesCount}',
          style: pw.TextStyle(
            font: letras.cursiva,
            fontSize: 8.5,
            color: _suave,
          ),
        ),
      ),
      build: (_) => [
        f.cabecera(),
        pw.SizedBox(height: 10),
        f.combate(),
        pw.SizedBox(height: 10),
        f.medallones(),
        pw.SizedBox(height: 4),
        f.tiradas(),
        ...f.rasgos(),
        if (conConjuros) ...f.conjuros(),
        if (conEquipo) ...f.equipo(),
      ],
    ),
  );
  return doc.save();
}

/// El papel: pergamino con las esquinas más tostadas y un marco doble con
/// rombos rojos en las esquinas.
void _fondo(PdfGraphics c, PdfPoint t) {
  c
    ..setFillColor(_papel)
    ..drawRect(0, 0, t.x, t.y)
    ..fillPath();
  // Viñeteado: bandas cada vez más claras desde el borde (el PDF no
  // mezcla transparencias sin más, así que cada banda lleva su color).
  const bandas = 14;
  for (var i = 0; i < bandas; i++) {
    final m = i * 2.0;
    final k = 1 - i / bandas;
    c
      ..setFillColor(_mezcla(_papel, _papelOscuro, k * k))
      ..drawRect(m, m, t.x - 2 * m, t.y - 2 * m)
      ..drawRect(m + 2, m + 2, t.x - 2 * m - 4, t.y - 2 * m - 4)
      ..fillPath(evenOdd: true);
  }
  c
    ..setStrokeColor(_borde)
    ..setLineWidth(1.6)
    ..drawRect(16, 16, t.x - 32, t.y - 32)
    ..strokePath()
    ..setLineWidth(0.6)
    ..drawRect(21, 21, t.x - 42, t.y - 42)
    ..strokePath();
  for (final (x, y) in [
    (18.5, 18.5),
    (t.x - 18.5, 18.5),
    (18.5, t.y - 18.5),
    (t.x - 18.5, t.y - 18.5),
  ]) {
    _rombo(c, x, y, 6, _rojo);
  }
}

PdfColor _mezcla(PdfColor a, PdfColor b, double k) => PdfColor(
  a.red + (b.red - a.red) * k,
  a.green + (b.green - a.green) * k,
  a.blue + (b.blue - a.blue) * k,
);

void _rombo(PdfGraphics c, double x, double y, double r, PdfColor color) {
  c
    ..setFillColor(color)
    ..moveTo(x, y + r)
    ..lineTo(x + r * 0.7, y)
    ..lineTo(x, y - r)
    ..lineTo(x - r * 0.7, y)
    ..closePath()
    ..fillPath();
}

class _Ficha {
  _Ficha(this.partida, this.p, this.l);

  final Partida partida;
  final Personaje p;
  final LetrasPdf l;

  late final filas = partida.fichaDe(p.nombre);

  List<DatoFicha> bloque(String b) =>
      filas.where((f) => norm(f.bloque) == norm(b)).toList();

  String dato(String campo, {String? b}) =>
      partida.lineaFicha(p.nombre, campo, bloque: b)?.valor ?? '';

  // --- Estilos ------------------------------------------------------------

  pw.TextStyle tit(double t, {PdfColor? c}) => pw.TextStyle(
    font: l.titulo,
    fontSize: t,
    color: c ?? _tinta,
    letterSpacing: 0.6,
  );

  pw.TextStyle txt(double t, {PdfColor? c, bool cursiva = false}) =>
      pw.TextStyle(
        font: cursiva ? l.cursiva : l.texto,
        fontSize: t,
        color: c ?? _tinta,
        lineSpacing: 1.2,
      );

  pw.TextStyle neg(double t, {PdfColor? c}) =>
      pw.TextStyle(font: l.negrita, fontSize: t, color: c ?? _tinta);

  /// Un título de sección: el nombre en rojo y una raya con un rombo.
  pw.Widget seccion(String titulo) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 16, bottom: 7),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(titulo.toUpperCase(), style: tit(12.5, c: _rojo)),
        pw.SizedBox(height: 3),
        pw.SizedBox(
          height: 7,
          child: pw.CustomPaint(
            size: const PdfPoint(511, 7),
            painter: (c, t) {
              c
                ..setStrokeColor(_borde)
                ..setLineWidth(0.8)
                ..moveTo(0, 3.5)
                ..lineTo(t.x, 3.5)
                ..strokePath();
              _rombo(c, 14, 3.5, 3.5, _rojo);
            },
          ),
        ),
      ],
    ),
  );

  /// Una tarjeta: papel claro con filete doble.
  pw.Widget tarjeta(pw.Widget hijo, {pw.EdgeInsets? padding}) => pw.Container(
    padding: padding ?? const pw.EdgeInsets.fromLTRB(10, 8, 10, 9),
    decoration: pw.BoxDecoration(
      color: _tarjeta,
      border: pw.Border.all(color: _borde, width: 0.9),
    ),
    child: pw.Container(child: hijo),
  );

  // --- Cabecera -------------------------------------------------------------

  pw.Widget cabecera() {
    final foto = partida.fotoDe(p.nombre);
    final quien = [
      dato('Raza'),
      dato('Clase y nivel'),
    ].where((t) => t.isNotEmpty).join(' · ');
    final mas = [
      for (final (et, campo) in [
        ('Trasfondo', 'Trasfondo'),
        ('Alineamiento', 'Alineamiento'),
        ('Jugador', 'Jugador'),
        ('Experiencia', 'Puntos de experiencia'),
      ])
        if (dato(campo).isNotEmpty) (et, dato(campo)),
    ];
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        retrato(foto),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              cinta(p.nombre),
              if (quien.isNotEmpty) ...[
                pw.SizedBox(height: 5),
                pw.Text(quien, style: txt(13.5, c: _suave, cursiva: true)),
              ],
              if (mas.isNotEmpty) ...[
                pw.SizedBox(height: 6),
                pw.Wrap(
                  alignment: pw.WrapAlignment.center,
                  spacing: 14,
                  runSpacing: 3,
                  children: [
                    for (final (et, v) in mas)
                      pw.RichText(
                        text: pw.TextSpan(
                          children: [
                            pw.TextSpan(
                              text: '${et.toUpperCase()}  ',
                              style: tit(7, c: _suave),
                            ),
                            pw.TextSpan(text: v, style: txt(10.5)),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// El retrato en un marco redondo dorado; sin foto, un sello de lacre.
  pw.Widget retrato(Uint8List? foto) => pw.Container(
    width: 78,
    height: 78,
    padding: const pw.EdgeInsets.all(3),
    decoration: pw.BoxDecoration(
      shape: pw.BoxShape.circle,
      color: _oro,
      border: pw.Border.all(color: _rojoOscuro, width: 1),
    ),
    child: foto != null
        ? pw.ClipOval(
            child: pw.Image(pw.MemoryImage(foto), fit: pw.BoxFit.cover),
          )
        : pw.Container(
            alignment: pw.Alignment.center,
            decoration: pw.BoxDecoration(
              shape: pw.BoxShape.circle,
              color: _rojo,
            ),
            child: pw.Text(
              p.nombre.isEmpty ? '?' : p.nombre.characters1.toUpperCase(),
              style: pw.TextStyle(font: l.nombre, fontSize: 30, color: _crema),
            ),
          ),
  );

  /// El nombre en una cinta roja con las colas cortadas en V.
  pw.Widget cinta(String nombre) => pw.Stack(
    alignment: pw.Alignment.center,
    children: [
      pw.Positioned.fill(
        child: pw.CustomPaint(
          painter: (c, t) {
            const cola = 22.0;
            const bajo = 6.0;
            // las colas, más oscuras y un poco más abajo
            for (final izq in [true, false]) {
              final x0 = izq ? 0.0 : t.x;
              final s = izq ? 1.0 : -1.0;
              c
                ..setFillColor(_rojoOscuro)
                ..moveTo(x0, t.y - bajo)
                ..lineTo(x0 + s * (cola + 8), t.y - bajo)
                ..lineTo(x0 + s * (cola + 8), 0)
                ..lineTo(x0, 0)
                ..lineTo(x0 + s * 9, (t.y - bajo) / 2)
                ..closePath()
                ..fillPath();
            }
            c
              ..setFillColor(_rojo)
              ..drawRect(cola, bajo, t.x - 2 * cola, t.y - bajo)
              ..fillPath()
              ..setStrokeColor(_oro)
              ..setLineWidth(0.7)
              ..setLineDashPattern([3, 2])
              ..drawRect(cola + 3, bajo + 3, t.x - 2 * cola - 6, t.y - bajo - 6)
              ..strokePath()
              ..setLineDashPattern();
          },
        ),
      ),
      pw.Padding(
        padding: const pw.EdgeInsets.fromLTRB(44, 7, 44, 13),
        child: pw.Text(
          nombre,
          style: pw.TextStyle(font: l.nombre, fontSize: 22, color: _crema),
        ),
      ),
    ],
  );

  // --- Combate ----------------------------------------------------------------

  pw.Widget combate() {
    final pgMax = dato(pgMaximos, b: 'Combate');
    final pgAct = dato(pgActuales, b: 'Combate');
    final temp = dato(pgTemporales, b: 'Combate');
    final cajas = [
      for (final campo in [
        'Iniciativa',
        'Velocidad',
        'Bonificador por competencia',
        'Percepción pasiva',
        'Dados de golpe',
        inspiracion,
      ])
        (
          switch (campo) {
            'Bonificador por competencia' => 'Competencia',
            'Percepción pasiva' => 'Perc. pasiva',
            _ => campo,
          },
          dato(campo),
        ),
    ];
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        escudo(dato('Clase de armadura', b: 'Combate')),
        pw.SizedBox(width: 10),
        corazon(pgAct.isEmpty ? pgMax : pgAct, pgMax, temp),
        pw.SizedBox(width: 10),
        pw.Expanded(
          child: pw.Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (et, v) in cajas)
                pw.Container(
                  width: 103,
                  padding: const pw.EdgeInsets.fromLTRB(4, 5, 4, 5),
                  decoration: pw.BoxDecoration(
                    color: _tarjeta,
                    border: pw.Border.all(color: _borde, width: 0.9),
                    borderRadius: pw.BorderRadius.circular(3),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(et.toUpperCase(), style: tit(6.5, c: _suave)),
                      pw.SizedBox(height: 2),
                      pw.Text(v.isEmpty ? '—' : v, style: neg(14), maxLines: 1),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// La CA en un escudo de punta.
  pw.Widget escudo(String ca) {
    final (num, extra) = _partirNumero(ca);
    return pw.SizedBox(
      width: 74,
      height: 86,
      child: pw.Stack(
        alignment: pw.Alignment.center,
        children: [
          pw.Positioned.fill(
            child: pw.CustomPaint(
              painter: (c, t) {
                void forma(double m) {
                  final w = t.x - 2 * m;
                  final h = t.y - 2 * m;
                  c
                    ..moveTo(m, m + h * 0.92)
                    ..curveTo(
                      m + w * 0.25,
                      m + h,
                      m + w * 0.4,
                      m + h * 0.98,
                      m + w / 2,
                      m + h,
                    )
                    ..curveTo(
                      m + w * 0.6,
                      m + h * 0.98,
                      m + w * 0.75,
                      m + h,
                      m + w,
                      m + h * 0.92,
                    )
                    ..lineTo(m + w, m + h * 0.5)
                    ..curveTo(
                      m + w,
                      m + h * 0.22,
                      m + w * 0.7,
                      m + h * 0.08,
                      m + w / 2,
                      m,
                    )
                    ..curveTo(
                      m + w * 0.3,
                      m + h * 0.08,
                      m,
                      m + h * 0.22,
                      m,
                      m + h * 0.5,
                    )
                    ..closePath();
                }

                forma(0);
                c
                  ..setFillColor(_rojo)
                  ..fillPath();
                forma(4);
                c
                  ..setFillColor(_tarjeta)
                  ..fillPath();
                forma(6);
                c
                  ..setStrokeColor(_oro)
                  ..setLineWidth(0.8)
                  ..strokePath();
              },
            ),
          ),
          pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Text('CA', style: tit(8, c: _suave)),
              pw.Text(num.isEmpty ? '—' : num, style: neg(24)),
              if (extra.isNotEmpty)
                pw.Text(extra, style: txt(7.5, c: _rojo, cursiva: true)),
            ],
          ),
        ],
      ),
    );
  }

  /// Los puntos de golpe en un corazón, relleno hasta donde quedan.
  pw.Widget corazon(String actuales, String maximos, String temporales) {
    final a = Partida.numeroDe(actuales);
    final m = Partida.numeroDe(maximos);
    final nivel = m <= 0 ? 1.0 : (a / m).clamp(0.0, 1.0);
    return pw.SizedBox(
      width: 92,
      height: 86,
      child: pw.Stack(
        alignment: pw.Alignment.center,
        children: [
          pw.Positioned.fill(
            child: pw.CustomPaint(
              painter: (c, t) {
                void forma() {
                  final w = t.x;
                  final h = t.y;
                  c
                    ..moveTo(w / 2, 2)
                    ..curveTo(
                      w * 0.15,
                      h * 0.35,
                      -w * 0.02,
                      h * 0.55,
                      w * 0.06,
                      h * 0.78,
                    )
                    ..curveTo(
                      w * 0.14,
                      h * 1.0,
                      w * 0.42,
                      h * 1.0,
                      w / 2,
                      h * 0.8,
                    )
                    ..curveTo(
                      w * 0.58,
                      h * 1.0,
                      w * 0.86,
                      h * 1.0,
                      w * 0.94,
                      h * 0.78,
                    )
                    ..curveTo(w * 1.02, h * 0.55, w * 0.85, h * 0.35, w / 2, 2)
                    ..closePath();
                }

                forma();
                c
                  ..setFillColor(_tarjeta)
                  ..fillPath();
                // relleno hasta el nivel, recortado por la forma
                c.saveContext();
                forma();
                c
                  ..clipPath()
                  ..setFillColor(PdfColor.fromInt(0xFFE9B9A8))
                  ..drawRect(0, 0, t.x, t.y * nivel)
                  ..fillPath()
                  ..restoreContext();
                forma();
                c
                  ..setStrokeColor(_rojo)
                  ..setLineWidth(2.2)
                  ..strokePath();
              },
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 4, bottom: 12),
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text('PG', style: tit(8, c: _rojoOscuro)),
                pw.Text(
                  a == 0 && actuales.isEmpty ? '—' : '$a',
                  style: neg(20),
                ),
                pw.Text('de ${m == 0 ? '—' : m}', style: txt(8.5, c: _suave)),
                if (temporales.isNotEmpty && Partida.numeroDe(temporales) > 0)
                  pw.Text('+$temporales temp.', style: txt(7.5, c: _rojo)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Atributos ---------------------------------------------------------------

  pw.Widget medallones() => pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: [
      for (final (nombre, corto) in _atributos) medallon(nombre, corto),
    ],
  );

  pw.Widget medallon(String nombre, String corto) {
    final v = dato(nombre, b: 'Atributos');
    final m = RegExp(r'^\s*(\d+)\s*\(\s*([+\-−]?\d+)\s*\)\s*$').firstMatch(v);
    final grande = m?.group(2) ?? (v.isEmpty ? '—' : v);
    final chico = m?.group(1) ?? '';
    return pw.SizedBox(
      width: 76,
      height: 92,
      child: pw.Stack(
        alignment: pw.Alignment.topCenter,
        children: [
          pw.Positioned(
            top: 10,
            left: 4,
            child: pw.Container(
              width: 68,
              height: 68,
              decoration: pw.BoxDecoration(
                shape: pw.BoxShape.circle,
                color: _tarjeta,
                border: pw.Border.all(color: _borde, width: 2.2),
              ),
              child: pw.Container(
                margin: const pw.EdgeInsets.all(3),
                alignment: pw.Alignment.center,
                decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  border: pw.Border.all(color: _oro, width: 0.7),
                ),
                child: pw.Text(
                  grande,
                  style: neg(grande.length > 4 ? 11 : 23),
                  textAlign: pw.TextAlign.center,
                ),
              ),
            ),
          ),
          // la cinta con el nombre, arriba
          pw.Container(
            padding: const pw.EdgeInsets.fromLTRB(8, 2, 8, 2),
            color: _rojo,
            child: pw.Text(corto, style: tit(8.5, c: _crema)),
          ),
          if (chico.isNotEmpty)
            pw.Positioned(
              bottom: 0,
              child: pw.Container(
                width: 34,
                padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
                decoration: pw.BoxDecoration(
                  color: _crema,
                  border: pw.Border.all(color: _borde, width: 1),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Text(
                  chico,
                  style: neg(11),
                  textAlign: pw.TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // --- Salvaciones, habilidades, ataques ---------------------------------------

  pw.Widget tiradas() {
    final ataques = bloque('Ataques');
    final magia = bloque('Conjuros');
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              titulito('Tiradas de salvación'),
              tarjeta(listaTiradas(bloque('Tiradas de salvación'))),
              if (ataques.isNotEmpty) ...[
                titulito('Ataques'),
                tarjeta(
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      for (final a in ataques)
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
                          child: pw.Text(a.valor, style: txt(10.5)),
                        ),
                    ],
                  ),
                ),
              ],
              if (magia.isNotEmpty) ...[
                titulito('Magia'),
                tarjeta(pares(magia)),
              ],
            ],
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              titulito('Habilidades'),
              tarjeta(listaTiradas(bloque('Habilidades'))),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget titulito(String t) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 6, bottom: 3),
    child: pw.Text(t.toUpperCase(), style: tit(9, c: _rojo)),
  );

  /// Como en la hoja de papel: casilla de competencia, el modificador
  /// grande, el nombre y el extra aparte, en rojo.
  pw.Widget listaTiradas(List<DatoFicha> lista) {
    if (lista.isEmpty) {
      return pw.Text('—', style: txt(10, c: _suave));
    }
    return pw.Column(
      children: [
        for (final f in lista)
          () {
            final t = partirTirada(f.valor);
            return pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 1.1),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Container(
                    width: 7,
                    height: 7,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      color: t.competente ? _rojo : null,
                      border: pw.Border.all(color: _rojo, width: 0.8),
                    ),
                  ),
                  pw.SizedBox(width: 6),
                  pw.SizedBox(
                    width: 22,
                    child: pw.Text(
                      t.mod.isEmpty ? '—' : t.mod,
                      style: neg(11.5),
                      textAlign: pw.TextAlign.right,
                    ),
                  ),
                  pw.SizedBox(width: 7),
                  pw.Expanded(child: pw.Text(f.campo, style: txt(10.5))),
                  if (t.extra.isNotEmpty)
                    pw.Text(t.extra, style: txt(9, c: _rojo, cursiva: true)),
                ],
              ),
            );
          }(),
      ],
    );
  }

  /// Líneas «nombre: valor» de un bloque.
  pw.Widget pares(List<DatoFicha> lista, {bool apilado = false}) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      for (final f in lista)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
          child: apilado
              ? pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(f.campo.toUpperCase(), style: tit(6.8, c: _suave)),
                    pw.Text(f.valor, style: txt(10.5)),
                  ],
                )
              : pw.RichText(
                  text: pw.TextSpan(
                    children: [
                      pw.TextSpan(
                        text: '${f.campo}: ',
                        style: txt(10, c: _suave),
                      ),
                      pw.TextSpan(text: f.valor, style: neg(10.5)),
                    ],
                  ),
                ),
        ),
    ],
  );

  // --- Rasgos y perfil -----------------------------------------------------------

  List<pw.Widget> rasgos() {
    final rasgos = bloque('Rasgos y atributos');
    final perso = bloque('Personalidad');
    final aspecto = bloque('Aspecto').where((f) => f.valor != '-').toList();
    final historia = bloque('Historia');
    final fijos = _fijosDeCombate.map(norm).toSet();
    final otrosCombate = bloque('Combate')
        .where((f) => !fijos.contains(norm(f.campo)))
        .toList();
    final otros = <String, List<DatoFicha>>{};
    for (final f in filas) {
      if (_colocados.any((b) => norm(b) == norm(f.bloque))) continue;
      (otros[f.bloque] ??= []).add(f);
    }
    final comp = bloque('Competencias e idiomas');
    return [
      if (comp.isNotEmpty) ...[
        seccion('Competencias e idiomas'),
        // Cada una en su tarjeta: así pasan de hoja sin partirse.
        pw.Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in comp)
              pw.SizedBox(
                width: 251.5,
                child: tarjeta(pares([c], apilado: true)),
              ),
          ],
        ),
      ],
      if (rasgos.isNotEmpty) ...[
        seccion('Rasgos y atributos'),
        for (final r in rasgos) parrafo(r.campo, r.valor),
      ],
      if (otrosCombate.isNotEmpty) ...[
        seccion('Más de combate'),
        tarjeta(pares(otrosCombate)),
      ],
      if (perso.isNotEmpty) ...[
        seccion('Personalidad'),
        for (final r in perso) parrafo(r.campo, r.valor),
      ],
      if (aspecto.isNotEmpty) ...[
        seccion('Aspecto'),
        pw.Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final a in aspecto)
              pw.Container(
                width: 80,
                padding: const pw.EdgeInsets.fromLTRB(4, 4, 4, 5),
                decoration: pw.BoxDecoration(
                  color: _tarjeta,
                  border: pw.Border.all(color: _borde, width: 0.8),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(a.campo.toUpperCase(), style: tit(6.5, c: _suave)),
                    pw.Text(
                      a.valor,
                      style: neg(10.5),
                      textAlign: pw.TextAlign.center,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
      if (historia.isNotEmpty) ...[
        seccion('Historia'),
        for (final r in historia) parrafo(r.campo, r.valor),
      ],
      for (final o in otros.entries) ...[
        seccion(o.key),
        for (final r in o.value) parrafo(r.campo, r.valor),
      ],
    ];
  }

  /// Un rasgo: el nombre en versalitas y su texto.
  pw.Widget parrafo(String nombre, String texto) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(nombre.toUpperCase(), style: tit(8.5)),
        pw.SizedBox(height: 1),
        pw.Text(texto, style: txt(10.5), textAlign: pw.TextAlign.justify),
      ],
    ),
  );

  // --- Conjuros -------------------------------------------------------------------

  List<pw.Widget> conjuros() {
    final lista = partida.conjurosDe(p.nombre)
      ..sort((a, b) {
        final n = a.nivel.compareTo(b.nivel);
        return n != 0
            ? n
            : paraBuscar(a.nombre).compareTo(paraBuscar(b.nombre));
      });
    final ranuras = partida.ranurasDe(p.nombre);
    if (lista.isEmpty && ranuras.isEmpty) return [];
    final niveles = lista.map((c) => c.nivel).toSet().toList()..sort();
    return [
      seccion('Conjuros'),
      if (ranuras.isNotEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 6),
          child: pw.Wrap(
            spacing: 16,
            runSpacing: 4,
            crossAxisAlignment: pw.WrapCrossAlignment.center,
            children: [
              pw.Text('ESPACIOS', style: tit(8, c: _suave)),
              for (final r in ranuras)
                pw.Row(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    pw.Text('Nv ${r.nivel}  ', style: neg(10)),
                    pw.CustomPaint(
                      size: PdfPoint(r.total * 10.0, 10),
                      painter: (c, t) {
                        for (var i = 0; i < r.total; i++) {
                          final x = 5 + i * 10.0;
                          c
                            ..setStrokeColor(_rojo)
                            ..setLineWidth(0.8)
                            ..moveTo(x, 9.5)
                            ..lineTo(x + 3.8, 5)
                            ..lineTo(x, 0.5)
                            ..lineTo(x - 3.8, 5)
                            ..closePath()
                            ..strokePath();
                        }
                      },
                    ),
                  ],
                ),
            ],
          ),
        ),
      for (final n in niveles) ...[
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 6, bottom: 3),
          child: pw.Text(
            n == 0 ? 'TRUCOS' : 'NIVEL $n',
            style: tit(9.5, c: _rojo),
          ),
        ),
        for (final c in lista.where((c) => c.nivel == n)) conjuro(c),
      ],
    ];
  }

  pw.Widget conjuro(Conjuro c) {
    final marcas = [
      if (c.concentracion) 'Concentración',
      if (c.ritual) 'Ritual',
    ];
    final datos = [
      c.tiempo,
      c.alcance,
      c.componentes,
      c.duracion,
    ].where((t) => t.isNotEmpty).join(' · ');
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 4),
      padding: const pw.EdgeInsets.fromLTRB(8, 4, 8, 5),
      decoration: pw.BoxDecoration(
        color: _tarjeta,
        border: pw.Border(left: pw.BorderSide(color: _rojo, width: 2)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              if (c.nivel > 0)
                pw.Container(
                  width: 7,
                  height: 7,
                  margin: const pw.EdgeInsets.only(right: 5),
                  decoration: pw.BoxDecoration(
                    shape: pw.BoxShape.circle,
                    color: c.preparado ? _rojo : null,
                    border: pw.Border.all(color: _rojo, width: 0.8),
                  ),
                ),
              pw.Expanded(child: pw.Text(c.nombre, style: neg(11.5))),
              if (c.escuela.isNotEmpty)
                pw.Text(
                  _capital(c.escuela),
                  style: txt(9, c: _suave, cursiva: true),
                ),
            ],
          ),
          if (datos.isNotEmpty || marcas.isNotEmpty)
            pw.Text(
              [datos, ...marcas].where((t) => t.isNotEmpty).join(' · '),
              style: txt(8.8, c: _suave),
            ),
          if (c.descripcion.isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 2),
              child: pw.Text(
                c.descripcion,
                style: txt(9.3),
                textAlign: pw.TextAlign.justify,
              ),
            ),
        ],
      ),
    );
  }

  // --- Equipo ----------------------------------------------------------------------

  List<pw.Widget> equipo() {
    final todos = partida.objetosDe(p.nombre);
    final puestos = todos.where((o) => o.zona == Zona.equipado).toList();
    final mochila = todos.where((o) => o.zona == Zona.sinEquipar).toList();
    final saldo = partida.saldoDe(p.nombre);
    if (puestos.isEmpty && mochila.isEmpty && saldo == 0) return [];
    final m = deCobre(saldo);
    return [
      seccion('Equipo y bolsa'),
      pw.Row(
        children: [
          for (final (n, et, color) in [
            (m.oro, 'oro', _oro),
            (m.plata, 'plata', PdfColor.fromInt(0xFFB9B9B4)),
            (m.cobre, 'cobre', PdfColor.fromInt(0xFFB0683A)),
          ]) ...[
            pw.Container(
              width: 16,
              height: 16,
              decoration: pw.BoxDecoration(
                shape: pw.BoxShape.circle,
                color: color,
                border: pw.Border.all(color: _suave, width: 0.8),
              ),
            ),
            pw.SizedBox(width: 4),
            pw.Text('$n', style: neg(13)),
            pw.Text(' $et', style: txt(9.5, c: _suave)),
            pw.SizedBox(width: 18),
          ],
        ],
      ),
      pw.SizedBox(height: 6),
      if (puestos.isNotEmpty) ...[
        titulito('Equipado'),
        for (final o in puestos) objeto(o),
      ],
      if (mochila.isNotEmpty) ...[
        titulito('En la mochila'),
        pw.Wrap(
          spacing: 6,
          runSpacing: 3,
          children: [
            for (final o in mochila)
              pw.Container(
                width: 252,
                child: pw.RichText(
                  text: pw.TextSpan(
                    children: [
                      pw.TextSpan(
                        text: '•  ',
                        style: txt(10, c: _rojo),
                      ),
                      pw.TextSpan(text: o.nombre, style: txt(10.5)),
                      if (o.cantidad != 1)
                        pw.TextSpan(
                          text: '  ×${o.cantidad}',
                          style: neg(10, c: _rojo),
                        ),
                      if (o.bonus.isNotEmpty)
                        pw.TextSpan(
                          text: '  ${o.bonus}',
                          style: txt(9, c: _suave, cursiva: true),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    ];
  }

  pw.Widget objeto(Objeto o) => pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 3),
    padding: const pw.EdgeInsets.fromLTRB(8, 3, 8, 4),
    decoration: pw.BoxDecoration(
      color: _tarjeta,
      border: pw.Border.all(color: _borde, width: 0.6),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.RichText(
                text: pw.TextSpan(
                  children: [
                    pw.TextSpan(text: o.nombre, style: neg(11)),
                    if (o.cantidad != 1)
                      pw.TextSpan(
                        text: '  ×${o.cantidad}',
                        style: neg(10, c: _rojo),
                      ),
                    if (o.vinculado)
                      pw.TextSpan(
                        text: '  · vinculado',
                        style: txt(9, c: _rojo, cursiva: true),
                      ),
                  ],
                ),
              ),
              if (o.descripcion.isNotEmpty)
                pw.Text(o.descripcion, style: txt(9, c: _suave)),
            ],
          ),
        ),
        if (o.bonus.isNotEmpty) ...[
          pw.SizedBox(width: 8),
          pw.Container(
            padding: const pw.EdgeInsets.fromLTRB(6, 1, 6, 2),
            decoration: pw.BoxDecoration(
              color: _papelOscuro,
              border: pw.Border.all(color: _rojo, width: 0.7),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Text(o.bonus, style: neg(9.5)),
          ),
        ],
      ],
    ),
  );
}

/// «15+1 capa» → («15», «+1 capa»). Lo que no empieza por número, entero.
(String, String) _partirNumero(String v) {
  final m = RegExp(r'^\s*([+\-−]?\d+)\s*(.*)$').firstMatch(v);
  if (m == null) return (v, '');
  return (m.group(1)!, m.group(2)!.trim());
}

String _capital(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

extension on String {
  String get characters1 => isEmpty ? '' : String.fromCharCode(runes.first);
}
