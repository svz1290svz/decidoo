/// Central configuration for all Decidoo mobile API clients.
/// Override with --dart-define=API_BASE_URL=... for local or staging builds.
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://decidoo-api.onrender.com',
  );
}
