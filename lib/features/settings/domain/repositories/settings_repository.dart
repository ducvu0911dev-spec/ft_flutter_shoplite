import '../entities/app_theme_mode.dart';

abstract interface class SettingsRepository {
  AppThemeMode loadThemeMode();

  Future<void> saveThemeMode(AppThemeMode mode);
}
