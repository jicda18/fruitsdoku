import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/main.dart';
import 'package:fruitsdoku/models/fruit.dart';
import 'package:fruitsdoku/services/app_icon_service.dart';
import 'package:fruitsdoku/services/progress_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
import 'support/fake_audio_engine.dart';

class _FakeAppIconService extends AppIconService {
  final calls = <Fruit>[];

  @override
  Future<void> setIcon(Fruit fruit) async => calls.add(fruit);
}

String read(String path) => File(path).readAsStringSync();

void main() {
  testWidgets('el icono sigue a la fruta guardada y a la que se elige', (tester) async {
    SharedPreferences.setMockInitialValues({'fruitsdoku.fruit.v1': 'kiwi'});
    final icons = _FakeAppIconService();
    final levels = await loadRealLevels(tester);
    await tester.pumpWidget(
      FruitsdokuApp(
        levelsRepository: PreloadedLevelsRepository(levels),
        progressStore: ProgressStore(),
        audioEngine: FakeAudioEngine(),
        appIconService: icons,
      ),
    );
    await tester.pumpAndSettle();
    expect(icons.calls, [Fruit.kiwi]);

    await tester.tap(find.byKey(const ValueKey('fruit-picker')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('fruit-mango')));
    await tester.tap(find.byKey(const ValueKey('fruit-mango')));
    await tester.pumpAndSettle();
    expect(icons.calls, [Fruit.kiwi, Fruit.mango]);
  });

  // Las listas de frutas de Android y Web se escriben a mano: tienen que
  // coincidir con el enum.
  test('el manifest, MainActivity, los recursos e index.html cubren todas las frutas', () {
    const main = 'android/app/src/main';
    final manifest = read('$main/AndroidManifest.xml');
    final activity = read('$main/kotlin/dev/cruxys/fruitsdoku/MainActivity.kt');
    final html = read('web/index.html');
    final names = Fruit.values.map((fruit) => fruit.name).toList();

    final aliases = RegExp(r'android:name="\.icon\.(\w+)"').allMatches(manifest);
    expect(aliases.map((match) => match[1]), names);
    final kotlin = RegExp(r'listOf\(([^)]*)\)').firstMatch(activity)![1]!;
    expect(RegExp(r'"(\w+)"').allMatches(kotlin).map((match) => match[1]), names);

    final script = RegExp(r'var fruits = \[([^\]]*)\]').firstMatch(html)![1]!;
    expect(RegExp(r"'(\w+)'").allMatches(script).map((match) => match[1]), names.skip(1));

    for (final name in names.skip(1)) {
      for (final path in [
        '$main/res/mipmap-anydpi-v26/ic_fruit_$name.xml',
        '$main/res/mipmap-xxxhdpi/ic_fruit_$name.png',
        '$main/res/drawable-xxxhdpi/ic_fruit_${name}_fg.png',
        'web/fruits/$name.png',
        'web/fruits/$name-192.png',
      ]) {
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
  });
}
