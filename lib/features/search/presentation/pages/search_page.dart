import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:music_app/core/models/search_history_model.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/widgets/song_artwork.dart';
import 'package:music_app/core/theme/app_colors.dart';
import 'package:music_app/features/player/presentation/providers/player_provider.dart';
import 'package:music_app/features/player/presentation/widgets/song_options_bottom_sheet.dart';
import 'package:music_app/features/search/presentation/providers/search_history_provider.dart';
import 'package:music_app/features/search/presentation/providers/search_provider.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  String? _selectedArtist;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(searchQueryProvider));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    _controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    setState(() => _selectedArtist = null);
    ref.read(searchQueryProvider.notifier).updateQuery(value);
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);
    final results = ref.watch(youtubeSearchProvider(query));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _SearchHeader(
              controller: _controller,
              focusNode: _focusNode,
              hasQuery: query.isNotEmpty,
              onChanged: (value) {
                setState(() => _selectedArtist = null);
                ref.read(searchQueryProvider.notifier).updateQuery(value);
              },
              onClear: () => _setQuery(''),
              onSubmitted: (value) {
                if (value.trim().isNotEmpty) {
                  ref
                      .read(searchHistoryProvider.notifier)
                      .addEntry(value.trim());
                }
              },
            ),
            Expanded(
              child: query.trim().isEmpty
                  ? _SearchHomeExplore(onSelect: _setQuery)
                  : results.when(
                      loading: () => const _SearchLoading(),
                      error: (_, __) => _SearchError(
                        onRetry: () =>
                            ref.invalidate(youtubeSearchProvider(query)),
                      ),
                      data: (data) => _SearchResultsView(
                        data: data,
                        selectedArtist: _selectedArtist,
                        onSelectArtist: (artist) {
                          setState(() {
                            _selectedArtist =
                                _selectedArtist == artist ? null : artist;
                          });
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchHeader extends StatelessWidget {
  const _SearchHeader({
    required this.controller,
    required this.focusNode,
    required this.hasQuery,
    required this.onChanged,
    required this.onClear,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textInputAction: TextInputAction.search,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        style: GoogleFonts.inter(
            fontSize: 15, color: Colors.white, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          hintText: 'O que você quer ouvir?',
          hintStyle: GoogleFonts.inter(color: Colors.white54, fontSize: 14),
          prefixIcon:
              const Icon(Icons.search_rounded, size: 24, color: Colors.white),
          suffixIcon: hasQuery
              ? IconButton(
                  tooltip: 'Limpar busca',
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                )
              : null,
          filled: true,
          fillColor: const Color(0xFF242424),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }
}

/// Tela inicial de busca com Histórico Recente e Categorias Coloridas (Estilo Spotify Browse)
class _SearchHomeExplore extends ConsumerWidget {
  const _SearchHomeExplore({required this.onSelect});
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(searchHistoryProvider);

    return ListView(
      padding: const EdgeInsets.only(bottom: 160),
      children: [
        if (history.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Buscas recentes',
                    style: GoogleFonts.manrope(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(searchHistoryProvider.notifier).clearAll(),
                  child: Text('Limpar',
                      style: GoogleFonts.inter(
                          fontSize: 12, color: AppColors.primary)),
                ),
              ],
            ),
          ),
          ...history.take(4).map(
                (entry) => _HistoryItem(entry: entry, onSelect: onSelect),
              ),
          const SizedBox(height: 16),
        ],

        // Seção Spotify: Navegar por todas as seções (Categorias)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Text(
            'Navegar por todas as seções',
            style: GoogleFonts.manrope(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _spotifyGenres.map((g) {
                  return SizedBox(
                    width: cardWidth,
                    height: 96,
                    child: _GenreExploreCard(genre: g, onSelect: onSelect),
                  );
                }).toList(),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _GenreData {
  final String title;
  final Color color;
  final IconData icon;

  const _GenreData(this.title, this.color, this.icon);
}

const _spotifyGenres = [
  _GenreData('Funk', Color(0xFFE13300), Icons.speaker_group_rounded),
  _GenreData('Trap & Rap', Color(0xFFBC5900), Icons.mic_external_on_rounded),
  _GenreData('Sertanejo', Color(0xFF1E3264), Icons.album_rounded),
  _GenreData('Pagode & Samba', Color(0xFFF59B23), Icons.celebration_rounded),
  _GenreData('Pop', Color(0xFF8D67AB), Icons.auto_awesome_rounded),
  _GenreData('Eletrônica', Color(0xFF006450), Icons.graphic_eq_rounded),
  _GenreData('Rock', Color(0xFFE91429), Icons.electric_bolt_rounded),
  _GenreData('Lo-Fi & Relax', Color(0xFF477D95), Icons.nightlight_round),
  _GenreData('R&B', Color(0xFFDC148C), Icons.favorite_rounded),
  _GenreData('Gospel', Color(0xFF148A08), Icons.church_rounded),
  _GenreData('MPB', Color(0xFFAF2896), Icons.music_note_rounded),
  _GenreData('Acústico', Color(0xFF503750), Icons.audiotrack_rounded),
];

class _GenreExploreCard extends StatelessWidget {
  final _GenreData genre;
  final ValueChanged<String> onSelect;

  const _GenreExploreCard({required this.genre, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onSelect(genre.title),
      borderRadius: BorderRadius.circular(8),
      child: Ink(
        decoration: BoxDecoration(
          color: genre.color,
          borderRadius: BorderRadius.circular(8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: [
              // Ícone inclinado estilizado no canto inferior direito
              Positioned(
                right: -10,
                bottom: -10,
                child: Transform.rotate(
                  angle: 0.35,
                  child: Icon(
                    genre.icon,
                    size: 64,
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
              ),
              // Título do Gênero
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  genre.title,
                  style: GoogleFonts.manrope(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryItem extends ConsumerWidget {
  const _HistoryItem({required this.entry, required this.onSelect});
  final SearchHistoryEntry entry;
  final ValueChanged<String> onSelect;

  String _time(DateTime timestamp) {
    final difference = DateTime.now().difference(timestamp);
    if (difference.inMinutes < 60) return '${difference.inMinutes} min atrás';
    if (difference.inHours < 24) return '${difference.inHours} h atrás';
    if (difference.inDays < 7) return '${difference.inDays} d atrás';
    return DateFormat('dd/MM/yyyy').format(timestamp);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: const Icon(Icons.history_rounded,
          color: AppColors.onSurfaceVariant, size: 20),
      title: Text(
        entry.query,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.inter(
          color: AppColors.onSurface,
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
        ),
      ),
      subtitle: Text(
        '${entry.type} · ${_time(entry.timestamp)}',
        style:
            GoogleFonts.inter(fontSize: 11, color: AppColors.onSurfaceVariant),
      ),
      onTap: () => onSelect(entry.query),
      trailing: IconButton(
        tooltip: 'Remover',
        onPressed: () =>
            ref.read(searchHistoryProvider.notifier).removeEntry(entry.query),
        icon: const Icon(Icons.close_rounded,
            size: 18, color: AppColors.onSurfaceVariant),
      ),
    );
  }
}

class _SearchResultsView extends StatelessWidget {
  const _SearchResultsView({
    required this.data,
    required this.selectedArtist,
    required this.onSelectArtist,
  });

  final SearchResults data;
  final String? selectedArtist;
  final ValueChanged<String> onSelectArtist;

  @override
  Widget build(BuildContext context) {
    if (data.songs.isEmpty) {
      return const _EmptySearch();
    }
    final songs = selectedArtist == null
        ? data.songs
        : data.songs.where((song) => song.artist == selectedArtist).toList();

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: 160),
      children: [
        if (data.artists.isNotEmpty) ...[
          const _SectionTitle(title: 'Artistas'),
          SizedBox(
            height: 130,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: data.artists.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final artist = data.artists[index];
                return _ArtistItem(
                  artist: artist,
                  selected: selectedArtist == artist.name,
                  onTap: () => onSelectArtist(artist.name),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
        _SectionTitle(
          title: selectedArtist ?? 'Músicas',
          count: songs.length,
          onClear: selectedArtist == null
              ? null
              : () => onSelectArtist(selectedArtist!),
        ),
        ...songs.map((song) => _SongResultTile(song: song, queue: songs)),
      ],
    );
  }
}

class _ArtistItem extends StatelessWidget {
  const _ArtistItem(
      {required this.artist, required this.selected, required this.onTap});
  final ArtistSearchResult artist;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 86,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              padding: EdgeInsets.all(selected ? 2.5 : 0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: selected
                    ? Border.all(color: AppColors.primary, width: 2)
                    : null,
              ),
              child: ClipOval(
                child: CachedNetworkImage(
                  imageUrl: artist.thumbnailUrl ?? '',
                  fit: BoxFit.cover,
                  memCacheWidth: 144,
                  placeholder: (_, __) =>
                      const ColoredBox(color: AppColors.surfaceContainerHigh),
                  errorWidget: (_, __, ___) => const ColoredBox(
                    color: AppColors.surfaceContainerHigh,
                    child: Icon(Icons.person_rounded,
                        color: AppColors.onSurfaceVariant),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              artist.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.count, this.onClear});
  final String title;
  final int? count;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.manrope(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
          ),
          if (count != null)
            Text('$count',
                style: GoogleFonts.inter(
                    fontSize: 12, color: AppColors.onSurfaceVariant)),
          if (onClear != null)
            IconButton(
              tooltip: 'Remover filtro',
              onPressed: onClear,
              icon: const Icon(Icons.filter_alt_off_rounded, size: 20),
            ),
        ],
      ),
    );
  }
}

class _SongResultTile extends ConsumerWidget {
  const _SongResultTile({required this.song, required this.queue});
  final SongModel song;
  final List<SongModel> queue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPlaying = ref.watch(
      playerProvider.select((s) => s.currentSong?.id == song.id && s.isPlaying),
    );

    void play() {
      ref
          .read(searchHistoryProvider.notifier)
          .addEntry(song.title, type: 'Música');
      ref.read(playerProvider.notifier).setSong(song, newQueue: queue);
      context.push('/player', extra: song);
    }

    return InkWell(
      onTap: play,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SongArtwork(
                song: song,
                width: 52,
                height: 52,
                memCacheWidth: 104,
                fallback: const ColoredBox(
                  color: AppColors.surfaceContainerLow,
                  child: Icon(Icons.music_note_rounded),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color:
                          isPlaying ? AppColors.primary : AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.source == SongSource.audius ||
                            song.source == SongSource.jamendo
                        ? '${song.artist} · ${song.source.displayName}'
                        : song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                        fontSize: 11.5, color: AppColors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Mais opções',
              onPressed: () => showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                isScrollControlled: true,
                builder: (_) => SongOptionsBottomSheet(song: song),
              ),
              icon: const Icon(Icons.more_vert_rounded,
                  color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchLoading extends StatelessWidget {
  const _SearchLoading();
  @override
  Widget build(BuildContext context) => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
}

class _SearchError extends StatelessWidget {
  const _SearchError({required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 40, color: AppColors.onSurfaceVariant),
            const SizedBox(height: 12),
            const Text('Não foi possível buscar agora.',
                style: TextStyle(color: AppColors.onSurface)),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
}

class _EmptySearch extends StatelessWidget {
  const _EmptySearch();
  @override
  Widget build(BuildContext context) => const Center(
        child: Text('Nenhum resultado encontrado.',
            style: TextStyle(color: AppColors.onSurfaceVariant)),
      );
}
