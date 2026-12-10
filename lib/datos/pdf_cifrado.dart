import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' as hash;
import 'package:pointycastle/export.dart';

// Abrir los PDF cifrados SIN contraseña de apertura.
//
// Muchas hojas rellenables (la del usuario, `hojapersonaje_edit 4.5.pdf`,
// entre ellas) vienen «protegidas»: se abren sin pedir nada, pero todo lo de
// dentro va cifrado con una clave que sale de la contraseña VACÍA y de unos
// datos del propio fichero. Sin descifrar, las casillas no se pueden leer.
//
// Esto es el método estándar del PDF (ISO 32000, «Standard security
// handler»): RC4 o AES-128 (revisiones 2 a 4) y AES-256 (revisiones 5 y 6).
// Si el PDF pide de verdad una contraseña para abrirse, no se puede leer y
// se dice.

class PdfConContrasena implements Exception {
  const PdfConContrasena();

  @override
  String toString() => 'El PDF pide contraseña para abrirse.';
}

/// El cifrado de un PDF, listo para descifrar cada objeto.
class CifradoPdf {
  CifradoPdf._(this._clave, this._aes, this._aes256);

  final Uint8List _clave;
  final bool _aes;
  final bool _aes256;

  static final _relleno = Uint8List.fromList([
    0x28,
    0xBF,
    0x4E,
    0x5E,
    0x4E,
    0x75,
    0x8A,
    0x41,
    0x64,
    0x00,
    0x4E,
    0x56,
    0xFF,
    0xFA,
    0x01,
    0x08,
    0x2E,
    0x2E,
    0x00,
    0xB6,
    0xD0,
    0x68,
    0x3E,
    0x80,
    0x2F,
    0x0C,
    0xA9,
    0xFE,
    0x64,
    0x53,
    0x69,
    0x7A,
  ]);

  /// El cifrado de [texto] (el PDF en latin-1), o null si no va cifrado.
  /// Lanza [PdfConContrasena] si hace falta una contraseña de verdad.
  static CifradoPdf? de(String texto) {
    final ref = RegExp(r'/Encrypt\s+(\d+)\s+(\d+)\s+R').firstMatch(texto);
    if (ref == null) return null;
    final ini = RegExp('(?:^|[\\r\\n\\s])${ref[1]}\\s+${ref[2]}\\s+obj\\b')
        .firstMatch(texto);
    if (ini == null) return null;
    final fin = texto.indexOf('endobj', ini.end);
    final d = texto.substring(ini.end, fin < 0 ? texto.length : fin);
    if (!d.contains('/Standard')) throw const PdfConContrasena();
    // Los números se buscan solo en el diccionario de fuera: el de los
    // filtros (/CF) lleva otro /Length, en bytes y no en bits.
    final arriba = _soloNivelDeFuera(d);
    int entero(String k, int si) =>
        int.tryParse(RegExp('/$k\\s+(-?\\d+)').firstMatch(arriba)?[1] ?? '') ??
        si;
    final v = entero('V', 0);
    final r = entero('R', 2);
    final p = entero('P', 0);
    final largo = v == 1 ? 5 : entero('Length', 40) ~/ 8;
    final o = _cadena(d, 'O');
    final u = _cadena(d, 'U');
    if (o == null || u == null) throw const PdfConContrasena();

    if (r >= 5) {
      // AES-256: la clave está guardada, cifrada con un hash de la
      // contraseña (vacía) y la sal de U.
      final ue = _cadena(d, 'UE');
      if (ue == null || u.length < 48) throw const PdfConContrasena();
      final validar = u.sublist(32, 40);
      final salClave = u.sublist(40, 48);
      if (!_iguales(_hash2B(validar, u, r), u.sublist(0, 32))) {
        throw const PdfConContrasena();
      }
      final intermedia = _hash2B(salClave, u, r);
      final c = CBCBlockCipher(
        AESEngine(),
      )..init(false, ParametersWithIV(KeyParameter(intermedia), Uint8List(16)));
      final clave = Uint8List(32);
      for (var i = 0; i < 32; i += 16) {
        c.processBlock(ue, i, clave, i);
      }
      return CifradoPdf._(clave, true, true);
    }

    final id = _primerId(texto);
    final sinMeta = RegExp(r'/EncryptMetadata\s+false').hasMatch(d);
    final m = BytesBuilder()
      ..add(_relleno)
      ..add(o)
      ..add([p & 0xFF, (p >> 8) & 0xFF, (p >> 16) & 0xFF, (p >> 24) & 0xFF])
      ..add(id);
    if (r >= 4 && sinMeta) m.add([0xFF, 0xFF, 0xFF, 0xFF]);
    var clave = Uint8List.fromList(hash.md5.convert(m.toBytes()).bytes);
    if (r >= 3) {
      for (var i = 0; i < 50; i++) {
        clave = Uint8List.fromList(
          hash.md5.convert(clave.sublist(0, largo)).bytes,
        );
      }
    }
    clave = clave.sublist(0, largo);
    // Comprobar que la contraseña vacía vale (si no, pide una de verdad).
    final bien = r == 2
        ? _iguales(_rc4(clave, _relleno), u.sublist(0, 32))
        : _iguales(_comprobacionR3(clave, id), u.sublist(0, 16));
    if (!bien) throw const PdfConContrasena();
    final aes = v == 4 && RegExp(r'/CFM\s*/AESV2').hasMatch(d);
    return CifradoPdf._(clave, aes, false);
  }

