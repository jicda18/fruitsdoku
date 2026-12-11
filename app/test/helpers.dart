import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/main.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/services/levels_repository.dart';
import 'package:fruitsdoku/services/progress_store.dart';

// Repositorio que devuelve niveles ya cargados, para no depender de E/S real
// dentro del reloj simulado de los widget tests.
class PreloadedLevelsRepository extends LevelsRepository {
  PreloadedLevelsRepository(this.file);

  final LevelsFile file;

  @override
  Future<LevelsFile> load() async => file;
}

// Carga el asset real fuera del reloj simulado.
Future<LevelsFile> loadRealLevels(WidgetTester tester) async =>
    (await tester.runAsync(() => LevelsRepository().load()))!;

// Monta la app completa con los niveles reales y el store sobre
// SharedPreferences (que los tests inicializan con setMockInitialValues).
Future<LevelsFile> pumpApp(WidgetTester tester) async {
  final levels = await loadRealLevels(tester);
  await tester.pumpWidget(
    FruitsdokuApp(
      levelsRepository: PreloadedLevelsRepository(levels),
      progressStore: ProgressStore(),
    ),
  );
  await tester.pumpAndSettle();
  return levels;
}
