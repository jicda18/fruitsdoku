import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'audio_toggles.dart';
import 'theme_toggle.dart';

// AppBar común a todas las pantallas: el aguacate y «Fruitsdoku», con el
// contexto de la pantalla debajo (si lo hay), las acciones propias y, al
// final, los botones de efectos, música y tema.
class BrandAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BrandAppBar({super.key, this.subtitle, this.actions = const []});

  final String? subtitle;
  final List<Widget> actions;

  static const _height = 64.0;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppBar(
      toolbarHeight: _height,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset('assets/avocado.svg', width: 30, height: 30),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Fruitsdoku', key: ValueKey('brand-title')),
              if (subtitle != null)
                Text(subtitle!, style: textTheme.labelLarge, key: const ValueKey('brand-subtitle')),
            ],
          ),
        ],
      ),
      actions: [...actions, const SfxToggle(), const MusicToggle(), const ThemeToggle()],
    );
  }
}
