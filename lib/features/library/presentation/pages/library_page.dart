import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:music_app/core/models/playlist_model.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/providers/songs_cache_provider.dart';
import 'package:music_app/core/theme/app_colors.dart';
import 'package:music_app/features/library/presentation/providers/library_providers.dart';
import 'package:music_app/features/library/presentation/widgets/create_playlist_dialog.dart';
import 'package:music_app/features/player/presentation/providers/player_provider.dart';
import 'package:music_app/features/player/presentation/widgets/song_options_bottom_sheet.dart';

enum _LibraryView { playlists, liked, downloads, device }

class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key});

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  final _searchController = TextEditingController();
  _LibraryView _view = _LibraryView.playlists;
  bool _alphabetical = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playlists = ref.watch(userPlaylistsProvider);
    final liked = ref.watch(favoriteSongsProvider);
    final downloads = ref.watch(downloadedSongsProvider);
    final device = ref.watch(deviceSongsProvider);
    final deviceCount = device.value?.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sua Biblioteca',
                        style: GoogleFonts.manrope(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: AppColors.onSurface)),
                    const SizedBox(height: 4),
                    Text('Sua música, organizada do seu jeito.',
                        style: GoogleFonts.inter(
                            fontSize: 13, color: AppColors.onSurfaceVariant)),
                    const SizedBox(height: 18),
                    _LibrarySummary(
                      playlists: playlists.length,
                      liked: liked.length,
                      downloads: downloads.length,
                      device: deviceCount,
                    ),
                    const SizedBox(height: 18),
                    _ViewSelector(
                      selected: _view,
                      onChanged: (value) {
                        if (value == _LibraryView.downloads) {
                          ref.invalidate(downloadedSongsProvider);
                        } else if (value == _LibraryView.device) {
                          ref.invalidate(deviceSongsProvider);
                        }
                        setState(() => _view = value);
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            style: const TextStyle(color: AppColors.onSurface),
                            decoration: InputDecoration(
                              hintText: _view == _LibraryView.playlists
                                  ? 'Buscar playlist'
                                  : 'Buscar música ou artista',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _searchController.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Limpar busca',
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {});
                                      },
                                      icon: const Icon(Icons.close_rounded),
                                    ),
                              filled: true,
                              fillColor: AppColors.surfaceContainerHigh,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: _alphabetical
                              ? 'Ordem de adição'
                              : 'Ordem alfabética',
                          onPressed: () =>
                              setState(() => _alphabetical = !_alphabetical),
                          icon: Icon(_alphabetical
                              ? Icons.sort_by_alpha_rounded
                              : Icons.swap_vert_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            ..._content(playlists, liked, downloads, device),
            const SliverToBoxAdapter(child: SizedBox(height: 170)),
          ],
        ),
      ),
      floatingActionButton: _view == _LibraryView.playlists
          ? FloatingActionButton(
              tooltip: 'Criar playlist',
              onPressed: () => CreatePlaylistDialog.show(context),
              child: const Icon(Icons.add_rounded),
            )
          : null,
    );
  }

  List<Widget> _content(
    List<PlaylistModel> playlists,
    List<SongModel> liked,
    List<SongModel> downloads,
    AsyncValue<List<SongModel>> device,
  ) {
    switch (_view) {
      case _LibraryView.playlists:
        return [_playlistGrid(playlists)];
      case _LibraryView.liked:
        return [
          _songsList(_filterSongs(liked), emptyLabel: 'Nenhuma música curtida')
        ];
      case _LibraryView.downloads:
        return [
          _songsList(_filterSongs(downloads),
              emptyLabel: 'Nenhum download disponível')
        ];
      case _LibraryView.device:
        return [
          device.when(
            loading: () => const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator())),
            error: (_, __) => SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyState(
                icon: Icons.folder_off_rounded,
                title: 'Não foi possível ler o aparelho',
                actionLabel: 'Tentar novamente',
                onAction: () => ref.invalidate(deviceSongsProvider),
              ),
            ),
            data: (songs) => _songsList(_filterSongs(songs),
                emptyLabel: 'Nenhuma música encontrada no aparelho'),
          ),
        ];
    }
  }

  Widget _playlistGrid(List<PlaylistModel> source) {
    final query = _searchController.text.trim().toLowerCase();
    final playlists = source
        .where((playlist) => playlist.name.toLowerCase().contains(query))
        .toList();
    if (_alphabetical) {
      playlists
          .sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }
    if (playlists.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _EmptyState(
          icon: Icons.queue_music_rounded,
          title: query.isEmpty
              ? 'Crie sua primeira playlist'
              : 'Nenhuma playlist encontrada',
          actionLabel: query.isEmpty ? 'Criar playlist' : null,
          onAction:
              query.isEmpty ? () => CreatePlaylistDialog.show(context) : null,
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: .82,
        ),
        itemCount: playlists.length,
        itemBuilder: (_, index) => _PlaylistCard(playlist: playlists[index]),
      ),
    );
  }

  List<SongModel> _filterSongs(List<SongModel> source) {
    final query = _searchController.text.trim().toLowerCase();
    final songs = source.where((song) {
      return song.title.toLowerCase().contains(query) ||
          song.artist.toLowerCase().contains(query);
    }).toList();
    if (_alphabetical) {
      songs.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    }
    return songs;
  }

  Widget _songsList(List<SongModel> songs, {required String emptyLabel}) {
    if (songs.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _EmptyState(icon: Icons.music_note_rounded, title: emptyLabel),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      sliver: SliverList.builder(
        itemCount: songs.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) return _PlayAllBar(songs: songs);
          return _LibrarySongTile(song: songs[index - 1], queue: songs);
        },
      ),
    );
  }
}

