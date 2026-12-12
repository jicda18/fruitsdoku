import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/logic/board_rules.dart';
import 'package:fruitsdoku/logic/fingerprint.dart';
import 'package:fruitsdoku/logic/stats.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/models/progress.dart';
import 'package:fruitsdoku/services/progress_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  testWidgets('computeStats cuenta completados, en curso y tiempos', (tester) async {
    final levels = await loadRealLevels(tester);
    final size = levels.sizesOf(Difficulty.easy).first;
    final group = levels.levelsOf(Difficulty.easy, size);

    LevelProgress done(int index, int? bestMs) =>
        LevelProgress(fp: boardFingerprint(group[index].board), completed: true, bestMs: bestMs);

    final stats = computeStats(
      levels,
      Progress({
        group[0].id: done(0, 10000),
        group[1].id: done(1, 30000),
        group[2].id: done(2, null), // sin récord: cuenta, pero no para los tiempos
        group[3].id: LevelProgress(
          fp: boardFingerprint(group[3].board),
          cells: List.filled(size * size, CellMark.empty),
        ),
      }),
    );

    final first = stats.byDifficulty[Difficulty.easy]!.first;
    expect(first.completed, 3);
    expect(first.total, group.length);
    expect(first.bestMs, 10000);
    expect(first.averageMs, 20000);
    expect(stats.completed, 3);
    expect(stats.inProgress, 1);
    expect(stats.totalMs, 40000);
    expect(stats.bestBySize, {size: 10000});
  });

  testWidgets('la pantalla de estadísticas se abre desde el inicio', (tester) async {
    final levels = await loadRealLevels(tester);
    final size = levels.sizesOf(Difficulty.easy).first;
    final level = levels.levelsOf(Difficulty.easy, size).first;
    SharedPreferences.setMockInitialValues({
      ProgressStore.key: Progress({
        level.id: LevelProgress(fp: boardFingerprint(level.board), completed: true, bestMs: 65000),
      }).toJsonString(),
    });
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('stats')));
    await tester.pumpAndSettle();

    String text(String key) => tester.widget<Text>(find.byKey(ValueKey(key))).data!;
    expect(text('stats-completed'), '1');
    expect(text('stats-total-time'), '1:05');
    expect(text('stats-easy-$size-count'), '1/${levels.levelsOf(Difficulty.easy, size).length}');
    expect(text('stats-easy-$size-best'), '1:05');
    expect(text('stats-best-$size'), '1:05');
  });
}
