import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:video_player/video_player.dart';
import 'package:music_app/core/services/audius_service.dart';
import 'package:music_app/core/services/jamendo_service.dart';
import 'package:music_app/core/services/youtube_service.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:flutter/foundation.dart';

enum _CrossfadeState { none, fadingOut, fadingIn }

class MusicHandler extends BaseAudioHandler with QueueHandler {
  VideoPlayerController? _videoPlayerController;
  VideoPlayerController? _crossfadeController;
  DateTime? _lastUpdate;
  bool _isInitialized = false;
  int _loadGeneration = 0;
  int _preloadGeneration = 0;
  bool _completionHandled = false;
  VideoPlayerController? _preloadedController;
  String? _preloadedSongId;
  Future<void>? _preloadOperation;

  // Crossfade state
  _CrossfadeState _crossfadeState = _CrossfadeState.none;
  Timer? _crossfadeTimer;
  bool _gaplessEnabled = true;

  // Gapless state
  bool _gaplessTransitionScheduled = false;
  SongModel? _nextGaplessSong;

  VideoPlayerController? get controller => _videoPlayerController;
  bool get isInitialized => _isInitialized;

  /// Callbacks para integrar com o playerProvider
  VoidCallback? onSkipNext;
  VoidCallback? onSkipPrevious;

  /// Configura parâmetros de crossfade/gapless (chamado pelo provider ao mudar settings)
  void configurePlayback({bool gaplessEnabled = true}) {
    _gaplessEnabled = gaplessEnabled;
  }

  @override
  Future<void> play() async {
    if (_videoPlayerController == null) return;
    await _videoPlayerController!.play();
    playbackState.add(playbackState.value.copyWith(
      playing: true,
      controls: [
        MediaControl.skipToPrevious,
        MediaControl.pause,
        MediaControl.skipToNext,
      ],
    ));
  }

  @override
  Future<void> pause() async {
    if (_videoPlayerController == null) return;
    await _videoPlayerController!.pause();
    playbackState.add(playbackState.value.copyWith(
      playing: false,
      controls: [
        MediaControl.skipToPrevious,
        MediaControl.play,
        MediaControl.skipToNext,
      ],
    ));
  }

  @override
  Future<void> skipToNext() async {
    onSkipNext?.call();
  }

  @override
  Future<void> skipToPrevious() async {
    onSkipPrevious?.call();
  }

  @override
  Future<void> stop() async {
    ++_loadGeneration;
    _isInitialized = false;
    _cancelCrossfade();
    await clearPreloadedSong();
    if (_videoPlayerController != null) {
      _videoPlayerController!.removeListener(_onControllerUpdate);
      await _videoPlayerController!.pause();
      await _videoPlayerController!.dispose();
      _videoPlayerController = null;
    }
    if (_crossfadeController != null) {
      _crossfadeController!.removeListener(_onCrossfadeControllerUpdate);
      await _crossfadeController!.pause();
      await _crossfadeController!.dispose();
      _crossfadeController = null;
    }
    playbackState.add(playbackState.value.copyWith(
      playing: false,
      processingState: AudioProcessingState.idle,
    ));
    return super.stop();
  }

  @override
  Future<void> onTaskRemoved() async {
    debugPrint(
        'SOMX_HANDLER: App fechado pelo usuário. Parando serviço de áudio...');
    await stop();
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    playbackState.add(playbackState.value.copyWith(repeatMode: repeatMode));
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    playbackState.add(playbackState.value.copyWith(shuffleMode: shuffleMode));
  }

  Future<void> preloadSong(SongModel song) async {
    if (_preloadedSongId == song.id) {
      final pending = _preloadOperation;
      if (pending != null) await pending;
      return;
    }

    await clearPreloadedSong();
    final generation = ++_preloadGeneration;
    _preloadedSongId = song.id;
    final stopwatch = Stopwatch()..start();

    late final Future<void> operation;
    operation = Future<void>.microtask(() async {
      try {
        final controller = await _createInitializedController(song);
        if (generation != _preloadGeneration || _preloadedSongId != song.id) {
          await controller.dispose();
          return;
        }
        _preloadedController = controller;
        debugPrint(
          'SOMX_PLAYER: Próxima faixa pré-carregada '
          '(${song.source.displayName}, ${stopwatch.elapsedMilliseconds} ms).',
        );
      } catch (error) {
        if (generation == _preloadGeneration && _preloadedSongId == song.id) {
          _preloadedSongId = null;
          debugPrint(
            'SOMX_PLAYER: Falha no pré-carregamento (${error.runtimeType}).',
          );
        }
      } finally {
        if (generation == _preloadGeneration) _preloadOperation = null;
      }
    });
    _preloadOperation = operation;
    await operation;
  }

