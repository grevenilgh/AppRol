import 'package:flutter/material.dart';

import 'adornos.dart';
import 'datos/modelo.dart';
import 'datos/partida.dart';
import 'piezas.dart';

/// La bolsa de un personaje: lo que tiene y todos sus movimientos, el más
/// nuevo primero. El saldo no se guarda: es la suma de los movimientos.
class DineroPage extends StatelessWidget {
  const DineroPage({super.key, required this.partida, required this.personaje});

  final Partida partida;
  final Personaje personaje;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: partida,
    builder: (context, _) {
      final e = Tema.of(context);
      final nombre = personaje.nombre;
      final m = deCobre(partida.saldoDe(nombre));
      final movimientos = partida.movimientosDe(nombre);
      Widget moneda(Color c1, Color c2, int n, String rotulo) => Column(
        children: [
          Moneda(c1, c2, size: 40),
          const SizedBox(height: 6),
          Text('$n', style: e.titulo(24)),
          Text(rotulo, style: e.texto(14.5, c: e.suave)),
        ],
      );
      return Pagina(
        titulo: 'Dinero de $nombre',
        children: [
          Marco(
            e,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                moneda(
                  const Color(0xFFF2D272),
                  const Color(0xFFA9781C),
                  m.oro,
                  'oro',
                ),
                moneda(
                  const Color(0xFFE4E4E4),
                  const Color(0xFF858585),
                  m.plata,
                  'plata',
                ),
                moneda(
                  const Color(0xFFE2A27A),
                  const Color(0xFF8A4B24),
                  m.cobre,
                  'cobre',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Boton(
                  'Ingreso',
                  icono: Icons.add,
                  on: true,
                  alTocar: () => _apuntar(context, gasto: false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Boton(
                  'Gasto',
                  icono: Icons.remove,
                  alTocar: () => _apuntar(context, gasto: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Rotulo(
            movimientos.isEmpty
                ? 'Todavía no hay movimientos'
                : 'Movimientos · ${movimientos.length}',
          ),
          for (final d in movimientos)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Marco(
                e,
                padding: const EdgeInsets.fromLTRB(16, 11, 6, 11),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.concepto.isEmpty ? '(sin concepto)' : d.concepto,
                            style: e.texto(16.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            fechaBonita(d.fecha),
                            style: e.texto(14, c: e.suave),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      fmtMovimiento(d.cobre),
                      style: e.titulo(
                        14.5,
                        c: d.cobre < 0 ? e.suave : e.tinta,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Borrar movimiento',
                      visualDensity: VisualDensity.compact,
                      onPressed: () async {
                        if (await confirmar(
                          context,
                          'Se borra el movimiento «${d.concepto}» '
                          '(${fmtMovimiento(d.cobre)}).',
                          si: 'Borrar',
                        )) {
                          partida.borrarMovimiento(d);
                        }
                      },
                      icon: Icon(
                        Icons.delete_outline,
                        size: 20,
                        color: e.suave,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );

  Future<void> _apuntar(BuildContext context, {required bool gasto}) async {
    final concepto = TextEditingController();
    final oro = TextEditingController();
    final plata = TextEditingController();
    final cobre = TextEditingController();
    final hecho = await hoja<bool>(
      context,
      titulo: gasto ? 'Apuntar un gasto' : 'Apuntar un ingreso',
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Campo(
            'Concepto',
            concepto,
            foco: true,
            pista: gasto ? 'Posada y comida' : 'Parte del botín',
          ),
          const SizedBox(height: 10),
          CampoMonedas(oro, plata, cobre),
          const SizedBox(height: 16),
          Boton(
            'Apuntar',
            on: true,
            alTocar: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (hecho != true) return;
    final importe = CampoMonedas.leer(oro, plata, cobre);
    if (importe == 0) return;
    partida.anadirMovimiento(
      Movimiento(
        personaje: personaje.nombre,
        concepto: concepto.text.trim(),
        cobre: gasto ? -importe : importe,
      ),
    );
  }
}
