class ApiKeys {
  ApiKeys._();

  static const String supabaseUrl = 'https://fzlmnfutiptzssvcfbda.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_IuAJeFmMdthsBcvTM49IwA_dGyu4GE4';
  static const String downloadProxyBaseUrl =
      String.fromEnvironment('SOMAX_DOWNLOAD_PROXY_URL', defaultValue: '');
  static const String audiusApiKey =
      String.fromEnvironment('AUDIUS_API_KEY', defaultValue: '');
  static const String jamendoClientId =
      String.fromEnvironment('JAMENDO_CLIENT_ID', defaultValue: '');
}
