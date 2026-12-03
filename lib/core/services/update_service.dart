import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:music_app/core/models/app_version_config.dart';
import 'package:music_app/core/services/supabase_service.dart';

/// Serviço que escuta configurações de versão do Supabase.
class UpdateService {
  UpdateService._();

  static const String _updateChannelKey = 'update_channel';

  /// Hosts confiáveis para download de APK. Qualquer outro host é recusado.
  static const Set<String> _trustedUpdateHosts = <String>{
    'dropbox.com',
    'www.dropbox.com',
    'dl.dropboxusercontent.com',
  };

  static final RegExp _sha256Pattern = RegExp(r'^[a-fA-F0-9]{64}$');

  /// Stream para obter as configurações de versão em tempo real do Supabase.
  ///
  /// Seleciona a release do canal configurado pelo usuário (stable/preview),
  /// caindo para `stable` quando o canal pedido não estiver publicado.
  static Stream<AppVersionConfig?> watchVersionConfig() async* {
    debugPrint('SOMX_UPDATE: Iniciando Stream do Supabase...');

    final channel = await currentChannel();
    debugPrint('SOMX_UPDATE: Canal configurado: $channel');

    try {
      yield* SupabaseService.client
          .from('app_version_config')
          .stream(primaryKey: ['id'])
          .map((data) {
        debugPrint('SOMX_UPDATE: Evento recebido da Stream. Dados: $data');
        final config = selectVersionConfig(data, channel: channel);
        if (config == null) {
          debugPrint(
              'SOMX_UPDATE: Nenhum dado encontrado na tabela app_version_config.');
          return null;
        }

        debugPrint('SOMX_UPDATE: Config carregada: v${config.latestVersion}');
        if (!isSecureUpdateConfig(config)) {
          debugPrint(
              'SOMX_UPDATE: Configuração insegura (URL não confiável ou sem '
              'SHA-256 válido). Atualização ignorada.');
        }
        return config;
      });
    } catch (e) {
      debugPrint('SOMX_UPDATE: Erro ao iniciar Stream: $e');
      yield null;
    }
  }

