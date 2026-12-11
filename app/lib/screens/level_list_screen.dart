import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/unlock.dart';
import '../models/level.dart';
import '../state/progress_controller.dart';
import 'game_screen.dart';

// Cuadrícula con los niveles de una dificultad y su estado.
class LevelListScreen extends StatelessWidget {
  const LevelListScreen({super.key, required this.difficulty});

  final Difficulty difficulty;

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressController>();
    final levels = progress.levelsFile.levels[difficulty]!;
    return Scaffold(
      appBar: AppBar(title: Text(difficultyLabels[difficulty]!)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: GridView.count(
            crossAxisCount: 5,
            padding: const EdgeInsets.all(16),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            children: [
              for (final level in levels)
                _LevelTile(level: level, status: progress.statusOf(level)),
            ],
          ),
        ),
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
    final (background, foreground, icon) = switch (status) {
      LevelStatus.locked => (scheme.surfaceContainerHighest, scheme.outline, Icons.lock),
      LevelStatus.available => (scheme.primaryContainer, scheme.onPrimaryContainer, null),
      LevelStatus.inProgress => (scheme.tertiaryContainer, scheme.onTertiaryContainer, Icons.edit),
      LevelStatus.completed => (scheme.primary, scheme.onPrimary, Icons.check),
    };
    final locked = status == LevelStatus.locked;

    return Material(
      key: ValueKey('level-${level.id}'),
      color: background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        // Un nivel bloqueado no se puede abrir.
        onTap: locked
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => GameScreen(level: level)),
              ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${level.index + 1}',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: foreground),
            ),
            if (icon != null)
              Icon(icon, size: 14, color: foreground, key: ValueKey('status-${status.name}')),
          ],
        ),
      ),
    );
  }
}
