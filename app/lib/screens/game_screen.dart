import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/board_rules.dart' show CellMark;
import '../logic/time_format.dart';
import '../models/level.dart';
import '../services/audio_engine.dart';
import '../state/audio_controller.dart';
import '../state/game_controller.dart';
import '../state/progress_controller.dart';
import '../theme/motion.dart';
import '../widgets/board_view.dart';
import '../widgets/brand_app_bar.dart';
import '../widgets/fruitsdoku_dialog.dart';
import '../widgets/game_hud.dart';
import '../widgets/victory_overlay.dart';

// Nombre visible de cada dificultad.
const difficultyLabels = {
  Difficulty.easy: 'Fácil',
  Difficulty.medium: 'Medio',
  Difficulty.hard: 'Difícil',
  Difficulty.superHard: 'Súper difícil',
};

// Retardo entre la victoria y el diálogo, para dejar ver la celebración.
const victoryDialogDelay = Duration(milliseconds: 1200);

// Pantalla de juego de un nivel. Necesita un ProgressController en el árbol.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.level});

  final Level level;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final ProgressController _progress = context.read<ProgressController>();
  late final AudioController _audio = context.read<AudioController>();
  late final GameController _game = GameController(
    widget.level,
    initialCells: _progress.initialCellsFor(widget.level),
    initialElapsed: _progress.initialElapsedFor(widget.level),
    progress: _progress,
  )..addListener(_onGameChanged);

  // Marcas antes del último cambio, para saber qué celda se ha tocado.
  late List<CellMark> _lastCells;
  // true mientras se reinicia: vaciar el tablero no suena como un toque de celda.
  bool _restarting = false;

  @override
  void initState() {
    super.initState();
    _lastCells = _game.cells;
    WidgetsBinding.instance.addObserver(this);
    _game.resumeClock();
  }

  // Con la app en segundo plano el reloj se pausa; al volver se reanuda.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused || AppLifecycleState.hidden:
        _game.pauseClock();
      case AppLifecycleState.resumed:
        _game.resumeClock();
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  bool _dialogShown = false;
  Timer? _dialogTimer;

  @override
  void dispose() {
    _dialogTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _game.pauseClock();
    _game
      ..removeListener(_onGameChanged)
      ..dispose();
    super.dispose();
  }

  void _onGameChanged() {
    _playCellSound();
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

  // Elige el efecto según la marca nueva de la celda tocada y si queda en
  // conflicto (tabla de eventos de SPEC 05).
  void _playCellSound() {
    final before = _lastCells;
    final after = _game.cells;
    _lastCells = after;
    if (_restarting) return;
    final changed = [
      for (var i = 0; i < after.length; i++)
        if (before[i] != after[i]) i,
    ];
    if (changed.length != 1) return;
    final index = changed.single;
    // La fanfarria sustituye al efecto de la celda que gana.
    if (_game.solved) {
      _audio.play(Sfx.victory, haptic: Haptic.heavy);
      _audio.duckForVictory();
      return;
    }
    switch (after[index]) {
      case CellMark.cross:
        _audio.play(Sfx.cross);
      case CellMark.avocado when _game.conflicts.contains(index):
        _audio.play(Sfx.conflict, haptic: Haptic.medium);
      case CellMark.avocado:
        _audio.play(Sfx.place, haptic: Haptic.light);
      case CellMark.empty:
        _audio.play(Sfx.clear);
    }
  }

  // Con marcas en el tablero se pide confirmación antes de borrarlas.
  Future<void> _restart() async {
    _audio.play(Sfx.tap);
    if (_game.cells.any((mark) => mark != CellMark.empty)) {
      final confirmed = await _confirmRestart();
      if (!confirmed || !mounted) return;
    }
    _restarting = true;
    try {
      _game.restart();
    } finally {
      _restarting = false;
    }
  }

  Future<bool> _confirmRestart() async {
    void close(BuildContext context, bool result) {
      _audio.play(Sfx.tap);
      Navigator.of(context).pop(result);
    }

    final result = await showFruitsdokuDialog<bool>(
      context,
      builder: (context) => AlertDialog(
        title: const Text('¿Reiniciar nivel?', textAlign: TextAlign.center),
        content: const Text('Se borrarán tus marcas y el tiempo.', textAlign: TextAlign.center),
        actions: [
          TextButton(
            key: const ValueKey('restart-cancel'),
            onPressed: () => close(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const ValueKey('restart-confirm'),
            onPressed: () => close(context, true),
            child: const Text('Reiniciar'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _showVictoryDialog() async {
    final next = _progress.nextOf(widget.level);
    if (!mounted) return;
    final choice = await showFruitsdokuDialog<String>(
      context,
      builder: (context) => AlertDialog(
        title: const Text('¡Nivel completado!', textAlign: TextAlign.center),
        // Tiempo final, esté el cronómetro oculto o no.
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Tiempo: ${formatElapsed(_game.elapsed)}',
              key: const ValueKey('victory-time'),
              textAlign: TextAlign.center,
            ),
            if (_game.newRecord)
              Text(
                '¡Nuevo récord!',
                key: const ValueKey('victory-record'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _audio.play(Sfx.tap);
              Navigator.of(context).pop('back');
            },
            child: const Text('Volver'),
          ),
          if (next != null)
            FilledButton(
              onPressed: () {
                _audio.play(Sfx.tap);
                Navigator.of(context).pop('next');
              },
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
          appBar: BrandAppBar(
            subtitle: difficultyLabels[level.difficulty]!,
            actions: [
              IconButton(
                key: const ValueKey('restart'),
                tooltip: 'Reiniciar',
                icon: const Icon(Icons.refresh),
                onPressed: game.solved ? null : _restart,
              ),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  // Título del nivel, encima de la barra y del tablero.
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      'Nivel ${level.index + 1}',
                      key: const ValueKey('level-title'),
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const GameHud(),
                  Expanded(
                    child: Center(
                      child: VictoryOverlay(
                        active: game.solved,
                        rows: level.size,
                        child: BoardView(enabled: !game.solved),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
