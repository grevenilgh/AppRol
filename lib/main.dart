import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:wakelock_plus/wakelock_plus.dart';

import 'ajustes.dart';
import 'dados/bandeja_fondo.dart';
import 'datos/compendio.dart';
import 'datos/copia_drive.dart';
import 'datos/partida.dart';
import 'estilo.dart';
import 'inicio.dart';
import 'piezas.dart';
import 'updater.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Pensada para el móvil en la mano: solo en vertical.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final ajustes = await Ajustes.cargar();
  await Texturas.cargar();
  final partida = await Partida.cargar(
    Almacen.delAparato(),
    biblioteca: Almacen.delAparato('biblioteca'),
  );
  if (kIsWeb && partida.vacia) await _partidaDePruebas(partida);
  // El compendio del SRD 5.1 va dentro de la app: se lee una vez.
  final compendio = Compendio.deJson(
    await rootBundle.loadString('assets/compendio/srd51.json'),
  );
  final updater = Updater();
  if (Updater.supported) updater.check();

  // La copia en Google Drive (solo en el móvil): sube sola tras los cambios
  // y al salir de la app.
  CopiaDrive? copia;
  if (!kIsWeb) {
    copia = await CopiaDrive.cargar();
    copia.vigilar(partida);
    AppLifecycleListener(onHide: copia.subirSiHaceFalta);
  }

  // La pantalla no se apaga mientras la app está abierta, salvo que se quite
  // en Ajustes. En el navegador puede negarse: se ignora.
  void pantalla() =>
      WakelockPlus.toggle(enable: ajustes.pantallaEncendida)
          .catchError((Object _) {});
  ajustes.addListener(pantalla);
  pantalla();

  runApp(
    AppRol(
      ajustes: ajustes,
      updater: updater,
      partida: partida,
      copia: copia,
      compendio: compendio,
    ),
  );
}

/// Solo en el navegador y para probar: si `tool/servir.js` tiene la partida
/// real del usuario (`datos-reales/partida.json`, que no se sube), se carga.
Future<void> _partidaDePruebas(Partida partida) async {
  try {
    final r = await http.get(Uri.base.resolve('/partida.json'));
    if (r.statusCode != 200) return;
    partida.importar(
      jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>,
    );
  } catch (_) {
    // Sin partida de pruebas: se empieza de cero.
  }
}

class AppRol extends StatelessWidget {
  const AppRol({
    super.key,
    required this.ajustes,
    required this.updater,
    required this.partida,
    this.copia,
    this.compendio,
  });

  final Ajustes ajustes;
  final Updater updater;
  final Partida partida;
  final CopiaDrive? copia;
  final Compendio? compendio;

  @override
  Widget build(BuildContext context) {
    // Solo en el navegador y para hacer capturas: ?e=a|b|c fuerza un tema y
    // ?p=0..4 abre una sección.
    final q = kIsWeb ? Uri.base.queryParameters : const <String, String>{};
    // Solo en el navegador y para capturas: ?t=roble|nogal|mapa.
    final tapete = Tapete.values.where((t) => t.name == q['t']).firstOrNull;
    if (tapete != null) ajustes.tapete = tapete;
    final forzado = [
      ...temas,
      arcano,
    ].where((e) => e.id == q['e']).firstOrNull;
    return ListenableBuilder(
      // También la partida: con «Según el personaje» el tema cambia al
      // cambiar de personaje.
      listenable: Listenable.merge([ajustes, partida]),
      builder: (context, _) {
        final actual = partida.actual;
        final e =
            forzado ??
            ajustes.estilo(
              MediaQuery.platformBrightnessOf(context),
              clase: actual == null
                  ? null
                  : Perfil(partida, actual.nombre).clases.firstOrNull,
            );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          // Los iconos de la barra de estado, del color que se lea.
          value: e.brillo == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: MaterialApp(
            title: 'AppRol',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: e.brillo,
              scaffoldBackgroundColor: e.base,
              fontFamily: e.fTexto,
            ),
            // El tema, al alcance de todas las pantallas y hojas.
            builder: (context, child) => Tema(estilo: e, child: child!),
            home: Inicio(
              estilo: e,
              ajustes: ajustes,
              updater: updater,
              partida: partida,
              copia: copia,
              compendio: compendio,
              seccion: int.tryParse(q['p'] ?? '') ?? 0,
            ),
          ),
        );
      },
    );
  }
}
