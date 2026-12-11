// Modelo de los niveles generados en SPEC 01 (levels/levels.json, versión 1).

// Dificultades; los nombres coinciden con las claves del JSON.
enum Difficulty { easy, medium, hard }

// Error de formato al leer el archivo de niveles.
class LevelsFormatException implements Exception {
  LevelsFormatException(this.message);
  final String message;

  @override
  String toString() => 'LevelsFormatException: $message';
}

class Level {
  const Level({
    required this.id,
    required this.difficulty,
    required this.index,
    required this.size,
    required this.board,
    required this.solution,
    required this.steps,
    this.score,
  });

  final String id; // "easy-01" … "hard-30"
  final Difficulty difficulty;
  final int index; // 0..29, posición dentro de su dificultad
  final int size; // 6..10
  final List<int> board; // plano, fila mayor, ids de región 0..size-1
  final List<int> solution; // columna por fila (no se usa para validar)
  final int steps;
  final int? score; // puntuación de dificultad (SPEC 04); opcional y no se muestra
}

// Contenido completo del archivo de niveles.
class LevelsFile {
  const LevelsFile({required this.seed, required this.levels});

  static const supportedVersion = 1;

  final int seed;
  final Map<Difficulty, List<Level>> levels;

  // Busca un nivel por id; devuelve null si no existe.
  Level? byId(String id) {
    for (final list in levels.values) {
      for (final level in list) {
        if (level.id == id) return level;
      }
    }
    return null;
  }

  // Parsea el JSON ya decodificado. Lanza LevelsFormatException si no es válido.
  factory LevelsFile.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw LevelsFormatException('la raíz no es un objeto');
    }
    if (json['version'] != supportedVersion) {
      throw LevelsFormatException('versión no soportada: ${json['version']}');
    }
    final seed = json['seed'];
    final rawLevels = json['levels'];
    if (seed is! int || rawLevels is! Map<String, dynamic>) {
      throw LevelsFormatException('faltan "seed" o "levels"');
    }

    final levels = <Difficulty, List<Level>>{};
    for (final difficulty in Difficulty.values) {
      final rawList = rawLevels[difficulty.name];
      if (rawList is! List) {
        throw LevelsFormatException('falta la dificultad ${difficulty.name}');
      }
      levels[difficulty] = [
        for (var i = 0; i < rawList.length; i++)
          _parseLevel(rawList[i], difficulty, i),
      ];
    }
    return LevelsFile(seed: seed, levels: levels);
  }

  static Level _parseLevel(Object? raw, Difficulty difficulty, int index) {
    if (raw is! Map<String, dynamic>) {
      throw LevelsFormatException('${difficulty.name}[$index] no es un objeto');
    }
    final id = raw['id'];
    final size = raw['size'];
    final steps = raw['steps'];
    final score = raw['score'];
    final board = _intList(raw['board']);
    final solution = _intList(raw['solution']);
    if (id is! String ||
        size is! int ||
        steps is! int ||
        board == null ||
        solution == null ||
        board.length != size * size ||
        solution.length != size ||
        (score != null && score is! int)) {
      throw LevelsFormatException('${difficulty.name}[$index] mal formado');
    }
    return Level(
      id: id,
      difficulty: difficulty,
      index: index,
      size: size,
      board: board,
      solution: solution,
      steps: steps,
      score: score as int?,
    );
  }

  static List<int>? _intList(Object? raw) {
    if (raw is! List || raw.any((item) => item is! int)) return null;
    return List<int>.unmodifiable(raw.cast<int>());
  }
}
