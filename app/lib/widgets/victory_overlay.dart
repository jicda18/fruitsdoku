import 'dart:async';
import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/palette.dart';

const _rowDelay = Duration(milliseconds: 80);
const _bounceDuration = Duration(milliseconds: 400);
const _confettiDuration = Duration(seconds: 2);
// Tope tras la ráfaga: pasado este tiempo se quita el confeti del árbol. El
// paquete mueve las partículas con el reloj real, así que sin este tope la
// animación no terminaría nunca con el reloj simulado de los tests.
const _confettiFall = Duration(seconds: 2);

// Celebración de la victoria sobre el tablero: los aguacates rebotan en cadena
// (fila a fila) y sale una ráfaga de confeti. Con «reducir movimiento» no hace
// nada.
class VictoryOverlay extends StatefulWidget {
  const VictoryOverlay({super.key, required this.active, required this.rows, required this.child});

  // Pasa a true al ganar; en ese momento empieza la celebración.
  final bool active;

  // Número de filas del tablero, para el retardo en cadena.
  final int rows;

  final Widget child;

  // Animación del rebote más cercana, o null si no hay VictoryOverlay encima.
  static Animation<double>? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_VictoryScope>()?.animation;

  // Altura del rebote de una fila en este instante, de 0 (reposo) a 1 (arriba).
  static double bounceOf(Animation<double> animation, int row, int rows) {
    final total = _rowDelay * (rows - 1) + _bounceDuration;
    final t = animation.value * total.inMicroseconds - (_rowDelay * row).inMicroseconds;
    final local = t / _bounceDuration.inMicroseconds;
    if (local <= 0 || local >= 1) return 0;
    return math.sin(local * math.pi);
  }

  @override
  State<VictoryOverlay> createState() => _VictoryOverlayState();
}

class _VictoryOverlayState extends State<VictoryOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: _rowDelay * (widget.rows - 1) + _bounceDuration,
  );
  final ConfettiController _confetti = ConfettiController(duration: _confettiDuration);
  Timer? _confettiCap;
  bool _confettiVisible = false;

  @override
  void didUpdateWidget(VictoryOverlay old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && !reduceMotion(context)) {
      _bounce.forward(from: 0);
      _confettiVisible = true;
      _confetti.play();
      _confettiCap = Timer(_confettiDuration + _confettiFall, () {
        if (mounted) setState(() => _confettiVisible = false);
      });
    }
  }

  @override
  void dispose() {
    _confettiCap?.cancel();
    _bounce.dispose();
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _VictoryScope(
      animation: _bounce,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          widget.child,
          if (_confettiVisible) ...[
            // Ráfaga central en todas direcciones.
            _cannon(
              alignment: Alignment.center,
              directionality: BlastDirectionality.explosive,
              particles: 30,
              frequency: 0.12,
            ),
            // Dos cañones en las esquinas superiores, hacia el centro.
            _cannon(alignment: Alignment.topLeft, direction: math.pi / 4),
            _cannon(alignment: Alignment.topRight, direction: 3 * math.pi / 4),
          ],
        ],
      ),
    );
  }

  Widget _cannon({
    required Alignment alignment,
    BlastDirectionality directionality = BlastDirectionality.directional,
    double direction = 0,
    int particles = 15,
    double frequency = 0.15,
  }) {
    return Align(
      alignment: alignment,
      child: ConfettiWidget(
        confettiController: _confetti,
        blastDirectionality: directionality,
        blastDirection: direction,
        shouldLoop: false,
        emissionFrequency: frequency,
        numberOfParticles: particles,
        maxBlastForce: 40,
        minBlastForce: 12,
        gravity: 0.25,
        colors: _confettiColors,
      ),
    );
  }
}

class _VictoryScope extends InheritedWidget {
  const _VictoryScope({required this.animation, required super.child});

  final Animation<double> animation;

  @override
  bool updateShouldNotify(_VictoryScope old) => animation != old.animation;
}

// Colores del confeti: los de las dificultades y algunos de las regiones.
final _confettiColors = [...difficultyColors.values, ...regionColorsLight.take(6)];