  Future<void> clearPreloadedSong() async {
    ++_preloadGeneration;
    final controller = _preloadedController;
    _preloadedController = null;
    _preloadedSongId = null;
    _preloadOperation = null;
    if (controller != null) {
      try {
        await controller.dispose();
      } catch (error) {
        debugPrint(
          'SOMX_PLAYER: Falha ao liberar pré-carregamento '
          '(${error.runtimeType}).',
        );
      }
    }
  }

  @override
  Future<void> seek(Duration position) async {
    if (_videoPlayerController == null) return;
    if (position < _videoPlayerController!.value.duration) {
      _completionHandled = false;
    }
    await _videoPlayerController!.seekTo(position);
  }

  /// Carrega e inicia uma nova música (com suporte a crossfade/gapless)
  Future<void> loadSong(SongModel song) async {
    final generation = ++_loadGeneration;
    VideoPlayerController? nextController;
    try {
      _isInitialized = false;
      _completionHandled = false;
      _lastUpdate = null;
      _videoPlayerController?.removeListener(_onControllerUpdate);
      playbackState.add(playbackState.value.copyWith(
        processingState: AudioProcessingState.loading,
      ));

      // Se há crossfade ativo, cancelamos o anterior
      _cancelCrossfade();

      nextController = await _takePreloadedController(song);
      debugPrint(
        nextController == null
            ? 'SOMX_PLAYER: Pré-carga indisponível; carregando sob demanda.'
            : 'SOMX_PLAYER: Usando player pré-carregado.',
      );
      if (generation != _loadGeneration) {
        await nextController?.dispose();
        return;
      }
      nextController ??= await _createInitializedController(song);

      if (generation != _loadGeneration) {
        await nextController.dispose();
        return;
      }

      final previousController = _videoPlayerController;
      previousController?.removeListener(_onControllerUpdate);
      _videoPlayerController = nextController;
      _videoPlayerController!.addListener(_onControllerUpdate);

      mediaItem.add(MediaItem(
        id: song.id,
        title: song.title,
        artist: song.artist,
        album: 'Somax',
        duration: _videoPlayerController!.value.duration,
        artUri:
            song.thumbnailUrl != null ? Uri.parse(song.thumbnailUrl!) : null,
      ));

      playbackState.add(playbackState.value.copyWith(
        processingState: AudioProcessingState.ready,
        controls: [
          MediaControl.skipToPrevious,
          MediaControl.pause,
          MediaControl.skipToNext,
        ],
        playing: true,
      ));

      _isInitialized = true;
      await _videoPlayerController!.play();
      await previousController?.dispose();
    } catch (e) {
      if (nextController != null && nextController != _videoPlayerController) {
        await nextController.dispose();
      }
      if (generation != _loadGeneration) return;
      debugPrint('SOMX_ERROR: Erro fatal no AudioHandler: $e');
      _isInitialized = false;

      playbackState.add(playbackState.value.copyWith(
        processingState: AudioProcessingState.error,
        playing: false,
      ));
    }
  }

  Future<VideoPlayerController?> _takePreloadedController(
    SongModel song,
  ) async {
    if (_preloadedSongId != song.id) {
      await clearPreloadedSong();
      return null;
    }

    final pending = _preloadOperation;
    if (pending != null) await pending;
    if (_preloadedSongId != song.id) return null;

    final controller = _preloadedController;
    _preloadedController = null;
    _preloadedSongId = null;
    _preloadOperation = null;
    ++_preloadGeneration;
    return controller;
  }

