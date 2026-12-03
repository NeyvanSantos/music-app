import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/providers/songs_cache_provider.dart';
import 'package:music_app/core/services/audius_service.dart';
import 'package:music_app/core/services/jamendo_service.dart';
import 'package:music_app/core/services/youtube_service.dart';

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(() {
  return SearchQueryNotifier();
});

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void updateQuery(String newQuery) => state = newQuery;
}

class ArtistSearchResult {
  const ArtistSearchResult(
      {required this.name, required this.thumbnailUrl, required this.songs});
  final String name;
  final String? thumbnailUrl;
  final List<SongModel> songs;
}

class SearchResults {
  const SearchResults({required this.songs, required this.artists});
  final List<SongModel> songs;
  final List<ArtistSearchResult> artists;
}

typedef SongSearchFunction = Future<List<SongModel>> Function(String query);

Future<List<SongModel>> searchSongsAcrossProviders({
  required String query,
  required SongSearchFunction youtubeSearch,
  required SongSearchFunction audiusSearch,
  required SongSearchFunction jamendoSearch,
}) async {
  final results = await Future.wait([
    _searchProvider('YouTube', youtubeSearch, query),
    _searchProvider('Audius', audiusSearch, query),
    _searchProvider('Jamendo', jamendoSearch, query),
  ]);
  final seen = <String>{};
  return results
      .expand((songs) => songs)
      .where((song) => seen.add(song.id))
      .toList();
}

Future<List<SongModel>> _searchProvider(
  String provider,
  SongSearchFunction search,
  String query,
) async {
  try {
    return await search(query);
  } catch (error) {
    debugPrint('$provider search failed (${error.runtimeType}).');
    return const [];
  }
}

final youtubeSearchProvider = FutureProvider.autoDispose
    .family<SearchResults, String>((ref, query) async {
  final normalizedQuery = query.trim();
  if (normalizedQuery.isEmpty) {
    return const SearchResults(songs: [], artists: []);
  }

  await Future<void>.delayed(const Duration(milliseconds: 450));
  final rawSongs = await searchSongsAcrossProviders(
    query: normalizedQuery,
    youtubeSearch: YouTubeService.searchSongs,
    audiusSearch: AudiusService.searchSongs,
    jamendoSearch: JamendoService.searchSongs,
  );
  final songs = rawSongs.map(_cleanSongMetadata).toList();
  cacheSongsLater(ref, songs);

  final grouped = <String, List<SongModel>>{};
  for (final song in songs) {
    if (song.artist.isEmpty) continue;
    grouped.putIfAbsent(song.artist, () => []).add(song);
  }
  final artists = grouped.entries
      .map((entry) => ArtistSearchResult(
            name: entry.key,
            thumbnailUrl: entry.value.first.thumbnailUrl,
            songs: entry.value,
          ))
      .toList()
    ..sort((a, b) => b.songs.length.compareTo(a.songs.length));

  return SearchResults(songs: songs, artists: artists.take(10).toList());
});

SongModel _cleanSongMetadata(SongModel song) {
  if (song.source != SongSource.youtube) return song;

  var title = song.title
      .replaceAll(
        RegExp(
          r'\s*[\(\[]\s*(official\s*)?(music\s*)?(video|audio|visualizer|lyric(s)?|clipe)(\s*oficial)?\s*[\)\]]',
          caseSensitive: false,
        ),
        '',
      )
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final separator = title.indexOf(' - ');
  if (separator > 0 &&
      _sameArtist(title.substring(0, separator), song.artist)) {
    title = title.substring(separator + 3).trim();
  }
  final artist = song.artist
      .replaceAll(RegExp(r'\s*-\s*Topic$', caseSensitive: false), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return song.copyWith(title: title, artist: artist);
}

bool _sameArtist(String value, String artist) {
  String normalize(String text) =>
      text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  final left = normalize(value);
  final right = normalize(artist.replaceAll(RegExp(r'\s*-\s*Topic$'), ''));
  return left.isNotEmpty && (left == right || right.contains(left));
}
