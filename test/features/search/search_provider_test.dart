import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/features/search/presentation/providers/search_provider.dart';

void main() {
  test('keeps available provider results when another search fails', () async {
    final youtubeSong = SongModel(
      id: 'youtube-1',
      title: 'YouTube Track',
      artist: 'Artist',
      source: SongSource.youtube,
    );
    final jamendoSong = SongModel(
      id: 'jamendo:1',
      title: 'Jamendo Track',
      artist: 'Artist',
      source: SongSource.jamendo,
      providerTrackId: '1',
    );

    final songs = await searchSongsAcrossProviders(
      query: 'track',
      youtubeSearch: (_) async => [youtubeSong],
      audiusSearch: (_) async => throw Exception('network unavailable'),
      jamendoSearch: (_) async => [jamendoSong],
    );

    expect(songs.map((song) => song.id), ['youtube-1', 'jamendo:1']);
  });
}
