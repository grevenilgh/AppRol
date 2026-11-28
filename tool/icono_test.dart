// Dibuja el icono de la app y lo deja listo para Android.
//
// No es un test de verdad: se usa `flutter test` porque es la forma de
// pintar con Flutter sin abrir la app, y así el icono sale de los mismos
// dibujos que la app (el dado en 3D, el sello…).
//
//   flutter test tool/icono_test.dart                 → las propuestas, en
//                                                       docs/maquetas/iconos/
//   flutter test tool/icono_test.dart --dart-define=ICONO=oro
//                                                     → además, pone ese en
//                                                       android/…/res/
import 'dart:io';
import 'dart:ui' as ui;

import 'package:approl/adornos.dart';
import 'package:approl/dados/modelos.dart';
import 'package:approl/estilo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_drawing/path_drawing.dart';

const elegido = String.fromEnvironment('ICONO');

/// Las propuestas: su clave, su nombre y el color liso de fondo que usa
/// Android donde no llega el dibujo.
const propuestas = {
  'oro': ('Dado de oro', Color(0xFF24150C)),
  'sello': ('Sello de lacre', Color(0xFFE2CF9F)),
  'dragon': ('Dragón', Color(0xFF5E0F18)),
  'grimorio': ('Libro de conjuros', Color(0xFF1A1440)),
};

Path trazo(String nombre) {
  final svg = File('tool/icono/$nombre.svg').readAsStringSync();
  final d = RegExp(r'<path[^>]*\sd="([^"]+)"')
      .allMatches(svg)
      .map((m) => m.group(1)!)
      .where((t) => t != 'M0 0h512v512H0z')
      .join(' ');
  return parseSvgPathData(d);
}

const _oro = [Color(0xFFFFF0B8), oro1, oro2, Color(0xFF8A6A22)];

/// El fondo de una propuesta, a sangre.
class Fondo extends StatelessWidget {
  const Fondo(this.cual, {super.key});

  final String cual;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _FondoPainter(cual), size: Size.infinite);
}

class _FondoPainter extends CustomPainter {
  const _FondoPainter(this.cual);

  final String cual;

  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    final colores = switch (cual) {
      'oro' => const [Color(0xFF5A3A22), Color(0xFF2C1A0F), Color(0xFF120905)],
      'sello' => const [
        Color(0xFFFBF1D2),
        Color(0xFFE9D9B0),
        Color(0xFFC6AC76),
      ],
      'dragon' => const [
        Color(0xFFA81E2C),
        Color(0xFF6A111B),
        Color(0xFF2A060B),
      ],
      _ => const [Color(0xFF4A38A8), Color(0xFF221A5C), Color(0xFF0A0822)],
    };
    c.drawRect(
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.2, -0.3),
          radius: 0.95,
          colors: colores,
        ).createShader(r),
    );
    if (cual == 'oro') {
      // El rombo del cuero acolchado, como el fondo del Grimorio.
      final linea = Paint()
        ..strokeWidth = s.width * 0.004
        ..color = Colors.black.withValues(alpha: 0.22);
      final paso = s.width / 6;
      for (var i = -6; i <= 12; i++) {
        c.drawLine(
          Offset(i * paso, 0),
          Offset(i * paso + s.height * 0.6, s.height),
          linea,
        );
        c.drawLine(
          Offset(i * paso, 0),
          Offset(i * paso - s.height * 0.6, s.height),
          linea,
        );
      }
    }
    if (cual == 'grimorio') {
      // Unas estrellas.
      final rnd = [0.18, 0.22, 0.8, 0.16, 0.86, 0.7, 0.14, 0.74, 0.7, 0.88];
      for (var i = 0; i < rnd.length; i += 2) {
        c.drawPath(
          rombo(Offset(rnd[i] * s.width, rnd[i + 1] * s.height), s.width * 0.014),
          Paint()..color = const Color(0xCCFFFFFF),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FondoPainter old) => old.cual != cual;
}

/// El motivo de una propuesta, sin fondo. Cabe en el círculo central (el
/// 66 % del lado), que es lo que Android no recorta nunca.
class Motivo extends StatelessWidget {
  const Motivo(this.cual, this.lado, {super.key});

  final String cual;
  final double lado;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: lado,
    child: Center(
      child: switch (cual) {
        'oro' => Stack(
          alignment: Alignment.center,
          children: [
            _Aro(lado * 0.62),
            DadoDeMuestra(modeloDeDado('oro'), size: lado * 0.5),
          ],
        ),
        'sello' => Sello(
          pergamino,
          size: lado * 0.6,
          child: SizedBox.square(
            dimension: lado * 0.3,
            child: CustomPaint(
              painter: _Trazo(
                'delapouite-dice-twenty-faces-twenty',
                const [Color(0xFFFFF6DC), Color(0xFFF3DFA8)],
              ),
            ),
          ),
        ),
        'dragon' => Stack(
          alignment: Alignment.center,
          children: [
            _Aro(lado * 0.62),
            SizedBox.square(
              dimension: lado * 0.42,
              child: const CustomPaint(painter: _Trazo('lorc-dragon-head', _oro)),
            ),
          ],
        ),
        _ => SizedBox.square(
          dimension: lado * 0.52,
          child: const CustomPaint(
            painter: _Trazo('delapouite-spell-book', _oro),
          ),
        ),
      },
    ),
  );
}