  Uint8List _claveDe(int num, int gen) {
    if (_aes256) return _clave;
    final b = BytesBuilder()
      ..add(_clave)
      ..add([num & 0xFF, (num >> 8) & 0xFF, (num >> 16) & 0xFF])
      ..add([gen & 0xFF, (gen >> 8) & 0xFF]);
    if (_aes) b.add([0x73, 0x41, 0x6C, 0x54]); // «sAlT»
    final h = hash.md5.convert(b.toBytes()).bytes;
    final n = (_clave.length + 5).clamp(0, 16);
    return Uint8List.fromList(h.sublist(0, n));
  }

  /// Cuánto ocupan [largo] bytes una vez cifrados.
  int largoCifrado(int largo) => _aes ? 16 + (largo ~/ 16 + 1) * 16 : largo;

  /// Cifra los bytes del objeto [num] [gen] (para escribir en el PDF).
  Uint8List cifrar(int num, int gen, Uint8List datos) {
    final clave = _claveDe(num, gen);
    if (!_aes) return _rc4(clave, datos);
    final azar = Random.secure();
    final iv = Uint8List.fromList(List.generate(16, (_) => azar.nextInt(256)));
    final c = PaddedBlockCipherImpl(PKCS7Padding(), CBCBlockCipher(AESEngine()))
      ..init(
        true,
        PaddedBlockCipherParameters(
          ParametersWithIV(KeyParameter(clave), iv),
          null,
        ),
      );
    return Uint8List.fromList([...iv, ...c.process(datos)]);
  }

  /// Descifra los bytes del objeto [num] [gen].
  Uint8List descifrar(int num, int gen, Uint8List datos) {
    final clave = _claveDe(num, gen);
    if (!_aes) return _rc4(clave, datos);
    if (datos.length < 32 || datos.length % 16 != 0) {
      // Un trozo vacío o cortado: no hay nada que descifrar.
      return datos.length <= 16 ? Uint8List(0) : datos;
    }
    final c = PaddedBlockCipherImpl(PKCS7Padding(), CBCBlockCipher(AESEngine()))
      ..init(
        false,
        PaddedBlockCipherParameters(
          ParametersWithIV(KeyParameter(clave), datos.sublist(0, 16)),
          null,
        ),
      );
    try {
      return c.process(datos.sublist(16));
    } catch (_) {
      return Uint8List(0);
    }
  }

  static Uint8List _comprobacionR3(Uint8List clave, Uint8List id) {
    var x = _rc4(
      clave,
      Uint8List.fromList(hash.md5.convert([..._relleno, ...id]).bytes),
    );
    for (var i = 1; i <= 19; i++) {
      x = _rc4(Uint8List.fromList([for (final b in clave) b ^ i]), x);
    }
    return x;
  }

