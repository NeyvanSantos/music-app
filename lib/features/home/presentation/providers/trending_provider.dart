import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_app/core/models/song_model.dart';
import 'package:music_app/core/services/youtube_service.dart';
import 'package:music_app/core/providers/songs_cache_provider.dart';
import 'package:music_app/core/services/deezer_chart_service.dart';

/// Provider que busca as músicas em alta do YouTube em tempo real.
/// Retorna as 3 músicas mais populares do momento para o carrossel da Home.
final trendingMusicProvider = FutureProvider<List<SongModel>>((ref) async {
  final songs = await YouTubeService.getTrendingMusic(count: 3);
  final resolvedSongs = songs.isEmpty ? _fallbackTrendingSongs : songs;
  cacheSongsLater(ref, resolvedSongs);
  return resolvedSongs;
});

final List<SongModel> _fallbackTrendingSongs = [
  SongModel(
      id: 'b4iVv91Z6lY',
      title: 'SWIM',
      artist: 'BTS',
      thumbnailUrl: 'https://img.youtube.com/vi/b4iVv91Z6lY/hqdefault.jpg',
      youtubeId: 'b4iVv91Z6lY',
      source: SongSource.youtube),
  SongModel(
      id: 'gQihxm0-U64',
      title: 'Loira Gelada',
      artist: 'Luísa Sonza',
      thumbnailUrl: 'https://img.youtube.com/vi/gQihxm0-U64/hqdefault.jpg',
      youtubeId: 'gQihxm0-U64',
      source: SongSource.youtube),
  SongModel(
      id: 'yc4j-pIq20M',
      title: 'Saudade Do Carai',
      artist: 'Mari Fernandez, Grelo, Natanzinho Lima',
      thumbnailUrl: 'https://img.youtube.com/vi/yc4j-pIq20M/hqdefault.jpg',
      youtubeId: 'yc4j-pIq20M',
      source: SongSource.youtube),
];

