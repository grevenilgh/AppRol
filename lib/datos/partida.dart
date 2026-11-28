import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'modelo.dart';

/// Dónde se guarda la partida. En el móvil, un fichero de la app; en el
/// navegador (solo para probar), el almacén del navegador.
abstract class Almacen {
  Future<String?> leer();
  Future<void> guardar(String texto);

  static Almacen delAparato() => kIsWeb ? AlmacenPrefs() : AlmacenFichero();
}

class AlmacenPrefs implements Almacen {
  static const _clave = 'partida_v1';

  @override
  Future<String?> leer() async =>
      (await SharedPreferences.getInstance()).getString(_clave);

  @override
  Future<void> guardar(String texto) async =>
      (await SharedPreferences.getInstance()).setString(_clave, texto);
}

class AlmacenFichero implements Almacen {
  Future<File> _fichero() async =>
      File('${(await getApplicationDocumentsDirectory()).path}/partida.json');

  @override
  Future<String?> leer() async {
    final f = await _fichero();
    return await f.exists() ? f.readAsString() : null;
  }

  /// Se escribe aparte y se cambia el nombre al final: si el móvil se apaga
  /// a medias, queda la partida anterior entera y no medio fichero.
  @override
  Future<void> guardar(String texto) async {
    final f = await _fichero();
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(texto, flush: true);
    await tmp.rename(f.path);
  }
}

/// Para los tests: en memoria.
class AlmacenMemoria implements Almacen {
  AlmacenMemoria([this.texto]);

  String? texto;

  @override
  Future<String?> leer() async => texto;

  @override
  Future<void> guardar(String t) async => texto = t;
}

/// Toda la partida en memoria. Las pantallas leen de aquí y cada cambio se
/// guarda solo en el móvil.
class Partida extends ChangeNotifier {
  Partida(this._almacen);

  final Almacen _almacen;

  final List<Personaje> personajes = [];
  final List<Objeto> objetos = [];
  final List<Movimiento> dinero = [];

  /// Las pestañas de la hoja que esta app aún no maneja (notas, conjuros,
  /// ranuras, ficha…): se guardan tal cual para no perderlas.
  final Map<String, List<dynamic>> otras = {};

  String? _actualId;
  Timer? _pendiente;

  static Future<Partida> cargar(Almacen almacen) async {
    final p = Partida(almacen);
    try {
      final texto = await almacen.leer();
      if (texto != null && texto.isNotEmpty) {
        p._leer(jsonDecode(texto) as Map<String, dynamic>);
      }
    } catch (_) {
      // Un fichero estropeado no puede impedir abrir la app.
    }
    return p;
  }

  bool get vacia => personajes.isEmpty && objetos.isEmpty && dinero.isEmpty;

  // --- Leer y guardar -------------------------------------------------------

  static List<Map<String, dynamic>> _filas(Object? v) => [
    if (v is List)
      for (final f in v)
        if (f is Map) f.cast<String, dynamic>(),
  ];

  void _leer(Map<String, dynamic> json) {
    personajes
      ..clear()
      ..addAll(
        _filas(json['PERSONAJES'])
            .map(Personaje.deFila)
            .where((p) => p.nombre.isNotEmpty),
      );
    objetos
      ..clear()
      ..addAll(
        _filas(json['OBJETOS'])
            .map(Objeto.deFila)
            .where((o) => o.nombre.isNotEmpty),
      );
    dinero
      ..clear()
      ..addAll(_filas(json['DINERO']).map(Movimiento.deFila));
    otras.clear();
    for (final e in json.entries) {
      if (e.value is List &&
          !const ['PERSONAJES', 'OBJETOS', 'DINERO'].contains(e.key)) {
        otras[e.key] = e.value as List;
      }
    }
    final actual = json['actual'];
    _actualId = actual is String ? actual : null;
  }

  Map<String, dynamic> aJson() => {
    'version': 1,
    'actual': _actualId,
    'PERSONAJES': [for (final p in personajes) p.aFila()],
    'OBJETOS': [for (final o in objetos) o.aFila()],
    'DINERO': [for (final d in dinero) d.aFila()],
    ...otras,
  };

  /// Sustituye la partida por la que viene en [json] (el formato de la hoja
  /// de Google: una lista de filas por pestaña).
  void importar(Map<String, dynamic> json) {
    _leer(json);
    _cambio();
  }

  /// Avisa a las pantallas y guarda enseguida. Varios cambios seguidos (el
  /// botón +1 pulsado muchas veces) se guardan de una vez.
  void _cambio() {
    notifyListeners();
    _pendiente?.cancel();
    _pendiente = Timer(const Duration(milliseconds: 300), guardarYa);
  }

