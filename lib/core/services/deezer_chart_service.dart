import 'package:dio/dio.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/services/logger_service.dart';
import 'package:music_app/core/services/youtube_service.dart';

class DeezerChartService {
  DeezerChartService._();

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.deezer.com/',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  static const Map<String, int> genreIds = {
    'FUNK': 472,
    'PAGODE': 79,
    'SERTANEJO': 80,
    'POP': 132,
  };

  static Future<List<SongModel>> getGenreTopSongs(
    String genre, {
    int count = 10,
  }) async {
    final genreId = genreIds[genre];
    if (genreId == null) return [];

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'chart/$genreId/tracks',
        queryParameters: {'limit': count + 5},
      );
      final data = response.data?['data'];
      if (data is! List) return [];

      final tracks = data.whereType<Map<String, dynamic>>().map((track) {
        final artist = track['artist'];
        return (
          title: track['title']?.toString().trim() ?? '',
          artist: artist is Map<String, dynamic>
              ? artist['name']?.toString().trim() ?? ''
              : '',
        );
      }).where((track) => track.title.isNotEmpty && track.artist.isNotEmpty);

      return YouTubeService.resolveChartSongs(tracks, count: count);
    } catch (error, stackTrace) {
      LoggerService.error(
        'Erro ao carregar chart de $genre.',
        error: error,
        stackTrace: stackTrace,
        tag: 'DEEZER_CHART',
      );
      return [];
    }
  }
}
