import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'models/fruit.dart';
import 'screens/home_screen.dart';
import 'services/app_icon_service.dart';
import 'services/audio_engine.dart';
import 'services/audio_prefs_store.dart';
import 'services/fruit_prefs_store.dart';
import 'services/levels_repository.dart';
import 'services/progress_store.dart';
import 'services/size_prefs_store.dart';
import 'services/theme_store.dart';
import 'services/timer_prefs_store.dart';
import 'state/audio_controller.dart';
import 'state/fruit_prefs_controller.dart';
import 'state/progress_controller.dart';
import 'state/size_prefs_controller.dart';
import 'state/theme_controller.dart';
import 'state/timer_prefs_controller.dart';
import 'theme/app_theme.dart';
import 'widgets/brand_app_bar.dart';
import 'widgets/loading_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  registerAudioCredits();
  // Se lee antes de arrancar para que la carga ya muestre la fruta elegida.
  final fruit = await FruitPrefsStore().load();
  runApp(
    FruitsdokuApp(
      levelsRepository: LevelsRepository(),
      progressStore: ProgressStore(),
      initialFruit: fruit,
    ),
  );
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
    AudioEngine? audioEngine,
    AudioPrefsStore? audioPrefsStore,
    TimerPrefsStore? timerPrefsStore,
    SizePrefsStore? sizePrefsStore,
    FruitPrefsStore? fruitPrefsStore,
    this.initialFruit = Fruit.avocado,
    AppIconService? appIconService,
  }) : themeStore = themeStore ?? ThemeStore(),
       audioEngine = audioEngine ?? AudioplayersEngine(),
       audioPrefsStore = audioPrefsStore ?? AudioPrefsStore(),
       timerPrefsStore = timerPrefsStore ?? TimerPrefsStore(),
       sizePrefsStore = sizePrefsStore ?? SizePrefsStore(),
       fruitPrefsStore = fruitPrefsStore ?? FruitPrefsStore(),
       appIconService = appIconService ?? AppIconService();

  final LevelsRepository levelsRepository;
  final ProgressStore progressStore;
  final ThemeStore themeStore;
  final AudioEngine audioEngine;
  final AudioPrefsStore audioPrefsStore;
  final TimerPrefsStore timerPrefsStore;
  final SizePrefsStore sizePrefsStore;
  final FruitPrefsStore fruitPrefsStore;
  final Fruit initialFruit;
  final AppIconService appIconService;

  @override
  State<FruitsdokuApp> createState() => _FruitsdokuAppState();
}

class _FruitsdokuAppState extends State<FruitsdokuApp> {
  late final ThemeController _theme = ThemeController(widget.themeStore);
  late final AudioController _audio = AudioController(widget.audioEngine, widget.audioPrefsStore);
  late final TimerPrefsController _timerPrefs = TimerPrefsController(widget.timerPrefsStore);
  late final SizePrefsController _sizePrefs = SizePrefsController(widget.sizePrefsStore);
  late final FruitPrefsController _fruitPrefs = FruitPrefsController(
    widget.fruitPrefsStore,
    initial: widget.initialFruit,
    icons: widget.appIconService,
  );
  late final Future<ProgressController> _loading = _load();

  Future<ProgressController> _load() async {
    await _theme.load();
    await _audio.load();
    await _timerPrefs.load();
    await _sizePrefs.load();
    await _fruitPrefs.load();
    final levels = await widget.levelsRepository.load();
    return ProgressController.load(levels, widget.progressStore);
  }

  @override
  void dispose() {
    _theme.dispose();
    _audio.dispose();
    _timerPrefs.dispose();
    _sizePrefs.dispose();
    _fruitPrefs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // El primer toque desbloquea el audio en Web.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _audio.unlock(),
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: _theme),
          ChangeNotifierProvider.value(value: _audio),
          ChangeNotifierProvider.value(value: _timerPrefs),
          ChangeNotifierProvider.value(value: _sizePrefs),
          ChangeNotifierProvider.value(value: _fruitPrefs),
        ],
        child: _loader(),
      ),
    );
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
