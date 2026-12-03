import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/services/song_download_service.dart';

void main() {
  test('does not download Audius or Jamendo tracks', () async {
    for (final source in [SongSource.audius, SongSource.jamendo]) {
      final song = SongModel(
        id: '${source.name}:1',
        title: 'Track',
        artist: 'Artist',
        source: source,
        providerTrackId: '1',
      );

      await expectLater(
        SongDownloadService.downloadSong(song),
        throwsA(isA<UnsupportedError>()),
      );
    }
  });
}
