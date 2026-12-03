import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/theme/app_colors.dart';
import 'package:music_app/core/widgets/song_artwork.dart';
import 'package:music_app/features/library/presentation/providers/library_providers.dart';
import 'package:music_app/features/player/presentation/providers/player_provider.dart';

/// Mini Player inspirado no design do Spotify com a essência e visual Neon do MusicNow.
/// Exibe a capa real da música, botão de curtir direto, controles ergonômicos e barra de progresso na base.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = ref.watch(playerProvider.select((s) => s.currentSong));
    if (song == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
      child: GestureDetector(
        onTap: () => context.push('/player'),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: const Color(0xFF202020), // Dark surface estilo Spotify
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      _MiniPlayerArtwork(song: song),
                      const SizedBox(width: 10),
                      Expanded(child: _MiniPlayerInfo(song: song)),
                      _MiniPlayerActions(song: song),
                    ],
                  ),
                ),
                const _MiniPlayerProgressBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniPlayerArtwork extends StatelessWidget {
  final SongModel song;

  const _MiniPlayerArtwork({required this.song});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        width: 40,
        height: 40,
        child: SongArtwork(
          song: song,
          memCacheWidth: 80,
          placeholderColor: AppColors.surfaceContainerHighest,
          fallback: Container(
            color: AppColors.surfaceContainerHighest,
            child: const Icon(
              Icons.music_note_rounded,
              color: AppColors.primary,
              size: 18,
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniPlayerInfo extends StatelessWidget {
  final SongModel song;

  const _MiniPlayerInfo({required this.song});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          song.title,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 1),
        Text(
          song.artist,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: AppColors.onSurfaceVariant,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _MiniPlayerActions extends ConsumerWidget {
  final SongModel song;

  const _MiniPlayerActions({required this.song});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPlaying = ref.watch(playerProvider.select((s) => s.isPlaying));
    final isFav = ref.watch(
      favoriteSongsProvider.select((favs) => favs.any((s) => s.id == song.id)),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Botão de Curtir / Favorito direto no MiniPlayer (Estilo Spotify)
        IconButton(
          onPressed: () {
            ref.read(libraryControllerProvider).toggleFavorite(song);
          },
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          icon: Icon(
            isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: isFav ? AppColors.primary : AppColors.onSurfaceVariant,
            size: 20,
          ),
        ),
        const SizedBox(width: 4),
        // Botão Play / Pause
        IconButton(
          onPressed: () => ref.read(playerProvider.notifier).togglePlay(),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
          icon: Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            color: Colors.white,
            size: 28,
          ),
        ),
      ],
    );
  }
}

class _MiniPlayerProgressBar extends ConsumerWidget {
  const _MiniPlayerProgressBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(playerProvider.select((s) => s.progress));
    final duration = ref.watch(playerProvider.select((s) => s.duration));

    final factor = duration.inSeconds > 0
        ? (progress.inSeconds / duration.inSeconds).clamp(0.0, 1.0)
        : 0.0;

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        height: 2.2,
        color: Colors.white.withValues(alpha: 0.15),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: factor,
          child: Container(
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
