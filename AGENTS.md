# Regras do projeto Somax

## Publicacao de releases

- Nunca usar Surge para publicar APKs ou metadados.
- O proprietario envia o APK manualmente ao Dropbox e fornece o link compartilhado.
- Converter o link do Dropbox para download direto com `dl=1`.
- Validar o SHA-256 do APK antes de atualizar `app_version_config` no Supabase.
- Nao versionar APKs, chaves secretas, tokens de servico ou senhas.
