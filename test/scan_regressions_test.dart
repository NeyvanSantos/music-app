import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:music_app/core/models/app_version_config.dart';
import 'package:music_app/core/models/search_history_model.dart';
import 'package:music_app/core/providers/shared_prefs_provider.dart';
import 'package:music_app/features/search/presentation/providers/search_history_provider.dart';
import 'package:music_app/features/player/presentation/providers/player_provider.dart';
import 'package:music_app/core/services/audio_handler.dart';
import 'package:music_app/main.dart' as app;
import 'package:audio_service/audio_service.dart';

class CountingPlayer extends PlayerNotifier {
  int skips = 0;
  @override
  void next() => skips++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('malformed OTA fields do not interrupt configuration parsing', () {
    final config = AppVersionConfig.fromMap(const {
      'channel': 12,
      'latest_version': 270,
      'update_url': false,
      'apk_sha256': [],
      'is_mandatory': 'false',
      'whats_new': ['Valid', 42],
    });
    expect(config.channel, 'stable');
    expect(config.latestVersion, '1.0.0');
    expect(config.updateUrl, isEmpty);
    expect(config.apkSha256, isNull);
    expect(config.isMandatory, isTrue);
    expect(config.whatsNew, ['Valid']);
  });
  test('damaged search history preserves valid entries', () async {
    SharedPreferences.setMockInitialValues({
      'search_history': [
        'invalid json',
        '{"query":"bad","timestamp":"invalid"}',
        SearchHistoryEntry(query: 'Valid', timestamp: DateTime(2026)).toJson(),
        '[]',
      ]
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
    ]);
    addTearDown(container.dispose);
    expect(
        container.read(searchHistoryProvider).map((e) => e.query), ['Valid']);
  });
  testWidgets('completion and error emissions advance only once',
      (tester) async {
    final handler = MusicHandler();
    app.audioHandler = handler;
    final player = CountingPlayer();
    final container = ProviderContainer(overrides: [
      playerProvider.overrideWith(() => player),
    ]);
    addTearDown(() {
      container.dispose();
      app.audioHandler = null;
    });
    container.read(playerProvider);
    await tester.pump();
    void emit(AudioProcessingState state) => handler.playbackState.add(
          PlaybackState(processingState: state),
        );
    emit(AudioProcessingState.completed);
    emit(AudioProcessingState.completed);
    emit(AudioProcessingState.completed);
    await tester.pump();
    expect(player.skips, 1);
    emit(AudioProcessingState.error);
    emit(AudioProcessingState.error);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(player.skips, 2);
    emit(AudioProcessingState.ready);
    emit(AudioProcessingState.error);
    await tester.pump();
    emit(AudioProcessingState.loading);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(player.skips, 2);
  });
}
