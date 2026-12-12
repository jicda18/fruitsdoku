// Frutas que puede llevar la ficha del tablero. El aguacate es la de marca y la
// que se usa por defecto.
enum Fruit {
  avocado('Aguacate', 'assets/avocado.svg', 'assets/avocado_sad.svg'),
  strawberry('Fresa', 'assets/fruits/strawberry.svg', 'assets/fruits/strawberry_sad.svg'),
  lemon('Limón', 'assets/fruits/lemon.svg', 'assets/fruits/lemon_sad.svg'),
  cherry('Cereza', 'assets/fruits/cherry.svg', 'assets/fruits/cherry_sad.svg'),
  grape('Uva', 'assets/fruits/grape.svg', 'assets/fruits/grape_sad.svg'),
  orange('Naranja', 'assets/fruits/orange.svg', 'assets/fruits/orange_sad.svg');

  const Fruit(this.label, this.asset, this.sadAsset);

  final String label;
  final String asset;
  final String sadAsset; // cara triste, para las fichas en conflicto
}
