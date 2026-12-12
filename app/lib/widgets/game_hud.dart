import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/time_format.dart';
import '../services/audio_engine.dart';
import '../state/audio_controller.dart';
import '../state/fruit_prefs_controller.dart';
import '../state/game_controller.dart';
import '../state/timer_prefs_controller.dart';

// Ancho máximo de la barra: el mismo que el del tablero.
const gameHudMaxWidth = 600.0;

// Barra de información de la partida: contador de aguacates colocados frente
// al total, a la izquierda, y cronómetro ocultable, a la derecha. Necesita un
// GameController, un TimerPrefsController y un FruitPrefsController en el árbol.
class GameHud extends StatelessWidget {
  const GameHud({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final prefs = context.watch<TimerPrefsController>();
    final textTheme = Theme.of(context).textTheme;
    final fruit = context.watch<FruitPrefsController>().fruit;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: gameHudMaxWidth),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset(
                    fruit.asset,
                    key: const ValueKey('avocado-count-icon'),
                    width: 28,
                    height: 28,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${game.avocadoCount}/${game.level.size}',
                    key: const ValueKey('avocado-count'),
                    style: textTheme.titleLarge,
                  ),
                ],
              ),
              _TimerButton(game: game, visible: prefs.visible),
            ],
          ),
        ),
      ),
    );
  }
}

// Cronómetro: al tocarlo se oculta o se muestra.
class _TimerButton extends StatelessWidget {
  const _TimerButton({required this.game, required this.visible});

  final GameController game;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Tooltip(
      message: visible ? 'Ocultar cronómetro' : 'Mostrar cronómetro',
      child: InkWell(
        key: const ValueKey('timer'),
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          context.read<AudioController>().play(Sfx.tap);
          context.read<TimerPrefsController>().toggle();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(visible ? Icons.timer_outlined : Icons.timer_off_outlined, size: 26),
              if (visible) ...[
                const SizedBox(width: 6),
                // Solo se redibuja cada segundo mientras la partida está sin resolver.
                if (game.solved)
                  Text(
                    formatElapsed(game.elapsed),
                    key: const ValueKey('timer-text'),
                    style: textTheme.titleLarge,
                  )
                else
                  _TickingTime(game: game, style: textTheme.titleLarge),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// Tiempo que se redibuja cada segundo. El Timer.periodic solo existe mientras
// este widget está en el árbol y se cancela en dispose.
class _TickingTime extends StatefulWidget {
  const _TickingTime({required this.game, this.style});

  final GameController game;
  final TextStyle? style;

  @override
  State<_TickingTime> createState() => _TickingTimeState();
}

class _TickingTimeState extends State<_TickingTime> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
    formatElapsed(widget.game.elapsed),
    key: const ValueKey('timer-text'),
    style: widget.style,
  );
}
