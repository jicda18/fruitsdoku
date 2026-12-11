import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'services/levels_repository.dart';
import 'services/progress_store.dart';
import 'services/theme_store.dart';
import 'state/progress_controller.dart';
import 'state/theme_controller.dart';
import 'theme/app_theme.dart';
import 'widgets/brand_app_bar.dart';
import 'widgets/loading_view.dart';

void main() {
  registerFontLicenses();
  runApp(FruitsdokuApp(levelsRepository: LevelsRepository(), progressStore: ProgressStore()));
}

final _lightTheme = buildLightTheme();
final _darkTheme = buildDarkTheme();

// Raíz de la app: carga los niveles y el progreso y muestra la pantalla de inicio.
class FruitsdokuApp extends StatefulWidget {
  FruitsdokuApp({
    super.key,
    required this.levelsRepository,
    required this.progressStore,
    ThemeStore? themeStore,
  }) : themeStore = themeStore ?? ThemeStore();

  final LevelsRepository levelsRepository;
  final ProgressStore progressStore;
  final ThemeStore themeStore;

  @override
  State<FruitsdokuApp> createState() => _FruitsdokuAppState();
}

class _FruitsdokuAppState extends State<FruitsdokuApp> {
  late final ThemeController _theme = ThemeController(widget.themeStore);
  late final Future<ProgressController> _loading = _load();

  Future<ProgressController> _load() async {
    await _theme.load();
    final levels = await widget.levelsRepository.load();
    return ProgressController.load(levels, widget.progressStore);
  }

  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(value: _theme, child: _loader());
  }

  Widget _loader() {
    return FutureBuilder<ProgressController>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _app(
            const Scaffold(
              appBar: BrandAppBar(),
              body: Center(child: Text('No se pudieron cargar los niveles')),
            ),
          );
        }
        final progress = snapshot.data;
        if (progress == null) {
          return _app(const LoadingView());
        }
        return ChangeNotifierProvider.value(
          value: progress,
          child: _app(const HomeScreen()),
        );
      },
    );
  }

  Widget _app(Widget home) => ListenableBuilder(
    listenable: _theme,
    builder: (context, _) => MaterialApp(
      title: 'Fruitsdoku',
      debugShowCheckedModeBanner: false,
      theme: _lightTheme,
      darkTheme: _darkTheme,
      themeMode: _theme.themeMode,
      home: home,
    ),
  );
}
