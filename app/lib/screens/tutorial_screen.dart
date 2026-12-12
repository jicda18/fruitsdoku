import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/board_rules.dart' show CellMark;
import '../services/audio_engine.dart';
import '../state/audio_controller.dart';
import '../state/fruit_prefs_controller.dart';
import '../state/game_controller.dart';
import '../theme/motion.dart';
import '../tutorial/tutorial_pages.dart';
import '../widgets/board_view.dart';
import '../widgets/brand_app_bar.dart';

const _pageDuration = Duration(milliseconds: 300);
const _boardMaxSide = 300.0;

// Tutorial de reglas: páginas deslizables con un mini tablero de ejemplo.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final PageController _controller = PageController();
  int _page = 0;


  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _tap() => context.read<AudioController>().play(Sfx.tap);

  void _close() {
    _tap();
    Navigator.of(context).pop();
  }

  void _next() {
    _tap();
    // Con «reducir movimiento» se salta de página sin animación.
    if (reduceMotion(context)) {
      _controller.jumpToPage(_page + 1);
    } else {
      _controller.nextPage(duration: _pageDuration, curve: Curves.easeInOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = tutorialPagesFor(context.watch<FruitPrefsController>().fruit);
    final isLast = _page == pages.length - 1;
    return Scaffold(
      appBar: const BrandAppBar(subtitle: 'Cómo se juega'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    key: const ValueKey('tutorial-pages'),
                    controller: _controller,
                    itemCount: pages.length,
                    onPageChanged: (page) => setState(() => _page = page),
                    itemBuilder: (context, index) => _TutorialPageView(page: pages[index]),
                  ),
                ),
                _Dots(count: pages.length, current: _page),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // En la última página no hay nada que saltar.
                      if (isLast)
                        const SizedBox.shrink()
                      else
                        TextButton(
                          key: const ValueKey('tutorial-skip'),
                          onPressed: _close,
                          child: const Text('Saltar'),
                        ),
                      if (isLast)
                        FilledButton(
                          key: const ValueKey('tutorial-done'),
                          onPressed: _close,
                          child: const Text('¡A jugar!'),
                        )
                      else
                        FilledButton(
                          key: const ValueKey('tutorial-next'),
                          onPressed: _next,
                          child: const Text('Siguiente'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Contenido de una página: título, texto y mini tablero.
class _TutorialPageView extends StatelessWidget {
  const _TutorialPageView({required this.page});

  final TutorialPage page;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        children: [
          Text(
            page.title,
            key: const ValueKey('tutorial-title'),
            style: textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(page.body, style: textTheme.bodyLarge, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _boardMaxSide, maxHeight: _boardMaxSide),
            child: AspectRatio(aspectRatio: 1, child: _ExampleBoard(cells: page.cells)),
          ),
        ],
      ),
    );
  }
}

// Mini tablero de solo lectura: reutiliza BoardView con un GameController del
// nivel ficticio, así los conflictos salen de las mismas reglas que el juego.
class _ExampleBoard extends StatefulWidget {
  const _ExampleBoard({required this.cells});

  final List<CellMark> cells;

  @override
  State<_ExampleBoard> createState() => _ExampleBoardState();
}

class _ExampleBoardState extends State<_ExampleBoard> {
  late final GameController _game = GameController(tutorialLevel, initialCells: widget.cells);

  @override
  void dispose() {
    _game.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: _game,
    child: const BoardView(enabled: false),
  );
}

// Puntos de página.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      key: const ValueKey('tutorial-dots'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            key: ValueKey('tutorial-dot-$i'),
            duration: motionDuration(context, const Duration(milliseconds: 200)),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == current ? 20 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == current ? colors.primary : colors.outlineVariant,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
