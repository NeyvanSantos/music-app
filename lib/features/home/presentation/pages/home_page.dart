import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/providers/auth_provider.dart';
import 'package:music_app/core/theme/app_colors.dart';
import 'package:music_app/features/home/presentation/providers/home_feed_provider.dart';
import 'package:music_app/features/home/presentation/providers/trending_provider.dart';
import 'package:music_app/features/library/presentation/providers/library_providers.dart';
import 'package:music_app/features/player/presentation/providers/player_provider.dart';

enum _HomeFilter { all, music, videos }

class _HomeFilterNotifier extends Notifier<_HomeFilter> {
  @override
  _HomeFilter build() => _HomeFilter.all;

  void setFilter(_HomeFilter filter) => state = filter;
}

final _homeFilterProvider =
    NotifierProvider<_HomeFilterNotifier, _HomeFilter>(() {
  return _HomeFilterNotifier();
});

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(listeningHistoryProvider);
    final personalized =
        history.isNotEmpty || ref.watch(favoriteSongsProvider).isNotEmpty;
    final activeFilter = ref.watch(_homeFilterProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        backgroundColor: AppColors.surfaceContainer,
        onRefresh: () async {
          ref.invalidate(trendingMusicProvider);
          ref.invalidate(genreTopSongsProvider);
          await Future.wait([
            ref.read(trendingMusicProvider.future),
            ref.read(genreTopSongsProvider.future)
          ]);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Topo com Gradiente Spotify, Saudação e Chips de Filtro
            const SliverToBoxAdapter(child: _SpotifyHeroHeader()),

            if (activeFilter == _HomeFilter.videos)
              const SliverToBoxAdapter(child: _VideoFilterEmpty())
            else ...[
              const SliverToBoxAdapter(child: _SpotifyQuickGrid()),
              const SliverToBoxAdapter(child: _ContinueCard()),
              if (!personalized)
                const SliverToBoxAdapter(child: _NewListener()),
              const SliverToBoxAdapter(child: _Featured()),
              const SliverToBoxAdapter(child: _Recent()),
              const SliverToBoxAdapter(child: _Recommendations()),
              const SliverToBoxAdapter(child: _Rankings()),
              const SliverToBoxAdapter(child: SizedBox(height: 50)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Cabeçalho superior estilo Spotify com gradiente atmosférico, foto, saudação e chips
class _SpotifyHeroHeader extends ConsumerWidget {
  const _SpotifyHeroHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref
        .watch(userProvider)
        ?.displayName
        ?.trim()
        .split(RegExp(r'\s+'))
        .first;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Bom dia'
        : hour < 18
            ? 'Boa tarde'
            : 'Boa noite';

    final activeFilter = ref.watch(_homeFilterProvider);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primary.withValues(alpha: 0.18),
            AppColors.background.withValues(alpha: 0.8),
            AppColors.background,
          ],
          stops: const [0.0, 0.65, 1.0],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Barra de Chips estilo Spotify
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'Tudo',
                  selected: activeFilter == _HomeFilter.all,
                  onTap: () => ref
                      .read(_homeFilterProvider.notifier)
                      .setFilter(_HomeFilter.all),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Música',
                  selected: activeFilter == _HomeFilter.music,
                  onTap: () => ref
                      .read(_homeFilterProvider.notifier)
                      .setFilter(_HomeFilter.music),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Vídeos & Clipes',
                  selected: activeFilter == _HomeFilter.videos,
                  onTap: () => ref
                      .read(_homeFilterProvider.notifier)
                      .setFilter(_HomeFilter.videos),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Saudação
          Text(
            name == null || name.isEmpty ? greeting : '$greeting, $name',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : const Color(0xFF242424),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.black : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _VideoFilterEmpty extends StatelessWidget {
  const _VideoFilterEmpty();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24),
        child: _Empty(
          Icons.video_library_outlined,
          'Esta aba ainda não tem uma seleção própria de vídeos. '
          'Busque uma música e abra o player para assistir ao clipe, '
          'quando disponível.',
          action: 'Buscar músicas',
          tap: () => context.go('/search'),
        ),
      );
}

/// Grid 2x3 compacto clássico do topo do Spotify
class _SpotifyQuickGrid extends ConsumerWidget {
  const _SpotifyQuickGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(listeningHistoryProvider);
    final favorites = ref.watch(favoriteSongsProvider);
    final playlists = ref.watch(userPlaylistsProvider);
    final trending = ref.watch(trendingMusicProvider).value ?? [];
    final currentSong =
        ref.watch(playerProvider.select((state) => state.currentSong));
    final continueSongId =
        currentSong?.id ?? (history.isEmpty ? null : history.first.id);

    final List<_QuickItemData> items = [];

    // 1. Músicas Curtidas
    final favCover =
        favorites.isNotEmpty ? favorites.first.effectiveThumbnailUrl : null;
    items.add(_QuickItemData(
      title: 'Músicas Curtidas',
      imageUrl: favCover,
      icon: Icons.favorite_rounded,
      iconColor: AppColors.primary,
      iconBg: const Color(0xFF333333),
      onTap: () => context.go('/library'),
    ));

    // 2. Playlists Criadas
    if (playlists.isNotEmpty) {
      items.add(_QuickItemData(
        title: playlists.first.name,
        imageUrl: playlists.first.coverUrl,
        icon: Icons.queue_music_rounded,
        iconColor: AppColors.secondary,
        iconBg: const Color(0xFF282828),
        onTap: () => context.go('/library'),
      ));
    }

    // 3 a 6: Adiciona itens do histórico recente ou em alta
    final candidateSongs = [...history, ...trending];
    final seenSongIds = <String>{};
    for (final song in candidateSongs) {
      if (items.length >= 6) break;
      if (song.id == continueSongId ||
          !seenSongIds.add(song.id) ||
          items.any((item) => item.title == song.title)) {
        continue;
      }
      items.add(_QuickItemData(
        title: song.title,
        imageUrl: song.effectiveThumbnailUrl,
        song: song,
        onTap: () {
          ref
              .read(playerProvider.notifier)
              .setSong(song, newQueue: candidateSongs);
          context.push('/player');
        },
      ));
    }

    // Se faltarem itens, completa com atalhos úteis
    if (items.length < 4) {
      items.add(_QuickItemData(
        title: 'Explorar Tendências',
        icon: Icons.trending_up_rounded,
        iconColor: const Color(0xFF61A8FF),
        iconBg: const Color(0xFF282828),
        onTap: () => context.go('/search'),
      ));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = (constraints.maxWidth - 8) / 2;

          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.take(6).map((item) {
              return SizedBox(
                width: itemWidth,
                height: 54,
                child: _QuickGridCard(item: item),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class _QuickItemData {
  final String title;
  final String? imageUrl;
  final IconData? icon;
  final Color? iconColor;
  final Color? iconBg;
  final SongModel? song;
  final VoidCallback onTap;

  _QuickItemData({
    required this.title,
    this.imageUrl,
    this.icon,
    this.iconColor,
    this.iconBg,
    this.song,
    required this.onTap,
  });
}

class _QuickGridCard extends ConsumerWidget {
  final _QuickItemData item;

  const _QuickGridCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPlayingThisSong = item.song != null &&
        ref.watch(playerProvider
            .select((s) => s.currentSong?.id == item.song!.id && s.isPlaying));

    return InkWell(
      onTap: item.onTap,
      borderRadius: BorderRadius.circular(6),
      child: Ink(
        decoration: BoxDecoration(
          color: const Color(0xFF242424), // Superfície de card Spotify
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            // Imagem quadrada à esquerda (54x54)
            ClipRRect(
              borderRadius:
                  const BorderRadius.horizontal(left: Radius.circular(6)),
              child: SizedBox(
                width: 54,
                height: 54,
                child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: item.imageUrl!,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          color: const Color(0xFF333333),
                          child: const Icon(Icons.music_note_rounded,
                              color: Colors.white38, size: 20),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          color: const Color(0xFF333333),
                          child: Icon(item.icon ?? Icons.music_note_rounded,
                              color: item.iconColor ?? AppColors.primary,
                              size: 22),
                        ),
                      )
                    : Container(
                        color: item.iconBg ?? const Color(0xFF333333),
                        child: Icon(item.icon ?? Icons.music_note_rounded,
                            color: item.iconColor ?? AppColors.primary,
                            size: 22),
                      ),
              ),
            ),
            const SizedBox(width: 10),
            // Título
            Expanded(
              child: Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isPlayingThisSong ? AppColors.primary : Colors.white,
                  height: 1.2,
                ),
              ),
            ),
            if (isPlayingThisSong)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(
                  Icons.graphic_eq_rounded,
                  color: AppColors.primary,
                  size: 16,
                ),
              ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }
}

class _ContinueCard extends ConsumerWidget {
  const _ContinueCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    final history = ref.watch(listeningHistoryProvider);
    final song = player.currentSong ?? (history.isEmpty ? null : history.first);
    if (song == null) return const SizedBox.shrink();
    final active = player.currentSong?.id == song.id;
    final progress = player.duration.inMilliseconds > 0
        ? (player.progress.inMilliseconds / player.duration.inMilliseconds)
            .clamp(0.0, 1.0)
        : 0.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Semantics(
        button: true,
        label: 'Continuar ouvindo ${song.title}, de ${song.artist}',
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            if (active) {
              if (!player.isPlaying) ref.read(playerProvider.notifier).resume();
            } else {
              ref
                  .read(playerProvider.notifier)
                  .setSong(song, newQueue: history);
            }
            context.push('/player');
          },
          child: Ink(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(10),
                border:
                    Border.all(color: Colors.white.withValues(alpha: 0.06))),
            child: Row(children: [
              _Art(song: song, size: 60, radius: 6),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('CONTINUAR OUVINDO', style: _eyebrow()),
                    const SizedBox(height: 4),
                    Text(song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _title(14)),
                    Text(song.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _sub(11)),
                    const SizedBox(height: 8),
                    ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: active ? progress : 0,
                          minHeight: 2.5,
                          backgroundColor: Colors.white12,
                          color: AppColors.primary,
                        )),
                  ])),
              const SizedBox(width: 10),
              Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                      color: AppColors.primary, shape: BoxShape.circle),
                  child: Icon(
                      active && player.isPlaying
                          ? Icons.graphic_eq_rounded
                          : Icons.play_arrow_rounded,
                      color: AppColors.onPrimary,
                      size: 24)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NewListener extends StatelessWidget {
  const _NewListener();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  AppColors.primary.withValues(alpha: .14),
                  const Color(0xFF181818),
                ]),
                borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              const Icon(Icons.auto_awesome_rounded,
                  color: AppColors.primary, size: 28),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('Comece sua experiência', style: _title(14)),
                    const SizedBox(height: 2),
                    Text(
                        'Busque uma música ou explore os destaques para personalizar sua Início.',
                        style: _sub(11)),
                  ])),
              IconButton(
                  onPressed: () => context.go('/search'),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  color: AppColors.primary),
            ])),
      );
}