  Future<void> guardarYa() async {
    _pendiente?.cancel();
    _pendiente = null;
    try {
      await _almacen.guardar(jsonEncode(aJson()));
    } catch (_) {
      // Sin sitio o sin permiso: la partida sigue en memoria.
    }
  }

  // --- Personajes -----------------------------------------------------------

  /// Los que salen en el selector: activos, sin la fila técnica del grupo,
  /// y con el baúl al final.
  List<Personaje> get seleccionables {
    final l = personajes.where((p) => p.activo && p.tipo != 'grupo').toList();
    final orden = [...l.where((p) => !p.esBaul), ...l.where((p) => p.esBaul)];
    return orden;
  }

  /// El personaje que se está mirando. Siempre alguien que exista, si hay.
  Personaje? get actual {
    final l = seleccionables;
    if (l.isEmpty) return null;
    return l.where((p) => p.id == _actualId).firstOrNull ?? l.first;
  }

  void elegir(Personaje p) {
    _actualId = p.id;
    _cambio();
  }

  Personaje? porNombre(String nombre) =>
      personajes.where((p) => norm(p.nombre) == norm(nombre)).firstOrNull;

  /// Crea o cambia un personaje. Devuelve el error, o null si fue bien.
  /// Renombrar arrastra el nombre nuevo a todas sus filas.
  String? guardarPersonaje(
    Personaje? p, {
    required String nombre,
    required String tipo,
    String jugador = '',
    String notas = '',
    bool activo = true,
  }) {
    nombre = nombre.trim();
    if (nombre.isEmpty) return 'Ponle un nombre.';
    final otro = porNombre(nombre);
    if (otro != null && otro != p) return 'Ya hay alguien que se llama así.';
    if (p == null) {
      final nuevo = Personaje(
        nombre: nombre,
        tipo: tipo,
        jugador: jugador.trim(),
        notas: notas.trim(),
        activo: activo,
      );
      personajes.add(nuevo);
      _actualId = nuevo.id;
    } else {
      if (p.nombre != nombre) _renombrar(p.nombre, nombre);
      p
        ..nombre = nombre
        ..tipo = tipo
        ..jugador = jugador.trim()
        ..notas = notas.trim()
        ..activo = activo;
    }
    _cambio();
    return null;
  }

  void _renombrar(String viejo, String nuevo) {
    final v = norm(viejo);
    for (final o in objetos) {
      if (norm(o.personaje) == v) o.personaje = nuevo;
    }
    for (final d in dinero) {
      if (norm(d.personaje) == v) d.personaje = nuevo;
    }
    for (final filas in otras.values) {
      for (final f in filas) {
        if (f is Map && norm('${f['Personaje'] ?? ''}') == v) {
          f['Personaje'] = nuevo;
        }
      }
    }
  }

  /// ¿Tiene algo apuntado? Entonces no se borra: se archiva.
  bool tieneFilas(Personaje p) {
    final n = norm(p.nombre);
    return objetos.any((o) => norm(o.personaje) == n) ||
        dinero.any((d) => norm(d.personaje) == n) ||
        otras.values.any(
          (filas) => filas.any(
            (f) => f is Map && norm('${f['Personaje'] ?? ''}') == n,
          ),
        );
  }

  /// Borra un personaje sin nada apuntado. Devuelve si lo borró.
  bool borrarPersonaje(Personaje p) {
    if (tieneFilas(p)) return false;
    personajes.remove(p);
    _cambio();
    return true;
  }

  /// Un dato de la ficha de [nombre] (por ahora solo se lee: la ficha llega
  /// al importar la hoja). Vacío si no lo tiene. Tal cual está escrito: la
  /// ficha no calcula nada.
  String dato(String nombre, String campo) {
    final n = norm(nombre);
    for (final f in otras['FICHA'] ?? const []) {
      if (f is Map &&
          norm('${f['Personaje'] ?? ''}') == n &&
          '${f['Campo'] ?? ''}'.trim() == campo) {
        return '${f['Valor'] ?? ''}'.trim().replaceAll(RegExp(r'\.0$'), '');
      }
    }
    return '';
  }

  // --- Objetos --------------------------------------------------------------

  List<Objeto> objetosDe(String nombre) {
    final n = norm(nombre);
    return objetos.where((o) => norm(o.personaje) == n).toList();
  }

