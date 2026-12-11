import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/unlock.dart';
import '../models/level.dart';
import '../services/audio_engine.dart';
import '../state/audio_controller.dart';
import '../state/progress_controller.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/brand_app_bar.dart';
import 'game_screen.dart';

const _tileDuration = Duration(milliseconds: 200);
const _tileStagger = Duration(milliseconds: 20);

// Cuadrícula con los niveles de una dificultad y su estado.
class LevelListScreen extends StatefulWidget {
  const LevelListScreen({super.key, required this.difficulty});

  final Difficulty difficulty;

  @override
  State<LevelListScreen> createState() => _LevelListScreenState();
}

class _LevelListScreenState extends State<LevelListScreen> with SingleTickerProviderStateMixin {
  // Una sola animación para la entrada escalonada de todas las fichas.
  late final AnimationController _entry = AnimationController(vsync: this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entry.duration != null) return;
    final count = context.read<ProgressController>().levelsFile.levels[widget.difficulty]!.length;
    _entry.duration = _tileDuration + _tileStagger * (count - 1);
    if (reduceMotion(context)) {
      _entry.value = 1;
    } else {
      _entry.forward();
    }
  }

  @override
  void dispose() {
    _entry.dispose();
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
    final levels = progress.levelsFile.levels[widget.difficulty]!;
    return Scaffold(
      appBar: BrandAppBar(subtitle: difficultyLabels[widget.difficulty]!),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: GridView.count(
            crossAxisCount: 5,
            padding: const EdgeInsets.all(16),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            children: [
              for (final (i, level) in levels.indexed)
                _Entry(
                  animation: _tileAnimation(i),
                  child: _LevelTile(level: level, status: progress.statusOf(level)),
                ),
            ],
          ),
        ),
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
        position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(animation),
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
    // Tono claro de la dificultad (en oscuro se mezcla con el fondo oscuro).
    final soft = Color.lerp(color, scheme.surface, 0.72)!;
    final (background, foreground, border) = switch (status) {
      LevelStatus.locked => (scheme.surfaceContainerHighest, scheme.outline, null),
      LevelStatus.available => (soft, scheme.onSurface, null),
      LevelStatus.inProgress => (soft, scheme.onSurface, color),
      LevelStatus.completed => (color, Colors.white, null),
    };
    final badge = switch (status) {
      LevelStatus.locked => Icon(
        Icons.lock_rounded,
        size: 14,
        color: foreground,
        key: const ValueKey('status-locked'),
      ),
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
    final locked = status == LevelStatus.locked;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: border == null ? BorderSide.none : BorderSide(color: border, width: 2.5),
    );

    final audio = context.read<AudioController>();
    final tile = Material(
      key: ValueKey('level-${level.id}'),
      color: background,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        // Un nivel bloqueado no se puede abrir.
        onTap: locked
            ? null
            : () {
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
              style: Theme.of(context).textTheme.titleLarge!.copyWith(color: foreground),
            ),
            ?badge,
          ],
        ),
      ),
    );
    // Tocar un nivel bloqueado suena «no», sin efecto visual de toque.
    if (!locked) return tile;
    return GestureDetector(onTap: () => audio.play(Sfx.locked), child: tile);
  }
}