class _Featured extends ConsumerStatefulWidget {
  const _Featured();
  @override
  ConsumerState<_Featured> createState() => _FeaturedState();
}

class _FeaturedState extends ConsumerState<_Featured> {
  final controller = PageController();
  Timer? timer;
  int page = 0;
  bool interacting = false;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 7), (_) {
      final songs = ref.read(trendingMusicProvider).value;
      if (!mounted ||
          interacting ||
          songs == null ||
          songs.length < 2 ||
          !controller.hasClients) {
        return;
      }
      controller.animateToPage((page + 1) % songs.length,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(trendingMusicProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _Header('Em destaque', 'Tendências para ouvir agora'),
      async.when(
        loading: () => const _FeaturedSkeleton(),
        error: (_, __) => _Error(() => ref.invalidate(trendingMusicProvider)),
        data: (data) {
          final songs = data.take(4).toList();
          if (songs.isEmpty) {
            return _Empty(Icons.explore_rounded, 'Explore músicas na busca.',
                action: 'Buscar', tap: () => context.go('/search'));
          }
          return Column(children: [
            Listener(
              onPointerDown: (_) => setState(() => interacting = true),
              onPointerUp: (_) => setState(() => interacting = false),
              onPointerCancel: (_) => setState(() => interacting = false),
              child: SizedBox(
                  height: 190,
                  child: PageView.builder(
                      controller: controller,
                      itemCount: songs.length,
                      onPageChanged: (value) => setState(() => page = value),
                      itemBuilder: (_, i) => _FeatureCard(songs[i], songs))),
            ),
            const SizedBox(height: 8),
            Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                    songs.length,
                    (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: i == page ? 18 : 6,
                          height: 3.5,
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          decoration: BoxDecoration(
                              color: i == page
                                  ? AppColors.primary
                                  : Colors.white24,
                              borderRadius: BorderRadius.circular(99)),
                        ))),
          ]);
        },
      ),
    ]);
  }
}

