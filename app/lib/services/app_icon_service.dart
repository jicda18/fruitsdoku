import '../models/fruit.dart';
import 'app_icon_native.dart' if (dart.library.js_interop) 'app_icon_web.dart' as platform;

// Pone la fruta en el icono de la app: el icono del teléfono en Android y el
// favicon en Web. En las demás plataformas no hace nada.
class AppIconService {
  Future<void> setIcon(Fruit fruit) async {
    try {
      await platform.setAppIcon(fruit.name);
    } on Object {
      // Es un adorno: si falla, la app sigue igual.
    }
  }
}
