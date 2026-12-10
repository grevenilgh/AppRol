import 'dart:convert';

import 'package:approl/datos/modelo.dart';
import 'package:approl/datos/partida.dart';
import 'package:approl/ficha_page.dart';
import 'package:flutter_test/flutter_test.dart';

// Las reglas de conjuros, espacios de conjuro, notas y ficha: las mismas
// que la app web.

Partida deEjemplo() => Partida(AlmacenMemoria())..importar(partidaDeEjemplo());

Conjuro conjuro(Partida p, String nombre) =>
    p.conjuros.firstWhere((c) => c.nombre == nombre);

void main() {
  group('Espacios de conjuro', () {
    test('se apuntan los GASTADOS; los libres son el resto', () {
      final p = deEjemplo();
      final uno = p.ranurasDe('Mamacita').first;
      expect((uno.nivel, uno.total, uno.usadas, uno.libres), (1, 4, 1, 3));
    });

    test('gastar y recuperar no se salen de entre 0 y el total', () {
      final p = deEjemplo();
      final uno = p.ranurasDe('Mamacita').first;
      p.gastarRanura(uno, 10);
      expect(uno.libres, 0);
      p.gastarRanura(uno, -10);
      expect(uno.libres, 4);
    });

    test('lanzar gasta el primer espacio libre de su nivel o más alto', () {
      final p = deEjemplo();
      final hechizar = conjuro(p, 'Hechizar persona'); // nivel 1
      final uno = p.ranurasDe('Mamacita')[0];
      final dos = p.ranurasDe('Mamacita')[1];
      expect(p.lanzar(hechizar), 1);
      expect(p.lanzar(hechizar), 1);
      expect(p.lanzar(hechizar), 1);
      expect(uno.libres, 0);
      // Sin espacios de nivel 1, tira de uno de nivel 2.
      expect(p.lanzar(hechizar), 2);
      expect(dos.libres, 2);
    });

    test('un truco no gasta nada, y sin espacios no se puede lanzar', () {
      final p = deEjemplo();
      expect(p.lanzar(conjuro(p, 'Burla cruel')), 0);
      expect(p.ranurasDe('Mamacita').first.usadas, 1);
      for (final r in p.ranurasDe('Irles')) {
        p.gastarRanura(r, 9);
      }
      expect(p.lanzar(conjuro(p, 'Bola de fuego')), isNull);
    });

    test('el descanso largo los recupera todos, solo los suyos', () {
      final p = deEjemplo();
      p.descansoLargo('Mamacita');
      expect(p.ranurasDe('Mamacita').every((r) => r.usadas == 0), isTrue);
      expect(p.ranurasDe('Irles').first.usadas, 2);
    });

    test('bajar el total recorta lo gastado, y a cero el nivel no sale', () {
      final p = deEjemplo();
      final uno = p.ranurasDe('Irles').first; // 4 y 2 gastados
      p.ponerRanuras('Irles', 1, 1);
      expect((uno.total, uno.usadas), (1, 1));
      p.ponerRanuras('Irles', 1, 0);
      expect(p.ranurasDe('Irles').map((r) => r.nivel), [2, 3]);
      p.ponerRanuras('Irles', 5, 2);
      expect(p.ranurasDe('Irles').map((r) => r.nivel), [2, 3, 5]);
    });
  });

  group('Conjuros', () {
    test('dar uno del Libro lo COPIA, y no dos veces', () {
      final p = deEjemplo();
      final deLibro = Conjuro(
        nombre: 'Detectar magia',
        nivel: 1,
        ritual: true,
        clases: 'Bardo, Mago',
        fuente: 'SRD',
      );
      expect(p.darConjuro('Irles', deLibro), isTrue);
      expect(p.darConjuro('Irles', deLibro), isFalse);
      final suyo = conjuro(p, 'Detectar magia');
      expect(suyo.personaje, 'Irles');
      expect(suyo.id, isNot(deLibro.id));
      expect(suyo.ritual, isTrue);
      // Corregir el suyo no toca el del Libro.
      suyo.descripcion = 'Mi versión';
      expect(deLibro.descripcion, '');
    });

    test('el CATALOGO del Excel se ignora y sus conjuros no se tocan', () async {
      final almacen = AlmacenMemoria();
      final p = Partida(almacen)
        ..importar({
          ...partidaDeEjemplo(),
          'CATALOGO': [
            {'Nombre': 'Luz', 'Nivel': 0, 'Clases': 'Bardo, Clérigo'},
          ],
        });
      final antes = [for (final c in p.conjuros) c.nombre];
      expect(antes, isNotEmpty);
      await p.guardarYa();
      expect(jsonDecode(almacen.texto!), isNot(contains('CATALOGO')));
      // Al volver a abrir siguen todos los de sus personajes.
      final otra = await Partida.cargar(almacen);
      expect([for (final c in otra.conjuros) c.nombre], antes);
    });

    test('los que no están en el Libro son «personalizados»', () {
      final p = deEjemplo();
      final suyos = p.conjurosDe('Mamacita');
      // Sin el Libro cargado no se marca nada.
      expect(suyos.any(p.esPersonalizado), isFalse);
      p.usarConjurosOficiales([Conjuro(nombre: suyos.first.nombre)]);
      expect(p.esPersonalizado(suyos.first), isFalse);
      expect(suyos.skip(1).every(p.esPersonalizado), isTrue);
    });
  });

  group('Notas', () {
    test('las fijadas arriba y luego de la más nueva a la más vieja', () {
      final p = Partida(AlmacenMemoria())
        ..importar({
          'PERSONAJES': [
            {'Nombre': 'Ana'},
          ],
          'NOTAS': [
            {'Personaje': 'Ana', 'Fecha': '2024-01-01', 'Titulo': 'vieja'},
            {'Personaje': 'Ana', 'Fecha': '2024-03-01', 'Titulo': 'nueva'},
            {
              'Personaje': 'Ana',
              'Fecha': '2023-01-01',
              'Titulo': 'fijada',
              'Fijada': true,
            },
          ],
        });
      expect(p.notasDe('Ana').map((n) => n.titulo), [
        'fijada',
        'nueva',
        'vieja',
      ]);
      expect(p.notasDe('ana', texto: 'NUE').single.titulo, 'nueva');
    });

    test('la primera nota del grupo crea su fila, que no es un personaje', () {
      final p = Partida(AlmacenMemoria())
        ..importar({
          'PERSONAJES': [
            {'Nombre': 'Ana'},
          ],
        });
      p.anadirNota(Nota(personaje: Partida.grupo, titulo: 'Misión'));
      p.anadirNota(Nota(personaje: Partida.grupo, titulo: 'Otra'));
      expect(p.personajes.where((x) => x.tipo == 'grupo').length, 1);
      expect(p.seleccionables.map((x) => x.nombre), ['Ana']);
      expect(p.notasDe(Partida.grupo).length, 2);
    });
  });

  group('Ficha', () {
    test('no calcula nada: el valor es el texto que se escribió', () {
      final p = deEjemplo();
      expect(p.dato('Mamacita', 'Clase de armadura'), '15+1');
      p.ponerDato('Mamacita', 'Combate', 'Clase de armadura', '15+1 capa');
      expect(p.dato('mamacita', 'clase de armadura'), '15+1 capa');
    });

    test('lo corregido a mano queda marcado, y lo nuevo también', () {
      final p = Partida(AlmacenMemoria())
        ..importar({
          'PERSONAJES': [
            {'Nombre': 'Ana'},
          ],
          'FICHA': [
            {
              'Personaje': 'Ana',
              'Bloque': 'Combate',
              'Campo': 'Velocidad',
              'Valor': '30.0',
              'Orden': '13.0',
              'Origen': 'pdf',
            },
          ],
        });
      final velocidad = p.lineaFicha('Ana', 'Velocidad')!;
      expect((velocidad.valor, velocidad.orden, velocidad.aMano), (
        '30',
        13,
        false,
      ));
      p.ponerDato('Ana', 'Combate', 'Velocidad', '35');
      expect(velocidad.aMano, isTrue);
      p.ponerDato('Ana', 'Otros', 'Apodo', 'La Roja');
      final apodo = p.lineaFicha('Ana', 'Apodo')!;
      expect((apodo.aMano, apodo.orden), (true, 999));
      // Lo importado va en su orden y lo añadido, al final.
      expect(p.fichaDe('Ana').map((f) => f.campo), ['Velocidad', 'Apodo']);
    });

    test('los contadores: puntos de golpe, inspiración y muerte', () {
      final p = deEjemplo();
      // Los actuales no existen aún: parten de los máximos (63).
      p.sumarContador('Mamacita', pgActuales, -5);
      expect(p.dato('Mamacita', pgActuales), '58');
      p.sumarContador('Mamacita', pgActuales, -100);
      expect(p.dato('Mamacita', pgActuales), '0');
      // La inspiración no viene en la hoja: se crea al usarla.
      expect(p.lineaFicha('Mamacita', inspiracion), isNull);
      p.sumarContador('Mamacita', inspiracion, 1);
      expect(p.contador('Mamacita', inspiracion), 1);
      expect(p.lineaFicha('Mamacita', inspiracion)!.bloque, 'Combate');
      p.ponerContador('Mamacita', fallosMuerte, 2);
      expect(p.contador('Mamacita', fallosMuerte), 2);
    });

    test('el número de un texto es con el que empieza', () {
      expect(Partida.numeroDe('63'), 63);
      expect(Partida.numeroDe('+3'), 3);
      expect(Partida.numeroDe('-1 ; +1 capa'), -1);
      expect(Partida.numeroDe('15+1 capa'), 15);
      expect(Partida.numeroDe('dos'), 0);
      expect(Partida.numeroDe(''), 0);
    });

    test('«16 (+3)» se parte en dos para el medallón; lo demás, entero', () {
      expect(partirAtributo('16 (+3)'), ('+3', '16'));
      expect(partirAtributo('8 (-1)'), ('-1', '8'));
      expect(partirAtributo('16'), ('16', ''));
      expect(partirAtributo('16 +3 por el cinturón'), (
        '16 +3 por el cinturón',
        '',
      ));
      expect(partirAtributo(''), ('—', ''));
    });
  });

  group('Salvaciones y habilidades', () {
    test('el valor se reparte en número, competencia y extra', () {
      expect(partirTirada('+6 · competente;+1 capa'), (
        mod: '+6',
        competente: true,
        extra: '+1 capa',
      ));
      expect(partirTirada('-1 ; +1 capa'), (
        mod: '-1',
        competente: false,
        extra: '+1 capa',
      ));
      expect(partirTirada('2;+1'), (mod: '2', competente: false, extra: '+1'));
      expect(partirTirada('+5 · competente; +3'), (
        mod: '+5',
        competente: true,
        extra: '+3',
      ));
      expect(partirTirada('+5 · competente'), (
        mod: '+5',
        competente: true,
        extra: '',
      ));
      // Sin separadores también se entiende.
      expect(partirTirada('+6 competente +1 capa'), (
        mod: '+6',
        competente: true,
        extra: '+1 capa',
      ));
      expect(partirTirada('+6; competente; +1 capa; +1 anillo'), (
        mod: '+6',
        competente: true,
        extra: '+1 capa · +1 anillo',
      ));
      expect(partirTirada(''), (mod: '', competente: false, extra: ''));
    });

    test('al tirar, los extras con signo se suman; los dados no', () {
      expect(sumaDeExtras('+1 capa'), 1);
      expect(sumaDeExtras('+1 capa · +1 anillo'), 2);
      expect(sumaDeExtras('+3'), 3);
      expect(sumaDeExtras('-1 maldición'), -1);
      expect(sumaDeExtras('−2 · +1 capa'), -1);
      expect(sumaDeExtras('+ 1 capa'), 1);
      // Sin signo no se sabe si suma: no se toca.
      expect(sumaDeExtras('ventaja contra hechizos'), 0);
      expect(sumaDeExtras('nivel 3'), 0);
      // Un dado no es un número fijo.
      expect(sumaDeExtras('+1d4 bendición'), 0);
      expect(sumaDeExtras('+1d4 bendición · +1 capa'), 1);
      expect(sumaDeExtras(''), 0);
    });

    test('las habilidades se ordenan sin contar el «(Des)»', () {
      expect(sinAtributo('T. con animales (Sab)'), 'T. con animales');
      expect(sinAtributo('Sigilo'), 'Sigilo');
    });
  });

  group('Renombrar, archivar y guardar', () {
    test('renombrar arrastra conjuros, espacios, notas y ficha', () {
      final p = deEjemplo();
      p.guardarPersonaje(
        p.porNombre('Mamacita'),
        nombre: 'Mama',
        tipo: 'personaje',
      );
      expect(p.conjurosDe('Mama').length, 6);
      expect(p.ranurasDe('Mama').length, 3);
      expect(p.notasDe('Mama').length, 2);
      expect(p.dato('Mama', 'Raza'), 'Semielfo');
      expect(p.conjurosDe('Mamacita'), isEmpty);
    });

    test('quien solo tiene espacios se puede borrar, y se van con él', () {
      final p = Partida(AlmacenMemoria())
        ..importar({
          'PERSONAJES': [
            {'Nombre': 'Ana'},
            {'Nombre': 'Luis'},
          ],
          'RANURAS': [
            {'Personaje': 'Ana', 'Nivel': 1, 'Total': 2},
          ],
          'NOTAS': [
            {'Personaje': 'Luis', 'Titulo': 'algo'},
          ],
        });
      expect(p.borrarPersonaje(p.porNombre('Luis')!), isFalse);
      expect(p.borrarPersonaje(p.porNombre('Ana')!), isTrue);
      expect(p.ranuras, isEmpty);
    });

    test('lo guardado se vuelve a leer igual, con las columnas de la hoja', () async {
      final almacen = AlmacenMemoria();
      final p = Partida(almacen)..importar(partidaDeEjemplo());
      p.lanzar(conjuro(p, 'Invisibilidad'));
      p.sumarContador('Mamacita', pgActuales, -3);
      await p.guardarYa();

      final json = jsonDecode(almacen.texto!) as Map<String, dynamic>;
      expect((json['CONJUROS'] as List).first.keys, containsAll([
        'ID',
        'Personaje',
        'Nombre',
        'Nivel',
        'Escuela',
        'Concentracion',
        'Ritual',
        'Preparado',
        'NombreEN',
      ]));
      expect((json['RANURAS'] as List).first.keys, [
        'ID',
        'Personaje',
        'Nivel',
        'Total',
        'Usadas',
      ]);
      expect((json['FICHA'] as List).first.keys, [
        'ID',
        'Personaje',
        'Bloque',
        'Campo',
        'Valor',
        'Orden',
        'Origen',
      ]);

      final otra = await Partida.cargar(almacen);
      expect(otra.conjuros.length, p.conjuros.length);
      expect(otra.ranurasDe('Mamacita')[1].usadas, 1);
      expect(otra.dato('Mamacita', pgActuales), '60');
      expect(otra.notas.length, p.notas.length);
      expect(otra.fichaDe('Mamacita').length, p.fichaDe('Mamacita').length);
    });
  });
}
