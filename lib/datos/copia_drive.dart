import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'modelo.dart';
import 'partida.dart';

// La copia de seguridad en el Google Drive del usuario.
//
// La app pide permiso SOLO para los ficheros que ella misma crea
// (`drive.file`): no ve nada más del Drive. Guarda en la carpeta «Grimorio»
// una copia por día, con el mismo formato que «Guardar una copia» de
// Ajustes (las columnas de la hoja), y se queda con las de los últimos
// [CopiaDrive.dias] días en que se ha jugado; las más viejas van a la
// papelera de Drive, de donde aún se pueden sacar durante 30 días.
//
// Se sube sola un rato después de cada cambio y al salir de la app. Si no
// hay conexión no pasa nada: se intenta en el siguiente cambio o al volver.
// Para entrar hace falta que la app esté registrada en Google Cloud con su
// nombre de paquete y la huella de su firma (ver docs/DRIVE.md); la app no
// lleva ninguna clave.

const _alcance = 'https://www.googleapis.com/auth/drive.file';
const _api = 'https://www.googleapis.com/drive/v3';
const _subida = 'https://www.googleapis.com/upload/drive/v3';
const _carpeta = 'Grimorio';
const _tipoCarpeta = 'application/vnd.google-apps.folder';

/// Quien da el permiso de Google. Aparte para poder probar sin Google.
abstract class AccesoDrive {
  /// El pase para hablar con Drive. Con [preguntar], si hace falta, le
  /// enseña al usuario la ventana de Google; sin él, null si no hay permiso.
  Future<String?> pase({bool preguntar = false});

  /// El pase ha caducado: que no se vuelva a dar.
  Future<void> caducado(String pase);

  /// Quitar el permiso.
  Future<void> olvidar();
}

/// El permiso de verdad, con la cuenta de Google del móvil.
class AccesoGoogle implements AccesoDrive {
  static Future<void>? _iniciado;

  Future<GoogleSignInAuthorizationClient> _cliente() async {
    await (_iniciado ??= GoogleSignIn.instance.initialize());
    return GoogleSignIn.instance.authorizationClient;
  }

  @override
  Future<String?> pase({bool preguntar = false}) async {
    final c = await _cliente();
    final ya = await c.authorizationForScopes(const [_alcance]);
    if (ya != null) return ya.accessToken;
    if (!preguntar) return null;
    return (await c.authorizeScopes(const [_alcance])).accessToken;
  }

  @override
  Future<void> caducado(String pase) async =>
      (await _cliente()).clearAuthorizationToken(accessToken: pase);

  @override
  Future<void> olvidar() async {
    await (_iniciado ??= GoogleSignIn.instance.initialize());
    await GoogleSignIn.instance.disconnect();
  }
}

/// Una copia guardada en Drive.
class CopiaRemota {
  CopiaRemota(this.id, this.nombre, this.cuando, this.bytes);

  final String id;
  final String nombre;
  final DateTime? cuando;
  final int bytes;
}

class FalloDrive implements Exception {
  const FalloDrive(this.motivo, [this.codigo = 0]);

  final String motivo;

  /// El código de Drive (404 = no existe), o 0.
  final int codigo;

  @override
  String toString() => motivo;
}

class CopiaDrive extends ChangeNotifier {
  CopiaDrive(
    this._prefs, {
    AccesoDrive? acceso,
    http.Client? cliente,
    this.espera = const Duration(minutes: 2),
  }) : _acceso = acceso ?? AccesoGoogle(),
       _http = cliente ?? http.Client() {
    _activa = _prefs.getBool(_kActiva) ?? false;
    _cuenta = _prefs.getString(_kCuenta) ?? '';
    final u = _prefs.getString(_kUltima);
    _ultima = u == null ? null : DateTime.tryParse(u);
    _huella = _prefs.getString(_kHuella) ?? '';
  }

