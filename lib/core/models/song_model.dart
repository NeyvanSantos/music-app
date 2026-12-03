enum SongSource { local, youtube, audius, jamendo }

extension SongSourceDisplayName on SongSource {
  String get displayName => switch (this) {
        SongSource.local => 'Local',
        SongSource.youtube => 'YouTube',
        SongSource.audius => 'Audius',
        SongSource.jamendo => 'Jamendo',
      };
}

class SongModel {
  final String id;
  final String title;
  final String artist;
  final String? thumbnailUrl;
  final List<String> thumbnailMirrors;
  final String? audioUrl;
  final String? youtubeId;
  final String? providerTrackId;
  final String? externalUrl;
  final String? licenseUrl;
  final SongSource source;
  final DateTime? createdAt;

  SongModel({
    required this.id,
    required this.title,
    required this.artist,
    this.thumbnailUrl,
    this.thumbnailMirrors = const [],
    this.audioUrl,
    this.youtubeId,
    this.providerTrackId,
    this.externalUrl,
    this.licenseUrl,
    this.source = SongSource.local,
    this.createdAt,
  });

  factory SongModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return SongModel(
      id: docId ?? map['id'] ?? '',
      title: map['title'] ?? '',
      artist: map['artist'] ?? '',
      thumbnailUrl: map['thumbnailUrl'],
      thumbnailMirrors: map['thumbnailMirrors'] is List
          ? (map['thumbnailMirrors'] as List).whereType<String>().toList()
          : const [],
      audioUrl: map['audioUrl'],
      youtubeId: map['youtubeId'],
      providerTrackId: map['providerTrackId'],
      externalUrl: map['externalUrl'],
      licenseUrl: map['licenseUrl'],
      source: SongSource.values.byName(map['source'] ?? 'local'),
      createdAt:
          map['createdAt'] != null ? DateTime.tryParse(map['createdAt']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'thumbnailUrl': thumbnailUrl,
      'thumbnailMirrors': thumbnailMirrors,
      'audioUrl': audioUrl,
      'youtubeId': youtubeId,
      'providerTrackId': providerTrackId,
      'externalUrl': externalUrl,
      'licenseUrl': licenseUrl,
      'source': source.name,
      'createdAt': createdAt?.toIso8601String() ??
          DateTime.now().toUtc().toIso8601String(),
    };
  }

  factory SongModel.fromYouTube(dynamic video) {
    return SongModel(
      id: video.id.value,
      title: video.title,
      artist: video.author,
      thumbnailUrl: video.thumbnails.highResUrl,
      youtubeId: video.id.value,
      source: SongSource.youtube,
      createdAt: DateTime.now().toUtc(),
    );
  }

  SongModel copyWith({
    String? id,
    String? title,
    String? artist,
    String? thumbnailUrl,
    List<String>? thumbnailMirrors,
    String? audioUrl,
    String? youtubeId,
    String? providerTrackId,
    String? externalUrl,
    String? licenseUrl,
    SongSource? source,
    DateTime? createdAt,
  }) {
    return SongModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      thumbnailMirrors: thumbnailMirrors ?? this.thumbnailMirrors,
      audioUrl: audioUrl ?? this.audioUrl,
      youtubeId: youtubeId ?? this.youtubeId,
      providerTrackId: providerTrackId ?? this.providerTrackId,
      externalUrl: externalUrl ?? this.externalUrl,
      licenseUrl: licenseUrl ?? this.licenseUrl,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  List<String> get effectiveThumbnailUrls {
    final urls = <String>{};
    final primary = thumbnailUrl?.trim();
    if (primary != null && primary.isNotEmpty) urls.add(primary);
    urls.addAll(
      thumbnailMirrors.map((url) => url.trim()).where((url) => url.isNotEmpty),
    );
    if (urls.isEmpty && source == SongSource.youtube) {
      urls.add('https://img.youtube.com/vi/$id/hqdefault.jpg');
    }
    return urls.toList(growable: false);
  }

  String get effectiveThumbnailUrl {
    final urls = effectiveThumbnailUrls;
    return urls.isEmpty ? '' : urls.first;
  }
}
