import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/services/levels_repository.dart';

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