  Future<VideoPlayerController> _createInitializedController(
    SongModel song,
  ) async {
    late final String? streamUrl;
    if (song.source == SongSource.audius) {
      final trackId = song.providerTrackId;
      if (trackId == null || trackId.isEmpty) {
        throw StateError('Audius track is missing its provider ID.');
      }
      streamUrl = await AudiusService.getStreamUrl(trackId).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception('Timeout ao obter link do Audius'),
      );
    } else if (song.source == SongSource.jamendo) {
      final trackId = song.providerTrackId;
      if (trackId == null || trackId.isEmpty) {
        throw StateError('Jamendo track is missing its provider ID.');
      }
      streamUrl = await JamendoService.getStreamUrl(trackId).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception('Timeout ao obter link do Jamendo'),
      );
    } else {
      String currentId = song.id;
      if (currentId.startsWith('search:')) {
        final query = currentId.substring(7);
        final results = await YouTubeService.searchSongs(query);
        if (results.isNotEmpty) {
          currentId = results.first.id;
        } else {
          throw Exception('Could not find real YouTube ID for static song');
        }
      }

      streamUrl = await YouTubeService.getStreamUrl(currentId).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception('Timeout ao obter link do YouTube'),
      );
    }

    if (streamUrl == null || streamUrl.isEmpty) {
      throw Exception('Link de áudio não disponível');
    }

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(streamUrl),
      videoPlayerOptions: VideoPlayerOptions(allowBackgroundPlayback: true),
    );
    try {
      await controller.initialize().timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception('Timeout ao inicializar player'),
          );
      return controller;
    } catch (_) {
      await controller.dispose();
      rethrow;
    }
  }

  void _onControllerUpdate() {
    if (_videoPlayerController == null || !_isInitialized) return;

    final now = DateTime.now();
    final isFinished = _videoPlayerController!.value.position >=
            _videoPlayerController!.value.duration &&
        _videoPlayerController!.value.duration != Duration.zero;

    if (!isFinished) _completionHandled = false;
    if (isFinished && _completionHandled) return;

    // Sincroniza estado com o sistema
    if (_lastUpdate == null ||
        now.difference(_lastUpdate!) > const Duration(seconds: 1) ||
        isFinished) {
      _lastUpdate = now;

      playbackState.add(playbackState.value.copyWith(
        updatePosition: _videoPlayerController!.value.position,
        bufferedPosition: _videoPlayerController!.value.buffered.isNotEmpty
            ? _videoPlayerController!.value.buffered.last.end
            : Duration.zero,
      ));

      // Gapless: agenda próxima faixa quando faltam ~2s para o fim
      if (_gaplessEnabled &&
          !_gaplessTransitionScheduled &&
          _nextGaplessSong != null &&
          _videoPlayerController!.value.duration != Duration.zero) {
        final remaining = _videoPlayerController!.value.duration -
            _videoPlayerController!.value.position;
        if (remaining <= const Duration(seconds: 2)) {
          _scheduleGaplessTransition();
        }
      }

      if (isFinished && !_completionHandled) {
        _completionHandled = true;
        if (playbackState.value.repeatMode == AudioServiceRepeatMode.one) {
          _videoPlayerController!.seekTo(Duration.zero).then((_) {
            if (_isInitialized) play();
          });
        } else if (!_gaplessEnabled || _nextGaplessSong == null) {
          playbackState.add(playbackState.value.copyWith(
            processingState: AudioProcessingState.completed,
            playing: false,
          ));
        }
        // Se gapless e há próxima música, a transição já foi agendada
      }
    }
  }

  Future<void> _onCrossfadeControllerUpdate() async {
    if (_crossfadeController == null ||
        _crossfadeState == _CrossfadeState.none) {
      return;
    }

    if (_crossfadeState == _CrossfadeState.fadingOut) {
      // O controller principal está fade-out; quando termina, iniciamos fade-in
      final position = _crossfadeController!.value.position;
      final duration = _crossfadeController!.value.duration;
      if (position >= duration) {
        _crossfadeController!.removeListener(_onCrossfadeControllerUpdate);
        await _crossfadeController!.pause();
        await _crossfadeController!.dispose();
        _crossfadeController = null;
        _crossfadeState = _CrossfadeState.none;
        // O fade-in já está acontecendo no controller principal
      }
    } else if (_crossfadeState == _CrossfadeState.fadingIn) {
      // O novo controller está fade-in; quando atinge volume total, troca
      final position = _crossfadeController!.value.position;
      final duration = _crossfadeController!.value.duration;
      if (position >= duration) {
        _crossfadeController!.removeListener(_onCrossfadeControllerUpdate);
        await _completeCrossfade();
      }
    }
  }

  Future<void> _completeCrossfade() async {
    if (_crossfadeController == null) return;

    _crossfadeState = _CrossfadeState.none;
    _crossfadeTimer?.cancel();
    _crossfadeTimer = null;

    // Troca os controllers
    final oldController = _videoPlayerController;
    _videoPlayerController = _crossfadeController!;
    _crossfadeController = null;
    _videoPlayerController!.addListener(_onControllerUpdate);

    // Garante volume total
    await _videoPlayerController!.setVolume(1.0);
    await oldController?.dispose();

    // Atualiza mediaItem
    // (o mediaItem já foi atualizado quando loadSong foi chamado)
  }

  void _cancelCrossfade() {
    _crossfadeTimer?.cancel();
    _crossfadeTimer = null;
    if (_crossfadeController != null) {
      _crossfadeController!.removeListener(_onCrossfadeControllerUpdate);
      _crossfadeController!.dispose();
      _crossfadeController = null;
    }
    _crossfadeState = _CrossfadeState.none;
    // Garante volume total no controller principal
    _videoPlayerController?.setVolume(1.0);
  }

  void _scheduleGaplessTransition() {
    if (!_gaplessEnabled || _nextGaplessSong == null) return;
    _gaplessTransitionScheduled = true;

    // Inicia pré-carregamento da próxima música gapless
    preloadSong(_nextGaplessSong!).then((_) {
      // A transição real acontece no _onControllerUpdate quando a música acaba
    });
  }

  /// Chamado pelo provider quando a próxima música da fila é conhecida
  void setNextGaplessSong(SongModel? song) {
    _nextGaplessSong = song;
    _gaplessTransitionScheduled = false;
    if (song != null && _gaplessEnabled) {
      // Pré-carrega para gapless
      preloadSong(song);
    }
  }
}
