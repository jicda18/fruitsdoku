import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/logic/board_rules.dart';
import 'package:fruitsdoku/logic/fingerprint.dart';
import 'package:fruitsdoku/logic/progress_transfer.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/models/progress.dart';
import 'package:fruitsdoku/services/progress_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

LevelProgress done(Level level, {int? bestMs, int? completedAt}) => LevelProgress(
  fp: boardFingerprint(level.board),
  completed: true,
  bestMs: bestMs,
  completedAt: completedAt,
);

LevelProgress playing(Level level, int elapsedMs) => LevelProgress(
  fp: boardFingerprint(level.board),
  cells: List.filled(level.size * level.size, CellMark.cross),
  elapsedMs: elapsedMs,
);

void main() {
  testWidgets('exportar y leer el texto conserva el progreso', (tester) async {
    final levels = await loadRealLevels(tester);
    final [a, b, ...] = levels.levels[Difficulty.easy]!;
    final text = encodeTransfer(Progress({a.id: done(a, bestMs: 5000), b.id: playing(b, 700)}));
    expect(text, startsWith(transferPrefix));

    // Los saltos de línea que añade un correo no estorban.
    final back = decodeTransfer('${text.substring(0, 30)}\n ${text.substring(30)}\n', levels)!;
    expect(back.levels[a.id]!.bestMs, 5000);
    expect(back.levels[b.id]!.elapsedMs, 700);
  });

  testWidgets('un texto que no es un progreso da null', (tester) async {
    final levels = await loadRealLevels(tester);
    String wrap(Object json) => '$transferPrefix${base64Url.encode(utf8.encode(jsonEncode(json)))}';
    for (final text in [
      '',
      'hola',
      '$transferPrefix%%%',
      '$transferPrefix${base64Url.encode(utf8.encode('no es json'))}',
      wrap([1, 2]),
      wrap({'app': 'otra', 'version': 1, 'progress': <String, Object>{}}),
      wrap({
        'app': 'fruitsdoku',
        'version': 1,
        'progress': {'version': 2, 'levels': <String, Object>{}},
      }),
    ]) {
      expect(decodeTransfer(text, levels), isNull, reason: text);
    }
  });

  testWidgets('la fusión sigue la tabla de SPEC 09', (tester) async {
    final levels = await loadRealLevels(tester);
    final [a, b, c, d, e, f, g, ...] = levels.levels[Difficulty.easy]!;
    final local = Progress({
      a.id: done(a, bestMs: 9000, completedAt: 100),
      b.id: done(b, bestMs: 5000),
      c.id: playing(c, 1),
      d.id: playing(d, 1),
      f.id: playing(f, 1),
    });
    final imported = Progress({
      a.id: done(a, bestMs: 4000, completedAt: 200),
      b.id: playing(b, 2),
      c.id: done(c, bestMs: 3000),
      d.id: playing(d, 2),
      e.id: playing(e, 2),
      g.id: done(g),
    });

    final (:progress, :changed) = mergeProgress(local, imported);

    expect(progress.levels[a.id]!.bestMs, 4000);
    expect(progress.levels[a.id]!.completedAt, 100);
    expect(progress.levels[b.id]!.completed, isTrue);
    expect(progress.levels[b.id]!.bestMs, 5000);
    expect(progress.levels[c.id]!.completed, isTrue);
    expect(progress.levels[c.id]!.cells, isNull);
    expect(progress.levels[d.id]!.elapsedMs, 1);
    expect(progress.levels[e.id]!.elapsedMs, 2);
    expect(progress.levels[f.id]!.elapsedMs, 1);
    expect(progress.levels[g.id]!.completed, isTrue);
    expect(changed, 4); // a, c, e, g
    // Importar otra vez lo mismo no cambia nada.
    expect(mergeProgress(progress, imported).changed, 0);
  });

  group('pantalla', () {
    String? clipboard;

    setUp(() {
      clipboard = null;
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard = (call.arguments as Map)['text'] as String?;
          }
          if (call.method == 'Clipboard.getData') return {'text': clipboard};
          return null;
        },
      );
    });

    tearDown(() {
      TestWidgetsFlutterBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });

    Future<void> tapKey(WidgetTester tester, String key) async {
      final finder = find.byKey(ValueKey(key));
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    String completed(WidgetTester tester) =>
        tester.widget<Text>(find.byKey(const ValueKey('stats-completed'))).data!;

    testWidgets('exportar copia el progreso', (tester) async {
      final levels = await loadRealLevels(tester);
      final a = levels.levels[Difficulty.easy]!.first;
      SharedPreferences.setMockInitialValues({
        ProgressStore.key: Progress({a.id: done(a)}).toJsonString(),
      });
      await pumpApp(tester);
      await tapKey(tester, 'stats');
      await tapKey(tester, 'export');

      expect(find.text('Progreso copiado al portapapeles'), findsOneWidget);
      expect(decodeTransfer(clipboard!, levels)!.levels[a.id]!.completed, isTrue);
    });

    testWidgets('pegar e importar recupera el progreso y lo guarda', (tester) async {
      final levels = await loadRealLevels(tester);
      final a = levels.levels[Difficulty.easy]!.first;
      clipboard = encodeTransfer(Progress({a.id: done(a, bestMs: 2000)}));
      SharedPreferences.setMockInitialValues({});
      await pumpApp(tester);
      await tapKey(tester, 'stats');
      await tapKey(tester, 'import');
      await tapKey(tester, 'import-paste');
      await tapKey(tester, 'import-accept');
      expect(find.text('Se fusionará 1 nivel.'), findsOneWidget);
      await tapKey(tester, 'merge-confirm');

      expect(completed(tester), '1');
      final saved = await ProgressStore().load(levels);
      expect(saved.levels[a.id]!.bestMs, 2000);
    });

    testWidgets('un texto inválido muestra el error y no cambia nada', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await pumpApp(tester);
      await tapKey(tester, 'stats');
      await tapKey(tester, 'import');
      await tester.enterText(find.byKey(const ValueKey('import-text')), 'cualquier cosa');
      await tapKey(tester, 'import-accept');

      expect(find.text('El texto no es un progreso válido'), findsOneWidget);
      await tapKey(tester, 'import-cancel');
      expect(completed(tester), '0');
    });
  });
}
