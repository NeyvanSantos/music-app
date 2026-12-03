import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/core/models/playlist_model.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/providers/auth_provider.dart';
import 'package:music_app/features/home/presentation/pages/home_page.dart';
import 'package:music_app/features/home/presentation/providers/home_feed_provider.dart';
import 'package:music_app/features/home/presentation/providers/trending_provider.dart';
import 'package:music_app/features/library/presentation/providers/library_providers.dart';
import 'package:music_app/features/player/domain/models/player_state.dart';
import 'package:music_app/features/player/presentation/providers/player_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('video filter avoids showing music-only home sections',
      (tester) async {
    await tester.pumpWidget(_homeApp(trending: [_song('trend')]));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Vídeos & Clipes'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Esta aba ainda não tem uma seleção própria de vídeos. '
        'Busque uma música e abra o player para assistir ao clipe, '
        'quando disponível.',
      ),
      findsOneWidget,
    );
    expect(find.text('Top 10 por gênero'), findsNothing);
    expect(find.text('CONTINUAR OUVINDO'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quick shortcuts omit the track shown in continue listening',
      (tester) async {
    final currentSong = _song('current');
    await tester.pumpWidget(
      _homeApp(
        playerState: PlayerState(currentSong: currentSong),
        trending: [currentSong],
      ),
    );
    await tester.pumpAndSettle();

    final quickShortcut = find.ancestor(
      of: find.text(currentSong.title),
      matching: find.byWidgetPredicate(
        (widget) => widget is SizedBox && widget.height == 54,
      ),
    );
    expect(quickShortcut, findsNothing);
  });

  testWidgets('featured loading state is visible to accessibility services',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final trending = Completer<List<SongModel>>();

    try {
      await tester.pumpWidget(_homeApp(trendingFuture: trending.future));
      await tester.pump();

      expect(
        find.bySemanticsLabel('Carregando tendências em destaque'),
        findsOneWidget,
      );

      trending.complete([]);
      await tester.pumpAndSettle();
    } finally {
      semantics.dispose();
    }
  });
}

Widget _homeApp({
  PlayerState playerState = const PlayerState(),
  List<SongModel> trending = const [],
  Future<List<SongModel>>? trendingFuture,
}) {
  return ProviderScope(
    overrides: [
      userProvider.overrideWith((ref) => null),
      listeningHistoryProvider.overrideWith(_EmptyListeningHistory.new),
      favoriteSongsProvider.overrideWith(_EmptyFavorites.new),
      userPlaylistsProvider.overrideWith(_EmptyPlaylists.new),
      playerProvider.overrideWith(() => _FixedPlayerNotifier(playerState)),
      trendingMusicProvider.overrideWith(
        (ref) => trendingFuture ?? Future.value(trending),
      ),
      genreTopSongsProvider.overrideWith(
        (ref) async => const <String, List<SongModel>>{},
      ),
      homeRecommendationsProvider.overrideWith(
        (ref) => const AsyncValue.data(<SongModel>[]),
      ),
    ],
    child: const MaterialApp(home: HomePage()),
  );
}

SongModel _song(String id) => SongModel(
      id: id,
      title: 'Música $id',
      artist: 'Artista',
      source: SongSource.youtube,
    );

class _EmptyListeningHistory extends ListeningHistoryNotifier {
  @override
  List<SongModel> build() => const [];
}

class _EmptyFavorites extends FavoriteSongsNotifier {
  @override
  List<SongModel> build() => const [];
}

class _EmptyPlaylists extends UserPlaylistsNotifier {
  @override
  List<PlaylistModel> build() => const [];
}

class _FixedPlayerNotifier extends PlayerNotifier {
  _FixedPlayerNotifier(this.initialState);

  final PlayerState initialState;

  @override
  PlayerState build() => initialState;
}
