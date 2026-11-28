import 'package:approl/ajustes.dart';
import 'package:approl/dados/modelos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('los modelos de dado tienen identificador y nombre distintos', () {
    expect(modelosDeDado.length, greaterThanOrEqualTo(10));
    expect(modelosDeDado.map((m) => m.id).toSet().length, modelosDeDado.length);
    expect(
      modelosDeDado.map((m) => m.nombre).toSet().length,
      modelosDeDado.length,
    );
  });

  test('de serie salen los primeros; un modelo que ya no existe no rompe', () {
    expect(modeloDeDado(null), modelosDeDado.first);
    expect(modeloDeDado('de-plastilina'), modelosDeDado.first);
    expect(modeloDeDado('galaxia').nombre, 'Galaxia');
  });

  test('el juego elegido se guarda para la próxima vez', () async {
    SharedPreferences.setMockInitialValues({});
    final ajustes = await Ajustes.cargar();
    expect(ajustes.dado.id, modelosDeDado.first.id);

    var avisos = 0;
    ajustes.addListener(() => avisos++);
    ajustes.dado = modeloDeDado('dragon');
    expect(avisos, 1);
    // Elegir el mismo otra vez no repinta nada.
    ajustes.dado = modeloDeDado('dragon');
    expect(avisos, 1);

    final otraVez = await Ajustes.cargar();
    expect(otraVez.dado.id, 'dragon');
  });

  test('los números se leen: contrastan con el color del dado', () {
    // Luminancia relativa, como la mide la norma de accesibilidad.
    double contraste(double a, double b) =>
        (a > b ? a + 0.05 : b + 0.05) / (a > b ? b + 0.05 : a + 0.05);
    for (final m in modelosDeDado) {
      final numero = m.numero.computeLuminance();
      // Contra el tono medio de la cara, que es donde va pintado.
      final cara = (m.clara.computeLuminance() * 0.6 +
          m.oscura.computeLuminance() * 0.4);
      expect(
        contraste(numero, cara),
        greaterThan(3),
        reason: '${m.nombre}: el número apenas se distingue',
      );
    }
  });
}
