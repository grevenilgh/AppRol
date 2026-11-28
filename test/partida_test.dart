import 'dart:convert';

import 'package:approl/datos/modelo.dart';
import 'package:approl/datos/partida.dart';
import 'package:flutter_test/flutter_test.dart';

Partida deEjemplo() => Partida(AlmacenMemoria())..importar(partidaDeEjemplo());

Objeto objeto(Partida p, String nombre) =>
    p.objetos.firstWhere((o) => o.nombre == nombre);

void main() {
  group('Texto, fechas e identificadores', () {
    test('los nombres se comparan sin acentos, mayúsculas ni espacios', () {
      expect(norm('mamacíta '), norm('Mamacita'));
      expect(norm('Baúl'), norm('BAUL'));
    });

    test('las fechas de la hoja llegan como texto o como número de Excel', () {
      final o = Objeto.deFila({'Objeto': 'x', 'Fecha': '45130.0'});
      expect(o.fecha, '2023-07-23');
      expect(Objeto.deFila({'Objeto': 'x', 'Fecha': '2024-01-05'}).fecha,
          '2024-01-05');
      expect(fechaBonita('2023-07-23'), '23/07/2023');
    });

    test('el identificador nunca se puede leer como un número', () {
      for (var i = 0; i < 2000; i++) {
        final id = uid();
        expect(id.length, 8);
        // Solo cifras, o cifras-e-cifras (notación científica), rompería.
        expect(RegExp(r'^\d+(e\d+)?$').hasMatch(id), isFalse, reason: id);
        expect(RegExp(r'[abcdf]').hasMatch(id), isTrue, reason: id);
      }
    });

    test('una fila escrita a mano: estado vacío = activo, cantidad vacía = 1',
        () {
      final o = Objeto.deFila({'Objeto': 'Cuerda', 'Personaje': 'Ana'});
      expect(o.estado, 'activo');
      expect(o.cantidad, 1);
      expect(o.id, isNotEmpty);
    });

    test('lo que la hoja manda como 1.0 o 2.0 se entiende', () {
      final o = Objeto.deFila({
        'Objeto': 'Daga',
        'Cantidad': '2.0',
        'Equipado': '1',
        'RequiereVinculo': '0',
      });
      expect(o.cantidad, 2);
      expect(o.equipado, isTrue);
      expect(o.requiereVinculo, isFalse);
    });
  });

  group('Monedas', () {
    test('se calcula en cobre: 1 oro = 10 plata = 100 cobre', () {
      expect(aCobre(1, 2, 3), 123);
      expect(deCobre(123), (oro: 1, plata: 2, cobre: 3));
      expect(deCobre(15 * 10), (oro: 1, plata: 5, cobre: 0));
    });

    test('lo negativo reparte el signo en las tres monedas', () {
      expect(deCobre(-35), (oro: 0, plata: -3, cobre: -5));
    });

    test('se pinta omitiendo las monedas a cero y con el signo una vez', () {
      expect(fmtMonedas(1035), '10 po · 3 pp · 5 pc');
      expect(fmtMonedas(0), '0 po');
      expect(fmtMovimiento(-350), '−3 po · 5 pp');
      expect(fmtMovimiento(600), '+6 po');
    });

    test('el saldo es la suma de los movimientos', () {
      final p = deEjemplo();
      expect(p.saldoDe('Mamacita'), aCobre(120 - 25, 6, 0));
      expect(p.saldoDe('mamacíta'), p.saldoDe('Mamacita'));
    });
  });

  group('Las tres pestañas son la misma lista', () {
    test('la zona sale del estado y de si va equipado', () {
      final p = deEjemplo();
      expect(objeto(p, 'Estoque').zona, Zona.equipado);
      expect(objeto(p, 'Daga').zona, Zona.sinEquipar);
      expect(objeto(p, 'Vial del lomo de la rana').zona, Zona.historico);
    });

    test('lo perdido manda: equipado y gastado va al histórico', () {
      final p = deEjemplo();
      final estoque = objeto(p, 'Estoque');
      p.ponerEstado(estoque, 'perdido');
      expect(estoque.equipado, isTrue);
      expect(estoque.zona, Zona.historico);
      p.ponerEstado(estoque, 'activo');
      expect(estoque.zona, Zona.equipado);
    });

    test('equipar es una casilla: el objeto no cambia de lista ni se duplica',
        () {
      final p = deEjemplo();
      final antes = p.objetos.length;
      final daga = objeto(p, 'Daga');
      p.equipar(daga, true);
      expect(daga.zona, Zona.equipado);
      expect(p.objetos.length, antes);
    });

    test('el buscador mira nombre, descripción, bonus y etiquetas', () {
      final p = deEjemplo();
      List<String> busca(String q) =>
          p.filtrados('Mamacita', texto: q).map((o) => o.nombre).toList();
      expect(busca('obispo'), ['Amuleto']);
      expect(busca('1d4'), ['Daga']);
      expect(busca('SIN IDENTIFICAR'), ['Pergamino de nivel 4']);
      expect(p.filtrados('Mamacita', tipo: 'arma').length, 2);
    });
  });

  group('Vínculos', () {
    test('vincular equipa y desequipar suelta el vínculo', () {
      final p = deEjemplo();
      final pergamino = objeto(p, 'Pergamino de nivel 4');
      expect(pergamino.equipado, isFalse);
      p.vincular(pergamino, true);
      expect(pergamino.vinculado, isTrue);
      expect(pergamino.equipado, isTrue);
      p.equipar(pergamino, false);
      expect(pergamino.vinculado, isFalse);
    });

    test('lo que no requiere vínculo no se puede vincular', () {
      final p = deEjemplo();
      final daga = objeto(p, 'Daga');
      p.vincular(daga, true);
      expect(daga.vinculado, isFalse);
    });

    test('no hay tope: la app solo cuenta', () {
      final p = deEjemplo();
      for (var i = 0; i < 6; i++) {
        final o = Objeto(
          personaje: 'Mamacita',
          nombre: 'Anillo $i',
          requiereVinculo: true,
        );
        p.anadirObjeto(o);
        p.vincular(o, true);
      }
      expect(p.vinculadosDe('Mamacita'), 7);
    });
  });

  group('Mover, vender y comprar', () {
    test('mover todo cambia de dueño, desequipa y suelta el vínculo', () {
      final p = deEjemplo();
      final amuleto = objeto(p, 'Amuleto');
      final antes = p.objetos.length;
      p.mover(amuleto, 'Irles', 1);
      expect(amuleto.personaje, 'Irles');
      expect(amuleto.equipado, isFalse);
      expect(amuleto.vinculado, isFalse);
      expect(p.objetos.length, antes);
    });

    test('mover una parte deja el resto y crea una fila en el destino', () {
      final p = deEjemplo();
      final antorchas = objeto(p, 'Antorchas');
      p.mover(antorchas, 'Baúl', 4);
      expect(antorchas.cantidad, 6);
      expect(antorchas.personaje, 'Mamacita');
      final enBaul = p.objetosDe('Baúl').firstWhere(
        (o) => o.nombre == 'Antorchas',
      );
      expect(enBaul.cantidad, 4);
      expect(enBaul.id, isNot(antorchas.id));
    });

    test('vender todo: cobra y lo marca como vendido', () {
      final p = deEjemplo();
      final saldo = p.saldoDe('Mamacita');
      final daga = objeto(p, 'Daga');
      p.vender(daga, 2, aCobre(4, 0, 0));
      expect(daga.estado, 'vendido');
      expect(daga.zona, Zona.historico);
      expect(p.saldoDe('Mamacita'), saldo + 400);
    });

    test('vender una parte: cobra y baja la cantidad', () {
      final p = deEjemplo();
      final virotes = objeto(p, 'Virotes para ballesta');
      p.vender(virotes, 8, 80);
      expect(virotes.cantidad, 10);
      expect(virotes.estado, 'activo');
    });

    test('comprar apunta el objeto y descuenta el dinero', () {
      final p = deEjemplo();
      final saldo = p.saldoDe('Mamacita');
      p.comprar(
        Objeto(personaje: 'Mamacita', nombre: 'Cuerda', cantidad: 2),
        aCobre(2, 0, 0),
      );
      expect(p.objetosDe('Mamacita').any((o) => o.nombre == 'Cuerda'), isTrue);
      expect(p.saldoDe('Mamacita'), saldo - 200);
      expect(p.movimientosDe('Mamacita').first.concepto, 'Compra: Cuerda ×2');
    });

    test('la cantidad no baja de 1', () {
      final p = deEjemplo();
      final estoque = objeto(p, 'Estoque');
      p.cambiarCantidad(estoque, -5);
      expect(estoque.cantidad, 1);
    });
  });

  group('Personajes', () {
    test('el baúl va al final y los archivados no salen', () {
      final p = deEjemplo();
      expect(p.seleccionables.map((x) => x.nombre), [
        'Mamacita',
        'Irles',
        'Baúl',
      ]);
      p.guardarPersonaje(
        p.porNombre('Irles'),
        nombre: 'Irles',
        tipo: 'personaje',
        activo: false,
      );
      expect(p.seleccionables.map((x) => x.nombre), ['Mamacita', 'Baúl']);
    });

    test('renombrar arrastra el nombre a todo lo que tiene', () {
      final p = deEjemplo();
      final objetos = p.objetosDe('Mamacita').length;
      final saldo = p.saldoDe('Mamacita');
      expect(
        p.guardarPersonaje(
          p.porNombre('Mamacita'),
          nombre: 'Doña Mamá',
          tipo: 'personaje',
        ),
        isNull,
      );
      expect(p.objetosDe('Mamacita'), isEmpty);
      expect(p.objetosDe('Doña Mamá').length, objetos);
      expect(p.saldoDe('Doña Mamá'), saldo);
    });

    test('no puede haber dos con el mismo nombre', () {
      final p = deEjemplo();
      expect(
        p.guardarPersonaje(null, nombre: ' mamacita', tipo: 'personaje'),
        isNotNull,
      );
      expect(p.guardarPersonaje(null, nombre: '  ', tipo: 'personaje'),
          isNotNull);
    });

    test('quien tiene cosas apuntadas no se borra', () {
      final p = deEjemplo();
      expect(p.borrarPersonaje(p.porNombre('Mamacita')!), isFalse);
      p.guardarPersonaje(null, nombre: 'Nuevo', tipo: 'personaje');
      expect(p.borrarPersonaje(p.porNombre('Nuevo')!), isTrue);
    });

    test('el elegido siempre existe, aunque se archive', () {
      final p = deEjemplo();
      final irles = p.porNombre('Irles')!;
      p.elegir(irles);
      expect(p.actual, irles);
      p.guardarPersonaje(irles,
          nombre: 'Irles', tipo: 'personaje', activo: false);
      expect(p.actual?.nombre, 'Mamacita');
    });
  });

  group('Guardar', () {
    test('lo guardado se vuelve a leer igual', () async {
      final almacen = AlmacenMemoria();
      final p = Partida(almacen)..importar(partidaDeEjemplo());
      p.equipar(objeto(p, 'Daga'), true);
      await p.guardarYa();

      final otra = await Partida.cargar(almacen);
      expect(otra.objetos.length, p.objetos.length);
      expect(objeto(otra, 'Daga').equipado, isTrue);
      expect(objeto(otra, 'Daga').id, objeto(p, 'Daga').id);
      expect(otra.saldoDe('Mamacita'), p.saldoDe('Mamacita'));
    });

    test('las pestañas que la app aún no maneja no se pierden', () async {
      final almacen = AlmacenMemoria();
      final p = Partida(almacen)
        ..importar({
          ...partidaDeEjemplo(),
          'CONJUROS': [
            {'ID': 'c1', 'Personaje': 'Mamacita', 'Nombre': 'Tronada'},
          ],
          'FICHA': [
            {
              'Personaje': 'Mamacita',
              'Campo': 'Clase de armadura',
              'Valor': '15+1 capa',
            },
          ],
        });
      // La ficha se enseña tal cual está escrita: no calcula nada.
      expect(p.dato('Mamacita', 'Clase de armadura'), '15+1 capa');
      p.guardarPersonaje(p.porNombre('Mamacita'),
          nombre: 'Mama', tipo: 'personaje');
      await p.guardarYa();

      final json = jsonDecode(almacen.texto!) as Map<String, dynamic>;
      expect((json['CONJUROS'] as List).single['Personaje'], 'Mama');
      final otra = await Partida.cargar(almacen);
      expect(otra.dato('Mama', 'Clase de armadura'), '15+1 capa');
    });

    test('un fichero estropeado no impide abrir la app', () async {
      final p = await Partida.cargar(AlmacenMemoria('{esto no es json'));
      expect(p.vacia, isTrue);
    });
  });
}
