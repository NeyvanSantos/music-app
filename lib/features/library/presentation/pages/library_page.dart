import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:music_app/core/models/playlist_model.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/providers/auth_provider.dart';
import 'package:music_app/core/theme/app_colors.dart';
import 'package:music_app/features/library/presentation/providers/library_providers.dart';
import 'package:music_app/features/library/presentation/widgets/create_playlist_dialog.dart';
import 'package:music_app/features/player/presentation/providers/player_provider.dart';

enum _LibraryFilter { all, playlists, favorites }

class _LibraryFilterNotifier extends Notifier<_LibraryFilter> {
  @override
  _LibraryFilter build() => _LibraryFilter.all;

  void setFilter(_LibraryFilter filter) => state = filter;
}

final _libraryFilterProvider =
    NotifierProvider<_LibraryFilterNotifier, _LibraryFilter>(() {
  return _LibraryFilterNotifier();
});

/// Tela "Sua Biblioteca" inspirada na usabilidade do Spotify com a essência do Somax.
class LibraryPage extends ConsumerWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGuest = ref.watch(isGuestProvider);

    if (isGuest) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_person_rounded,
                    color: AppColors.primary,
                    size: 64,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'Sua Biblioteca',
                  style: GoogleFonts.manrope(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Faça login para salvar suas músicas favoritas e criar playlists personalizadas na nuvem.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    color: AppColors.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 36),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () =>
                        ref.read(authControllerProvider.notifier).signOut(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'FAZER LOGIN',
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final playlists = ref.watch(userPlaylistsProvider);
    final favorites = ref.watch(favoriteSongsProvider);
    final activeFilter = ref.watch(_libraryFilterProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Top Bar Spotify: "Sua Biblioteca" + Botão Adicionar (+)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Sua Biblioteca',
                          style: GoogleFonts.manrope(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AppColors.onSurface,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => context.go('/search'),
                              icon: const Icon(Icons.search_rounded),
                              color: AppColors.onSurface,
                              iconSize: 26,
                            ),
                            IconButton(
                              onPressed: () => CreatePlaylistDialog.show(context),
                              icon: const Icon(Icons.add_rounded),
                              color: AppColors.primary,
                              iconSize: 30,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Chips de Filtro
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: 'Tudo',
                            selected: activeFilter == _LibraryFilter.all,
                            onTap: () => ref.read(_libraryFilterProvider.notifier).setFilter(_LibraryFilter.all),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Playlists',
                            selected: activeFilter == _LibraryFilter.playlists,
                            onTap: () => ref.read(_libraryFilterProvider.notifier).setFilter(_LibraryFilter.playlists),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Curtidas',
                            selected: activeFilter == _LibraryFilter.favorites,
                            onTap: () => ref.read(_libraryFilterProvider.notifier).setFilter(_LibraryFilter.favorites),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Barra de Ordenação
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.swap_vert_rounded, size: 18, color: AppColors.onSurfaceVariant),
                            const SizedBox(width: 6),
                            Text(
                              'Mais recentes',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${playlists.length + (favorites.isNotEmpty ? 1 : 0)} itens',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppColors.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Item Fixado 1: Músicas Curtidas (Estilo Spotify)
            if (activeFilter != _LibraryFilter.playlists)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: _SpotifyLikedSongsRow(count: favorites.length),
                ),
              ),

            // Lista de Playlists
            if (activeFilter != _LibraryFilter.favorites)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                sliver: playlists.isEmpty
                    ? SliverToBoxAdapter(
                        child: _EmptyPlaylistsNotice(
                          onTapCreate: () => CreatePlaylistDialog.show(context),
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final playlist = playlists[index];
                            return _SpotifyPlaylistRow(playlist: playlist);
                          },
                          childCount: playlists.length,
                        ),
                      ),
              ),

            // Seção de Músicas Adicionadas Recentemente
            if (activeFilter == _LibraryFilter.all && favorites.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 28, 16, 12),
                  child: Text(
                    'Adicionadas Recentemente',
                    style: GoogleFonts.manrope(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final song = favorites[index];
                      return _RecentTrackRow(song: song);
                    },
                    childCount: favorites.take(15).length,
                  ),
                ),
              ),
            ],

            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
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
    return GestureDetector(
      onTap: onTap,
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
    );
  }
}

/// Linha de Músicas Curtidas (Estilo Spotify Pin)
class _SpotifyLikedSongsRow extends StatelessWidget {
  final int count;

  const _SpotifyLikedSongsRow({required this.count});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        // Exibe diálogo ou navega
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF450AF5),
                    Color(0xFF8E8EE5),
                  ],
                ),
              ),
              child: const Center(
                child: Icon(
                  Icons.favorite_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Músicas Curtidas',
                    style: GoogleFonts.inter(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.push_pin_rounded, size: 12, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Text(
                        'Playlist • $count músicas',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Linha de Playlist no estilo do Spotify
class _SpotifyPlaylistRow extends StatelessWidget {
  final PlaylistModel playlist;

  const _SpotifyPlaylistRow({required this.playlist});

  @override
  Widget build(BuildContext context) {
    final hasCover = playlist.coverUrl != null && playlist.coverUrl!.isNotEmpty;

    return InkWell(
      onTap: () {
        context.push('/playlist/${playlist.id}', extra: playlist);
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: 58,
                height: 58,
                color: Color(playlist.color ?? 0xFF282828),
                child: hasCover
                    ? CachedNetworkImage(
                        imageUrl: playlist.coverUrl!,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(color: const Color(0xFF282828)),
                        errorWidget: (_, __, ___) => const Icon(Icons.queue_music_rounded, color: Colors.white54),
                      )
                    : const Center(
                        child: Icon(Icons.queue_music_rounded, color: Colors.white54, size: 28),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.name,
                    style: GoogleFonts.inter(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Playlist • ${playlist.songIds.length} músicas',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Linha de Faixa Recente
class _RecentTrackRow extends ConsumerWidget {
  final SongModel song;

  const _RecentTrackRow({required this.song});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPlaying = ref.watch(
      playerProvider.select((s) => s.currentSong?.id == song.id && s.isPlaying),
    );

    return InkWell(
      onTap: () {
        ref.read(playerProvider.notifier).setSong(song);
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Container(
                width: 44,
                height: 44,
                color: const Color(0xFF242424),
                child: song.effectiveThumbnailUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: song.effectiveThumbnailUrl,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const Icon(Icons.music_note_rounded, color: AppColors.primary),
                      )
                    : const Icon(Icons.music_note_rounded, color: AppColors.primary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: isPlaying ? AppColors.primary : Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.artist,
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (isPlaying)
              const Icon(Icons.graphic_eq_rounded, color: AppColors.primary, size: 18),
          ],
        ),
      ),
    );
  }
}

class _EmptyPlaylistsNotice extends StatelessWidget {
  final VoidCallback onTapCreate;

  const _EmptyPlaylistsNotice({required this.onTapCreate});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Icon(Icons.library_add_rounded, color: AppColors.primary, size: 36),
          const SizedBox(height: 10),
          Text(
            'Crie sua primeira playlist',
            style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            'É fácil! Toque abaixo e monte a sua coleção.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 12, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onTapCreate,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.black,
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Criar Playlist', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
