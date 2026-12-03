import 'dart:async';
import 'dart:io';

import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/services/logger_service.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class YouTubeService {
  static YoutubeExplode? _mockYt;
  static final Map<String, ({String url, DateTime expiresAt})> _streamCache =
      {};
  static final Map<String, Future<String?>> _pendingStreams = {};

  /// Limite de URLs de stream mantidas em memória.
  static const int _maxStreamCacheEntries = 100;

  static void setMockClient(YoutubeExplode mock) {
    _mockYt = mock;
  }

  static YoutubeExplode get _yt => _mockYt ?? YoutubeExplode();

  static Future<List<SongModel>> searchSongs(String query) async {
    final client = _yt;
    try {
      String refinedQuery = query.trim();
      final lowercaseQuery = refinedQuery.toLowerCase();

      final isAlbumOrPlaylist = lowercaseQuery.contains('album') ||
          lowercaseQuery.contains('discograf') ||
          lowercaseQuery.contains('playlist') ||
          lowercaseQuery.contains('full') ||
          lowercaseQuery.contains('completo') ||
          lowercaseQuery.contains('mix') ||
          lowercaseQuery.contains('setlist') ||
          lowercaseQuery.contains('ao vivo') ||
          lowercaseQuery.contains('live');

      if (!isAlbumOrPlaylist && refinedQuery.split(' ').length <= 4) {
        refinedQuery += ' song official audio';
      }

      final searchList = await client.search.search(refinedQuery);
      return searchList.map((video) => SongModel.fromYouTube(video)).toList();
    } catch (e, stackTrace) {
      LoggerService.error(
        'Erro na busca do YouTube.',
        error: e,
        stackTrace: stackTrace,
        tag: 'YOUTUBE',
      );
      return [];
    } finally {
      if (_mockYt == null) client.close();
    }
  }

  static Future<String?> getStreamUrl(String videoId) async {
    final cached = _streamCache[videoId];
    if (cached != null && cached.expiresAt.isAfter(DateTime.now())) {
      return cached.url;
    }

    final pending = _pendingStreams[videoId];
    if (pending != null) return pending;

    final request = _fetchStreamUrl(videoId);
    _pendingStreams[videoId] = request;
    try {
      final url = await request;
      if (url != null) {
        _storeStreamUrl(videoId, url);
      }
      return url;
    } finally {
      _pendingStreams.remove(videoId);
    }
  }

  /// Guarda a URL descartando entradas expiradas e respeitando o limite.
  static void _storeStreamUrl(String videoId, String url) {
    final now = DateTime.now();
    _streamCache.removeWhere((_, entry) => !entry.expiresAt.isAfter(now));

    if (_streamCache.length >= _maxStreamCacheEntries &&
        !_streamCache.containsKey(videoId)) {
      String? oldestKey;
      DateTime? oldestExpiry;
      _streamCache.forEach((key, entry) {
        if (oldestExpiry == null || entry.expiresAt.isBefore(oldestExpiry!)) {
          oldestExpiry = entry.expiresAt;
          oldestKey = key;
        }
      });
      if (oldestKey != null) _streamCache.remove(oldestKey);
    }

    _streamCache[videoId] = (
      url: url,
      expiresAt: now.add(const Duration(minutes: 30)),
    );
  }

  static Future<String?> _fetchStreamUrl(String videoId) async {
    final client = _yt;
    try {
      final manifest = await client.videos.streamsClient.getManifest(videoId);
      final streamInfo = manifest.muxed.withHighestBitrate();
      return streamInfo.url.toString();
    } catch (e, stackTrace) {
      LoggerService.error(
        'Erro ao obter stream do YouTube.',
        error: e,
        stackTrace: stackTrace,
        tag: 'YOUTUBE',
      );
      return null;
    } finally {
      if (_mockYt == null) client.close();
    }
  }

  static Future<void> preloadStreamUrls(Iterable<SongModel> songs,
      {int count = 6}) async {
    final ids = songs
        .where((song) => song.source == SongSource.youtube)
        .map((song) => song.youtubeId ?? song.id)
        .where((id) => id.isNotEmpty && !id.startsWith('search:'))
        .take(count)
        .toList();
    for (var index = 0; index < ids.length; index += 2) {
      final end = index + 2 < ids.length ? index + 2 : ids.length;
      await Future.wait(ids.sublist(index, end).map(getStreamUrl));
    }
  }

  static Future<List<SongModel>> resolveChartSongs(
      Iterable<({String title, String artist})> tracks,
      {int count = 10}) async {
    final client = _yt;
    try {
      final resolved = await Future.wait(tracks.map((track) async {
        try {
          final results = await client.search
              .search('${track.title} ${track.artist} official audio');
          for (final video in results) {
            final duration = video.duration;
            if (duration != null &&
                duration >= const Duration(minutes: 1) &&
                duration <= const Duration(minutes: 10)) {
              return SongModel.fromYouTube(video)
                  .copyWith(title: track.title, artist: track.artist);
            }
          }
        } catch (_) {}
        return null;
      }));
      final seen = <String>{};
      return resolved
          .whereType<SongModel>()
          .where((song) => seen.add(song.id))
          .take(count)
          .toList();
    } finally {
      if (_mockYt == null) client.close();
    }
  }

  static Future<String> downloadAudioStreamToFile(
    String videoId,
    File destinationFile, {
    void Function(int received, int total)? onProgress,
  }) async {
    final client = _yt;
    IOSink? output;

    try {
      final manifest = await client.videos.streamsClient.getManifest(
        videoId,
        ytClients: [
          YoutubeApiClient.ios,
          YoutubeApiClient.androidMusic,
          YoutubeApiClient.tv,
        ],
      );
      final audio = manifest.audioOnly.withHighestBitrate();
      final audioStream = client.videos.streamsClient.get(audio).timeout(
            const Duration(seconds: 20),
          );

      if (await destinationFile.exists()) {
        await destinationFile.delete();
      }

      output = destinationFile.openWrite(mode: FileMode.writeOnly);

      final total = audio.size.totalBytes;
      var received = 0;

      await for (final chunk in audioStream) {
        received += chunk.length;
        output.add(chunk);
        onProgress?.call(received, total);
      }

      await output.flush();
      return audio.container.name;
    } catch (e, stackTrace) {
      LoggerService.error(
        'Erro ao baixar stream de audio do YouTube.',
        error: e,
        stackTrace: stackTrace,
        tag: 'YOUTUBE',
      );
      rethrow;
    } finally {
      await output?.close();
      if (_mockYt == null) client.close();
    }
  }

  static Future<List<SongModel>> getTrendingMusic({int count = 3}) async {
    final client = _yt;
    try {
      final searchList = await client.search.search(
        'top trending music songs ${DateTime.now().year}',
      );

      return searchList
          .take(count)
          .map((video) => SongModel.fromYouTube(video))
          .toList();
    } catch (e, stackTrace) {
      LoggerService.error(
        'Erro ao buscar trending.',
        error: e,
        stackTrace: stackTrace,
        tag: 'YOUTUBE',
      );
      return [];
    } finally {
      if (_mockYt == null) client.close();
    }
  }

  static Future<List<SongModel>> resolveChartSongs(
    Iterable<({String title, String artist})> tracks, {
    int count = 10,
  }) async {
    final client = _yt;

    try {
      final resolved = await Future.wait(
        tracks.map((track) async {
          try {
            final searchList = await client.search.search(
              '${track.title} ${track.artist} official audio',
            );

            for (final video in searchList) {
              final duration = video.duration;
              final isSongLength = duration != null &&
                  duration >= const Duration(minutes: 1) &&
                  duration <= const Duration(minutes: 10);
              if (!isSongLength) continue;

              return SongModel.fromYouTube(video).copyWith(
                title: track.title,
                artist: track.artist,
              );
            }
          } catch (error, stackTrace) {
            LoggerService.warning(
              'Falha ao resolver ${track.title} no YouTube: $error',
              tag: 'YOUTUBE',
            );
            LoggerService.debug(stackTrace.toString(), tag: 'YOUTUBE');
          }
          return null;
        }),
      );

      final seenIds = <String>{};
      return resolved
          .whereType<SongModel>()
          .where((song) => seenIds.add(song.id))
          .take(count)
          .toList();
    } catch (e, stackTrace) {
      LoggerService.error(
        'Erro ao resolver chart no YouTube.',
        error: e,
        stackTrace: stackTrace,
        tag: 'YOUTUBE',
      );
      return [];
    } finally {
      if (_mockYt == null) client.close();
    }
  }

  static void dispose() {
    _mockYt?.close();
  }
}