  static Future<CopiaDrive> cargar() async =>
      CopiaDrive(await SharedPreferences.getInstance());

  /// Cuántos días de copias se guardan.
  static const dias = 15;

  static const _kActiva = 'drive_activa';
  static const _kCuenta = 'drive_cuenta';
  static const _kUltima = 'drive_ultima';
  static const _kHuella = 'drive_huella';
  static const _kCarpeta = 'drive_carpeta';

  final SharedPreferences _prefs;
  final AccesoDrive _acceso;
  final http.Client _http;

  /// Cuánto se espera tras un cambio para subir (por si vienen más).
  final Duration espera;

  late bool _activa;
  late String _cuenta;
  DateTime? _ultima;
  late String _huella;
  String _error = '';
  bool _subiendo = false;
  Timer? _reloj;
  Partida? _partida;

  bool get activa => _activa;

  /// El correo de la cuenta de Google donde se guarda.
  String get cuenta => _cuenta;

  /// Cuándo se subió la última copia.
  DateTime? get ultima => _ultima;

  /// Lo que falló la última vez, en cristiano; vacío si fue bien.
  String get error => _error;
  bool get subiendo => _subiendo;

  /// Vigila [partida]: tras cada cambio, y pasado [espera], sube la copia.
  void vigilar(Partida partida) {
    _partida?.removeListener(_alCambiar);
    _partida = partida..addListener(_alCambiar);
  }

  void _alCambiar() {
    if (!_activa) return;
    _reloj?.cancel();
    _reloj = Timer(espera, () => subirSiHaceFalta());
  }

  /// Sube la copia si la partida ha cambiado desde la última (al salir de
  /// la app, o pasado el rato tras un cambio). Nunca pregunta nada.
  Future<void> subirSiHaceFalta() async {
    _reloj?.cancel();
    final p = _partida;
    if (!_activa || p == null || p.vacia) return;
    final texto = jsonEncode(p.aJson());
    if (_huellaDe(texto) == _huella &&
        _ultima != null &&
        fechaDe(_ultima!) == hoy()) {
      return;
    }
    try {
      await _subir(texto);
    } catch (_) {
      // ya queda apuntado en `error`; se reintenta en el próximo cambio
    }
  }

  /// Conectar: pide permiso (con la ventana de Google) y sube la primera
  /// copia. Lanza [FalloDrive] si no se puede.
  Future<void> conectar() async {
    final String? pase;
    try {
      pase = await _acceso.pase(preguntar: true);
    } on GoogleSignInException catch (e) {
      throw FalloDrive(
        e.code == GoogleSignInExceptionCode.canceled
            ? 'No se ha dado permiso. Si sí lo diste, puede que la app aún '
                  'no esté registrada en Google.'
            : 'Google no ha dejado entrar (${e.code.name}).',
      );
    }
    if (pase == null) throw const FalloDrive('No se ha dado permiso.');
    _activa = true;
    await _prefs.setBool(_kActiva, true);
    try {
      _cuenta = await _correo(pase);
      await _prefs.setString(_kCuenta, _cuenta);
    } catch (_) {
      // sin correo también funciona
    }
    notifyListeners();
    final p = _partida;
    if (p != null && !p.vacia) await _subir(jsonEncode(p.aJson()));
  }

  /// Dejar de guardar en Drive. Las copias que ya están allí se quedan.
  Future<void> desconectar() async {
    _reloj?.cancel();
    _activa = false;
    _cuenta = '';
    _error = '';
    for (final k in [_kActiva, _kCuenta, _kHuella, _kCarpeta]) {
      await _prefs.remove(k);
    }
    notifyListeners();
    try {
      await _acceso.olvidar();
    } catch (_) {
      // si no se puede quitar el permiso, al menos la app ya no sube nada
    }
  }

  /// Sube ya la copia (botón «Copiar ahora»).
  Future<void> copiarAhora() async {
    final p = _partida;
    if (p == null) return;
    await _subir(jsonEncode(p.aJson()));
  }

