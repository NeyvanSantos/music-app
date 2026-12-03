import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/services/audio_handler.dart';
import 'package:music_app/features/home/presentation/providers/home_feed_provider.dart';
import 'package:music_app/features/player/domain/models/player_state.dart';
import 'package:music_app/features/player/presentation/providers/player_provider.dart';
import 'package:music_app/main.dart' as app;

class _RecordingMusicHandler extends MusicHandler {
  SongModel? requestedSong;
  SongModel? preloadedSong;

  @override
  bool get isInitialized => true;

  @override
  Future<void> loadSong(SongModel song) async {
    requestedSong = song;
  }

  @override
  Future<void> preloadSong(SongModel song) async {
    preloadedSong = song;
  }

  @override
  Future<void> clearPreloadedSong() async {
    preloadedSong = null;
  }
}

class _EmptyListeningHistory extends ListeningHistoryNotifier {
  @override
  List<SongModel> build() => const [];

  @override
  Future<void> record(SongModel song) async {}
}

SongModel _song(String id) => SongModel(
      id: id,
      title: 'Track $id',
      artist: 'Artist',
      source: SongSource.youtube,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _RecordingMusicHandler handler;
  late ProviderContainer container;

  setUp(() {
    handler = _RecordingMusicHandler();
    app.audioHandler = handler;
    container = ProviderContainer(
      overrides: [
        playerProvider.overrideWith(PlayerNotifier.new),
        listeningHistoryProvider.overrideWith(_EmptyListeningHistory.new),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    app.audioHandler = null;
  });

  test('preloads the next song after the current song starts', () async {
    final current = _song('current');
    final next = _song('next');

    container
        .read(playerProvider.notifier)
        .setSong(current, newQueue: [current, next]);
    await Future<void>.delayed(Duration.zero);

    expect(handler.requestedSong?.id, current.id);
    expect(handler.preloadedSong?.id, next.id);
  });

  test('refreshes the preloaded song when play-next changes the queue',
      () async {
    final current = _song('current');
    final next = _song('next');
    final priority = _song('priority');
    final player = container.read(playerProvider.notifier);

    player.setSong(current, newQueue: [current, next]);
    await Future<void>.delayed(Duration.zero);
    player.playNext(priority);

    expect(handler.preloadedSong?.id, priority.id);
  });

  test('shuffle advances to the song already chosen for preloading', () async {
    final current = _song('current');
    final queue = [current, _song('second'), _song('third')];
    final player = container.read(playerProvider.notifier);

    player.setSong(current, newQueue: queue);
    await Future<void>.delayed(Duration.zero);
    player.toggleShuffle();
    final plannedNext = handler.preloadedSong;

    expect(plannedNext, isNotNull);
    player.next();

    expect(container.read(playerProvider).currentSong?.id, plannedNext!.id);
  });

  test('repeat-one mode does not preload another queue item', () async {
    final current = _song('current');
    final next = _song('next');
    final player = container.read(playerProvider.notifier);

    player.setSong(current, newQueue: [current, next]);
    await Future<void>.delayed(Duration.zero);
    player.toggleRepeat();
    player.toggleRepeat();

    expect(container.read(playerProvider).repeatMode, PlayerRepeatMode.one);
    expect(handler.preloadedSong, isNull);
  });
}
