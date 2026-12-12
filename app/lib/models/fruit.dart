// Frutas que puede elegir el jugador: la ficha del tablero y la marca de la app.
// El aguacate es la que se usa por defecto. El nombre de cada valor es el que se
// guarda, el del archivo del dibujo y el del icono de la app.
enum Fruit {
  avocado('Aguacate', 'aguacates'),
  strawberry('Fresa', 'fresas', feminine: true),
  lemon('Limón', 'limones'),
  cherry('Cereza', 'cerezas', feminine: true),
  grape('Uva', 'uvas', feminine: true),
  orange('Naranja', 'naranjas', feminine: true),
  mango('Mango', 'mangos'),
  pineapple('Piña', 'piñas', feminine: true),
  watermelon('Sandía', 'sandías', feminine: true),
  banana('Banano', 'bananos'),
  dragonfruit('Pitahaya', 'pitahayas', feminine: true),
  coconut('Coco', 'cocos'),
  apple('Manzana', 'manzanas', feminine: true),
  kiwi('Kiwi', 'kiwis'),
  peach('Durazno', 'duraznos'),
  pear('Pera', 'peras', feminine: true);

  const Fruit(this.label, this.plural, {this.feminine = false});

  final String label;
  final String plural;
  final bool feminine; // género, para que los textos concuerden

  // El aguacate, la fruta original, tiene sus dibujos fuera de la carpeta.
  String get _path => this == avocado ? 'assets/avocado' : 'assets/fruits/$name';
  String get asset => '$_path.svg';
  String get sadAsset => '${_path}_sad.svg'; // para las fichas en conflicto

  String get singular => label.toLowerCase(); // «mango»
  String get un => feminine ? 'una' : 'un';
  String get el => feminine ? 'la' : 'el';
}
