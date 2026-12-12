// Modelo de los niveles (levels/<dificultad>.json, versión 2; SPEC 07).

// Dificultades; los nombres coinciden con las claves del JSON.
enum Difficulty { easy, medium, hard, superHard }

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

  final String id; // huella del tablero, 8 dígitos hexadecimales
  final Difficulty difficulty;
  // Posición entre los niveles de su dificultad y tamaño (orden por puntuación).
  final int index;
  final int size; // 6..12
  final List<int> board; // plano, fila mayor, ids de región 0..size-1
  final List<int> solution; // columna por fila (no se usa para validar)
  final int steps;
  final int?
  score; // puntuación de dificultad (SPEC 04); opcional y no se muestra
}

// Contenido completo de los niveles: un archivo por dificultad.
class LevelsFile {
  LevelsFile({required this.levels})
    : _byId = {
        for (final list in levels.values)
          for (final level in list) level.id: level,
      };

  static const supportedVersion = 2;

  final Map<Difficulty, List<Level>> levels;
  final Map<String, Level> _byId;

  // Niveles agrupados por dificultad y tamaño, en el orden del archivo.
  late final Map<(Difficulty, int), List<Level>> _bySize = () {
    final groups = <(Difficulty, int), List<Level>>{};
    for (final list in levels.values) {
      for (final level in list) {
        (groups[(level.difficulty, level.size)] ??= []).add(level);
      }
    }
    return groups;
  }();

  // Niveles de una dificultad y un tamaño; vacía si no hay ninguno.
  List<Level> levelsOf(Difficulty difficulty, int size) =>
      _bySize[(difficulty, size)] ?? const [];

  // Tamaños con algún nivel en una dificultad, de menor a mayor.
  List<int> sizesOf(Difficulty difficulty) =>
      {for (final level in levels[difficulty]!) level.size}.toList()..sort();

  // Busca un nivel por id; devuelve null si no existe.
  Level? byId(String id) => _byId[id];

  // Parsea los JSON ya decodificados, uno por dificultad. Lanza
  // LevelsFormatException si alguno no es válido.
  factory LevelsFile.fromJsons(Map<Difficulty, Object?> jsons) {
    final levels = <Difficulty, List<Level>>{};
    final ids = <String>{};
    for (final difficulty in Difficulty.values) {
      levels[difficulty] = _parseFile(jsons[difficulty], difficulty, ids);
    }
    return LevelsFile(levels: levels);
  }

  static List<Level> _parseFile(
    Object? json,
    Difficulty difficulty,
    Set<String> ids,
  ) {
    if (json is! Map<String, dynamic>) {
      throw LevelsFormatException(
        '${difficulty.name}: la raíz no es un objeto',
      );
    }
    if (json['version'] != supportedVersion) {
      throw LevelsFormatException(
        '${difficulty.name}: versión no soportada: ${json['version']}',
      );
    }
    if (json['difficulty'] != difficulty.name) {
      throw LevelsFormatException(
        '${difficulty.name}: difficulty no coincide: ${json['difficulty']}',
      );
    }
    final rawList = json['levels'];
    if (rawList is! List) {
      throw LevelsFormatException('${difficulty.name}: falta "levels"');
    }
    // Cuántos niveles van de cada tamaño, para numerarlos por separado.
    final counts = <int, int>{};
    final parsed = <Level>[];
    for (var i = 0; i < rawList.length; i++) {
      parsed.add(_parseLevel(rawList[i], difficulty, i, counts, ids));
    }
    return parsed;
  }

  static Level _parseLevel(
    Object? raw,
    Difficulty difficulty,
    int position,
    Map<int, int> counts,
    Set<String> ids,
  ) {
    if (raw is! Map<String, dynamic>) {
      throw LevelsFormatException(
        '${difficulty.name}[$position] no es un objeto',
      );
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
      throw LevelsFormatException('${difficulty.name}[$position] mal formado');
    }
    if (!ids.add(id)) {
      throw LevelsFormatException('id repetido: $id');
    }
    return Level(
      id: id,
      difficulty: difficulty,
      index: counts.update(size, (n) => n + 1, ifAbsent: () => 0),
      size: size,
      board: board,
      solution: solution,
      steps: steps,
      score: score as int?,
    );
  }

  // Convierte «1,2,3» en [1, 2, 3]; devuelve null si no es una lista de enteros.
  static List<int>? _intList(Object? raw) {
    if (raw is! String || raw.isEmpty) return null;
    final parts = raw.split(',');
    final values = <int>[];
    for (final part in parts) {
      final value = int.tryParse(part);
      if (value == null) return null;
      values.add(value);
    }
    return List<int>.unmodifiable(values);
  }
}
