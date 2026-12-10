import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dados/bandeja_fondo.dart';
import 'dados/modelos.dart';
import 'estilo.dart';

/// Qué tema se usa: el que tenga puesto el móvil, o uno fijo.
enum ModoTema { sistema, claro, oscuro }

/// Lo que el usuario elige en Ajustes. Se guarda en el móvil al cambiarlo.
class Ajustes extends ChangeNotifier {
  Ajustes(this._prefs) {
    final modo = _prefs.getString(_kTema);
    _tema = ModoTema.values.where((m) => m.name == modo).firstOrNull ??
        ModoTema.sistema;
    _pantallaEncendida = _prefs.getBool(_kPantalla) ?? true;
    _fijo = _prefs.getString(_kFijo);
    // Los temas de color de antes se fueron a su clase.
    if (temasAntiguos.containsKey(_fijo)) _fijo = temasAntiguos[_fijo];
    final tapete = _prefs.getString(_kTapete);
    _tapete = Tapete.values.where((t) => t.name == tapete).firstOrNull ??
        Tapete.roble;
    _dado = modeloDeDado(_prefs.getString(_kDado));
  }

  static Future<Ajustes> cargar() async =>
      Ajustes(await SharedPreferences.getInstance());

  static const _kTema = 'tema';
  static const _kFijo = 'tema_fijo';
  static const _kPantalla = 'pantalla_encendida';
  static const _kTapete = 'tapete';
  static const _kDado = 'dado';

  final SharedPreferences _prefs;

  late ModoTema _tema;
  String? _fijo;
  late bool _pantallaEncendida;
  late Tapete _tapete;
  late ModeloDado _dado;

  /// El juego de dados elegido en la pantalla de Dados.
  ModeloDado get dado => _dado;

  set dado(ModeloDado m) {
    if (m.id == _dado.id) return;
    _dado = m;
    _prefs.setString(_kDado, m.id);
    notifyListeners();
  }

  /// El modelo de bandeja de los dados.
  Tapete get tapete => _tapete;

  set tapete(Tapete t) {
    if (t == _tapete) return;
    _tapete = t;
    _prefs.setString(_kTapete, t.name);
    notifyListeners();
  }

  ModoTema get tema => _tema;

  set tema(ModoTema modo) {
    if (modo == _tema) return;
    _tema = modo;
    _prefs.setString(_kTema, modo.name);
    notifyListeners();
  }

  /// Que la pantalla no se apague mientras la app está abierta. Viene
  /// activado: en la mesa el móvil se mira a ratos y molesta desbloquearlo.
  bool get pantallaEncendida => _pantallaEncendida;

  set pantallaEncendida(bool valor) {
    if (valor == _pantallaEncendida) return;
    _pantallaEncendida = valor;
    _prefs.setBool(_kPantalla, valor);
    notifyListeners();
  }

  /// El tema elegido a mano (su `id`), o null si sigue al móvil.
  String? get temaFijo =>
      _fijo ??
      switch (_tema) {
        ModoTema.claro => pergamino.id,
        ModoTema.oscuro => grimorio.id,
        ModoTema.sistema => null,
      };

  set temaFijo(String? id) {
    _fijo = id;
    _tema = ModoTema.sistema;
    if (id == null) {
      _prefs.remove(_kFijo);
    } else {
      _prefs.setString(_kFijo, id);
    }
    _prefs.setString(_kTema, ModoTema.sistema.name);
    notifyListeners();
  }

  /// El tema que toca, sabiendo si el móvil está en modo claro u oscuro y,
  /// para «Según el personaje», la [clase] del personaje elegido.
  Estilo estilo(Brightness delMovil, {String? clase}) {
    final fijo = temaFijo;
    if (fijo == segunPersonaje) {
      final t = clase == null ? null : temaDeClase(clase);
      if (t != null) return t;
    } else if (fijo != null) {
      final t = temas.where((t) => t.id == fijo).firstOrNull;
      if (t != null) return t;
    }
    return delMovil == Brightness.dark ? grimorio : pergamino;
  }
}
