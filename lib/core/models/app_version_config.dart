import 'package:equatable/equatable.dart';

/// Modelo de configuração de versão do Firebase.
class AppVersionConfig extends Equatable {
  final String channel;
  final String latestVersion;
  final String updateUrl;
  final String? apkSha256;
  final bool isMandatory;
  final List<String> whatsNew;

  const AppVersionConfig({
    required this.channel,
    required this.latestVersion,
    required this.updateUrl,
    this.apkSha256,
    required this.isMandatory,
    required this.whatsNew,
  });

  factory AppVersionConfig.fromMap(Map<String, dynamic> map) {
    String text(Object? value, String fallback) =>
        value is String ? value.trim() : fallback;
    final rawChannel = text(map['channel'], 'stable');

    return AppVersionConfig(
      channel: rawChannel.isEmpty ? 'stable' : rawChannel.toLowerCase(),
      latestVersion: text(map['latest_version'], '1.0.0'),
      updateUrl: text(map['update_url'], ''),
      apkSha256:
          map['apk_sha256'] is String ? map['apk_sha256'] as String : null,
      isMandatory:
          map['is_mandatory'] is bool ? map['is_mandatory'] as bool : true,
      whatsNew: map['whats_new'] is List
          ? (map['whats_new'] as List).whereType<String>().toList()
          : const [],
    );
  }

  @override
  List<Object?> get props => [
        channel,
        latestVersion,
        updateUrl,
        apkSha256,
        isMandatory,
        whatsNew,
      ];
}
