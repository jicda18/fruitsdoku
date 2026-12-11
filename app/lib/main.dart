import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const FruitsdokuApp());
}

// Raíz de la app. De momento muestra una pantalla vacía.
class FruitsdokuApp extends StatelessWidget {
  const FruitsdokuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fruitsdoku',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF5B8C2A)),
      home: const Scaffold(body: Center(child: Text('Fruitsdoku'))),
    );
  }
}
