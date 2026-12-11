import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'models/level.dart';
import 'screens/game_screen.dart';
import 'services/levels_repository.dart';
import 'services/progress_store.dart';
import 'state/progress_controller.dart';

void main() {
  runApp(FruitsdokuApp(levelsRepository: LevelsRepository(), progressStore: ProgressStore()));
}

const _seedColor = Color(0xFF5B8C2A);

// Raíz de la app: carga los niveles y el progreso y muestra la pantalla de inicio.
class FruitsdokuApp extends StatefulWidget {
  const FruitsdokuApp({super.key, required this.levelsRepository, required this.progressStore});

  final LevelsRepository levelsRepository;
  final ProgressStore progressStore;

  @override
  State<FruitsdokuApp> createState() => _FruitsdokuAppState();
}

class _FruitsdokuAppState extends State<FruitsdokuApp> {
  late final Future<ProgressController> _loading = _load();

  Future<ProgressController> _load() async {
    final levels = await widget.levelsRepository.load();
    return ProgressController.load(levels, widget.progressStore);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ProgressController>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _app(
            const Scaffold(body: Center(child: Text('No se pudieron cargar los niveles'))),
          );
        }
        final progress = snapshot.data;
        if (progress == null) {
          return _app(const Scaffold(body: Center(child: CircularProgressIndicator())));
        }
        return ChangeNotifierProvider.value(
          value: progress,
          child: _app(const _TemporaryHome()),
        );
      },
    );
  }

  Widget _app(Widget home) => MaterialApp(
    title: 'Fruitsdoku',
    theme: ThemeData(colorSchemeSeed: _seedColor),
    home: home,
  );
}

// Inicio temporal: abre easy-01 directamente. Se sustituye en el paso 8.
class _TemporaryHome extends StatelessWidget {
  const _TemporaryHome();

  @override
  Widget build(BuildContext context) {
    final levels = context.read<ProgressController>().levelsFile;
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