class _Aro extends StatelessWidget {
  const _Aro(this.lado);

  final double lado;

  @override
  Widget build(BuildContext context) => Container(
    width: lado,
    height: lado,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: oro2, width: lado * 0.035),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.5),
          blurRadius: lado * 0.05,
        ),
      ],
      gradient: RadialGradient(
        colors: [
          Colors.black.withValues(alpha: 0.05),
          Colors.black.withValues(alpha: 0.38),
        ],
      ),
    ),
    child: Container(
      margin: EdgeInsets.all(lado * 0.03),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: oro1.withValues(alpha: 0.6), width: 1.5),
      ),
    ),
  );
}

class _Trazo extends CustomPainter {
  const _Trazo(this.nombre, this.colores);

  final String nombre;
  final List<Color> colores;

  @override
  void paint(Canvas c, Size s) {
    final p = trazo(nombre);
    c.save();
    c.scale(s.width / 512);
    c.drawPath(
      p.shift(const Offset(6, 10)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    c.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colores,
        ).createShader(const Rect.fromLTWH(0, 0, 512, 512)),
    );
    c.restore();
  }

  @override
  bool shouldRepaint(_Trazo old) => false;
}

/// El icono entero: fondo y motivo.
class Icono extends StatelessWidget {
  const Icono(this.cual, this.lado, {super.key, this.grande = false});

  final String cual;
  final double lado;

  /// Con el motivo más grande: para el icono cuadrado de toda la vida, que
  /// no lleva el margen que piden los iconos adaptables.
  final bool grande;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: lado,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Fondo(cual),
        if (grande)
          OverflowBox(
            maxWidth: lado * 1.4,
            maxHeight: lado * 1.4,
            child: Motivo(cual, lado * 1.4),
          )
        else
          Motivo(cual, lado),
      ],
    ),
  );
}

Future<void> pintar(
  WidgetTester tester,
  Widget dibujo,
  Size tamano,
  String fichero,
) async {
  final clave = GlobalKey();
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: clave,
        child: SizedBox.fromSize(size: tamano, child: dibujo),
      ),
    ),
  );
  await tester.runAsync(() async {
    final caja =
        clave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final imagen = await caja.toImage();
    final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
    File(fichero)
      ..createSync(recursive: true)
      ..writeAsBytesSync(datos!.buffer.asUint8List());
  });
}

void main() {
  // Las letras de verdad, para los numeros del dado.
  setUpAll(() async {
    final letra = FontLoader('Cinzel');
    for (final f in ['Cinzel-500', 'Cinzel-700', 'Cinzel-900']) {
      final bytes = File('assets/fonts/$f.ttf').readAsBytesSync();
      letra.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await letra.load();
  });

  testWidgets('las propuestas de icono', (tester) async {
    addTearDown(tester.view.reset);
    // Todas juntas, como se verían en el móvil: redondas y cuadradas.
    await pintar(
      tester,
      ColoredBox(
        color: const Color(0xFF2B2B30),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final redondo in [true, false])
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final cual in propuestas.keys)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(redondo ? 120 : 52),
                        child: Icono(cual, 240, grande: true),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
      const Size(1100, 560),
      'docs/maquetas/iconos/propuestas.png',
    );
  });

  testWidgets(
    'el icono elegido, en android',
    skip: !propuestas.containsKey(elegido),
    (tester) async {
      addTearDown(tester.view.reset);
      const res = 'android/app/src/main/res';
      // El icono de siempre, para los Android viejos.
      for (final MapEntry(key: carpeta, value: lado) in const {
        'mdpi': 48.0,
        'hdpi': 72.0,
        'xhdpi': 96.0,
        'xxhdpi': 144.0,
        'xxxhdpi': 192.0,
      }.entries) {
        await pintar(
          tester,
          ClipRRect(
            borderRadius: BorderRadius.circular(lado * 0.2),
            child: Icono(elegido, lado, grande: true),
          ),
          Size.square(lado),
          '$res/mipmap-$carpeta/ic_launcher.png',
        );
      }
      // El adaptable: el fondo y el motivo por separado, y Android les da
      // la forma (círculo, cuadrado redondeado…) que use cada móvil.
      await pintar(
        tester,
        Fondo(elegido),
        const Size.square(432),
        '$res/drawable-xxxhdpi/ic_launcher_fondo.png',
      );
      await pintar(
        tester,
        Motivo(elegido, 432),
        const Size.square(432),
        '$res/drawable-xxxhdpi/ic_launcher_motivo.png',
      );
      File('$res/mipmap-anydpi-v26/ic_launcher.xml')
        ..createSync(recursive: true)
        ..writeAsStringSync('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_fondo"/>
    <foreground android:drawable="@drawable/ic_launcher_motivo"/>
</adaptive-icon>
''');
      // Para la tienda o la página del proyecto, uno grande.
      await pintar(
        tester,
        Icono(elegido, 512, grande: true),
        const Size.square(512),
        'docs/icono.png',
      );
    },
  );
}
