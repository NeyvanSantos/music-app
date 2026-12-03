import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/theme/app_colors.dart';

class SongArtwork extends StatelessWidget {
  const SongArtwork({
    super.key,
    required this.song,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.memCacheWidth,
    this.placeholderColor = AppColors.surfaceContainerLow,
    this.fallback,
  });

  final SongModel song;
  final double? width;
  final double? height;
  final BoxFit fit;
  final int? memCacheWidth;
  final Color placeholderColor;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final urls = song.effectiveThumbnailUrls;
    if (urls.isEmpty) return _fallback();
    return _buildImage(context, urls, 0);
  }

  Widget _buildImage(
    BuildContext context,
    List<String> urls,
    int index,
  ) {
    return CachedNetworkImage(
      imageUrl: urls[index],
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheWidth,
      placeholder: (_, __) => ColoredBox(color: placeholderColor),
      errorWidget: (context, url, error) {
        if (index + 1 < urls.length) {
          return _buildImage(context, urls, index + 1);
        }
        return _fallback();
      },
    );
  }

  Widget _fallback() {
    return fallback ??
        ColoredBox(
          color: placeholderColor,
          child: const Center(
            child: Icon(
              Icons.music_note_rounded,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        );
  }
}