  /// Las copias que hay en Drive, de la más nueva a la más vieja.
  Future<List<CopiaRemota>> copias() async {
    final carpeta = await _laCarpeta(crear: false);
    if (carpeta == null) return [];
    return _listar(carpeta);
  }

  /// Lo que guarda una copia.
  Future<Uint8List> bajar(CopiaRemota c) async {
    final r = await _pedir(
      (pase) => _http.get(
        Uri.parse('$_api/files/${c.id}?alt=media'),
        headers: _cabeceras(pase),
      ),
    );
    return r.bodyBytes;
  }

  // --- Por dentro -----------------------------------------------------------

  Future<void> _subir(String texto) async {
    if (_subiendo) return;
    _subiendo = true;
    _error = '';
    notifyListeners();
    try {
      try {
        await _subirUnaVez(texto);
      } on FalloDrive catch (e) {
        // La carpeta (o la copia de hoy) que se recordaba ya no está: la
        // borraron en Drive. Se vuelve a buscar o a crear, una vez.
        if (e.codigo != 404) rethrow;
        await _prefs.remove(_kCarpeta);
        await _subirUnaVez(texto);
      }
      _ultima = DateTime.now();
      _huella = _huellaDe(texto);
      await _prefs.setString(_kUltima, _ultima!.toIso8601String());
      await _prefs.setString(_kHuella, _huella);
    } on FalloDrive catch (e) {
      _error = e.motivo;
      rethrow;
    } catch (_) {
      _error = 'No se ha podido subir (¿sin conexión?). Se reintentará.';
      throw FalloDrive(_error);
    } finally {
      _subiendo = false;
      notifyListeners();
    }
  }

  Future<void> _subirUnaVez(String texto) async {
    {
      final carpeta = (await _laCarpeta(crear: true))!;
      final nombre = 'Grimorio-${hoy()}.json';
      final hay = await _listar(carpeta);
      final deHoy = hay.where((c) => c.nombre == nombre).firstOrNull;
      final datos = utf8.encode(texto);
      if (deHoy != null) {
        await _pedir(
          (pase) => _http.patch(
            Uri.parse('$_subida/files/${deHoy.id}?uploadType=media'),
            headers: {..._cabeceras(pase), 'Content-Type': 'application/json'},
            body: datos,
          ),
        );
      } else {
        await _crearFichero(carpeta, nombre, datos);
      }
      // Las de los días más viejos, a la papelera.
      final viejas = hay.where((c) => c.nombre != nombre).skip(dias - 1);
      for (final c in viejas) {
        await _pedir(
          (pase) => _http.patch(
            Uri.parse('$_api/files/${c.id}'),
            headers: {..._cabeceras(pase), 'Content-Type': 'application/json'},
            body: jsonEncode({'trashed': true}),
          ),
        );
      }
    }
  }

