import '../logic/board_rules.dart' show CellMark;
import '../models/fruit.dart';
import '../models/level.dart';

// Tablero de ejemplo de 5×5, escrito a mano. Solo es una ilustración: no pasa
// por ValidateBoard (que exige N ≥ 6). Cada región tiene un aguacate de la
// solución: (0,1), (1,3), (2,0), (3,2) y (4,4).
const tutorialBoard = <int>[
  0, 0, 0, 1, 1, //
  2, 0, 1, 1, 1, //
  2, 2, 3, 3, 1, //
  2, 3, 3, 3, 4, //
  2, 3, 4, 4, 4, //
];

// Nivel ficticio que dibuja los mini tableros con las reglas del juego.
const tutorialLevel = Level(
  id: 'tutorial',
  difficulty: Difficulty.easy,
  index: 0,
  size: 5,
  board: tutorialBoard,
  solution: [1, 3, 0, 2, 4],
  steps: 0,
);

// Una página del tutorial: texto y marcas del tablero de ejemplo.
class TutorialPage {
  const TutorialPage({
    required this.title,
    required this.body,
    this.board = tutorialBoard,
    required this.cells,
  });

  final String title;
  final String body;
  final List<int> board; // 5×5, ids de región 0..4
  final List<CellMark> cells; // marcas del ejemplo
}

// Tablero de 25 celdas con aguacates y X en los índices dados.
List<CellMark> _marks({List<int> avocados = const [], List<int> crosses = const []}) => [
  for (var i = 0; i < 25; i++)
    if (avocados.contains(i))
      CellMark.avocado
    else if (crosses.contains(i))
      CellMark.cross
    else
      CellMark.empty,
];

// Índices de la solución: (fila × 5 + columna).
const _solution = [1, 8, 10, 17, 24];

// Las páginas, con los textos referidos a la fruta elegida.
List<TutorialPage> tutorialPagesFor(Fruit fruit) {
  final Fruit(:singular, :plural, :un, :el, :feminine) = fruit;
  return [
    TutorialPage(
      title: '${feminine ? 'Una' : 'Un'} $singular por fila y columna',
      body: 'Cada fila y cada columna tiene exactamente $un $singular.',
      cells: _marks(avocados: const [1, 8, 10]),
    ),
    TutorialPage(
      title: '${feminine ? 'Una' : 'Uno'} por región',
      body: 'Cada región de color tiene exactamente $un $singular.',
      cells: _marks(avocados: _solution),
    ),
    TutorialPage(
      title: 'Sin tocarse en diagonal',
      body:
          'Dos $plural nunca se tocan, tampoco en diagonal. '
          '${feminine ? 'Las' : 'Los'} que chocan se ven en rojo, con $el $singular triste.',
      cells: _marks(avocados: const [8, 12]),
    ),
    TutorialPage(
      title: 'Cómo se marca',
      body:
          'Un toque pone una X, otro $un $singular y otro vacía la celda. '
          'La X sirve para descartar. Desliza para poner varias X, o empieza en '
          'una X para borrarlas.',
      cells: _marks(avocados: const [1], crosses: const [0, 2, 5, 6, 7]),
    ),
    TutorialPage(
      title: 'Conflictos y victoria',
      body:
          '${feminine ? 'Las' : 'Los'} $plural que rompen una regla se ven en rojo. '
          'Se gana con ${feminine ? 'todas las' : 'todos los'} $plural '
          '${feminine ? 'colocadas' : 'colocados'} y sin conflictos. '
          'El contador y el cronómetro te ayudan a seguir la partida.',
      cells: _marks(avocados: _solution),
    ),
  ];
}
