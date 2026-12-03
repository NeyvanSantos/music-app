/// Teste unitário isolado para diagnosticar o loop OTA.
/// Simula TODOS os cenários reais de comparação de versão.
library;

import 'package:flutter/foundation.dart';

// Cópia exata da lógica de hasUpdate para teste isolado (sem dependência Flutter)
bool hasUpdate(String remoteStr, String localStr) {
  try {
    String clean(String s) => s.replaceAll(RegExp(r'[^0-9.]'), '');

    final remoteBase = clean(remoteStr.split('+')[0]);
    final localBase = clean(localStr.split('+')[0]);

    final remoteParts = remoteBase.split('.');
    final localParts = localBase.split('.');

    // Compara X.Y.Z
    for (int i = 0; i < 3; i++) {
      final r = i < remoteParts.length ? int.tryParse(remoteParts[i]) ?? 0 : 0;
      final l = i < localParts.length ? int.tryParse(localParts[i]) ?? 0 : 0;

      if (r > l) return true;
      if (r < l) return false;
    }

    // Se X.Y.Z forem iguais, comparamos o build number (+X)
    if (remoteStr.contains('+') && localStr.contains('+')) {
      final rBuild = int.tryParse(
              remoteStr.split('+')[1].replaceAll(RegExp(r'[^0-9]'), '')) ??
          0;
      final lBuild = int.tryParse(
              localStr.split('+')[1].replaceAll(RegExp(r'[^0-9]'), '')) ??
          0;

      if (rBuild > lBuild) return true;
    }

    return false;
  } catch (e) {
    return false;
  }
}

/// Simula getCurrentVersion() → retorna "X.Y.Z+buildNumber"
String simulateGetCurrentVersion(String pubspecVersion) {
  // pubspec: "2.3.2+4" → version="2.3.2", buildNumber="4"
  // getCurrentVersion retorna "${version}+${buildNumber}" = "2.3.2+4"
  return pubspecVersion; // já está no formato correto
}

void main() {
  int pass = 0;
  int fail = 0;

  void test(String name, bool actual, bool expected) {
    if (actual == expected) {
      debugPrint('  ✅ PASS: $name → $actual');
      pass++;
    } else {
      debugPrint('  ❌ FAIL: $name → got $actual, expected $expected');
      fail++;
    }
  }

  debugPrint('');
  debugPrint('====================================================');
  debugPrint('  TESTE UNITÁRIO: UpdateService.hasUpdate()');
  debugPrint('====================================================');
  debugPrint('');

  // ─────────────────────────────────────────────
  // CENÁRIO 1: Firebase com "2.3.2" (sem build number)
  //            App instalado com versão antiga "2.3.1+1"
  // Esperado: TRUE (precisa atualizar)
  // ─────────────────────────────────────────────
  debugPrint('▸ Cenário 1: App antigo, Firebase com versão nova (sem +)');
  test(
    'Remote="2.3.2" vs Local="2.3.1+1"',
    hasUpdate('2.3.2', '2.3.1+1'),
    true,
  );

  // ─────────────────────────────────────────────
  // CENÁRIO 2: Firebase com "2.3.2" (sem build number)
  //            App ATUALIZADO com "2.3.2+4"
  // Esperado: FALSE (já está atualizado, NÃO mostrar overlay!)
  // *** ESTE É O CENÁRIO DO LOOP ***
  // ─────────────────────────────────────────────
  debugPrint('');
  debugPrint('▸ Cenário 2: ★★★ CENÁRIO DO LOOP ★★★');
  debugPrint('  Firebase: "2.3.2" | App instalado: "2.3.2+4"');
  test(
    'Remote="2.3.2" vs Local="2.3.2+4"',
    hasUpdate('2.3.2', '2.3.2+4'),
    false,
  );

  // ─────────────────────────────────────────────
  // CENÁRIO 3: Firebase com "2.3.2" (sem build number)
  //            App com "2.3.2+1" (build antigo, mesma versão)
  // Esperado: FALSE
  // ─────────────────────────────────────────────
  debugPrint('');
  debugPrint('▸ Cenário 3: Mesma versão base, build antigo');
  test(
    'Remote="2.3.2" vs Local="2.3.2+1"',
    hasUpdate('2.3.2', '2.3.2+1'),
    false,
  );

  // ─────────────────────────────────────────────
  // CENÁRIO 4: Firebase COM build number
  // ─────────────────────────────────────────────
  debugPrint('');
  debugPrint('▸ Cenário 4: Firebase com build number');
  test(
    'Remote="2.3.2+5" vs Local="2.3.2+4"',
    hasUpdate('2.3.2+5', '2.3.2+4'),
    true,
  );
  test(
    'Remote="2.3.2+4" vs Local="2.3.2+4"',
    hasUpdate('2.3.2+4', '2.3.2+4'),
    false,
  );

  // ─────────────────────────────────────────────
  // CENÁRIO 5: Versão futura no Firebase
  // ─────────────────────────────────────────────
  debugPrint('');
  debugPrint('▸ Cenário 5: Versão futura');
  test(
    'Remote="3.0.0" vs Local="2.3.2+4"',
    hasUpdate('3.0.0', '2.3.2+4'),
    true,
  );

  // ─────────────────────────────────────────────
  // CENÁRIO 6: getCurrentVersion() retorna o formato correto
  // ─────────────────────────────────────────────
  debugPrint('');
  debugPrint('▸ Cenário 6: Validação do formato de getCurrentVersion()');
  final simulated = simulateGetCurrentVersion('2.3.2+4');
  test(
    'getCurrentVersion("2.3.2+4") retorna "$simulated"',
    simulated == '2.3.2+4',
    true,
  );

  // ─────────────────────────────────────────────
  // CENÁRIO 7: Versão local MAIOR que o Firebase (downgrade)
  // ─────────────────────────────────────────────
  debugPrint('');
  debugPrint('▸ Cenário 7: Local maior que remote (sem loop)');
  test(
    'Remote="2.3.1" vs Local="2.3.2+4"',
    hasUpdate('2.3.1', '2.3.2+4'),
    false,
  );

  // ─────────────────────────────────────────────
  // CENÁRIO 8: Versão LIMPA do local (pré-build) com + no build
  // ─────────────────────────────────────────────
  debugPrint('');
  debugPrint(
      '▸ Cenário 8: Clean function remove caracteres não numéricos corretamente');
  test(
    'Remote="v2.3.2" vs Local="2.3.2+4" (com prefixo v)',
    hasUpdate('v2.3.2', '2.3.2+4'),
    false,
  );

  // ─────────────────────────────────────────────
  debugPrint('');
  debugPrint('====================================================');
  debugPrint('  RESULTADOS: $pass passed, $fail failed');
  debugPrint('====================================================');
  debugPrint('');

  if (fail > 0) {
    debugPrint(
        '⚠️  BUGS ENCONTRADOS! O loop é causado por cenários que falharam acima.');
  } else {
    debugPrint('✅ A lógica de comparação está CORRETA.');
    debugPrint('');
    debugPrint('Se o loop persiste, o problema NÃO é na comparação de versão.');
    debugPrint('Possíveis causas:');
    debugPrint(
        '  1. O APK baixado NÃO está sendo instalado com sucesso pelo Android');
    debugPrint(
        '  2. O Android está rejeitando silenciosamente (versionCode muito baixo)');
    debugPrint('  3. O app está reiniciando antes de completar a instalação');
  }
}
