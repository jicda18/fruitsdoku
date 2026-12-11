import 'package:material_ui/material_ui.dart';

import 'models/level.dart';
import 'screens/game_screen.dart';
import 'services/levels_repository.dart';

void main() {
  runApp(FruitsdokuApp(levelsRepository: LevelsRepository()));
}

// Raíz de la app: carga los niveles y muestra la pantalla de inicio.
class FruitsdokuApp extends StatefulWidget {
  const FruitsdokuApp({super.key, required this.levelsRepository});

  final LevelsRepository levelsRepository;

  @override
  State<FruitsdokuApp> createState() => _FruitsdokuAppState();
}

class _FruitsdokuAppState extends State<FruitsdokuApp> {
  late final Future<LevelsFile> _levels = widget.levelsRepository.load();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fruitsdoku',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF5B8C2A)),
      home: FutureBuilder<LevelsFile>(
        future: _levels,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Scaffold(
              body: Center(child: Text('No se pudieron cargar los niveles')),
            );
          }
          final levels = snapshot.data;
          if (levels == null) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return _TemporaryHome(levels: levels);
        },
      ),
    );
  }
}

// Inicio temporal: abre easy-01 directamente. Se sustituye en el paso 8.
class _TemporaryHome extends StatelessWidget {
  const _TemporaryHome({required this.levels});

  final LevelsFile levels;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fruitsdoku')),
      body: Center(
        child: FilledButton(
          key: const ValueKey('play-easy-01'),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => GameScreen(level: levels.levels[Difficulty.easy]!.first),
            ),
          ),
          child: const Text('Jugar fácil 1'),
        ),
      ),
    );
  }
}
