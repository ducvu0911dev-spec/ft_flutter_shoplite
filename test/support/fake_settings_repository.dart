import 'package:shoplite/features/settings/domain/entities/app_theme_mode.dart';
import 'package:shoplite/features/settings/domain/repositories/settings_repository.dart';

final class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository({this.mode = AppThemeMode.system});

  AppThemeMode mode;
  Future<void> Function(AppThemeMode mode)? onSave;

  @override
  AppThemeMode loadThemeMode() => mode;

  @override
  Future<void> saveThemeMode(AppThemeMode mode) async {
    await onSave?.call(mode);
    this.mode = mode;
  }
}
