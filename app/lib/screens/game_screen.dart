import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/level.dart';
import '../state/game_controller.dart';
import '../state/progress_controller.dart';
import '../theme/motion.dart';
import '../widgets/board_view.dart';
import '../widgets/theme_toggle.dart';
import '../widgets/victory_overlay.dart';

// Nombre visible de cada dificultad.
const difficultyLabels = {
  Difficulty.easy: 'Fácil',
  Difficulty.medium: 'Medio',
  Difficulty.hard: 'Difícil',
};

// Retardo entre la victoria y el diálogo, para dejar ver la celebración.
const victoryDialogDelay = Duration(milliseconds: 1200);
const _dialogDuration = Duration(milliseconds: 250);

// Pantalla de juego de un nivel. Necesita un ProgressController en el árbol.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.level});

  final Level level;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final ProgressController _progress = context.read<ProgressController>();
  late final GameController _game = GameController(
    widget.level,
    initialCells: _progress.initialCellsFor(widget.level),
    progress: _progress,
  )..addListener(_onGameChanged);

  bool _dialogShown = false;
  Timer? _dialogTimer;

  @override
  void dispose() {
    _dialogTimer?.cancel();
    _game
      ..removeListener(_onGameChanged)
      ..dispose();
    super.dispose();
  }

  void _onGameChanged() {
    if (_game.solved && !_dialogShown) {
      _dialogShown = true;
      // Con «reducir movimiento» el diálogo sale en el acto.
      if (reduceMotion(context)) {
        _showVictoryDialog();
      } else {
        _dialogTimer = Timer(victoryDialogDelay, _showVictoryDialog);
      }
    }
  }

  Future<void> _showVictoryDialog() async {
    final next = _progress.nextOf(widget.level);
    if (!mounted) return;
    final choice = await showGeneralDialog<String>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black38,
      transitionDuration: motionDuration(context, _dialogDuration),
      // Entrada con escala.
      transitionBuilder: (context, animation, _, child) => ScaleTransition(
        scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
        child: FadeTransition(opacity: animation, child: child),
      ),
      pageBuilder: (context, _, _) => AlertDialog(
        title: const Text('¡Nivel completado!', textAlign: TextAlign.center),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('back'),
            child: const Text('Volver'),
          ),
          if (next != null)
            FilledButton(
              onPressed: () => Navigator.of(context).pop('next'),
              child: const Text('Siguiente'),
            ),
        ],
      ),
    );
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (choice == 'next' && next != null) {
      navigator.pushReplacement(
        MaterialPageRoute<void>(builder: (_) => GameScreen(level: next)),
      );
    } else if (navigator.canPop()) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final level = widget.level;
    return ChangeNotifierProvider.value(
      value: _game,
      child: Consumer<GameController>(
        builder: (context, game, _) => Scaffold(
          appBar: AppBar(
            title: Text('${difficultyLabels[level.difficulty]} · Nivel ${level.index + 1}'),
            actions: [
              IconButton(
                key: const ValueKey('restart'),
                tooltip: 'Reiniciar',
                icon: const Icon(Icons.refresh),
                onPressed: game.solved ? null : game.restart,
              ),
              const ThemeToggle(),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Center(
                child: VictoryOverlay(
                  active: game.solved,
                  rows: level.size,
                  child: BoardView(enabled: !game.solved),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
