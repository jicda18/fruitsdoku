import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('dev.cruxys.fruitsdoku/icon');

// Solo Android tiene el canal (MainActivity.kt).
Future<void> setAppIcon(String name) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  await _channel.invokeMethod<void>('setIcon', name);
}
