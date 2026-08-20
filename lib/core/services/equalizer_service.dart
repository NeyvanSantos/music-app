import 'package:flutter/services.dart';

class EqualizerService {
  EqualizerService._();
  static const _channel = MethodChannel('somax/equalizer');
  static Future<bool> initialize() async {
    try {
      return await _channel.invokeMethod<bool>('initialize') ?? false;
    } on PlatformException {
      return false;
    }
  }

  static Future<void> setEnabled(bool enabled) =>
      _channel.invokeMethod('setEnabled', {'enabled': enabled});
  static Future<void> setBandLevel(int band, double level) =>
      _channel.invokeMethod(
          'setBandLevel', {'band': band, 'level': (level * 100).round()});
}
