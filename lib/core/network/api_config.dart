/// Shared API settings. Use relative endpoint paths without a leading slash.
abstract final class ApiConfig {
  static const _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1/',
  );

  // A trailing slash preserves the API prefix for relative endpoint paths.
  static String get baseUrl => _configuredBaseUrl.endsWith('/')
      ? _configuredBaseUrl
      : '$_configuredBaseUrl/';

  static const connectTimeout = Duration(seconds: 10);
  static const sendTimeout = Duration(seconds: 10);
  static const receiveTimeout = Duration(seconds: 10);
}