  /// Canal de atualização salvo nas preferências do aparelho.
  static Future<String> currentChannel() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_updateChannelKey) == 'preview'
          ? 'preview'
          : 'stable';
    } catch (e) {
      debugPrint('SOMX_UPDATE: Falha ao ler canal salvo: $e');
      return 'stable';
    }
  }

  /// Escolhe a configuração do canal pedido, com fallback para `stable`.
  static AppVersionConfig? selectVersionConfig(
    List<Map<String, dynamic>> rows, {
    required String channel,
  }) {
    if (rows.isEmpty) return null;

    final configs = rows.map(AppVersionConfig.fromMap).toList();

    for (final config in configs) {
      if (config.channel == channel) return config;
    }
    for (final config in configs) {
      if (config.channel == 'stable') return config;
    }
    return configs.first;
  }

  /// Retorna verdadeiro apenas para um SHA-256 hexadecimal de 64 caracteres.
  static bool isValidSha256(String? value) {
    final normalized = value?.trim() ?? '';
    return _sha256Pattern.hasMatch(normalized);
  }

  /// Normaliza o checksum para o formato comparado pelo verificador do OTA
  /// (hexadecimal minúsculo). Retorna `null` quando o valor é inválido.
  static String? normalizeSha256(String? value) {
    final normalized = value?.trim() ?? '';
    if (!_sha256Pattern.hasMatch(normalized)) return null;
    return normalized.toLowerCase();
  }

  /// Aceita somente URLs HTTPS de hosts confiáveis para baixar o APK.
  static Uri? parseTrustedUpdateUri(String? rawUrl) {
    final value = rawUrl?.trim() ?? '';
    if (value.isEmpty) return null;

    final uri = Uri.tryParse(value);
    if (uri == null) return null;
    if (uri.scheme.toLowerCase() != 'https') return null;
    if (!_trustedUpdateHosts.contains(uri.host.toLowerCase())) return null;

    return uri;
  }

  /// Monta o link direto de download, normalizando Dropbox e evitando cache.
  static String buildDownloadUrl(String rawUrl, {int? cacheBuster}) {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return trimmed;

    final params = Map<String, String>.from(uri.queryParameters);
    final host = uri.host.toLowerCase();

    if (_trustedUpdateHosts.contains(host) &&
        host != 'dl.dropboxusercontent.com') {
      params['dl'] = '1';
    }
    if (cacheBuster != null) {
      params['t'] = '$cacheBuster';
    }

    return uri.replace(queryParameters: params).toString();
  }

  /// Uma configuração só é considerada segura com URL confiável e checksum.
  static bool isSecureUpdateConfig(AppVersionConfig? config) {
    if (config == null) return false;
    if (parseTrustedUpdateUri(config.updateUrl) == null) return false;
    return isValidSha256(config.apkSha256);
  }

  /// Pega a versão atual instalada do app
  static Future<String> getCurrentVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return '${packageInfo.version}+${packageInfo.buildNumber}';
  }

  /// Compara duas versões 'x.y.z+build'. Retorna verdadeiro se remote > local.
  static bool hasUpdate(String remoteStr, String localStr) {
    try {
      // Limpeza profunda de strings
      final remoteClean = remoteStr.trim();
      final localClean = localStr.trim();

      debugPrint(
          'SOMX_UPDATE: [DEBUG_STRINGS] Remota: "$remoteClean" | Local: "$localClean"');

      if (remoteClean == localClean) {
        debugPrint('SOMX_UPDATE: Versões são idênticas. Sem atualização.');
        return false;
      }

      // Extração de Base e Build
      final remoteParts = remoteClean.split('+');
      final localParts = localClean.split('+');

      final remoteBase = remoteParts[0].replaceAll(RegExp(r'[^0-9.]'), '');
      final localBase = localParts[0].replaceAll(RegExp(r'[^0-9.]'), '');

      final rSegments = remoteBase.split('.');
      final lSegments = localBase.split('.');

      // Compara X.Y.Z (Major.Minor.Patch)
      final maxLength = rSegments.length > lSegments.length
          ? rSegments.length
          : lSegments.length;
      for (int i = 0; i < maxLength; i++) {
        final r = i < rSegments.length ? int.tryParse(rSegments[i]) ?? 0 : 0;
        final l = i < lSegments.length ? int.tryParse(lSegments[i]) ?? 0 : 0;

        if (r > l) {
          debugPrint('SOMX_UPDATE: Update detectado na base X.Y.Z ($r > $l)');
          return true;
        }
        if (r < l) {
          debugPrint(
              'SOMX_UPDATE: Versão local é superior na base X.Y.Z ($l > $r)');
          return false;
        }
      }

      // Se a base X.Y.Z for idêntica, comparamos o Build Number (+X)
      // Se a remota tiver build e a local não, assume remota > local
      if (remoteParts.length > 1 && localParts.length == 1) {
        debugPrint(
            'SOMX_UPDATE: Remota tem build number e local não. Update sugerido.');
        return true;
      }

      // Se ambas tiverem build number, compara logicamente
      if (remoteParts.length > 1 && localParts.length > 1) {
        final rBuild =
            int.tryParse(remoteParts[1].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        final lBuild =
            int.tryParse(localParts[1].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

        if (rBuild > lBuild) {
          debugPrint(
              'SOMX_UPDATE: Update detectado no Build Number ($rBuild > $lBuild)');
          return true;
        }
      }

      debugPrint('SOMX_UPDATE: Sem atualização necessária.');
      return false;
    } catch (e) {
      debugPrint('SOMX_UPDATE: [ERRO FATAL] Falha ao comparar: $e');
      return false;
    }
  }
}
