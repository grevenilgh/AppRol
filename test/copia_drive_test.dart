import 'dart:convert';

import 'package:approl/datos/copia_drive.dart';
import 'package:approl/datos/modelo.dart';
import 'package:approl/datos/partida.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

// La copia en Google Drive, contra un Drive de mentira que vive en memoria.

class _Acceso implements AccesoDrive {
  String? actual = 'pase-1';
  final caducados = <String>[];

  @override
  Future<String?> pase({bool preguntar = false}) async => actual;

  @override
  Future<void> caducado(String pase) async {
    caducados.add(pase);
    actual = 'pase-2';
  }

  @override
  Future<void> olvidar() async => actual = null;
}

/// Un Drive en memoria con lo justo: carpetas, ficheros, papelera.
class _Drive {
  final ficheros = <String, Map<String, dynamic>>{};
  var _n = 0;
  final pases = <String>{'pase-1', 'pase-2'};
  String? caducado;

  http.Client cliente() => MockClient((r) async {
    final pase = r.headers['Authorization']?.replaceFirst('Bearer ', '');
    if (pase == caducado || !pases.contains(pase)) {
      return http.Response('{}', 401);
    }
    final ruta = r.url.path;
    if (ruta.endsWith('/about')) {
      return http.Response(
        jsonEncode({
          'user': {'emailAddress': 'yo@ejemplo.com'},
        }),
        200,
      );
    }
    if (r.method == 'GET' && ruta.endsWith('/files')) {
      final q = r.url.queryParameters['q']!;
      final padre = RegExp(r"'([^']+)' in parents").firstMatch(q)?[1];
      final lista = ficheros.values.where((f) {
        if (f['trashed'] == true) return false;
        if (padre != null) return (f['parents'] as List).contains(padre);
        return f['mimeType'] == 'application/vnd.google-apps.folder' &&
            q.contains("name='${f['name']}'");
      }).toList();
      if (padre != null && !ficheros.containsKey(padre)) {
        return http.Response('{}', 404);
      }
      return http.Response(jsonEncode({'files': lista}), 200);
    }
    if (r.method == 'GET' && r.url.queryParameters['alt'] == 'media') {
      final id = r.url.pathSegments.last;
      return http.Response.bytes(utf8.encode(ficheros[id]!['contenido']), 200);
    }
    if (r.method == 'POST' && ruta == '/drive/v3/files') {
      final m = jsonDecode(r.body) as Map<String, dynamic>;
      final id = 'c${_n++}';
      ficheros[id] = {...m, 'id': id, 'parents': <String>[]};
      return http.Response(jsonEncode({'id': id}), 200);
    }
    if (r.method == 'POST' && ruta == '/upload/drive/v3/files') {
      final partes = utf8.decode(r.bodyBytes).split('\r\n\r\n');
      final meta = jsonDecode(partes[1].split('\r\n--').first) as Map;
      final contenido = partes[2].split('\r\n--').first;
      final id = 'f${_n++}';
      ficheros[id] = {...meta, 'id': id, 'contenido': contenido};
      return http.Response(jsonEncode({'id': id}), 200);
    }
    if (r.method == 'PATCH' && ruta.startsWith('/upload/')) {
      ficheros[r.url.pathSegments.last]!['contenido'] = utf8.decode(
        r.bodyBytes,
      );
      return http.Response('{}', 200);
    }
    if (r.method == 'PATCH') {
      ficheros[r.url.pathSegments.last]!.addAll(
        jsonDecode(r.body) as Map<String, dynamic>,
      );
      return http.Response('{}', 200);
    }
    return http.Response('no sé hacer ${r.method} $ruta', 500);
  });

  List<Map<String, dynamic>> get copias => ficheros.values
      .where(
        (f) => '${f['name']}'.startsWith('Grimorio-') && f['trashed'] != true,
      )
      .toList();
}

Partida _partida() => Partida(AlmacenMemoria())
  ..importar({
    'PERSONAJES': [
      {'Nombre': 'Mamacita'},
    ],
  });

