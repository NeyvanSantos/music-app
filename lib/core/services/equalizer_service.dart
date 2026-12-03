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

  static Future<void> setEnabled(bool enabled) async {
    await _channel.invokeMethod<void>('setEnabled', {'enabled': enabled});
  }

  static Future<void> setBandLevel(int band, double decibels) async {
    await _channel.invokeMethod<void>('setBandLevel', {
      'band': band,
      'level': (decibels * 100).round(),
    });
  }
}
