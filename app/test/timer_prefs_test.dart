import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/services/timer_prefs_store.dart';
import 'package:fruitsdoku/state/timer_prefs_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TimerPrefsStore', () {
    test('sin clave el cronómetro es visible', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await TimerPrefsStore().loadVisible(), isTrue);
    });

    test('un valor desconocido o de otro tipo da visible', () async {
      for (final bad in <Object>['quizá', '', 3, true]) {
        SharedPreferences.setMockInitialValues({TimerPrefsStore.key: bad});
        expect(await TimerPrefsStore().loadVisible(), isTrue, reason: 'valor $bad');
      }
    });

    test('«hidden» da oculto y «shown» da visible', () async {
      SharedPreferences.setMockInitialValues({TimerPrefsStore.key: 'hidden'});
      expect(await TimerPrefsStore().loadVisible(), isFalse);
      SharedPreferences.setMockInitialValues({TimerPrefsStore.key: 'shown'});
      expect(await TimerPrefsStore().loadVisible(), isTrue);
    });
  });

  group('TimerPrefsController', () {
    test('toggle guarda y load restaura', () async {
      SharedPreferences.setMockInitialValues({});
      final store = TimerPrefsStore();
      final controller = TimerPrefsController(store);
      expect(controller.visible, isTrue);

      await controller.toggle();
      expect(controller.visible, isFalse);
      expect((await SharedPreferences.getInstance()).getString(TimerPrefsStore.key), 'hidden');

      final other = TimerPrefsController(store);
      await other.load();
      expect(other.visible, isFalse);

      await other.toggle();
      expect(other.visible, isTrue);
      expect((await SharedPreferences.getInstance()).getString(TimerPrefsStore.key), 'shown');
    });

    test('con toques rápidos gana el último', () async {
      SharedPreferences.setMockInitialValues({});
      final controller = TimerPrefsController(TimerPrefsStore());
      unawaited(controller.toggle());
      unawaited(controller.toggle());
      await controller.toggle();
      expect(controller.visible, isFalse);
      expect(await TimerPrefsStore().loadVisible(), isFalse);
    });
  });
}