class _FeatureCard extends ConsumerWidget {
  final SongModel song;
  final List<SongModel> queue;
  const _FeatureCard(this.song, this.queue);
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liked = ref.watch(favoriteSongsProvider).any((s) => s.id == song.id);
    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(fit: StackFit.expand, children: [
            _Art(song: song, radius: 0),
            const DecoratedBox(
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                  Colors.transparent,
                  Color(0x66000000),
                  Color(0xF5000000)
                ],
                        stops: [
                  0,
                  .35,
                  1
                ]))),
            Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('EM ALTA', style: _eyebrow()),
                      const SizedBox(height: 4),
                      Text(song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _title(18)),
                      Text(song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _sub(11, Colors.white70)),
                      const SizedBox(height: 10),
                      Row(children: [
                        FilledButton.icon(
                            onPressed: () {
                              ref
                                  .read(playerProvider.notifier)
                                  .setSong(song, newQueue: queue);
                              context.push('/player');
                            },
                            icon:
                                const Icon(Icons.play_arrow_rounded, size: 20),
                            label: const Text('Ouvir agora'),
                            style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                                textStyle: GoogleFonts.inter(
                                    fontWeight: FontWeight.w700, fontSize: 12),
                                minimumSize: const Size(0, 38))),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                            tooltip: liked ? 'Remover das curtidas' : 'Curtir',
                            onPressed: () => ref
                                .read(favoriteSongsProvider.notifier)
                                .toggleFavorite(song),
                            icon: Icon(
                                liked
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 20),
                            style: IconButton.styleFrom(
                                minimumSize: const Size(38, 38),
                                foregroundColor:
                                    liked ? AppColors.primary : Colors.white,
                                backgroundColor: Colors.black54)),
                      ]),
                    ])),
          ]),
        ));
  }
}

