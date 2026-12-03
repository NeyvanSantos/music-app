import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/services/local_storage_service.dart';
import 'package:music_app/features/library/presentation/providers/library_providers.dart';

/// As playlists são locais e anônimas desde a refatoração da biblioteca:
/// criar playlist NÃO exige login. Estes testes cobrem esse contrato atual.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;

  final song = SongModel(
    id: 'song_123',
    title: 'Test Song',
    artist: 'Artist',
    youtubeId: 'yt_123',
    thumbnailUrl: '',
    source: SongSource.youtube,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalStorageService.init();
    container = ProviderContainer();
  });

  tearDown(() => container.dispose());

  group('UserPlaylistsNotifier', () {
    test('cria playlist local mesmo sem usuário logado', () async {
      final controller = container.read(libraryControllerProvider);

      final id = await controller.createPlaylist('Nova');

      final playlists = container.read(userPlaylistsProvider);
      expect(playlists, hasLength(1));
      expect(playlists.single.id, id);
      expect(playlists.single.name, 'Nova');
    });

    test('não duplica a mesma música na playlist', () async {
      final controller = container.read(libraryControllerProvider);
      final id = await controller.createPlaylist('Favoritas');

      await controller.addSongToPlaylist(id, song);
      await controller.addSongToPlaylist(id, song);

      final playlist = container.read(userPlaylistsProvider).single;
      expect(playlist.songIds, <String>['song_123']);
    });

    test('persiste a música adicionada para reidratar após reiniciar', () async {
      final controller = container.read(libraryControllerProvider);
      final id = await controller.createPlaylist('Favoritas');

      await controller.addSongToPlaylist(id, song);

      final known = LocalStorageService.getKnownSongs();
      expect(known.map((item) => item.id), contains('song_123'));
    });

    test('remove playlist', () async {
      final controller = container.read(libraryControllerProvider);
      final id = await controller.createPlaylist('Temp');

      await controller.deletePlaylist(id);

      expect(container.read(userPlaylistsProvider), isEmpty);
    });
  });

  group('FavoriteSongsNotifier', () {
    test('alterna o favorito da música', () async {
      final controller = container.read(libraryControllerProvider);

      await controller.toggleFavorite(song);
      expect(
        container.read(favoriteSongsProvider).map((item) => item.id),
        <String>['song_123'],
      );

      await controller.toggleFavorite(song);
      expect(container.read(favoriteSongsProvider), isEmpty);
    });
  });
}