void main() {
  late _Drive drive;
  late _Acceso acceso;

  Future<CopiaDrive> nueva(Partida p) async {
    final c = CopiaDrive(
      await SharedPreferences.getInstance(),
      acceso: acceso,
      cliente: drive.cliente(),
      espera: const Duration(milliseconds: 10),
    )..vigilar(p);
    return c;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    drive = _Drive();
    acceso = _Acceso();
  });

  test('conectar crea la carpeta «Grimorio» y sube la primera copia', () async {
    final c = await nueva(_partida());
    expect(c.activa, isFalse);
    await c.conectar();
    expect(c.activa, isTrue);
    expect(c.cuenta, 'yo@ejemplo.com');
    expect(
      drive.ficheros.values.where((f) => f['name'] == 'Grimorio'),
      hasLength(1),
    );
    expect(drive.copias.single['name'], 'Grimorio-${hoy()}.json');
    final dentro = jsonDecode(drive.copias.single['contenido']) as Map;
    expect((dentro['PERSONAJES'] as List).single['Nombre'], 'Mamacita');
    expect(c.ultima, isNotNull);
  });

  test('el mismo día se reescribe la copia del día, no se crea otra', () async {
    final p = _partida();
    final c = await nueva(p);
    await c.conectar();
    p.ponerDato('Mamacita', 'Combate', 'Velocidad', '30');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(drive.copias, hasLength(1));
    expect(drive.copias.single['contenido'], contains('Velocidad'));
  });

  test('si no ha cambiado nada, al salir no se sube otra vez', () async {
    final c = await nueva(_partida());
    await c.conectar();
    drive.ficheros.values.first['tocado'] = true;
    final antes = jsonEncode(drive.ficheros);
    await c.subirSiHaceFalta();
    expect(jsonEncode(drive.ficheros), antes);
  });

  test(
    'se queda con las de los últimos días y las viejas van a la papelera',
    () async {
      final c = await nueva(_partida());
      await c.conectar();
      final carpeta = drive.ficheros.values.firstWhere(
        (f) => f['name'] == 'Grimorio',
      )['id'];
      for (var i = 1; i <= 20; i++) {
        final dia = fechaDe(DateTime.now().subtract(Duration(days: i)));
        drive.ficheros['v$i'] = {
          'id': 'v$i',
          'name': 'Grimorio-$dia.json',
          'parents': [carpeta],
          'contenido': '{}',
        };
      }
      await c.copiarAhora();
      final quedan = drive.copias.map((f) => f['name'] as String).toList()
        ..sort();
      expect(quedan, hasLength(CopiaDrive.dias));
      expect(quedan.last, 'Grimorio-${hoy()}.json');
      // las que se van, a la papelera (no borradas del todo)
      expect(
        drive.ficheros.values.where((f) => f['trashed'] == true),
        hasLength(6),
      );
    },
  );

  test('con el pase caducado pide otro y sigue', () async {
    final c = await nueva(_partida());
    drive.caducado = 'pase-1';
    await c.conectar();
    expect(acceso.caducados, ['pase-1']);
    expect(drive.copias, hasLength(1));
  });

  test(
    'sin conexión no se rompe nada: queda el aviso y se reintenta',
    () async {
      final p = _partida();
      final c = CopiaDrive(
        await SharedPreferences.getInstance(),
        acceso: acceso,
        cliente: MockClient((_) async => throw http.ClientException('sin red')),
        espera: const Duration(milliseconds: 10),
      )..vigilar(p);
      await expectLater(c.conectar(), throwsA(isA<FalloDrive>()));
      expect(c.activa, isTrue);
      expect(c.error, contains('sin conexión'));
      await c.subirSiHaceFalta(); // no lanza
    },
  );

  test(
    'recuperar: lista de la más nueva a la más vieja y baja la elegida',
    () async {
      final c = await nueva(_partida());
      await c.conectar();
      final lista = await c.copias();
      expect(lista.single.nombre, 'Grimorio-${hoy()}.json');
      final bytes = await c.bajar(lista.single);
      expect(utf8.decode(bytes), contains('Mamacita'));
    },
  );

  test('si borraron la carpeta, se crea otra', () async {
    final c = await nueva(_partida());
    await c.conectar();
    drive.ficheros.clear();
    await c.copiarAhora();
    expect(drive.copias, hasLength(1));
  });

  test('desconectar deja de subir y no borra lo que hay', () async {
    final p = _partida();
    final c = await nueva(p);
    await c.conectar();
    await c.desconectar();
    expect(c.activa, isFalse);
    p.ponerDato('Mamacita', 'Combate', 'Velocidad', '30');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(drive.copias.single['contenido'], isNot(contains('Velocidad')));
  });
}