class _Recent extends ConsumerWidget {
  const _Recent();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = ref.watch(listeningHistoryProvider);
    if (songs.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _Header('Ouvidas recentemente', 'Seu histórico real',
          action: TextButton(
              onPressed: () => _clear(context, ref),
              child: Text('Limpar',
                  style: GoogleFonts.inter(
                      fontSize: 12, color: AppColors.primary)))),
      _SongRail(songs),
    ]);
  }

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final clear = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              backgroundColor: const Color(0xFF242424),
              title: Text('Limpar histórico?',
                  style: GoogleFonts.manrope(fontWeight: FontWeight.w700)),
              content: const Text(
                  'As músicas ouvidas recentemente serão removidas deste aparelho.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancelar',
                        style: TextStyle(color: Colors.white70))),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black),
                    child: const Text('Limpar'))
              ],
            ));
    if (clear == true) {
      await ref.read(listeningHistoryProvider.notifier).clear();
    }
  }
}

class _Recommendations extends ConsumerWidget {
  const _Recommendations();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(homeRecommendationsProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _Header('Feito para você', 'Inspirado no que você ouve'),
      async.when(
          loading: () =>
              const _Skeleton(170, label: 'Carregando recomendações'),
          error: (_, __) => _Error(() {
                ref.invalidate(trendingMusicProvider);
                ref.invalidate(genreTopSongsProvider);
              }),
          data: (songs) => songs.isEmpty
              ? const _Empty(Icons.auto_awesome_rounded,
                  'Ouça algumas músicas para receber recomendações.')
              : _SongRail(songs)),
    ]);
  }
}

