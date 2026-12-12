import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';

const _dialogDuration = Duration(milliseconds: 250);

// Diálogo de la app, con entrada con escala. No se cierra tocando fuera.
Future<T?> showFruitsdokuDialog<T>(BuildContext context, {required WidgetBuilder builder}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black38,
    transitionDuration: motionDuration(context, _dialogDuration),
    transitionBuilder: (context, animation, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
      child: FadeTransition(opacity: animation, child: child),
    ),
    pageBuilder: (context, _, _) => builder(context),
  );
}
