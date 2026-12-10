import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ejemplo.dart';
import 'ficha_pdf.dart';
import 'modelo.dart';

/// Dónde se guarda la partida. En el móvil, un fichero de la app; en el
/// navegador (solo para probar), el almacén del navegador.
abstract class Almacen {
  Future<String?> leer();
  Future<void> guardar(String texto);

  /// [nombre] distingue la partida (`partida`) de la biblioteca de conjuros
  /// (`biblioteca`), que va en su propio fichero.
  static Almacen delAparato([String nombre = 'partida']) =>
      kIsWeb ? AlmacenPrefs('${nombre}_v1') : AlmacenFichero(nombre);
}

class AlmacenPrefs implements Almacen {
  AlmacenPrefs([this._clave = 'partida_v1']);

  final String _clave;

  @override
  Future<String?> leer() async =>
      (await SharedPreferences.getInstance()).getString(_clave);

  @override
  Future<void> guardar(String texto) async =>
      (await SharedPreferences.getInstance()).setString(_clave, texto);
}

class AlmacenFichero implements Almacen {
  AlmacenFichero([this._nombre = 'partida']);

  final String _nombre;

  Future<File> _fichero() async =>
      File('${(await getApplicationDocumentsDirectory()).path}/$_nombre.json');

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
  Partida(this._almacen, [this._almacenBiblioteca]);

  final Almacen _almacen;

  /// Dónde se guarda la biblioteca de conjuros (si hay dónde).
  final Almacen? _almacenBiblioteca;

  /// La biblioteca de conjuros: fichas sin dueño, para dárselas a quien
  /// las aprenda. **No va dentro de la app** (parte no es de uso libre):
  /// llega al importar el Excel de la hoja, de su pestaña `CATALOGO`, y se
  /// queda en el móvil en un fichero aparte.
  final List<Conjuro> biblioteca = [];

  final List<Personaje> personajes = [];
  final List<Objeto> objetos = [];
  final List<Movimiento> dinero = [];
  final List<Conjuro> conjuros = [];
  final List<Ranura> ranuras = [];
  final List<Nota> notas = [];
  final List<DatoFicha> ficha = [];

  /// Las pestañas de la hoja que esta app no maneja (las fotos…): se
  /// guardan tal cual para no perderlas.
  final Map<String, List<dynamic>> otras = {};

  /// Las pestañas con clase propia. La biblioteca de conjuros (`CATALOGO`)
  /// tampoco va en `otras`: pesa mucho y vive en su propio fichero.
  static const _conClase = [
    'PERSONAJES',
    'OBJETOS',
    'DINERO',
    'CONJUROS',
    'RANURAS',
    'NOTAS',
    'FICHA',
    'CATALOGO',
  ];

  String? _actualId;
  Timer? _pendiente;

  static Future<Partida> cargar(Almacen almacen, {Almacen? biblioteca}) async {
    final p = Partida(almacen, biblioteca);
    try {
      final texto = await almacen.leer();
      if (texto != null && texto.isNotEmpty) {
        p._leer(jsonDecode(texto) as Map<String, dynamic>);
      }
    } catch (_) {
      // Un fichero estropeado no puede impedir abrir la app.
    }
    try {
      final texto = await biblioteca?.leer();
      if (texto != null && texto.isNotEmpty) {
        p._leerBiblioteca(jsonDecode(texto));
      }
    } catch (_) {
      // Sin biblioteca: se puede seguir apuntando conjuros a mano.
    }
    return p;
  }

