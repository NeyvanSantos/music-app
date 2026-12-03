# Release OTA Checklist

> Regra obrigatoria: nunca usar Surge ou URLs `surge.sh`. O APK deve ser
> enviado ao responsavel, publicado no Dropbox e somente entao registrado no
> Supabase com link direto HTTPS e SHA-256 validado.

## Antes do build

- Confirmar que `pubspec.yaml` esta com a versao correta
- Confirmar que `firestore.rules` e o RLS do Supabase ja estao publicados
- Garantir que o link final do APK sera HTTPS e com `dl=1`

## Durante o release

- Gerar o APK release
- Gerar o `SHA-256` do APK
- Conferir se o SQL contem `latest_version`, `update_url` e `apk_sha256`

## Publicacao

- Subir o APK manualmente para o Dropbox
- Validar que o link abre o download direto do APK
- Rodar `python scripts/prepare_release.py --skip-build --update-url "LINK_DO_DROPBOX"`
- Executar o `UPDATE app_version_config` no Supabase com o hash publicado

## Verificacao manual em aparelho real

- Instalar a versao anterior do app
- Abrir o app e confirmar que o aviso de update aparece
- Executar o download OTA e confirmar que a instalacao inicia
- Abrir a nova versao e confirmar que o aviso nao entra em loop
- Validar login, busca, player e biblioteca

## Depois do release

- Arquivar o hash usado no release
- Guardar o SQL final aplicado
- Registrar qualquer falha antes do proximo release