  /// Los objetos de [nombre] que pasan el buscador y el filtro de tipo. La
  /// pestaña se mira aparte, para poder contar cuántos hay en cada una.
  List<Objeto> filtrados(String nombre, {String texto = '', String? tipo}) {
    final q = paraBuscar(texto);
    return objetosDe(nombre).where((o) {
      if (tipo != null && o.tipo != tipo) return false;
      if (q.isEmpty) return true;
      return paraBuscar(
        [o.nombre, o.descripcion, o.bonus, o.etiquetas].join(' '),
      ).contains(q);
    }).toList();
  }

  /// Cuántos objetos tiene vinculados ahora mismo. La app solo cuenta: no
  /// hay tope ni aviso (hay clases y objetos que cambian el límite).
  int vinculadosDe(String nombre) =>
      objetosDe(nombre).where((o) => o.activo && o.vinculado).length;

  void anadirObjeto(Objeto o) {
    objetos.add(o);
    _cambio();
  }

  /// Avisa de que [o] ha cambiado (la pantalla lo modifica y llama aquí).
  void objetoCambiado(Objeto o) {
    // Vincular equipa; lo que no se lleva puesto no puede estar vinculado.
    if (!o.requiereVinculo) o.vinculado = false;
    if (o.vinculado) o.equipado = true;
    if (o.cantidad < 1) o.cantidad = 1;
    _cambio();
  }

  void equipar(Objeto o, bool puesto) {
    o.equipado = puesto;
    // Desequipar suelta el vínculo.
    if (!puesto) o.vinculado = false;
    _cambio();
  }

  void vincular(Objeto o, bool hecho) {
    if (!o.requiereVinculo) return;
    o.vinculado = hecho;
    // Vincular equipa: no se está sintonizado con lo que va en el saco.
    if (hecho) o.equipado = true;
    _cambio();
  }

  void cambiarCantidad(Objeto o, int diferencia) {
    o.cantidad = (o.cantidad + diferencia).clamp(1, 999999);
    _cambio();
  }

  /// `usado`, `perdido`, `vendido`… o `activo` para recuperarlo.
  void ponerEstado(Objeto o, String estado) {
    o.estado = estado;
    _cambio();
  }

  void borrarObjeto(Objeto o) {
    objetos.remove(o);
    _cambio();
  }

  /// Pasa [cuantos] de [o] a [destino]. Si son todos, el objeto cambia de
  /// dueño; si no, al origen le queda el resto y al destino le aparece una
  /// fila nueva. Lo que cambia de manos se desequipa y pierde el vínculo.
  void mover(Objeto o, String destino, int cuantos) {
    final n = cuantos.clamp(1, o.cantidad);
    if (n >= o.cantidad) {
      o
        ..personaje = destino
        ..equipado = false
        ..vinculado = false;
    } else {
      o.cantidad -= n;
      objetos.add(o.copia(personaje: destino, cantidad: n));
    }
    _cambio();
  }

  /// Vende [cuantos] de [o] por [cobre] en total: apunta el cobro en su
  /// bolsa y lo marca como vendido (o le baja la cantidad, si es una parte).
  void vender(Objeto o, int cuantos, int cobre) {
    final n = cuantos.clamp(1, o.cantidad);
    if (cobre != 0) {
      dinero.add(
        Movimiento(
          personaje: o.personaje,
          concepto: 'Venta: ${o.nombre}${n > 1 ? ' ×$n' : ''}',
          cobre: cobre.abs(),
        ),
      );
    }
    if (n >= o.cantidad) {
      o.estado = 'vendido';
    } else {
      o.cantidad -= n;
    }
    _cambio();
  }

  /// Apunta el objeto y descuenta lo pagado de la bolsa, en un solo paso.
  void comprar(Objeto o, int cobre) {
    objetos.add(o);
    if (cobre != 0) {
      dinero.add(
        Movimiento(
          personaje: o.personaje,
          concepto: 'Compra: ${o.nombre}${o.cantidad > 1 ? ' ×${o.cantidad}' : ''}',
          cobre: -cobre.abs(),
        ),
      );
    }
    _cambio();
  }

  // --- Dinero ---------------------------------------------------------------

  /// Los movimientos de [nombre], el más nuevo primero.
  List<Movimiento> movimientosDe(String nombre) {
    final n = norm(nombre);
    final l = [
      for (var i = 0; i < dinero.length; i++)
        if (norm(dinero[i].personaje) == n) (i, dinero[i]),
    ];
    // Por fecha, y a igual fecha el apuntado más tarde va antes.
    l.sort((a, b) {
      final f = b.$2.fecha.compareTo(a.$2.fecha);
      return f != 0 ? f : b.$1.compareTo(a.$1);
    });
    return [for (final (_, d) in l) d];
  }