  void _leerBiblioteca(Object? filas) {
    biblioteca
      ..clear()
      ..addAll(
        _filas(filas).map(Conjuro.deFila).where((c) => c.nombre.isNotEmpty),
      );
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
    conjuros
      ..clear()
      ..addAll(
        _filas(json['CONJUROS'])
            .map(Conjuro.deFila)
            .where((c) => c.nombre.isNotEmpty),
      );
    ranuras
      ..clear()
      ..addAll(_filas(json['RANURAS']).map(Ranura.deFila));
    notas
      ..clear()
      ..addAll(_filas(json['NOTAS']).map(Nota.deFila));
    ficha
      ..clear()
      ..addAll(
        _filas(json['FICHA'])
            .map(DatoFicha.deFila)
            .where((f) => f.campo.isNotEmpty),
      );
    otras.clear();
    _fotos.clear();
    for (final e in json.entries) {
      // Las listas de fuera pueden no dejarse cambiar: se copian.
      if (e.value is List && !_conClase.contains(e.key)) {
        otras[e.key] = [...e.value as List];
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
    'CONJUROS': [for (final c in conjuros) c.aFila()],
    'RANURAS': [for (final r in ranuras) r.aFila()],
    'NOTAS': [for (final n in notas) n.aFila()],
    'FICHA': [for (final f in ficha) f.aFila()],
    ...otras,
  };

  /// Sustituye la partida por la que viene en [json] (el formato de la hoja
  /// de Google: una lista de filas por pestaña).
  /// Si trae la pestaña `CATALOGO` con algo, también cambia la biblioteca;
  /// si no la trae (una copia de la app), la biblioteca se queda como está.
  void importar(Map<String, dynamic> json) {
    _leer(json);
    final catalogo = json['CATALOGO'];
    if (catalogo is List && catalogo.isNotEmpty) {
      _leerBiblioteca(catalogo);
      _guardarBiblioteca();
    }
    _cambio();
  }

  /// Cambia SOLO la biblioteca por la que trae [json] en `CATALOGO`; la
  /// partida no se toca. Devuelve cuántos conjuros ha traído (0 = no traía
  /// y se queda la que hubiera).
  int importarBiblioteca(Map<String, dynamic> json) {
    final catalogo = json['CATALOGO'];
    if (catalogo is! List || catalogo.isEmpty) return 0;
    _leerBiblioteca(catalogo);
    _guardarBiblioteca();
    notifyListeners();
    return biblioteca.length;
  }

  Future<void> _guardarBiblioteca() async {
    try {
      await _almacenBiblioteca?.guardar(
        jsonEncode([for (final c in biblioteca) c.aFilaDeCatalogo()]),
      );
    } catch (_) {
      // Sin sitio: la biblioteca sigue en memoria hasta cerrar la app.
    }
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
    for (final c in conjuros) {
      if (norm(c.personaje) == v) c.personaje = nuevo;
    }
    for (final r in ranuras) {
      if (norm(r.personaje) == v) r.personaje = nuevo;
    }
    for (final n in notas) {
      if (norm(n.personaje) == v) n.personaje = nuevo;
    }
    for (final f in ficha) {
      if (norm(f.personaje) == v) f.personaje = nuevo;
    }
    _fotos.clear();
    for (final filas in otras.values) {
      for (final f in filas) {
        if (f is Map && norm('${f['Personaje'] ?? ''}') == v) {
          f['Personaje'] = nuevo;
        }
      }
    }
  }

  /// ¿Tiene algo apuntado? Entonces no se borra: se archiva. Los espacios
  /// de conjuro no cuentan: son configuración suya y se borran con él.
  bool tieneFilas(Personaje p) {
    final n = norm(p.nombre);
    return objetos.any((o) => norm(o.personaje) == n) ||
        dinero.any((d) => norm(d.personaje) == n) ||
        conjuros.any((c) => norm(c.personaje) == n) ||
        notas.any((x) => norm(x.personaje) == n) ||
        ficha.any((f) => norm(f.personaje) == n) ||
        otras.entries.any(
          (e) =>
              e.key != 'FOTOS' &&
              e.value.any(
                (f) => f is Map && norm('${f['Personaje'] ?? ''}') == n,
              ),
        );
  }

  /// Borra un personaje sin nada apuntado. Devuelve si lo borró.
  bool borrarPersonaje(Personaje p) {
    if (tieneFilas(p)) return false;
    final n = norm(p.nombre);
    ranuras.removeWhere((r) => norm(r.personaje) == n);
    _filasDeFoto(p.nombre, quitar: true);
    personajes.remove(p);
    _cambio();
    return true;
  }

  // --- Retratos -------------------------------------------------------------

  // Van en la pestaña FOTOS, una fila por personaje con la imagen en
  // base64 (ya reducida: ver `reducirFoto`). Entran en la copia.
  final _fotos = <String, Uint8List?>{};

  List<dynamic> _filasDeFoto(String nombre, {bool quitar = false}) {
    final n = norm(nombre);
    bool suya(dynamic f) => f is Map && norm('${f['Personaje'] ?? ''}') == n;
    final filas = otras['FOTOS'] ?? const [];
    if (quitar) {
      otras['FOTOS']?.removeWhere(suya);
      _fotos.remove(n);
    }
    return filas.where(suya).toList();
  }

  /// El retrato de [nombre], o null si no tiene.
  Uint8List? fotoDe(String nombre) => _fotos.putIfAbsent(norm(nombre), () {
    try {
      final fila = _filasDeFoto(nombre).firstOrNull;
      final texto = fila is Map ? '${fila['Foto'] ?? ''}' : '';
      if (texto.isEmpty) return null;
      return base64Decode(texto.substring(texto.indexOf(',') + 1));
    } catch (_) {
      return null;
    }
  });

  /// Pone el retrato de [nombre] (una imagen PNG o JPG), o lo quita con null.
  void ponerFoto(String nombre, Uint8List? imagen) {
    _filasDeFoto(nombre, quitar: true);
    if (imagen != null) {
      (otras['FOTOS'] ??= []).add({
        'Personaje': nombre,
        'Foto': 'data:image/png;base64,${base64Encode(imagen)}',
      });
    }
    _cambio();
  }

  // --- Ficha ----------------------------------------------------------------

  /// Los datos de la ficha de [nombre], en su orden.
  List<DatoFicha> fichaDe(String nombre) {
    final n = norm(nombre);
    final l = ficha.where((f) => norm(f.personaje) == n).toList();
    // Estable: a igual orden, como estén apuntados.
    final sitio = {for (var i = 0; i < l.length; i++) l[i]: i};
    l.sort((a, b) {
      final o = a.orden.compareTo(b.orden);
      return o != 0 ? o : sitio[a]!.compareTo(sitio[b]!);
    });
    return l;
  }

  /// La línea [campo] de la ficha de [nombre] (en [bloque], si se dice).
  DatoFicha? lineaFicha(String nombre, String campo, {String? bloque}) {
    final n = norm(nombre);
    final c = norm(campo);
    final b = bloque == null ? null : norm(bloque);
    return ficha
        .where(
          (f) =>
              norm(f.personaje) == n &&
              norm(f.campo) == c &&
              (b == null || norm(f.bloque) == b),
        )
        .firstOrNull;
  }

  /// Un dato de la ficha de [nombre]. Vacío si no lo tiene. Tal cual está
  /// escrito: la ficha no calcula nada.
  String dato(String nombre, String campo) =>
      lineaFicha(nombre, campo)?.valor ?? '';

  /// Escribe un dato de la ficha: cambia la línea si existe y, si no, la
  /// crea. Lo que se escribe aquí queda marcado «a mano», que es lo que
  /// sobrevive a volver a importar el PDF.
  void ponerDato(
    String nombre,
    String bloque,
    String campo,
    String valor, {
    DatoFicha? linea,
  }) {
    final f = linea ?? lineaFicha(nombre, campo, bloque: bloque);
    if (f == null) {
      ficha.add(
        DatoFicha(
          personaje: nombre,
          bloque: bloque,
          campo: campo.trim(),
          valor: valor.trim(),
        ),
      );
    } else {
      f
        ..bloque = bloque
        ..campo = campo.trim()
        ..valor = valor.trim()
        ..origen = 'mano';
    }
    _cambio();
  }

  void borrarDato(DatoFicha f) {
    ficha.remove(f);
    _cambio();
  }

  /// Sustituye la ficha IMPORTADA de [nombre] por la que trae el PDF (lo
  /// mismo que `apiGuardarFichaCompleta` en la web). Sustituir y no mezclar
  /// es a propósito: tras subir de nivel quieres la ficha nueva.
  ///
  /// Lo escrito a mano se respeta: no se borra y además GANA a la línea del
  /// PDF de la misma característica (mismo bloque y campo), aunque se coloca
  /// donde diga el PDF. La hoja de papel lleva anotaciones que no están en
  /// las casillas («+1 capa»), y no se pueden perder en cada importación.
  /// Devuelve cuántas líneas del PDF han entrado.
  int importarFichaPdf(String nombre, List<LineaPdf> lineas) {
    final n = norm(nombre);
    ficha.removeWhere((f) => norm(f.personaje) == n && !f.aMano);
    final mias = {
      for (final f in ficha.where((f) => norm(f.personaje) == n))
        '${norm(f.bloque)}|${norm(f.campo)}': f,
    };
    var cuantas = 0;
    for (final l in lineas) {
      if (l.campo.trim().isEmpty || l.valor.trim().isEmpty) continue;
      final mia = mias['${norm(l.bloque)}|${norm(l.campo)}'];
      if (mia != null) {
        mia.orden = l.orden;
        continue;
      }
      ficha.add(
        DatoFicha(
          personaje: nombre,
          bloque: l.bloque,
          campo: l.campo.trim(),
          valor: l.valor.trim(),
          orden: l.orden,
          origen: 'pdf',
        ),
      );
      cuantas++;
    }
    _cambio();
    return cuantas;
  }

  /// Pone los espacios de conjuro que trae el PDF, todos libres, en lugar de
  /// los que tuviera [nombre].
  void sustituirRanuras(String nombre, Map<int, int> totales) {
    final n = norm(nombre);
    ranuras.removeWhere((r) => norm(r.personaje) == n);
    for (final e in totales.entries) {
      ranuras.add(
        Ranura(personaje: nombre, nivel: e.key, total: e.value.clamp(0, 9)),
      );
    }
    _cambio();
  }

  /// Añade de una vez varios conjuros (los que trae el PDF).
  void anadirConjuros(Iterable<Conjuro> lista) {
    conjuros.addAll(lista);
    _cambio();
  }

  /// El número con el que empieza un texto de la ficha («63», «+3», «2 de
  /// 3»); 0 si no empieza por un número. Solo para los contadores (puntos
  /// de golpe, inspiración, salvaciones contra muerte).
  static int numeroDe(String valor) {
    final m = RegExp(r'^\s*([+\-−]?\d+)').firstMatch(valor);
    if (m == null) return 0;
    return int.tryParse(m.group(1)!.replaceAll('−', '-').replaceAll('+', '')) ??
        0;
  }

  /// Lo que marca un contador de combate de [nombre].
  int contador(String nombre, String campo) =>
      numeroDe(lineaFicha(nombre, campo, bloque: 'Combate')?.valor ?? '');

  /// Pone un contador de combate (nunca por debajo de cero). Si la línea
  /// aún no existe, se crea: la hoja no trae la inspiración ni los puntos
  /// de golpe actuales.
  void ponerContador(String nombre, String campo, int valor) => ponerDato(
    nombre,
    'Combate',
    campo,
    '${valor < 0 ? 0 : valor}',
    linea: lineaFicha(nombre, campo, bloque: 'Combate'),
  );

  /// Suma o resta a un contador de combate. Los puntos de golpe actuales,
  /// si aún no se han apuntado nunca, parten de los máximos.
  void sumarContador(String nombre, String campo, int cuanto) {
    final f = lineaFicha(nombre, campo, bloque: 'Combate');
    var base = numeroDe(f?.valor ?? '');
    if (campo == pgActuales && (f == null || f.valor.isEmpty)) {
      base = contador(nombre, pgMaximos);
    }
    ponerContador(nombre, campo, base + cuanto);
  }

  // --- Conjuros y espacios de conjuro ---------------------------------------

  List<Conjuro> conjurosDe(String nombre) {
    final n = norm(nombre);
    return conjuros.where((c) => norm(c.personaje) == n).toList();
  }

  bool tieneConjuro(String nombre, String conjuro) =>
      conjurosDe(nombre).any((c) => norm(c.nombre) == norm(conjuro));

  void anadirConjuro(Conjuro c) {
    conjuros.add(c);
    _cambio();
  }

  /// Avisa de que un conjuro ha cambiado (la pantalla lo modifica y llama).
  void conjuroCambiado() => _cambio();

  void borrarConjuro(Conjuro c) {
    conjuros.remove(c);
    _cambio();
  }

  /// Le da a [nombre] un conjuro de la biblioteca: copia la ficha entera.
  /// Devuelve false si ya lo tenía.
  /// Cambia cada conjuro por su versión oficial (nombre, ficha y texto), y
  /// se queda con lo suyo: si lo tiene preparado y sus etiquetas.
  void enlazarConjuros(List<(Conjuro, Conjuro)> pares) {
    for (final (c, o) in pares) {
      c
        ..nombre = o.nombre
        ..nivel = o.nivel
        ..escuela = o.escuela
        ..tiempo = o.tiempo
        ..alcance = o.alcance
        ..componentes = o.componentes
        ..duracion = o.duracion
        ..concentracion = o.concentracion
        ..ritual = o.ritual
        ..descripcion = o.descripcion
        ..nombreEN = o.nombreEN.isNotEmpty ? o.nombreEN : c.nombreEN
        ..ataqueSalvar = o.ataqueSalvar
        ..tipoDano = o.tipoDano
        ..dado = o.dado
        ..area = o.area
        ..materialNota = o.materialNota
        ..clases = o.clases
        ..fuente = o.fuente.isNotEmpty ? o.fuente : 'SRD 5.1';
    }
    if (pares.isNotEmpty) _cambio();
  }

  bool darConjuro(String nombre, Conjuro deBiblioteca) {
    if (tieneConjuro(nombre, deBiblioteca.nombre)) return false;
    conjuros.add(deBiblioteca.copiaPara(nombre));
    _cambio();
    return true;
  }

  /// Los espacios de conjuro de [nombre] que tiene de verdad, por nivel.
  List<Ranura> ranurasDe(String nombre) {
    final n = norm(nombre);
    return ranuras.where((r) => norm(r.personaje) == n && r.total > 0).toList()
      ..sort((a, b) => a.nivel.compareTo(b.nivel));
  }

  /// Pone cuántos espacios de [nivel] tiene. Si le quedan menos de los que
  /// llevaba gastados, lo gastado se recorta.
  void ponerRanuras(String nombre, int nivel, int total) {
    final n = norm(nombre);
    final r = ranuras
        .where((x) => norm(x.personaje) == n && x.nivel == nivel)
        .firstOrNull;
    final t = total.clamp(0, 9);
    if (r == null) {
      if (t > 0) ranuras.add(Ranura(personaje: nombre, nivel: nivel, total: t));
    } else {
      r
        ..total = t
        ..usadas = r.usadas.clamp(0, t);
    }
    _cambio();
  }

  /// Gasta (+1) o recupera (−1) un espacio de un nivel.
  void gastarRanura(Ranura r, int cuantas) {
    r.usadas = (r.usadas + cuantas).clamp(0, r.total);
    _cambio();
  }

  /// Lanza un conjuro: gasta el primer espacio libre de nivel igual o mayor
  /// (se puede lanzar con uno más alto). Devuelve el nivel del espacio
  /// gastado, 0 si es un truco (no gasta) o null si no le queda ninguno.
  int? lanzar(Conjuro c) {
    if (c.nivel == 0) return 0;
    final libre = ranurasDe(c.personaje)
        .where((r) => r.nivel >= c.nivel && r.libres > 0)
        .firstOrNull;
    if (libre == null) return null;
    libre.usadas++;
    _cambio();
    return libre.nivel;
  }

  /// Descanso largo: recupera todos los espacios.
  void descansoLargo(String nombre) {
    for (final r in ranurasDe(nombre)) {
      r.usadas = 0;
    }
    _cambio();
  }

  // --- Invocaciones ----------------------------------------------------------

  /// Las criaturas que tiene invocadas [nombre] (pestaña INVOCACIONES:
  /// ID, Personaje, Criatura, Conjuro, PG, PGMax).
  List<Map<String, dynamic>> invocacionesDe(String nombre) => [
    for (final f in otras['INVOCACIONES'] ?? const [])
      if (f is Map<String, dynamic> &&
          norm('${f['Personaje'] ?? ''}') == norm(nombre))
        f,
  ];

  void invocar(String nombre, String criatura, String conjuro, int pg) {
    (otras['INVOCACIONES'] ??= []).add({
      'ID': uid(),
      'Personaje': nombre,
      'Criatura': criatura,
      'Conjuro': conjuro,
      'PG': pg,
      'PGMax': pg,
    });
    _cambio();
  }

  /// Daño (negativo) o cura (positivo) a una invocación, entre 0 y su máximo.
  void pgDeInvocacion(Map<String, dynamic> f, int cuanto) {
    final max = int.tryParse('${f['PGMax']}') ?? 0;
    final ahora = int.tryParse('${f['PG']}') ?? 0;
    f['PG'] = (ahora + cuanto).clamp(0, max < 1 ? 9999 : max);
    _cambio();
  }

  void despedir(Map<String, dynamic> f) {
    otras['INVOCACIONES']?.remove(f);
    _cambio();
  }

  // --- Notas ----------------------------------------------------------------

  /// El nombre de la fila técnica de la que cuelgan las notas de campaña.
  static const grupo = 'GRUPO';

  /// Las notas de [nombre]: las fijadas arriba y luego de la más nueva a la
  /// más vieja.
  List<Nota> notasDe(String nombre, {String texto = ''}) {
    final n = norm(nombre);
    final q = paraBuscar(texto);
    final l = [
      for (var i = 0; i < notas.length; i++)
        if (norm(notas[i].personaje) == n &&
            (q.isEmpty ||
                paraBuscar(
                  [
                    notas[i].titulo,
                    notas[i].texto,
                    notas[i].etiquetas,
                  ].join(' '),
                ).contains(q)))
          (i, notas[i]),
    ];
    l.sort((a, b) {
      if (a.$2.fijada != b.$2.fijada) return a.$2.fijada ? -1 : 1;
      final f = b.$2.fecha.compareTo(a.$2.fecha);
      return f != 0 ? f : b.$1.compareTo(a.$1);
    });
    return [for (final (_, nota) in l) nota];
  }

  /// Guarda una nota nueva. Si es del grupo y aún no existe su fila
  /// técnica, la crea (no sale en el selector de personajes).
  void anadirNota(Nota nota) {
    if (norm(nota.personaje) == norm(grupo) && porNombre(grupo) == null) {
      personajes.add(
        Personaje(
          nombre: grupo,
          tipo: 'grupo',
          notas: 'Fila técnica: de aquí cuelgan las notas de la campaña.',
        ),
      );
    }
    notas.add(nota);
    _cambio();
  }

  void notaCambiada() => _cambio();

  void borrarNota(Nota nota) {
    notas.remove(nota);
    _cambio();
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

  /// Cambia cada objeto por el objeto mágico oficial: nombre, texto del
  /// libro y si requiere sintonización. Se queda con lo suyo (cantidad,
  /// equipado, vínculo, bonus, etiquetas y tipo) y lo que tenía escrito va
  /// debajo del texto oficial, para no perderlo.
  void enlazarObjetos(
    List<(Objeto, String nombre, String descripcion, bool sintonia)> pares,
  ) {
    for (final (o, nombre, texto, sintonia) in pares) {
      final antes = o.descripcion.trim();
      o
        ..nombre = nombre
        ..requiereVinculo = sintonia
        ..descripcion = antes.isEmpty || texto.contains(antes)
            ? texto
            : '$texto\n\nLo que tenía apuntado: $antes';
      if (o.tipo.isEmpty) o.tipo = 'magico';
      if (!sintonia) o.vinculado = false;
    }
    if (pares.isNotEmpty) _cambio();
  }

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
          concepto:
              'Compra: ${o.nombre}${o.cantidad > 1 ? ' ×${o.cantidad}' : ''}',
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
    {'Nombre': 'GRUPO', 'Tipo': 'grupo'},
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
  ...ejemploDeLoDemas,
};
