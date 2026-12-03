import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/services/audius_service.dart';
import 'package:music_app/core/services/jamendo_service.dart';

void main() {
  group('AudiusService', () {
    test('maps track metadata, permalink, and artwork mirrors', () {
      final song = AudiusService.parseTrack({
        'id': 'a-123',
        'title': 'Track',
        'user': {'name': 'Artist'},
        'permalink': '/artist/track',
        'artwork': {
          '1000x1000': 'https://images.example/cover.jpg',
          'mirrors': ['https://mirror.example/cover.jpg'],
        },
      });

      expect(song, isNotNull);
      expect(song!.id, 'audius:a-123');
      expect(song.source, SongSource.audius);
      expect(song.providerTrackId, 'a-123');
      expect(song.externalUrl, 'https://audius.co/artist/track');
      expect(song.effectiveThumbnailUrls, [
        'https://images.example/cover.jpg',
        'https://mirror.example/cover.jpg',
      ]);
    });

    test('ignores malformed tracks without an ID or title', () {
      expect(
        AudiusService.parseTrack({
          'user': {'name': 'Artist'}
        }),
        isNull,
      );
    });
  });

  group('JamendoService', () {
    test('maps attribution and license without exposing a download URL', () {
      final song = JamendoService.parseTrack({
        'id': 42,
        'name': 'Track',
        'artist_name': 'Artist',
        'image': 'https://images.example/cover.jpg',
        'shareurl': 'https://www.jamendo.com/track/42',
        'license_ccurl': 'https://creativecommons.org/licenses/by/4.0/',
        'audio': 'https://stream.example/track.mp3',
        'audiodownload': 'https://download.example/track.mp3',
      });

      expect(song, isNotNull);
      expect(song!.id, 'jamendo:42');
      expect(song.source, SongSource.jamendo);
      expect(song.providerTrackId, '42');
      expect(song.externalUrl, 'https://www.jamendo.com/track/42');
      expect(
        song.licenseUrl,
        'https://creativecommons.org/licenses/by/4.0/',
      );
      expect(song.audioUrl, isNull);
    });

    test('ignores malformed tracks without required metadata', () {
      expect(
        JamendoService.parseTrack({'id': 42, 'artist_name': 'Artist'}),
        isNull,
      );
    });
  });
}
