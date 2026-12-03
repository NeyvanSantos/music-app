import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/providers/songs_cache_provider.dart';
import 'package:music_app/core/services/local_storage_service.dart';
import 'package:music_app/features/home/presentation/providers/trending_provider.dart';
import 'package:music_app/features/library/presentation/providers/library_providers.dart';

class ListeningHistoryNotifier extends Notifier<List<SongModel>> {
  static const maxItems = 30;

  @override
  List<SongModel> build() {
    final history = LocalStorageService.getListeningHistory();
    cacheSongsLater(ref, history);
    return history;
  }

  Future<void> record(SongModel song) async {
    state = [song, ...state.where((item) => item.id != song.id)]
        .take(maxItems)
        .toList(growable: false);
    cacheSongLater(ref, song);
    await LocalStorageService.saveListeningHistory(state);
  }

  Future<void> clear() async {
    state = const [];
    await LocalStorageService.clearListeningHistory();
  }
}

final listeningHistoryProvider =
    NotifierProvider<ListeningHistoryNotifier, List<SongModel>>(
  ListeningHistoryNotifier.new,
);

/// Recomendações locais e determinísticas. Prioriza artistas já ouvidos e
/// curtidos; quando ainda não há sinais, usa as tendências como descoberta.
final homeRecommendationsProvider =
    Provider<AsyncValue<List<SongModel>>>((ref) {
  final history = ref.watch(listeningHistoryProvider);
  final favorites = ref.watch(favoriteSongsProvider);
  final trending = ref.watch(trendingMusicProvider);
  final genres = ref.watch(genreTopSongsProvider);

  if (trending.isLoading || genres.isLoading) {
    return const AsyncValue.loading();
  }

  final error = trending.error ?? genres.error;
  if (error != null && trending.value == null && genres.value == null) {
    return AsyncValue.error(error, StackTrace.current);
  }

  final seeds = [...history, ...favorites];
  final seedArtists = seeds.map((song) => _normalize(song.artist)).toSet();
  final candidates = <SongModel>[
    ...?trending.value,
    ...?genres.value?.values.expand((songs) => songs),
  ];
  final knownIds = seeds.map((song) => song.id).toSet();
  final unique = <String, SongModel>{};
  for (final song in candidates) {
    if (!knownIds.contains(song.id)) unique.putIfAbsent(song.id, () => song);
  }
  final songs = unique.values.toList()
    ..sort((a, b) {
      final aMatch = seedArtists.contains(_normalize(a.artist)) ? 1 : 0;
      final bMatch = seedArtists.contains(_normalize(b.artist)) ? 1 : 0;
      return bMatch.compareTo(aMatch);
    });
  return AsyncValue.data(songs.take(10).toList(growable: false));
});

String _normalize(String value) => value.trim().toLowerCase();