  static bool _iguales(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// El hash de la contraseña de AES-256 (algoritmo 2.B; en R5, un SHA-256).
  static Uint8List _hash2B(Uint8List sal, Uint8List u, int r) {
    var k = Uint8List.fromList(hash.sha256.convert(sal).bytes);
    if (r == 5) return k;
    var ronda = 0;
    while (true) {
      final k1 = BytesBuilder();
      for (var i = 0; i < 64; i++) {
        k1.add(k);
      }
      final c = CBCBlockCipher(AESEngine())
        ..init(
          true,
          ParametersWithIV(KeyParameter(k.sublist(0, 16)), k.sublist(16, 32)),
        );
      final entrada = k1.toBytes();
      final e = Uint8List(entrada.length);
      for (var i = 0; i < entrada.length; i += 16) {
        c.processBlock(entrada, i, e, i);
      }
      var suma = 0;
      for (var i = 0; i < 16; i++) {
        suma += e[i];
      }
      k = Uint8List.fromList(switch (suma % 3) {
        0 => hash.sha256.convert(e).bytes,
        1 => SHA384Digest().process(e),
        _ => SHA512Digest().process(e),
      });
      ronda++;
      if (ronda >= 64 && e.last <= ronda - 32) break;
    }
    return k.sublist(0, 32);
  }

  static Uint8List _rc4(Uint8List clave, Uint8List datos) {
    final s = List<int>.generate(256, (i) => i);
    var j = 0;
    for (var i = 0; i < 256; i++) {
      j = (j + s[i] + clave[i % clave.length]) & 0xFF;
      final t = s[i];
      s[i] = s[j];
      s[j] = t;
    }
    final out = Uint8List(datos.length);
    var i = 0;
    j = 0;
    for (var n = 0; n < datos.length; n++) {
      i = (i + 1) & 0xFF;
      j = (j + s[i]) & 0xFF;
      final t = s[i];
      s[i] = s[j];
      s[j] = t;
      out[n] = datos[n] ^ s[(s[i] + s[j]) & 0xFF];
    }
    return out;
  }

  /// Una cadena del diccionario de cifrado (/O, /U, /UE), en bytes.
  static Uint8List? _cadena(String d, String k) {
    final m = RegExp('/$k\\s*([(<])').firstMatch(d);
    if (m == null) return null;
    return m[1] == '<'
        ? _hexABytes(d.substring(m.end, d.indexOf('>', m.end)))
        : leerLiteral(d, m.end - 1).$1;
  }

  static Uint8List _primerId(String texto) {
    final m = RegExp(r'/ID\s*\[\s*([<(])').allMatches(texto).lastOrNull;
    if (m == null) return Uint8List(0);
    return m[1] == '<'
        ? _hexABytes(texto.substring(m.end, texto.indexOf('>', m.end)))
        : leerLiteral(texto, m.end - 1).$1;
  }
}

/// El diccionario [d] sin lo que va en diccionarios de dentro ni en
/// cadenas (que pueden llevar cualquier byte).
String _soloNivelDeFuera(String d) {
  final b = StringBuffer();
  var nivel = 0;
  var i = 0;
  while (i < d.length) {
    if (d.startsWith('<<', i)) {
      nivel++;
      i += 2;
    } else if (d.startsWith('>>', i)) {
      nivel--;
      i += 2;
    } else if (d[i] == '(') {
      i = leerLiteral(d, i).$2;
      if (nivel <= 1) b.write('()');
    } else if (d[i] == '<') {
      final fin = d.indexOf('>', i);
      i = fin < 0 ? d.length : fin + 1;
      if (nivel <= 1) b.write('<>');
    } else {
      if (nivel <= 1) b.write(d[i]);
      i++;
    }
  }
  return b.toString();
}

Uint8List _hexABytes(String hex) {
  var h = hex.replaceAll(RegExp(r'\s'), '');
  if (h.length.isOdd) h += '0';
  return Uint8List.fromList([
    for (var i = 0; i + 1 < h.length; i += 2)
      int.parse(h.substring(i, i + 2), radix: 16),
  ]);
}

/// Lee una cadena literal `( … )` que empieza en [ini] (el paréntesis) y
/// devuelve sus bytes ya sin escapes y dónde acaba (después del cierre).
(Uint8List, int) leerLiteral(String t, int ini) {
  final b = BytesBuilder();
  var nivel = 0;
  var i = ini;
  while (i < t.length) {
    final c = t.codeUnitAt(i);
    if (c == 0x28) {
      // (
      if (nivel > 0) b.addByte(c);
      nivel++;
    } else if (c == 0x29) {
      // )
      nivel--;
      if (nivel == 0) return (b.toBytes(), i + 1);
      b.addByte(c);
    } else if (c == 0x5C && i + 1 < t.length) {
      // \
      i++;
      final s = t[i];
      switch (s) {
        case 'n':
          b.addByte(10);
        case 'r':
          b.addByte(13);
        case 't':
          b.addByte(9);
        case 'b':
          b.addByte(8);
        case 'f':
          b.addByte(12);
        case '\r':
          if (i + 1 < t.length && t[i + 1] == '\n') i++;
        case '\n':
          break;
        default:
          final oct = RegExp(r'[0-7]{1,3}').matchAsPrefix(t, i);
          if (oct != null) {
            b.addByte(int.parse(oct[0]!, radix: 8) & 0xFF);
            i = oct.end - 1;
          } else {
            b.addByte(t.codeUnitAt(i) & 0xFF);
          }
      }
    } else {
      b.addByte(c & 0xFF);
    }
    i++;
  }
  return (b.toBytes(), t.length);
}

/// Un objeto del PDF ya legible: descifrado, con los flujos inflados y, si
/// estaba dentro de un flujo de objetos, sacado de él.
class ObjetoPdf {
  ObjetoPdf(this.num, this.gen, this.texto, {this.enFlujo = false});