class _SongRail extends StatelessWidget {
  final List<SongModel> songs;
  const _SongRail(this.songs);
  @override
  Widget build(BuildContext context) => SizedBox(
      height: 180,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: songs.take(12).length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (_, i) => _SongTile(songs[i], songs),
      ));
}

class _Rankings extends ConsumerStatefulWidget {
  const _Rankings();
  @override
  ConsumerState<_Rankings> createState() => _RankingsState();
}

class _RankingsState extends ConsumerState<_Rankings> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    final async = ref.watch(genreTopSongsProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _Header('Top 10 por gênero', 'Os rankings do momento',
          action: IconButton(
              tooltip: 'Atualizar rankings',
              onPressed: () => ref.invalidate(genreTopSongsProvider),
              icon: const Icon(Icons.refresh_rounded, size: 20))),
      async.when(
          loading: () => const _Skeleton(180, label: 'Carregando rankings'),
          error: (_, __) => _Error(() => ref.invalidate(genreTopSongsProvider)),
          data: (map) {
            final entries =
                map.entries.where((e) => e.value.isNotEmpty).toList();
            final visible = expanded ? entries : entries.take(3).toList();
            if (visible.isEmpty) {
              return const _Empty(
                  Icons.bar_chart_rounded, 'Nenhum ranking disponível agora.');
            }
            return Column(children: [
              ...visible.map((e) => _Genre(e.key, e.value)),
              if (entries.length > 3)
                TextButton.icon(
                    onPressed: () => setState(() => expanded = !expanded),
                    icon: Icon(
                        expanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: AppColors.primary),
                    label: Text(
                        expanded ? 'Mostrar menos' : 'Ver todos os gêneros',
                        style: GoogleFonts.inter(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600))),
            ]);
          }),
    ]);
  }
}

class _Genre extends StatelessWidget {
  final String name;
  final List<SongModel> songs;
  const _Genre(this.name, this.songs);
  @override
  Widget build(BuildContext context) {
    final color = _genreColors[name] ?? AppColors.primary;
    return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(children: [
                Container(
                    width: 7,
                    height: 7,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Text(name,
                    style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: color,
                        letterSpacing: 1.2)),
              ])),
          SizedBox(
              height: 180,
              child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: songs.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (_, i) =>
                      _RankTile(songs[i], songs, i + 1, color))),
        ]));
  }
}

/// Card de Música estilo Spotify: Capa quadrada (radius 6), tipografia em duas linhas
class _SongTile extends ConsumerWidget {
  final SongModel song;
  final List<SongModel> queue;
  const _SongTile(this.song, this.queue);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPlaying = ref.watch(playerProvider
        .select((s) => s.currentSong?.id == song.id && s.isPlaying));

    return SizedBox(
      width: 124,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          ref.read(playerProvider.notifier).setSong(song, newQueue: queue);
          context.push('/player');
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                _Art(song: song, size: 124, radius: 6),
                // Botão de Play circular flutuante estilo Spotify
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: AppColors.onPrimary,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isPlaying ? AppColors.primary : Colors.white,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              song.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RankTile extends ConsumerWidget {
  final SongModel song;
  final List<SongModel> queue;
  final int index;
  final Color color;
  const _RankTile(this.song, this.queue, this.index, this.color);

  @override
  Widget build(BuildContext context, WidgetRef ref) => SizedBox(
      width: 124,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          ref.read(playerProvider.notifier).setSong(song, newQueue: queue);
          context.push('/player');
        },
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            _Art(song: song, size: 124, radius: 6),
            Positioned(
                left: 6,
                top: 6,
                child: Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: color, width: 1.5)),
                    child: Text('$index',
                        style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: color))))
          ]),
          const SizedBox(height: 7),
          Text(song.title,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: _title(12)),
          Text(song.artist,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: _sub(10.5)),
        ]),
      ));
}

