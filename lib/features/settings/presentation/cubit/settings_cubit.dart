import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/app_theme_mode.dart';
import '../../domain/repositories/settings_repository.dart';

final class SettingsCubit extends Cubit<AppThemeMode> {
  SettingsCubit({
    required SettingsRepository repository,
    required AppThemeMode initialMode,
  }) : _repository = repository,
       _savedMode = initialMode,
       super(initialMode);

  final SettingsRepository _repository;
  AppThemeMode _savedMode;
  Future<void> _pendingSave = Future.value();
  int _latestSelection = 0;

  Future<void> setThemeMode(AppThemeMode mode) {
    if (state == mode) return _pendingSave;

    final selection = ++_latestSelection;
    emit(mode);
    _pendingSave = _pendingSave.then((_) async {
      try {
        await _repository.saveThemeMode(mode);
        _savedMode = mode;
      } catch (error) {
        if (!isClosed && selection == _latestSelection) emit(_savedMode);
        if (kDebugMode) {
          debugPrint('Theme preference save failed (${error.runtimeType}).');
        }
      }
    });
    return _pendingSave;
  }
}
