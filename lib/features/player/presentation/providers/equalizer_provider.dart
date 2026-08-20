import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_app/core/providers/shared_prefs_provider.dart';
import 'package:music_app/core/services/equalizer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EqualizerState {
  const EqualizerState(
      {this.enabled = false,
      this.available = true,
      this.preset = 'Personalizado',
      this.levels = const [0, 0, 0, 0, 0]});
  final bool enabled, available;
  final String preset;
  final List<double> levels;
  EqualizerState copyWith(
          {bool? enabled,
          bool? available,
          String? preset,
          List<double>? levels}) =>
      EqualizerState(
          enabled: enabled ?? this.enabled,
          available: available ?? this.available,
          preset: preset ?? this.preset,
          levels: levels ?? this.levels);
}

final equalizerProvider =
    NotifierProvider<EqualizerNotifier, EqualizerState>(EqualizerNotifier.new);

class EqualizerNotifier extends Notifier<EqualizerState> {
  static const presets = <String, List<double>>{
    'Equilibrado': [0, 0, 0, 0, 0],
    'Graves': [7, 5, 1, -1, -2],
    'Vocal': [-2, 0, 5, 4, 1],
    'Pop': [-1, 3, 5, 3, -1],
    'Eletrônica': [6, 3, 0, 3, 6],
    'Acústico': [2, 1, 3, 4, 2]
  };
  late SharedPreferences _prefs;
  @override
  EqualizerState build() {
    _prefs = ref.watch(sharedPreferencesProvider);
    final values = _prefs
        .getStringList('equalizer_levels')
        ?.map(double.tryParse)
        .whereType<double>()
        .toList();
    final initial = EqualizerState(
        enabled: _prefs.getBool('equalizer_enabled') ?? false,
        levels: values?.length == 5 ? values! : const [0, 0, 0, 0, 0]);
    unawaited(_init(initial));
    return initial;
  }

  Future<void> _init(EqualizerState initial) async {
    final available = await EqualizerService.initialize();
    if (!available) {
      state = state.copyWith(available: false, enabled: false);
      return;
    }
    await EqualizerService.setEnabled(initial.enabled);
    if (initial.enabled) await _apply(initial.levels);
  }

  Future<void> setEnabled(bool value) async {
    if (!state.available) return;
    state = state.copyWith(enabled: value);
    await _prefs.setBool('equalizer_enabled', value);
    await EqualizerService.setEnabled(value);
    if (value) await _apply(state.levels);
  }

  Future<void> setBand(int band, double value) async {
    final levels = [...state.levels]..[band] = value;
    state = state.copyWith(levels: levels, preset: 'Personalizado');
    await _save(levels);
    if (state.enabled) await EqualizerService.setBandLevel(band, value);
  }

  Future<void> applyPreset(String name) async {
    final levels = presets[name];
    if (levels == null) return;
    state = state.copyWith(levels: [...levels], preset: name);
    await _save(levels);
    if (state.enabled) await _apply(levels);
  }

  Future<void> reset() => applyPreset('Equilibrado');
  Future<void> _apply(List<double> levels) async {
    for (var i = 0; i < levels.length; i++) {
      await EqualizerService.setBandLevel(i, levels[i]);
    }
  }

  Future<void> _save(List<double> levels) => _prefs.setStringList(
      'equalizer_levels', levels.map((e) => '$e').toList());
}
