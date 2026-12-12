import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/unlock.dart';
import '../models/level.dart';
import '../services/audio_engine.dart';
import '../state/audio_controller.dart';
import '../state/progress_controller.dart';
import '../state/size_prefs_controller.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/brand_app_bar.dart';
import 'game_screen.dart';

const _tileDuration = Duration(milliseconds: 200);
const _tileStagger = Duration(milliseconds: 20);
// Solo las primeras fichas se animan, para que la entrada no dure en proporción al
// número de niveles.
const _animatedTiles = 30;

// Medidas de la cuadrícula, que también sirven para calcular el desplazamiento.
const _columns = 5;
const _gridSpacing = 10.0;
const _gridPadding = 16.0;
// Hueco bajo la última fila para que el botón flotante no la tape.
const _buttonSpace = 56.0;
const _scrollDuration = Duration(milliseconds: 400);

// Niveles de una dificultad: selector de tamaño de tablero y cuadrícula con los
// niveles de ese tamaño y su estado.
class LevelListScreen extends StatefulWidget {
  const LevelListScreen({super.key, required this.difficulty});

  final Difficulty difficulty;

  @override
  State<LevelListScreen> createState() => _LevelListScreenState();
}

class _LevelListScreenState extends State<LevelListScreen>
    with SingleTickerProviderStateMixin {
  // Una sola animación para la entrada escalonada de todas las fichas.
  late final AnimationController _entry = AnimationController(vsync: this);
  final ScrollController _scroll = ScrollController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entry.duration == null) _startEntry(_currentSize());
  }

  // Tamaño que se está mostrando.
  int _currentSize() => context.read<SizePrefsController>().sizeFor(
    widget.difficulty,
    context.read<ProgressController>().levelsFile.sizesOf(widget.difficulty),
  );

  // Lanza la entrada de las fichas de un tamaño.
  void _startEntry(int size) {
    final total = context
        .read<ProgressController>()
        .levelsFile
        .levelsOf(widget.difficulty, size)
        .length;
    final count = total < _animatedTiles ? total : _animatedTiles;
    _entry.duration =
        _tileDuration + _tileStagger * (count > 0 ? count - 1 : 0);
    if (reduceMotion(context)) {
      _entry.value = 1;
    } else {
      _entry.forward(from: 0);
    }
  }

  // Elige otro tamaño, que queda como el de partida de esta dificultad.
  void _selectSize(int size) {
    if (size == _currentSize()) return;
    context.read<AudioController>().play(Sfx.tap);
    _startEntry(size);
    context.read<SizePrefsController>().select(widget.difficulty, size);
  }

  @override
  void dispose() {
    _entry.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // Tramo de la animación global que corresponde a la ficha i.
  Animation<double> _tileAnimation(int i) {
    final total = _entry.duration!.inMicroseconds;
    final start = (_tileStagger * i).inMicroseconds / total;
    final end = (_tileStagger * i + _tileDuration).inMicroseconds / total;
    return CurvedAnimation(
      parent: _entry,
      curve: Interval(start, end.clamp(0, 1), curve: Curves.easeOutCubic),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressController>();
    final sizes = progress.levelsFile.sizesOf(widget.difficulty);
    final size = context.watch<SizePrefsController>().sizeFor(
      widget.difficulty,
      sizes,
    );
    return Scaffold(
      appBar: BrandAppBar(subtitle: difficultyLabels[widget.difficulty]!),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              _SizeSelector(
                sizes: sizes,
                selected: size,
                color: difficultyColors[widget.difficulty]!,
                onSelected: _selectSize,
              ),
              _SizeProgress(
                levels: progress.levelsFile.levelsOf(widget.difficulty, size),
                progress: progress,
                color: difficultyColors[widget.difficulty]!,
              ),
              Expanded(child: _grid(context, progress, size)),
            ],
          ),
        ),
      ),
    );
  }

  // Desplaza la cuadrícula hasta dejar arriba la fila de la ficha `index`, o
  // hasta el final si no queda tanto por debajo.
  void _scrollTo(int index, double rowExtent) {
    context.read<AudioController>().play(Sfx.tap);
    final offset = (index ~/ _columns * rowExtent).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    if (reduceMotion(context)) {
      _scroll.jumpTo(offset);
    } else {
      _scroll.animateTo(
        offset,
        duration: _scrollDuration,
        curve: Curves.easeInOutCubic,
      );
    }
  }

  Widget _grid(BuildContext context, ProgressController progress, int size) {
    final levels = progress.levelsFile.levelsOf(widget.difficulty, size);
    // Primer nivel sin completar (el de menor número); -1 si no queda ninguno.
    final pending = levels.indexWhere(
      (level) => progress.statusOf(level) != LevelStatus.completed,
    );
    // Con un padding propio la cuadrícula no suma sola el del sistema:
    // sin esto, la barra de navegación de Android tapa la última fila.
    final system = MediaQuery.paddingOf(context);
    final padding = const EdgeInsets.all(_gridPadding) + system;
    return LayoutBuilder(
      builder: (context, constraints) {
        final tile =
            (constraints.maxWidth -
                padding.horizontal -
                _gridSpacing * (_columns - 1)) /
            _columns;
        final rowExtent = tile + _gridSpacing;
        final rows = (levels.length / _columns).ceil();
        final height = rows * rowExtent - _gridSpacing + padding.vertical;
        // El botón solo sale si la cuadrícula se puede desplazar.
        final showButton = pending >= 0 && height > constraints.maxHeight;
        return Stack(
          children: [
            GridView.builder(
              // Al cambiar de tamaño la cuadrícula vuelve arriba.
              key: ValueKey('grid-$size'),
              controller: _scroll,
              padding: showButton
                  ? padding + const EdgeInsets.only(bottom: _buttonSpace)
                  : padding,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: _columns,
                mainAxisSpacing: _gridSpacing,
                crossAxisSpacing: _gridSpacing,
              ),
              itemCount: levels.length,
              itemBuilder: (context, i) {
                final level = levels[i];
                final tile = _LevelTile(
                  level: level,
                  status: progress.statusOf(level),
                );
                // Más allá de las primeras fichas no hay animación de entrada.
                if (i >= _animatedTiles) return tile;
                return _Entry(animation: _tileAnimation(i), child: tile);
              },
            ),
            if (showButton)
              Positioned(
                right: _gridPadding + system.right,
                bottom: _gridPadding + system.bottom,
                child: FloatingActionButton.small(
                  key: const ValueKey('go-to-pending'),
                  tooltip: 'Ir al primer nivel sin completar',
                  backgroundColor: difficultyColors[widget.difficulty],
                  foregroundColor: Colors.white,
                  onPressed: () => _scrollTo(pending, rowExtent),
                  child: const Icon(Icons.my_location_rounded),
                ),
              ),
          ],
        );
      },
    );
  }
}

