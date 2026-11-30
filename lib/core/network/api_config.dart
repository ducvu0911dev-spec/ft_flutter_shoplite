/// Shared API settings. Feature data sources should use DioClient.
abstract final class ApiConfig {
  static const baseUrl = 'https://dummyjson.com';
  static const connectTimeout = Duration(seconds: 10);
  static const sendTimeout = Duration(seconds: 10);
  static const receiveTimeout = Duration(seconds: 10);
}
