import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/main.dart';

void main() {
  testWidgets('la app arranca y muestra el título', (tester) async {
    await tester.pumpWidget(const FruitsdokuApp());
    expect(find.text('Fruitsdoku'), findsOneWidget);
  });
}