// Tono claro de una dificultad (en oscuro se mezcla con el fondo oscuro).
Color _softColor(Color color, ColorScheme scheme) =>
    Color.lerp(color, scheme.surface, 0.72)!;

// Fila con los tamaños de tablero disponibles; salta de línea si no caben.
class _SizeSelector extends StatelessWidget {
  const _SizeSelector({
    required this.sizes,
    required this.selected,
    required this.color,
    required this.onSelected,
  });

  final List<int> sizes;
  final int selected;
  final Color color; // color de la dificultad
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    // Los mismos tonos que las fichas: claro sin elegir y pleno el elegido.
    final soft = _softColor(color, scheme);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16 + padding.left,
        12,
        16 + padding.right,
        0,
      ),
      child: Column(
        children: [
          Text('Tamaño del tablero', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final size in sizes)
                ChoiceChip(
                  key: ValueKey('size-$size'),
                  label: Text('$size×$size'),
                  showCheckmark: false,
                  selected: size == selected,
                  backgroundColor: soft,
                  selectedColor: color,
                  side: BorderSide.none,
                  labelStyle: textTheme.labelLarge!.copyWith(
                    color: size == selected ? Colors.white : scheme.onSurface,
                  ),
                  onSelected: (_) => onSelected(size),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// Contador completados/total y barra del tamaño elegido.
class _SizeProgress extends StatelessWidget {
  const _SizeProgress({
    required this.levels,
    required this.progress,
    required this.color,
  });

  final List<Level> levels;
  final ProgressController progress;
  final Color color; // color de la dificultad

  @override
  Widget build(BuildContext context) {
    final completed = levels
        .where((level) => progress.statusOf(level) == LevelStatus.completed)
        .length;
    final padding = MediaQuery.paddingOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(16 + padding.left, 8, 16 + padding.right, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Completados: $completed/${levels.length}',
            key: const ValueKey('size-count'),
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              key: const ValueKey('size-progress'),
              value: levels.isEmpty ? 0 : completed / levels.length,
              minHeight: 10,
              color: color,
              backgroundColor: _softColor(color, Theme.of(context).colorScheme),
            ),
          ),
        ],
      ),
    );
  }
}

// Entrada de una ficha: aparece y sube un poco.
class _Entry extends StatelessWidget {
  const _Entry({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.25),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.level, required this.status});

  final Level level;
  final LevelStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = difficultyColors[level.difficulty]!;
    final soft = _softColor(color, scheme);
    final (background, foreground, border) = switch (status) {
      LevelStatus.available => (soft, scheme.onSurface, null),
      LevelStatus.inProgress => (soft, scheme.onSurface, color),
      LevelStatus.completed => (color, Colors.white, null),
    };
    final badge = switch (status) {
      LevelStatus.available => null,
      LevelStatus.inProgress => Icon(
        Icons.edit_rounded,
        size: 14,
        color: color,
        key: const ValueKey('status-inProgress'),
      ),
      LevelStatus.completed => SvgPicture.asset(
        'assets/avocado.svg',
        width: 18,
        height: 18,
        key: const ValueKey('status-completed'),
      ),
    };
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: border == null
          ? BorderSide.none
          : BorderSide(color: border, width: 2.5),
    );

    final audio = context.read<AudioController>();
    return Material(
      key: ValueKey('level-${level.id}'),
      color: background,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: () {
          audio.play(Sfx.tap);
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => GameScreen(level: level)),
          );
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${level.index + 1}',
              style: Theme.of(context).textTheme.titleLarge!
                  .copyWith(color: foreground),
            ),
            ?badge,
          ],
        ),
      ),
    );
  }
}
