import 'package:material_ui/material_ui.dart';

// true si el sistema pide reducir movimiento (MediaQuery.disableAnimations).
bool reduceMotion(BuildContext context) => MediaQuery.disableAnimationsOf(context);

// La duración dada, o cero si hay que reducir movimiento.
Duration motionDuration(BuildContext context, Duration duration) =>
    reduceMotion(context) ? Duration.zero : duration;
