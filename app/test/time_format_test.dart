import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/logic/time_format.dart';

void main() {
  test('menos de una hora usa m:ss', () {
    expect(formatElapsed(Duration.zero), '0:00');
    expect(formatElapsed(const Duration(seconds: 7)), '0:07');
    expect(formatElapsed(const Duration(seconds: 754)), '12:34');
  });

  test('desde una hora usa h:mm:ss', () {
    expect(formatElapsed(const Duration(seconds: 3600)), '1:00:00');
    expect(formatElapsed(const Duration(seconds: 3723)), '1:02:03');
  });

  test('los segundos se truncan', () {
    expect(formatElapsed(const Duration(milliseconds: 59900)), '0:59');
  });
}
