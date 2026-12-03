import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/services/local_storage_service.dart';
import 'package:music_app/features/home/presentation/providers/home_feed_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorageService.init();
    await LocalStorageService.clearListeningHistory();
  });

  SongModel song(int index) => SongModel(
        id: 'song-$index',
        title: 'Música $index',
        artist: 'Artista',
        source: SongSource.youtube,
      );

  test('registra a faixa mais recente sem duplicar', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(listeningHistoryProvider.notifier);

    await notifier.record(song(1));
    await notifier.record(song(2));
    await notifier.record(song(1));

    final history = container.read(listeningHistoryProvider);
    expect(history.map((item) => item.id), ['song-1', 'song-2']);
  });

  test('limita o histórico e permite limpar os dados persistidos', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(listeningHistoryProvider.notifier);

    for (var index = 0; index < 35; index++) {
      await notifier.record(song(index));
    }
    expect(container.read(listeningHistoryProvider), hasLength(30));

    await notifier.clear();
    expect(container.read(listeningHistoryProvider), isEmpty);
    expect(LocalStorageService.getListeningHistory(), isEmpty);
  });
}