  final int num;
  final int gen;

  /// El objeto en texto latin-1. Si iba cifrado, sus cadenas salen ya
  /// descifradas, en hexadecimal (`<…>`). Si es un flujo, solo el
  /// diccionario (los datos van en [datos]).
  final String texto;

  /// Los datos de un flujo, ya descifrados e inflados.
  Uint8List? datos;

  /// Si venía dentro de un flujo de objetos (comprimido).
  final bool enFlujo;
}

/// Todos los objetos de [bytes], legibles. Si un número sale varias veces
/// (el PDF se ha guardado encima), vale el último.
Map<int, ObjetoPdf> objetosDelPdf(Uint8List bytes, {CifradoPdf? cifra}) {
  final texto = String.fromCharCodes(bytes);
  final objetos = <int, ObjetoPdf>{};
  final reObj = RegExp(r'(\d+)\s+(\d+)\s+obj\b');
  var cursor = 0;
  for (final m in reObj.allMatches(texto)) {
    if (m.start < cursor) continue; // dentro de un flujo: no es un objeto
    final num = int.parse(m[1]!);
    final gen = int.parse(m[2]!);
    final s = RegExp(r'stream\r?\n|endobj').firstMatch(
      texto.substring(m.end, (m.end + 200000).clamp(0, texto.length)),
    );
    if (s == null) continue;
    if (s[0] == 'endobj') {
      final cuerpo = texto.substring(m.end, m.end + s.start);
      cursor = m.end + s.end;
      objetos[num] = ObjetoPdf(
        num,
        gen,
        cifra == null
            ? cuerpo
            : _cadenasCambiadas(cuerpo, (d) => cifra.descifrar(num, gen, d)),
      );
      continue;
    }
    final dicc = texto.substring(m.end, m.end + s.start);
    final ini = m.end + s.end;
    var largo = int.tryParse(
      RegExp(r'/Length\s+(\d+)(?!\s+\d+\s+R)').firstMatch(dicc)?[1] ?? '',
    );
    final finFlujo = texto.indexOf('endstream', ini);
    if (finFlujo < 0) continue;
    if (largo == null || ini + largo > finFlujo) {
      largo = finFlujo - ini;
      while (largo! > 0 &&
          (texto.codeUnitAt(ini + largo - 1) == 0x0A ||
              texto.codeUnitAt(ini + largo - 1) == 0x0D)) {
        largo--;
      }
    }
    final fin = texto.indexOf('endobj', ini + largo);
    cursor = fin < 0 ? texto.length : fin + 6;
    final esXref = dicc.contains('/XRef');
    final o = ObjetoPdf(
      num,
      gen,
      cifra == null || esXref
          ? dicc
          : _cadenasCambiadas(dicc, (d) => cifra.descifrar(num, gen, d)),
    );
    objetos[num] = o;
    if (largo > 8000000) continue;
    var datos = bytes.sublist(ini, ini + largo);
    // Las tablas de referencias nunca van cifradas.
    if (cifra != null && !esXref) datos = cifra.descifrar(num, gen, datos);
    if (dicc.contains('/FlateDecode')) {
      try {
        datos = Uint8List.fromList(const ZLibDecoder().decodeBytes(datos));
      } catch (_) {
        continue;
      }
    }
    o.datos = datos;
    if (!dicc.contains('/ObjStm')) continue;
    final first = int.tryParse(
      RegExp(r'/First\s+(\d+)').firstMatch(dicc)?[1] ?? '',
    );
    final dentro = latin1.decode(datos);
    if (first == null || first > dentro.length) continue;
    final nums = RegExp(r'\d+')
        .allMatches(dentro.substring(0, first))
        .map((x) => int.parse(x[0]!))
        .toList();
    for (var i = 0; i + 1 < nums.length; i += 2) {
      final a = first + nums[i + 1];
      final z = i + 3 < nums.length ? first + nums[i + 3] : dentro.length;
      if (a < 0 || a > z || z > dentro.length) break;
      // Lo de dentro de un flujo de objetos no lleva cifrado propio. Si el
      // mismo número está suelto más adelante, ese manda (se sobrescribe).
      objetos.putIfAbsent(
        nums[i],
        () => ObjetoPdf(nums[i], 0, dentro.substring(a, z), enFlujo: true),
      );
    }
  }
  return objetos;
}

/// El PDF entero, descifrado y con los flujos de objetos abiertos, como
/// texto latin-1 para que el lector de casillas lo recorra como si nunca
/// hubiera ido cifrado.
String pdfDescifrado(Uint8List bytes, String texto, CifradoPdf cifra) {
  final salida = StringBuffer();
  for (final o in objetosDelPdf(bytes, cifra: cifra).values) {
    salida
      ..write('${o.num} ${o.gen} obj\n')
      ..write(o.texto)
      ..write('\nendobj\n');
  }
  return salida.toString();
}

/// Cifra las cadenas de un objeto que se va a escribir (todas salen en hex).
String cadenasCifradas(String t, int num, int gen, CifradoPdf c) =>
    _cadenasCambiadas(t, (d) => c.cifrar(num, gen, d));

/// Cambia cada cadena de [t] por lo que dé [cambio], en hexadecimal.
String _cadenasCambiadas(String t, Uint8List Function(Uint8List) cambio) {
  final b = StringBuffer();
  var i = 0;
  while (i < t.length) {
    final ch = t[i];
    if (ch == '(') {
      final (crudo, fin) = leerLiteral(t, i);
      b.write(aHex(cambio(crudo)));
      i = fin;
    } else if (ch == '<' && (i + 1 >= t.length || t[i + 1] != '<')) {
      final fin = t.indexOf('>', i);
      if (fin < 0) break;
      b.write(aHex(cambio(_hexABytes(t.substring(i + 1, fin)))));
      i = fin + 1;
    } else if (ch == '<') {
      b.write('<<');
      i += 2;
    } else {
      b.write(ch);
      i++;
    }
  }
  return b.toString();
}

String aHex(Uint8List d) =>
    '<${d.map((x) => x.toRadixString(16).padLeft(2, '0')).join()}>';