class _Art extends StatelessWidget {
  final SongModel song;
  final double? size, radius;
  const _Art({required this.song, this.size, this.radius = 6});
  @override
  Widget build(BuildContext context) {
    final fallback = Container(
        width: size,
        height: size,
        color: const Color(0xFF282828),
        child: const Icon(Icons.music_note_rounded,
            color: AppColors.onSurfaceMuted));
    final url = song.effectiveThumbnailUrl;
    return ClipRRect(
        borderRadius: BorderRadius.circular(radius!),
        child: url.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback));
  }
}

class _Header extends StatelessWidget {
  final String title, subtitle;
  final Widget? action;
  const _Header(this.title, this.subtitle, {this.action});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 10),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: _title(19)),
          const SizedBox(height: 1),
          Text(subtitle, style: _sub(11))
        ])),
        if (action != null) action!,
      ]));
}

class _FeaturedSkeleton extends StatelessWidget {
  const _FeaturedSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Carregando tendências em destaque',
        liveRegion: true,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(10)),
            child: SizedBox(
              height: 190,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF292929), Color(0xFF1B1B1B)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 14,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _SkeletonBlock(width: 48, height: 8),
                        SizedBox(height: 8),
                        _SkeletonBlock(width: 180, height: 16),
                        SizedBox(height: 6),
                        _SkeletonBlock(width: 120, height: 10),
                        SizedBox(height: 12),
                        Row(
                          children: [
                            _SkeletonBlock(
                              width: 110,
                              height: 36,
                              radius: 20,
                            ),
                            SizedBox(width: 8),
                            _SkeletonBlock(
                              width: 38,
                              height: 38,
                              radius: 20,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _Skeleton extends StatelessWidget {
  final double height;
  final String label;

  const _Skeleton(this.height, {required this.label});

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        liveRegion: true,
        child: ExcludeSemantics(
          child: SizedBox(
            height: height,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 3,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (_, __) => const _SkeletonSongTile(),
            ),
          ),
        ),
      );
}

class _SkeletonSongTile extends StatelessWidget {
  const _SkeletonSongTile();

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 124,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 124,
              height: 124,
              decoration: const BoxDecoration(
                color: Color(0xFF292929),
                borderRadius: BorderRadius.all(Radius.circular(6)),
              ),
            ),
            const SizedBox(height: 7),
            const _SkeletonBlock(width: 104, height: 10),
            const SizedBox(height: 5),
            const _SkeletonBlock(width: 76, height: 8),
          ],
        ),
      );
}

class _SkeletonBlock extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const _SkeletonBlock({
    required this.width,
    required this.height,
    this.radius = 4,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFF383838),
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}

class _Error extends StatelessWidget {
  final VoidCallback retry;
  const _Error(this.retry);
  @override
  Widget build(BuildContext context) =>
      _Empty(Icons.cloud_off_rounded, 'Não foi possível carregar esta seção.',
          action: 'Tentar novamente', tap: retry);
}

class _Empty extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? action;
  final VoidCallback? tap;
  const _Empty(this.icon, this.message, {this.action, this.tap});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(10)),
          child: Column(children: [
            Icon(icon, color: AppColors.onSurfaceMuted),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: _sub()),
            if (action != null) TextButton(onPressed: tap, child: Text(action!))
          ])));
}

TextStyle _title(double size) => GoogleFonts.manrope(
    fontSize: size, fontWeight: FontWeight.w700, color: AppColors.onSurface);
TextStyle _sub([double size = 12, Color? color]) => GoogleFonts.inter(
    fontSize: size, color: color ?? AppColors.onSurfaceVariant, height: 1.35);
TextStyle _eyebrow() => GoogleFonts.inter(
    fontSize: 9,
    fontWeight: FontWeight.w800,
    color: AppColors.primary,
    letterSpacing: 1.5);

const _genreColors = <String, Color>{
  'FUNK': Color(0xFFFF4FA3),
  'PAGODE': Color(0xFFFFD54F),
  'SERTANEJO': Color(0xFF69F0AE),
  'POP': Color(0xFF82B1FF),
};
