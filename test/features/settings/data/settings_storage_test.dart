import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shoplite/features/settings/data/datasources/settings_storage.dart';
import 'package:shoplite/features/settings/domain/entities/app_theme_mode.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (stored, mode) in <(Object?, AppThemeMode)>[
    (null, AppThemeMode.system),
    ('system', AppThemeMode.system),
    ('light', AppThemeMode.light),
    ('dark', AppThemeMode.dark),
    ('invalid', AppThemeMode.system),
    (1, AppThemeMode.system),
  ]) {
    test('maps stored value $stored to ${mode.name}', () async {
      SharedPreferences.setMockInitialValues({
        if (stored != null) SettingsStorage.themeModeKey: stored,
      });
      final storage = SettingsStorage(await SharedPreferences.getInstance());
      expect(storage.loadThemeMode(), mode);
    });
  }

  test('all theme choices persist as strings', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final writer = SettingsStorage(preferences);
    for (final mode in AppThemeMode.values) {
      await writer.saveThemeMode(mode);
      await preferences.reload();
      expect(preferences.getString(SettingsStorage.themeModeKey), mode.name);
      expect(SettingsStorage(preferences).loadThemeMode(), mode);
    }
  });
}
