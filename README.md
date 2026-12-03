# Somax

## Configuração das APIs de música

O YouTube continua sendo a fonte existente. A busca também consulta Audius e,
quando configurado, Jamendo. Para executar localmente, passe as credenciais
públicas necessárias como `--dart-define`:

```powershell
flutter run `
  --dart-define=AUDIUS_API_KEY=seu_read_only_api_key `
  --dart-define=JAMENDO_CLIENT_ID=seu_client_id
```

O Audius aceita buscas de leitura sem chave, com limites menores; a chave
read-only é opcional. O Jamendo exige um `client_id`. Esses valores são
compilados no aplicativo e não devem ser usados para armazenar segredos.

Faixas Audius e Jamendo são transmitidas, não baixadas pelo Somax. Os resultados
Jamendo exibem o artista, a origem e um link direto para a faixa. Confira os
termos atuais do Jamendo e obtenha autorização apropriada antes de distribuir
ou monetizar comercialmente o aplicativo.
