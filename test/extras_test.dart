import 'package:approl/datos/modelo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('«14+1 (laúd)»: 15, no 141', () {
    final n = numeroConExtras('14+1 (laúd)')!;
    expect(n.base, 14);
    expect(n.total, 15);
    expect(n.extra, '+1 (laúd)');
  });
}
