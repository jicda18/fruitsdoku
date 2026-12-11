import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/main.dart';

import 'helpers.dart';

void main() {
  testWidgets('la app arranca y muestra el título', (tester) async {
    final levels = await loadRealLevels(tester);
    await tester.pumpWidget(FruitsdokuApp(levelsRepository: PreloadedLevelsRepository(levels)));
    await tester.pumpAndSettle();
    expect(find.text('Fruitsdoku'), findsOneWidget);
  });
}