  Future<void> _crearFichero(String carpeta, String nombre, List<int> datos) {
    const corte = 'grimorio-corte-7f3a';
    final cuerpo = BytesBuilder()
      ..add(
        utf8.encode(
          '--$corte\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n'
          '${jsonEncode({
            'name': nombre,
            'parents': [carpeta],
            'mimeType': 'application/json',
          })}\r\n'
          '--$corte\r\nContent-Type: application/json\r\n\r\n',
        ),
      )
      ..add(datos)
      ..add(utf8.encode('\r\n--$corte--\r\n'));
    final bytes = cuerpo.toBytes();
    return _pedir(
      (pase) => _http.post(
        Uri.parse('$_subida/files?uploadType=multipart'),
        headers: {
          ..._cabeceras(pase),
          'Content-Type': 'multipart/related; boundary=$corte',
        },
        body: bytes,
      ),
    );
  }

  /// La carpeta «Grimorio» (la que creó la app; las demás no las ve).
  Future<String?> _laCarpeta({required bool crear}) async {
    final guardada = _prefs.getString(_kCarpeta);
    if (guardada != null) return guardada;
    final q = "mimeType='$_tipoCarpeta' and name='$_carpeta' and trashed=false";
    final r = await _pedir(
      (pase) => _http.get(
        Uri.parse('$_api/files')
            .replace(queryParameters: {'q': q, 'fields': 'files(id)'}),
        headers: _cabeceras(pase),
      ),
    );
    final lista = (jsonDecode(r.body) as Map)['files'] as List? ?? [];
    String? id = lista.isEmpty ? null : (lista.first as Map)['id'] as String;
    if (id == null && crear) {
      final n = await _pedir(
        (pase) => _http.post(
          Uri.parse('$_api/files?fields=id'),
          headers: {..._cabeceras(pase), 'Content-Type': 'application/json'},
          body: jsonEncode({'name': _carpeta, 'mimeType': _tipoCarpeta}),
        ),
      );
      id = (jsonDecode(n.body) as Map)['id'] as String;
    }
    if (id != null) await _prefs.setString(_kCarpeta, id);
    return id;
  }

  Future<List<CopiaRemota>> _listar(String carpeta) async {
    final r = await _pedir(
      (pase) => _http.get(
        Uri.parse('$_api/files').replace(
          queryParameters: {
            'q': "'$carpeta' in parents and trashed=false",
            'orderBy': 'name desc',
            'pageSize': '100',
            'fields': 'files(id,name,modifiedTime,size)',
          },
        ),
        headers: _cabeceras(pase),
      ),
    );
    final lista = (jsonDecode(r.body) as Map)['files'] as List? ?? [];
    return [
      for (final f in lista.cast<Map>())
        if ('${f['name']}'.startsWith('Grimorio-'))
          CopiaRemota(
            '${f['id']}',
            '${f['name']}',
            DateTime.tryParse('${f['modifiedTime'] ?? ''}')?.toLocal(),
            int.tryParse('${f['size'] ?? ''}') ?? 0,
          ),
    ]..sort((a, b) => b.nombre.compareTo(a.nombre));
  }

  Future<String> _correo(String pase) async {
    final r = await _http.get(
      Uri.parse('$_api/about?fields=user(emailAddress)'),
      headers: _cabeceras(pase),
    );
    if (r.statusCode != 200) return '';
    return '${((jsonDecode(r.body) as Map)['user'] as Map?)?['emailAddress'] ?? ''}';
  }

  Map<String, String> _cabeceras(String pase) => {
    'Authorization': 'Bearer $pase',
  };

  /// Hace una petición con el pase. Si ha caducado, pide otro y repite una
  /// vez. Sin permiso, o si Drive dice que no, lanza [FalloDrive].
  Future<http.Response> _pedir(
    Future<http.Response> Function(String pase) peticion,
  ) async {
    for (var intento = 0; intento < 2; intento++) {
      final pase = await _acceso.pase();
      if (pase == null) {
        throw const FalloDrive(
          'Google ha retirado el permiso. Vuelve a conectar Drive en Ajustes.',
        );
      }
      final r = await peticion(pase);
      if (r.statusCode == 401 && intento == 0) {
        await _acceso.caducado(pase);
        continue;
      }
      if (r.statusCode >= 200 && r.statusCode < 300) return r;
      throw FalloDrive(
        r.statusCode == 403
            ? 'Drive no deja guardar (¿está lleno?).'
            : 'Drive ha respondido con un error (${r.statusCode}).',
        r.statusCode,
      );
    }
    throw const FalloDrive('Drive no acepta el permiso.');
  }

  static String _huellaDe(String texto) {
    // Basta para saber si ha cambiado algo: no es para seguridad.
    var h = 0x811c9dc5;
    for (final c in texto.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
    }
    return '${texto.length}-${h.toRadixString(16)}';
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _partida?.removeListener(_alCambiar);
    super.dispose();
  }
}
