import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_app/core/providers/shared_prefs_provider.dart';
import 'package:music_app/core/services/equalizer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EqualizerState {
  const EqualizerState({
    this.enabled = false,
    this.available = true,
    this.preset = 'Personalizado',
    this.levels = const [0, 0, 0, 0, 0],
  });

  final bool enabled;
  final bool available;
  final String preset;
  final List<double> levels;

  EqualizerState copyWith({
    bool? enabled,
    bool? available,
    String? preset,
    List<double>? levels,
  }) =>
      EqualizerState(
        enabled: enabled ?? this.enabled,
        available: available ?? this.available,
        preset: preset ?? this.preset,
        levels: levels ?? this.levels,
      );
}

final equalizerProvider =
    NotifierProvider<EqualizerNotifier, EqualizerState>(EqualizerNotifier.new);

class EqualizerNotifier extends Notifier<EqualizerState> {
  static const _enabledKey = 'equalizer_enabled';
  static const _levelsKey = 'equalizer_levels';
  late SharedPreferences _prefs;

  static const presets = <String, List<double>>{
    'Equilibrado': [0, 0, 0, 0, 0],
    'Graves': [7, 5, 1, -1, -2],
    'Vocal': [-2, 0, 5, 4, 1],
    'Pop': [-1, 3, 5, 3, -1],
    'Eletrônica': [6, 3, 0, 3, 6],
    'Acústico': [2, 1, 3, 4, 2],
  };

  @override
  EqualizerState build() {
    _prefs = ref.watch(sharedPreferencesProvider);
    final stored = _prefs.getStringList(_levelsKey);
    final levels = stored?.map(double.tryParse).whereType<double>().toList();
    final initial = EqualizerState(
      enabled: _prefs.getBool(_enabledKey) ?? false,
      levels: levels?.length == 5 ? levels! : const [0, 0, 0, 0, 0],
    );
    unawaited(_initialize(initial));
    return initial;
  }

  Future<void> _initialize(EqualizerState initial) async {
    final available = await EqualizerService.initialize();
    if (!available) {
      state = state.copyWith(available: false, enabled: false);
      return;
    }
    await EqualizerService.setEnabled(initial.enabled);
    if (initial.enabled) await _applyLevels(initial.levels);
  }

  Future<void> setEnabled(bool enabled) async {
    if (!state.available) return;
    state = state.copyWith(enabled: enabled);
    await _prefs.setBool(_enabledKey, enabled);
    await EqualizerService.setEnabled(enabled);
    if (enabled) await _applyLevels(state.levels);
  }

  Future<void> setBand(int band, double value) async {
    if (band < 0 || band >= state.levels.length) return;
    final levels = [...state.levels]..[band] = value;
    state = state.copyWith(levels: levels, preset: 'Personalizado');
    await _saveLevels(levels);
    if (state.enabled) await EqualizerService.setBandLevel(band, value);
  }

  Future<void> applyPreset(String name) async {
    final levels = presets[name];
    if (levels == null) return;
    state = state.copyWith(levels: [...levels], preset: name);
    await _saveLevels(levels);
    if (state.enabled) await _applyLevels(levels);
  }

  Future<void> reset() => applyPreset('Equilibrado');

  Future<void> _applyLevels(List<double> levels) async {
    for (var band = 0; band < levels.length; band++) {
      await EqualizerService.setBandLevel(band, levels[band]);
    }
  }

  Future<void> _saveLevels(List<double> levels) =>
      _prefs.setStringList(_levelsKey, levels.map((e) => '$e').toList());
}
