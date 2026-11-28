import 'package:flutter/material.dart';

import 'adornos.dart';
import 'dados/tirada.dart';
import 'iconos.dart';
import 'piezas.dart';

/// La hoja de antes de tirar un d20 desde otra sección (una salvación, una
/// habilidad, el ataque de un arma): arriba la tirada, con − y + para
/// cambiar el modificador por si esta vez hay algo más o algo menos, y
/// debajo Desventaja, Normal y Ventaja. Devuelve la tirada, o null si se
/// cierra sin tirar.
///
/// [mod] es el modificador que se propone y [detalle], de dónde sale (lo
/// que está escrito, tal cual).
Future<Formula?> elegirTirada(
  BuildContext context, {
  required String que,
  required int mod,
  String detalle = '',
}) {
  final propuesto = mod.clamp(-99, 99);
  var ahora = propuesto;
  String conSigno(int n) => n < 0 ? '−${-n}' : '+$n';
  return hoja<Formula>(
    context,
    titulo: 'Tirar $que',
    builder: (context) => StatefulBuilder(
      builder: (context, pintar) {
        final e = Tema.of(context);
        Widget paso(String signo, int d) => Semantics(
          button: true,
          label: d > 0 ? 'Modificador más uno' : 'Modificador menos uno',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => pintar(() => ahora = (ahora + d).clamp(-99, 99)),
            child: Placa(
              e,
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 8),
              child: ExcludeSemantics(child: Text(signo, style: e.titulo(20))),
            ),
          ),
        );
        Widget modo(String rotulo, Modo m, {bool on = false}) => Expanded(
          child: Boton(
            rotulo,
            on: on,
            padding: const EdgeInsets.symmetric(vertical: 11),
            alTocar: () => Navigator.of(
              context,
            ).pop(Formula(dados: const {20: 1}, modificador: ahora, modo: m)),
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                paso('−', -1),
                const SizedBox(width: 12),
                IconoRol('delapouite-rolling-dices', color: e.acento, size: 30),
                const SizedBox(width: 8),
                Text(
                  ahora == 0
                      ? '1d20'
                      : ahora > 0
                      ? '1d20 + $ahora'
                      : '1d20 − ${-ahora}',
                  style: e.titulo(26),
                ),
                const SizedBox(width: 12),
                paso('+', 1),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              [
                if (detalle.isNotEmpty) detalle,
                if (ahora != propuesto)
                  'cambiado a mano (${conSigno(ahora - propuesto)})',
              ].join(' · '),
              textAlign: TextAlign.center,
              style: e.texto(15, c: e.suave, fs: FontStyle.italic),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                modo('Desventaja', Modo.desventaja),
                const SizedBox(width: 6),
                modo('Normal', Modo.normal, on: true),
                const SizedBox(width: 6),
                modo('Ventaja', Modo.ventaja),
              ],
            ),
          ],
        );
      },
    ),
  );
}

/// Lo que se puede tirar con un arma, leído de su «Bonus» **solo si está
/// escrito como en la hoja de papel**: el ataque y luego el daño, «+6
/// 1d4+3». No se calcula nada ni se aplica ninguna regla del arma: si el
/// bonus dice otra cosa («+1 ataque y CD conjuros»), no hay tirada.
class TiradaDeArma {
  const TiradaDeArma(this.ataque, this.dano);

  /// Lo que se suma al d20 para atacar.
  final int ataque;

  /// Los dados de daño con su suma, tal cual están escritos.
  final Formula dano;

  static final _forma = RegExp(
    r'^\s*([+\-−]\s*\d+)\s*[,;·/]?\s+'
    r'(\d*\s*d\s*\d+(?:\s*[+\-−]\s*(?:\d*\s*d\s*\d+|\d+))*)'
    r'\s*(?:[^\d+\-−\s].*)?$',
    caseSensitive: false,
  );
  static final _termino = RegExp(
    r'([+\-−]?)\s*(?:(\d*)\s*d\s*(\d+)|(\d+))',
    caseSensitive: false,
  );

  static TiradaDeArma? de(String bonus) {
    final m = _forma.firstMatch(bonus);
    if (m == null) return null;
    final ataque = int.tryParse(
      m
          .group(1)!
          .replaceAll(RegExp(r'\s'), '')
          .replaceAll('−', '-')
          .replaceAll('+', ''),
    );
    if (ataque == null) return null;
    final dados = <int, int>{};
    var suma = 0;
    for (final t in _termino.allMatches(m.group(2)!)) {
      final resta = t.group(1) == '-' || t.group(1) == '−';
      if (t.group(3) != null) {
        // Un dado: tiene que ser de los de rol, y no se restan dados.
        final caras = int.parse(t.group(3)!);
        final cuantos = int.tryParse(t.group(2) ?? '') ?? 1;
        if (resta || !dadosDeRol.contains(caras) || cuantos < 1) return null;
        dados[caras] = (dados[caras] ?? 0) + cuantos;
      } else {
        final n = int.parse(t.group(4)!);
        suma += resta ? -n : n;
      }
    }
    final total = dados.values.fold(0, (a, b) => a + b);
    if (total == 0 || total > maxDados) return null;
    return TiradaDeArma(
      ataque.clamp(-99, 99),
      Formula(dados: dados, modificador: suma.clamp(-99, 99)),
    );
  }
}
