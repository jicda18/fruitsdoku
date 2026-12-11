import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';

const _hopDuration = Duration(milliseconds: 550);

// Pantalla de carga: el aguacate salta en bucle sobre su sombra. Con «reducir
// movimiento» se queda quieto.
class LoadingView extends StatefulWidget {
  const LoadingView({super.key});

  @override
  State<LoadingView> createState() => _LoadingViewState();
}

class _LoadingViewState extends State<LoadingView> with SingleTickerProviderStateMixin {
  late final AnimationController _hop = AnimationController(vsync: this, duration: _hopDuration);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _hop.stop();
    } else if (!_hop.isAnimating) {
      _hop.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final up = CurvedAnimation(parent: _hop, curve: Curves.easeOut);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: up,
              builder: (context, _) => SizedBox(
                width: 110,
                height: 140,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    // La sombra se encoge cuando el aguacate sube.
                    Container(
                      width: 60 - 24 * up.value,
                      height: 8,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Positioned(
                      bottom: 6 + 26 * up.value,
                      child: SvgPicture.asset(
                        'assets/avocado.svg',
                        key: const ValueKey('loading-avocado'),
                        width: 96,
                        height: 96,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('Fruitsdoku', style: theme.textTheme.headlineMedium),
            Text('Cargando…', style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
