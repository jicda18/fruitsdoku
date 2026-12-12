import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/fruit.dart';
import '../services/audio_engine.dart';
import '../state/audio_controller.dart';
import '../state/fruit_prefs_controller.dart';

// Botón que abre la hoja para elegir la fruta del tablero. Su icono es la fruta
// elegida.
class FruitPickerButton extends StatelessWidget {
  const FruitPickerButton({super.key});

  @override
  Widget build(BuildContext context) {
    final fruit = context.watch<FruitPrefsController>().fruit;
    return IconButton(
      key: const ValueKey('fruit-picker'),
      tooltip: 'Elegir fruta',
      icon: SvgPicture.asset(fruit.asset, width: 24, height: 24),
      onPressed: () {
        context.read<AudioController>().play(Sfx.tap);
        showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (_) => const _FruitSheet(),
        );
      },
    );
  }
}

class _FruitSheet extends StatelessWidget {
  const _FruitSheet();

  @override
  Widget build(BuildContext context) {
    final selected = context.watch<FruitPrefsController>().fruit;
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          children: [
            Text('Elige tu fruta', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final fruit in Fruit.values)
                  Semantics(
                    selected: fruit == selected,
                    button: true,
                    child: InkWell(
                      key: ValueKey('fruit-${fruit.name}'),
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        context.read<AudioController>().play(Sfx.tap);
                        context.read<FruitPrefsController>().select(fruit);
                        Navigator.of(context).pop();
                      },
                      child: Container(
                        width: 96,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: fruit == selected
                                ? theme.colorScheme.primary
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: Column(
                          children: [
                            SvgPicture.asset(fruit.asset, width: 52, height: 52),
                            const SizedBox(height: 4),
                            Text(fruit.label, style: theme.textTheme.labelLarge),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
