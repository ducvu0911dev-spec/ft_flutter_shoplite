import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_theme_mode.dart';
import '../../domain/repositories/settings_repository.dart';

final class SettingsStorage implements SettingsRepository {
  const SettingsStorage(this._preferences);

  static const themeModeKey = 'theme_mode';
  final SharedPreferences _preferences;

  @override
  AppThemeMode loadThemeMode() {
    final storedMode =
        _preferences.get(themeModeKey) ?? AppThemeMode.system.name;
    return switch (storedMode) {
      'light' => AppThemeMode.light,
      'dark' => AppThemeMode.dark,
      _ => AppThemeMode.system,
    };
  }

  @override
  Future<void> saveThemeMode(AppThemeMode mode) async {
    if (!await _preferences.setString(themeModeKey, mode.name)) {
      throw StateError('Could not save the theme preference.');
    }
  }
}