  /// Lo que tiene, en cobre: la suma de sus movimientos.
  int saldoDe(String nombre) {
    final n = norm(nombre);
    return dinero
        .where((d) => norm(d.personaje) == n)
        .fold(0, (suma, d) => suma + d.cobre);
  }

  void anadirMovimiento(Movimiento m) {
    dinero.add(m);
    _cambio();
  }

  void borrarMovimiento(Movimiento m) {
    dinero.remove(m);
    _cambio();
  }

  @override
  void dispose() {
    _pendiente?.cancel();
    super.dispose();
  }
}

/// Unos datos de ejemplo para ver la app con algo dentro.
Map<String, dynamic> partidaDeEjemplo() => {
  'PERSONAJES': [
    {'Nombre': 'Mamacita', 'Tipo': 'personaje', 'Jugador': 'Ana'},
    {'Nombre': 'Irles', 'Tipo': 'personaje', 'Jugador': 'Irles'},
    {'Nombre': 'Baúl', 'Tipo': 'baul'},
  ],
  'OBJETOS': [
    {
      'Personaje': 'Mamacita',
      'Fecha': '2023-07-23',
      'Objeto': 'Estoque',
      'Tipo': 'arma',
      'Equipado': true,
      'Bonus': '+5 1d8+3',
      'Descripcion': 'Su arma de siempre. Empuñadura con un rubí falso.',
    },
    {
      'Personaje': 'Mamacita',
      'Fecha': '2023-07-23',
      'Objeto': 'Daga',
      'Cantidad': 2,
      'Tipo': 'arma',
      'Bonus': '+5 1d4+3',
    },
    {
      'Personaje': 'Mamacita',
      'Fecha': '2023-07-23',
      'Objeto': 'Armadura de cuero tachonado',
      'Tipo': 'armadura',
      'Equipado': true,
      'Bonus': '12+3',
    },
    {
      'Personaje': 'Mamacita',
      'Fecha': '2023-07-23',
      'Objeto': 'Amuleto',
      'Tipo': 'magico',
      'Equipado': true,
      'Descripcion':
          'Baja el tono de la voz al hablar. Se lo quitamos al falso obispo '
          'de la capilla del castillo; no sabemos si tiene más usos.',
      'RequiereVinculo': true,
      'Vinculado': true,
    },
    {
      'Personaje': 'Mamacita',
      'Fecha': '2023-07-23',
      'Objeto': 'Antorchas',
      'Cantidad': 10,
      'Tipo': 'consumible',
    },
    {
      'Personaje': 'Mamacita',
      'Fecha': '2023-07-23',
      'Objeto': 'Virotes para ballesta',
      'Cantidad': 18,
      'Tipo': 'municion',
    },
    {
      'Personaje': 'Mamacita',
      'Fecha': '2023-07-23',
      'Objeto': 'Pergamino de nivel 4',
      'Tipo': 'magico',
      'Descripcion': 'Sin identificar todavía.',
      'Etiquetas': 'sin identificar',
      'RequiereVinculo': true,
    },
    {
      'Personaje': 'Mamacita',
      'Fecha': '2023-07-23',
      'Objeto': 'Vial del lomo de la rana',
      'Estado': 'usado',
      'Tipo': 'consumible',
      'Descripcion': 'Nos lo bebimos en la pelea del puente.',
    },
    {
      'Personaje': 'Irles',
      'Fecha': '2023-07-23',
      'Objeto': 'Saco de componentes',
      'Tipo': 'herramienta',
      'Equipado': true,
    },
    {
      'Personaje': 'Baúl',
      'Fecha': '2023-07-23',
      'Objeto': 'Gemas malditas',
      'Cantidad': 8,
      'Tipo': 'tesoro',
      'Descripcion': 'Gemas rojas malditas. NO tocarlas sin guantes.',
      'Etiquetas': 'peligro',
    },
  ],
  'DINERO': [
    {
      'Personaje': 'Mamacita',
      'Fecha': '2023-05-21',
      'Concepto': 'Recompensa de la misión del Pollo Loco',
      'Oro': 120,
    },
    {
      'Personaje': 'Mamacita',
      'Fecha': '2023-07-23',
      'Concepto': 'Compra: herramientas de ladrón',
      'Oro': -25,
    },
    {
      'Personaje': 'Mamacita',
      'Fecha': '2023-07-23',
      'Concepto': 'Monedas por cantar la historia',
      'Plata': 6,
    },
    {
      'Personaje': 'Baúl',
      'Fecha': '2023-07-23',
      'Concepto': 'Recompensa: limpiar el castillo',
      'Oro': 250,
    },
  ],
};