class _ViewSelector extends StatelessWidget {
  const _ViewSelector({required this.selected, required this.onChanged});
  final _LibraryView selected;
  final ValueChanged<_LibraryView> onChanged;

  @override
  Widget build(BuildContext context) {
    const items = {
      _LibraryView.playlists: ('Playlists', Icons.queue_music_rounded),
      _LibraryView.liked: ('Curtidas', Icons.favorite_rounded),
      _LibraryView.downloads: ('Downloads', Icons.download_done_rounded),
      _LibraryView.device: ('No aparelho', Icons.smartphone_rounded),
    };
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final entry = items.entries.elementAt(index);
          final active = selected == entry.key;
          return FilterChip(
            selected: active,
            showCheckmark: false,
            avatar: Icon(entry.value.$2, size: 17),
            label: Text(entry.value.$1),
            onSelected: (_) => onChanged(entry.key),
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.surfaceContainerHigh,
            labelStyle: TextStyle(
              color: active ? AppColors.onPrimary : AppColors.onSurface,
              fontWeight: FontWeight.w600,
            ),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            side: BorderSide.none,
          );
        },
      ),
    );
  }
}

class _LibrarySummary extends StatelessWidget {
  const _LibrarySummary(
      {required this.playlists,
      required this.liked,
      required this.downloads,
      required this.device});
  final int playlists, liked, downloads;
  final int? device;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Playlists', playlists),
      ('Curtidas', liked),
      ('Downloads', downloads),
      ('Aparelho', device)
    ];
    return Row(
      children: items
          .map((item) => Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.$2?.toString() ?? '—',
                          style: GoogleFonts.manrope(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.onSurface)),
                      Text(item.$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                              fontSize: 10, color: AppColors.onSurfaceVariant)),
                    ]),
              ))
          .toList(),
    );
  }
}

class _PlaylistCard extends ConsumerWidget {
  const _PlaylistCard({required this.playlist});
  final PlaylistModel playlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cache = ref.watch(songsCacheProvider);
    final songs =
        playlist.songIds.map((id) => cache[id]).whereType<SongModel>().toList();
    final cover = playlist.coverUrl ??
        (songs.isEmpty ? null : songs.first.effectiveThumbnailUrl);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => context.push('/playlist/${playlist.id}', extra: playlist),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(fit: StackFit.expand, children: [
            if (cover != null && cover.isNotEmpty)
              CachedNetworkImage(
                  imageUrl: cover,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) =>
                      _PlaylistFallback(color: playlist.color))
            else
              _PlaylistFallback(color: playlist.color),
            Positioned(
                right: 8,
                bottom: 8,
                child: IconButton.filled(
                  tooltip: 'Reproduzir playlist',
                  onPressed: songs.isEmpty
                      ? null
                      : () => ref
                          .read(playerProvider.notifier)
                          .setSong(songs.first, newQueue: songs),
                  icon: const Icon(Icons.play_arrow_rounded),
                )),
          ]),
        )),
        const SizedBox(height: 8),
        Text(playlist.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
                fontWeight: FontWeight.w700, color: AppColors.onSurface)),
        Text(
            '${playlist.songIds.length} música${playlist.songIds.length == 1 ? '' : 's'}',
            style: GoogleFonts.inter(
                fontSize: 12, color: AppColors.onSurfaceVariant)),
      ]),
    );
  }
}

class _PlaylistFallback extends StatelessWidget {
  const _PlaylistFallback({this.color});
  final int? color;
  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Color(color ?? 0xFF292929),
        child: const Icon(Icons.queue_music_rounded,
            size: 54, color: Colors.white54),
      );
}

class _PlayAllBar extends ConsumerWidget {
  const _PlayAllBar({required this.songs});
  final List<SongModel> songs;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
        child: Row(children: [
          Expanded(
              child: Text(
                  '${songs.length} música${songs.length == 1 ? '' : 's'}',
                  style: GoogleFonts.inter(color: AppColors.onSurfaceVariant))),
          TextButton.icon(
              onPressed: () => ref
                  .read(playerProvider.notifier)
                  .setSong(songs.first, newQueue: songs),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Reproduzir')),
        ]),
      );
}

class _LibrarySongTile extends ConsumerWidget {
  const _LibrarySongTile({required this.song, required this.queue});
  final SongModel song;
  final List<SongModel> queue;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
        onTap: () =>
            ref.read(playerProvider.notifier).setSong(song, newQueue: queue),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
              width: 52,
              height: 52,
              child: song.effectiveThumbnailUrl.isEmpty
                  ? const ColoredBox(
                      color: AppColors.surfaceContainerHigh,
                      child: Icon(Icons.music_note_rounded))
                  : CachedNetworkImage(
                      imageUrl: song.effectiveThumbnailUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 110,
                      errorWidget: (_, __, ___) =>
                          const Icon(Icons.music_note_rounded))),
        ),
        title: Text(song.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
                fontWeight: FontWeight.w600, color: AppColors.onSurface)),
        subtitle: Text(song.artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
                fontSize: 12, color: AppColors.onSurfaceVariant)),
        trailing: IconButton(
          tooltip: 'Mais opções',
          onPressed: () => showModalBottomSheet(
              context: context,
              backgroundColor: Colors.transparent,
              isScrollControlled: true,
              builder: (_) => SongOptionsBottomSheet(song: song)),
          icon: const Icon(Icons.more_vert_rounded),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState(
      {required this.icon,
      required this.title,
      this.actionLabel,
      this.onAction});
  final IconData icon;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Center(
          child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 54, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(color: AppColors.onSurfaceVariant)),
          if (actionLabel != null) ...[
            const SizedBox(height: 12),
            FilledButton(onPressed: onAction, child: Text(actionLabel!))
          ],
        ]),
      ));
}
