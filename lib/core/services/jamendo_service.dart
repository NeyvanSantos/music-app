import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:music_app/core/constants/api_keys.dart';
import 'package:music_app/core/models/song_model.dart';

class JamendoService {
  JamendoService._();

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.jamendo.com/v3.0',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  static bool get isConfigured => ApiKeys.jamendoClientId.trim().isNotEmpty;

  static Future<List<SongModel>> searchSongs(String query) async {
    final normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty || !isConfigured) return const [];

    try {
      final response = await _dio.get<dynamic>(
        'tracks',
        queryParameters: {
          'client_id': ApiKeys.jamendoClientId.trim(),
          'format': 'json',
          'namesearch': normalizedQuery,
          'limit': 20,
          'imagesize': 300,
          'include': 'licenses',
          'type': 'single albumtrack',
        },
      );
      final payload = response.data;
      if (payload is! Map || payload['results'] is! List) {
        debugPrint('Jamendo search returned an invalid response format.');
        return const [];
      }

      return (payload['results'] as List)
          .whereType<Map>()
          .map((track) => parseTrack(Map<String, dynamic>.from(track)))
          .whereType<SongModel>()
          .toList();
    } on DioException catch (error) {
      debugPrint(
        'Jamendo search failed (HTTP ${error.response?.statusCode ?? 'network'}).',
      );
      return const [];
    } catch (error) {
      debugPrint('Jamendo search failed (${error.runtimeType}).');
      return const [];
    }
  }

  static Future<String> getStreamUrl(String trackId) async {
    final normalizedTrackId = trackId.trim();
    if (normalizedTrackId.isEmpty) {
      throw ArgumentError.value(trackId, 'trackId', 'Must not be empty.');
    }
    if (!isConfigured) {
      throw StateError('Jamendo requires a configured client ID.');
    }

    final Response<dynamic> response;
    try {
      response = await _dio.get<dynamic>(
        'tracks',
        queryParameters: {
          'client_id': ApiKeys.jamendoClientId.trim(),
          'format': 'json',
          'id': normalizedTrackId,
          'audioformat': 'mp31',
        },
      );
    } on DioException catch (error) {
      throw StateError(
        'Jamendo stream lookup failed '
        '(HTTP ${error.response?.statusCode ?? 'network'}).',
      );
    }
    final payload = response.data;
    if (payload is! Map ||
        payload['results'] is! List ||
        (payload['results'] as List).isEmpty) {
      throw const FormatException(
        'Jamendo did not return a stream for this track.',
      );
    }

    final result = (payload['results'] as List).first;
    final streamUrl = result is Map ? _httpsUrl(result['audio']) : null;
    if (streamUrl == null) {
      throw const FormatException('Jamendo returned an invalid stream URL.');
    }
    return streamUrl;
  }

  static SongModel? parseTrack(Map<String, dynamic> track) {
    final trackId = _text(track['id']);
    final title = _text(track['name']);
    final artist = _text(track['artist_name']);
    if (trackId == null || title == null || artist == null) return null;

    return SongModel(
      id: 'jamendo:$trackId',
      title: title,
      artist: artist,
      thumbnailUrl: _httpsUrl(track['image']),
      providerTrackId: trackId,
      externalUrl: _httpsUrl(track['shareurl']),
      licenseUrl: _httpsUrl(track['license_ccurl']),
      source: SongSource.jamendo,
    );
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
