import 'package:web/web.dart' as web;

// Cambia el favicon y el icono de «añadir a inicio». El aguacate usa los
// originales de la marca.
Future<void> setAppIcon(String name) async {
  final avocado = name == 'avocado';
  _setHref('link[rel="icon"]', avocado ? 'favicon.png' : 'fruits/$name-192.png');
  _setHref('link[rel="apple-touch-icon"]', avocado ? 'icons/Icon-192.png' : 'fruits/$name-192.png');
}

void _setHref(String selector, String href) =>
    web.document.querySelector(selector)?.setAttribute('href', href);