final genreTopSongsProvider =
    FutureProvider<Map<String, List<SongModel>>>((ref) async {
  final timer = Timer(const Duration(minutes: 15), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  final fallbackResult = {
    'FUNK': [
      SongModel(
          id: 'kI6ywewtYkc',
          title: 'Eu Te Seguro',
          artist: 'Panda',
          thumbnailUrl: 'https://img.youtube.com/vi/kI6ywewtYkc/hqdefault.jpg',
          youtubeId: 'kI6ywewtYkc',
          source: SongSource.youtube),
      SongModel(
          id: 'J0HkF9E0KPA',
          title: 'Reliquia do 2T',
          artist: 'DJ Gu, MC Tuto, MC Vine7, MC Joãozinho VT',
          thumbnailUrl: 'https://img.youtube.com/vi/J0HkF9E0KPA/hqdefault.jpg',
          youtubeId: 'J0HkF9E0KPA',
          source: SongSource.youtube),
      SongModel(
          id: '7CF5qbw8zec',
          title: 'Jetski',
          artist: 'Melody, Pedro Sampaio, MC Meno K',
          thumbnailUrl: 'https://img.youtube.com/vi/7CF5qbw8zec/hqdefault.jpg',
          youtubeId: '7CF5qbw8zec',
          source: SongSource.youtube),
      SongModel(
          id: 'ODijwjs8Qvc',
          title: 'Famoso Ímã',
          artist: 'MC Lele JP, MC Poze Do Rodo, MC Leozinho ZS',
          thumbnailUrl: 'https://img.youtube.com/vi/ODijwjs8Qvc/hqdefault.jpg',
          youtubeId: 'ODijwjs8Qvc',
          source: SongSource.youtube),
      SongModel(
          id: 'ztC8bM-EYOg',
          title: 'Posso Até Não Te Dar Flores',
          artist: 'MC Ryan SP, MC Meno K, MC Jacaré',
          thumbnailUrl: 'https://img.youtube.com/vi/ztC8bM-EYOg/hqdefault.jpg',
          youtubeId: 'ztC8bM-EYOg',
          source: SongSource.youtube),
      SongModel(
          id: 'c70Dvo-LyM0',
          title: 'Amo Minha Favela',
          artist: 'MC Meno K, DJ Japa NK',
          thumbnailUrl: 'https://img.youtube.com/vi/c70Dvo-LyM0/hqdefault.jpg',
          youtubeId: 'c70Dvo-LyM0',
          source: SongSource.youtube),
      SongModel(
          id: 'I-CFd8SjO34',
          title: 'Bola Uma Vela (Trava Chip)',
          artist: 'MC Meno K, DJ Yuri Pedrada',
          thumbnailUrl: 'https://img.youtube.com/vi/I-CFd8SjO34/hqdefault.jpg',
          youtubeId: 'I-CFd8SjO34',
          source: SongSource.youtube),
      SongModel(
          id: 'QbdcQV63c2Y',
          title: 'Set do Japa NK 2.0',
          artist: 'MC Ryan SP, MC IG, Oruam, MC Meno K',
          thumbnailUrl: 'https://img.youtube.com/vi/QbdcQV63c2Y/hqdefault.jpg',
          youtubeId: 'QbdcQV63c2Y',
          source: SongSource.youtube),
      SongModel(
          id: 'hToGSAFPwds',
          title: 'Carnívoro',
          artist: 'MC Lele JP, MC Negão Original, MC Jacaré',
          thumbnailUrl: 'https://img.youtube.com/vi/hToGSAFPwds/hqdefault.jpg',
          youtubeId: 'hToGSAFPwds',
          source: SongSource.youtube),
      SongModel(
          id: 'ps7k1q7PbA4',
          title: 'Gauchinha',
          artist: 'MC Ryan SP, MC Brinquedo, MC Meno K',
          thumbnailUrl: 'https://img.youtube.com/vi/ps7k1q7PbA4/hqdefault.jpg',
          youtubeId: 'ps7k1q7PbA4',
          source: SongSource.youtube),
    ],
    'PAGODE': [
      SongModel(
          id: 'PQqOSqHZOTc',
          title: 'Bebe E Vem Me Procurar / Quem Ama Sente Saudade',
          artist: 'Turma Do Pagode, Menos É Mais',
          thumbnailUrl: 'https://img.youtube.com/vi/PQqOSqHZOTc/hqdefault.jpg',
          youtubeId: 'PQqOSqHZOTc',
          source: SongSource.youtube),
      SongModel(
          id: '3BdR_MHNdUA',
          title: 'Pedindo a Conta',
          artist: 'Turma do Pagode, Zeca Pagodinho',
          thumbnailUrl: 'https://img.youtube.com/vi/3BdR_MHNdUA/hqdefault.jpg',
          youtubeId: '3BdR_MHNdUA',
          source: SongSource.youtube),
      SongModel(
          id: 'fqoISP1NKWw',
          title: 'Amanhã / Loucura do Seu Coração',
          artist: 'Sorriso Maroto, Grupo Menos É Mais',
          thumbnailUrl: 'https://img.youtube.com/vi/fqoISP1NKWw/hqdefault.jpg',
          youtubeId: 'fqoISP1NKWw',
          source: SongSource.youtube),
      SongModel(
          id: 'wkRgB8ksxto',
          title: 'Fuso Horário',
          artist: 'Turma do Pagode',
          thumbnailUrl: 'https://img.youtube.com/vi/wkRgB8ksxto/hqdefault.jpg',
          youtubeId: 'wkRgB8ksxto',
          source: SongSource.youtube),
      SongModel(
          id: 'N31mWYiB3gU',
          title: 'Jejum de Amor / Caixa Postal / Vida Vazia',
          artist: 'Grupo Menos É Mais',
          thumbnailUrl: 'https://img.youtube.com/vi/N31mWYiB3gU/hqdefault.jpg',
          youtubeId: 'N31mWYiB3gU',
          source: SongSource.youtube),
      SongModel(
          id: '3YHFR98FFls',
          title: 'Amém para Nossa Amizade',
          artist: 'Vitinho, Di Propósito',
          thumbnailUrl: 'https://img.youtube.com/vi/3YHFR98FFls/hqdefault.jpg',
          youtubeId: '3YHFR98FFls',
          source: SongSource.youtube),
      SongModel(
          id: 'RFVr7XN0uFY',
          title: 'Grau de Maluca',
          artist: 'Menos É Mais',
          thumbnailUrl: 'https://img.youtube.com/vi/RFVr7XN0uFY/hqdefault.jpg',
          youtubeId: 'RFVr7XN0uFY',
          source: SongSource.youtube),
      SongModel(
          id: 'eAIivxKZYZw',
          title: 'Quando Erro Contra Erro',
          artist: 'Grupo Menos é Mais, Simone Mendes',
          thumbnailUrl: 'https://img.youtube.com/vi/eAIivxKZYZw/hqdefault.jpg',
          youtubeId: 'eAIivxKZYZw',
          source: SongSource.youtube),
      SongModel(
          id: '4Ddj3OEozaI',
          title: 'Me Olha Nos Olhos / Futuro Prometido',
          artist: 'Sorriso Maroto, Gloria Groove',
          thumbnailUrl: 'https://img.youtube.com/vi/4Ddj3OEozaI/hqdefault.jpg',
          youtubeId: '4Ddj3OEozaI',
          source: SongSource.youtube),
      SongModel(
          id: '49YflY7R6ME',
          title: 'É Tarde Demais / Estou Mal',
          artist: 'Sorriso Maroto, Raça Negra',
          thumbnailUrl: 'https://img.youtube.com/vi/49YflY7R6ME/hqdefault.jpg',
          youtubeId: '49YflY7R6ME',
          source: SongSource.youtube),
    ],
    'SERTANEJO': [
      SongModel(
          id: 'yc4j-pIq20M',
          title: 'Saudade Do Carai',
          artist: 'Mari Fernandez, Grelo, Natanzinho Lima',
          thumbnailUrl: 'https://img.youtube.com/vi/yc4j-pIq20M/hqdefault.jpg',
          youtubeId: 'yc4j-pIq20M',
          source: SongSource.youtube),
      SongModel(
          id: 'tqxhLXHmWf0',
          title: 'Bebe, Beija E Trai',
          artist: 'Mayke & Rodrigo, Panda',
          thumbnailUrl: 'https://img.youtube.com/vi/tqxhLXHmWf0/hqdefault.jpg',
          youtubeId: 'tqxhLXHmWf0',
          source: SongSource.youtube),
      SongModel(
          id: 'GVSS3lh_lCY',
          title: 'Calcinha de Renda',
          artist: 'Gusttavo Lima, Panda',
          thumbnailUrl: 'https://img.youtube.com/vi/GVSS3lh_lCY/hqdefault.jpg',
          youtubeId: 'GVSS3lh_lCY',
          source: SongSource.youtube),
      SongModel(
          id: 'AYDkWTxWU2I',
          title: 'Errado o Triplo (Ôh Perigo)',
          artist: 'Diego & Victor Hugo',
          thumbnailUrl: 'https://img.youtube.com/vi/AYDkWTxWU2I/hqdefault.jpg',
          youtubeId: 'AYDkWTxWU2I',
          source: SongSource.youtube),
      SongModel(
          id: 'RFVr7XN0uFY',
          title: 'Grau de Maluca',
          artist: 'Guilherme & Benuto, Menos É Mais, Matheus Fernandes',
          thumbnailUrl: 'https://img.youtube.com/vi/RFVr7XN0uFY/hqdefault.jpg',
          youtubeId: 'RFVr7XN0uFY',
          source: SongSource.youtube),
      SongModel(
          id: '4w5pMlz8qK0',
          title: 'Olho Marrom',
          artist: 'Luan Santana',
          thumbnailUrl: 'https://img.youtube.com/vi/4w5pMlz8qK0/hqdefault.jpg',
          youtubeId: '4w5pMlz8qK0',
          source: SongSource.youtube),
      SongModel(
          id: '8AZldptW0RU',
          title: 'Vida de Cão / Ponto Final',
          artist: 'Murilo Huff, Natanzinho Lima',
          thumbnailUrl: 'https://img.youtube.com/vi/8AZldptW0RU/hqdefault.jpg',
          youtubeId: '8AZldptW0RU',
          source: SongSource.youtube),
      SongModel(
          id: 'FOxz_YnS8Lc',
          title: 'Caminhonete Inteira',
          artist: 'Diego & Arnaldo, Rionegro & Solimões',
          thumbnailUrl: 'https://img.youtube.com/vi/FOxz_YnS8Lc/hqdefault.jpg',
          youtubeId: 'FOxz_YnS8Lc',
          source: SongSource.youtube),
      SongModel(
          id: 'b3NsZtiiwFg',
          title: 'Manda um Oi',
          artist: 'Guilherme & Benuto, Simone Mendes',
          thumbnailUrl: 'https://img.youtube.com/vi/b3NsZtiiwFg/hqdefault.jpg',
          youtubeId: 'b3NsZtiiwFg',
          source: SongSource.youtube),
      SongModel(
          id: 'PR2pj4GucsQ',
          title: 'Primeiro Passo / Você de Volta',
          artist: 'Hugo & Guilherme, Maria Cecília & Rodolfo',
          thumbnailUrl: 'https://img.youtube.com/vi/PR2pj4GucsQ/hqdefault.jpg',
          youtubeId: 'PR2pj4GucsQ',
          source: SongSource.youtube),
    ],
    'POP': [
      SongModel(
          id: 'b4iVv91Z6lY',
          title: 'SWIM',
          artist: 'BTS',
          thumbnailUrl: 'https://img.youtube.com/vi/b4iVv91Z6lY/hqdefault.jpg',
          youtubeId: 'b4iVv91Z6lY',
          source: SongSource.youtube),
      SongModel(
          id: 'gQihxm0-U64',
          title: 'Loira Gelada',
          artist: 'Luísa Sonza',
          thumbnailUrl: 'https://img.youtube.com/vi/gQihxm0-U64/hqdefault.jpg',
          youtubeId: 'gQihxm0-U64',
          source: SongSource.youtube),
      SongModel(
          id: 'z2ZmXRkXREw',
          title: 'Numa Ilha',
          artist: 'Marina Sena',
          thumbnailUrl: 'https://img.youtube.com/vi/z2ZmXRkXREw/hqdefault.jpg',
          youtubeId: 'z2ZmXRkXREw',
          source: SongSource.youtube),
      SongModel(
          id: '7CF5qbw8zec',
          title: 'Jetski',
          artist: 'Pedro Sampaio, Melody',
          thumbnailUrl: 'https://img.youtube.com/vi/7CF5qbw8zec/hqdefault.jpg',
          youtubeId: '7CF5qbw8zec',
          source: SongSource.youtube),
      SongModel(
          id: 'PcgWbbjLL24',
          title: 'Quando Você Se Foi Chorei (Sorri, Sou Rei)',
          artist: 'DJ Topo, Natiruts',
          thumbnailUrl: 'https://img.youtube.com/vi/PcgWbbjLL24/hqdefault.jpg',
          youtubeId: 'PcgWbbjLL24',
          source: SongSource.youtube),
      SongModel(
          id: 'JY12891PD08',
          title: 'E agora?',
          artist: 'Luísa Sonza, Xamã',
          thumbnailUrl: 'https://img.youtube.com/vi/JY12891PD08/hqdefault.jpg',
          youtubeId: 'JY12891PD08',
          source: SongSource.youtube),
      SongModel(
          id: 'mjyl9_CK9RE',
          title: 'Impossível',
          artist: 'Raphaela Santos, LUDMILLA',
          thumbnailUrl: 'https://img.youtube.com/vi/mjyl9_CK9RE/hqdefault.jpg',
          youtubeId: 'mjyl9_CK9RE',
          source: SongSource.youtube),
      SongModel(
          id: 'yO6E_4KSN30',
          title: 'De Todas As Coisas',
          artist: 'TIAGO IORC, Marina Sena',
          thumbnailUrl: 'https://img.youtube.com/vi/yO6E_4KSN30/hqdefault.jpg',
          youtubeId: 'yO6E_4KSN30',
          source: SongSource.youtube),
      SongModel(
          id: 'tuJ06BgCibg',
          title: 'French Kiss',
          artist: 'Luísa Sonza, Mc Paiva ZS',
          thumbnailUrl: 'https://img.youtube.com/vi/tuJ06BgCibg/hqdefault.jpg',
          youtubeId: 'tuJ06BgCibg',
          source: SongSource.youtube),
      SongModel(
          id: 'CPOnClVmBA8',
          title: 'G-LATINA',
          artist: 'Pedro Sampaio, El Bogueto',
          thumbnailUrl: 'https://img.youtube.com/vi/CPOnClVmBA8/hqdefault.jpg',
          youtubeId: 'CPOnClVmBA8',
          source: SongSource.youtube),
    ],
  };
  // Cache todas as músicas
  final entries = await Future.wait(
    DeezerChartService.genreIds.keys.map((genre) async =>
        MapEntry(genre, await DeezerChartService.getGenreTopSongs(genre))),
  );
  final liveResult = Map<String, List<SongModel>>.fromEntries(entries);
  final result = <String, List<SongModel>>{};
  for (final genre in fallbackResult.keys) {
    final live = liveResult[genre] ?? const <SongModel>[];
    result[genre] = live.length == 10 ? live : fallbackResult[genre]!;
  }
  for (final songs in result.values) {
    cacheSongsLater(ref, songs);
  }
  return result;
});
