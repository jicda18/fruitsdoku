import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/level.dart';
import '../state/progress_controller.dart';
import 'game_screen.dart';
import 'level_list_screen.dart';

// Pantalla de inicio: las 3 dificultades con su progreso x/30.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Fruitsdoku')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [
              for (final difficulty in Difficulty.values)
                Card(
                  child: ListTile(
                    key: ValueKey('difficulty-${difficulty.name}'),
                    title: Text(difficultyLabels[difficulty]!),
                    trailing: Text(
                      '${progress.completedCount(difficulty)}/'
                      '${progress.levelsFile.levels[difficulty]!.length}',
                      key: ValueKey('count-${difficulty.name}'),
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => LevelListScreen(difficulty: difficulty),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
