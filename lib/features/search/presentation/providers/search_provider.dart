import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/services/youtube_service.dart';
import 'package:music_app/core/providers/songs_cache_provider.dart';

// Provedor para o termo de busca atual
// No Riverpod 3.0, Notifier é preferido sobre StateProvider
final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(() {
  return SearchQueryNotifier();
});

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void updateQuery(String newQuery) {
    state = newQuery;
  }
}

// Provedor de busca simplificado usando FutureProvider.family
final youtubeSearchProvider = FutureProvider.autoDispose
    .family<List<SongModel>, String>((ref, query) async {
  if (query.trim().isEmpty) return [];
  await Future<void>.delayed(const Duration(milliseconds: 450));
  final raw = await YouTubeService.searchSongs(query.trim());
  final seen = <String>{};
  final songs =
      raw.map(_cleanSong).where((song) => seen.add(song.id)).take(30).toList();
  // Cache todas as músicas encontradas
  cacheSongsLater(ref, songs);
  unawaited(YouTubeService.preloadStreamUrls(songs));
  return songs;
});

SongModel _cleanSong(SongModel song) {
  var title = song.title
      .replaceAll(
          RegExp(
              r'\s*[\(\[]\s*(official\s*)?(music\s*)?(video|audio|visualizer|lyric(s)?|clipe)(\s*oficial)?\s*[\)\]]',
              caseSensitive: false),
          '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final artist = song.artist
      .replaceAll(RegExp(r'\s*-\s*Topic$', caseSensitive: false), '')
      .trim();
  final separator = title.indexOf(' - ');
  if (separator > 0 &&
      title
          .substring(0, separator)
          .toLowerCase()
          .contains(artist.toLowerCase())) {
    title = title.substring(separator + 3).trim();
  }
  return song.copyWith(title: title, artist: artist);
}
