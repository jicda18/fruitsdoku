import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/fruit_prefs_controller.dart';

// Dibujo de la fruta elegida: la marca de la app. Necesita un
// FruitPrefsController en el árbol.
class FruitImage extends StatelessWidget {
  const FruitImage({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    context.watch<FruitPrefsController>().fruit.asset,
    width: size,
    height: size,
  );
}
