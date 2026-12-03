import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:music_app/core/constants/api_keys.dart';
import 'package:music_app/core/models/song_model.dart';

class AudiusService {
  AudiusService._();

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.audius.co/v1',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  static Future<List<SongModel>> searchSongs(String query) async {
    final normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) return const [];

    try {
      final response = await _dio.get<dynamic>(
        'tracks/search',
        queryParameters: {
          'query': normalizedQuery,
          'limit': 20,
          'app_name': 'Somax',
        },
        options: Options(
          headers: ApiKeys.audiusApiKey.trim().isEmpty
              ? null
              : {'x-api-key': ApiKeys.audiusApiKey.trim()},
        ),
      );
      final payload = response.data;
      if (payload is! Map || payload['data'] is! List) {
        debugPrint('Audius search returned an invalid response format.');
        return const [];
      }

      return (payload['data'] as List)
          .whereType<Map>()
          .map((track) => parseTrack(Map<String, dynamic>.from(track)))
          .whereType<SongModel>()
          .toList();
    } on DioException catch (error) {
      debugPrint(
        'Audius search failed (HTTP ${error.response?.statusCode ?? 'network'}).',
      );
      return const [];
    } catch (error) {
      debugPrint('Audius search failed (${error.runtimeType}).');
      return const [];
    }
  }

  static Future<String> getStreamUrl(String trackId) async {
    final normalizedTrackId = trackId.trim();
    if (normalizedTrackId.isEmpty) {
      throw ArgumentError.value(trackId, 'trackId', 'Must not be empty.');
    }

    final Response<dynamic> response;
    try {
      response = await _dio.get<dynamic>(
        'tracks/${Uri.encodeComponent(normalizedTrackId)}/stream',
        queryParameters: const {'app_name': 'Somax'},
        options: Options(
          responseType: ResponseType.stream,
          followRedirects: false,
          validateStatus: (status) => status != null && status < 400,
          headers: ApiKeys.audiusApiKey.trim().isEmpty
              ? null
              : {'x-api-key': ApiKeys.audiusApiKey.trim()},
        ),
      );
    } on DioException catch (error) {
      throw StateError(
        'Audius stream lookup failed '
        '(HTTP ${error.response?.statusCode ?? 'network'}).',
      );
    }

    final statusCode = response.statusCode;
    final location = response.headers.value('location');
    final body = response.data;
    if (body is ResponseBody) {
      await body.stream.listen((_) {}).cancel();
    }
    if (statusCode == null ||
        statusCode < 300 ||
        statusCode >= 400 ||
        location == null ||
        location.trim().isEmpty) {
      throw const FormatException('Audius did not return a stream redirect.');
    }

    final streamUri =
        Uri.parse('https://api.audius.co/v1/').resolve(location.trim());
    if (streamUri.scheme != 'https' || streamUri.host.isEmpty) {
      throw const FormatException('Audius returned an invalid stream URL.');
    }
    return streamUri.toString();
  }

  static SongModel? parseTrack(Map<String, dynamic> track) {
    final trackId = _text(track['id']);
    final title = _text(track['title']);
    final rawArtist = track['user'];
    final artist = rawArtist is Map
        ? _text(rawArtist['name']) ?? _text(rawArtist['handle'])
        : _text(track['artist_name']);
    if (trackId == null || title == null || artist == null) return null;

    final artwork = track['artwork'] ??
        (rawArtist is Map ? rawArtist['profile_picture'] : null);
    final imageUrls = _imageUrls(artwork);
    final permalink = _audiusUrl(track['permalink']);

    return SongModel(
      id: 'audius:$trackId',
      title: title,
      artist: artist,
      thumbnailUrl: imageUrls.isEmpty ? null : imageUrls.first,
      thumbnailMirrors: imageUrls.skip(1).toList(),
      providerTrackId: trackId,
      externalUrl: permalink,
      source: SongSource.audius,
    );
  }

  static List<String> _imageUrls(dynamic artwork) {
    final candidates = <dynamic>[];
    if (artwork is String) {
      candidates.add(artwork);
    } else if (artwork is Map) {
      for (final key in ['1000x1000', '480x480', '150x150', 'url']) {
        candidates.add(artwork[key]);
      }
      final mirrors = artwork['mirrors'];
      if (mirrors is Iterable) {
        candidates.addAll(mirrors);
      } else if (mirrors is Map) {
        candidates.addAll(mirrors.values);
      }
    } else if (artwork is Iterable) {
      candidates.addAll(artwork);
    }

    final urls = <String>{};
    for (final candidate in candidates) {
      final value = _httpsUrl(candidate);
      if (value != null) urls.add(value);
    }
    return urls.toList(growable: false);
  }

  static String? _audiusUrl(dynamic value) {
    final text = _text(value);
    if (text == null) return null;
    final uri = Uri.tryParse(text);
    final candidate = uri != null && uri.hasScheme
        ? uri
        : Uri.parse(
            'https://audius.co/${text.replaceFirst(RegExp(r'^/+'), '')}');
    return candidate.scheme == 'https' && candidate.host.isNotEmpty
        ? candidate.toString()
        : null;
  }

  static String? _httpsUrl(dynamic value) {
    final text = _text(value);
    if (text == null) return null;
    final uri = Uri.tryParse(text);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? uri.toString()
        : null;
  }

  static String? _text(dynamic value) {
    if (value is! String && value is! num) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }
}
