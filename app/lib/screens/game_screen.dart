import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/level.dart';
import '../state/game_controller.dart';
import '../widgets/board_view.dart';

// Nombre visible de cada dificultad.
const difficultyLabels = {
  Difficulty.easy: 'Fácil',
  Difficulty.medium: 'Medio',
  Difficulty.hard: 'Difícil',
};

// Pantalla de juego de un nivel.
class GameScreen extends StatelessWidget {
  const GameScreen({super.key, required this.level});

  final Level level;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => GameController(level),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text('${difficultyLabels[level.difficulty]} · Nivel ${level.index + 1}'),
            actions: [
              IconButton(
                key: const ValueKey('restart'),
                tooltip: 'Reiniciar',
                icon: const Icon(Icons.refresh),
                onPressed: () => context.read<GameController>().restart(),
              ),
            ],
          ),
          body: const SafeArea(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: BoardView()),
            ),
          ),
        ),
      ),
    );
  }
}
