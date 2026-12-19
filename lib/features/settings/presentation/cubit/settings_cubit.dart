import 'package:bloc/bloc.dart';

import '../../../../core/error/app_error_reporter.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/entities/app_theme_mode.dart';
import '../../domain/repositories/settings_repository.dart';

typedef SettingsState = ({AppThemeMode mode, AppFailure? failure});

final class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({
    required SettingsRepository repository,
    required AppThemeMode initialMode,
  }) : _repository = repository,
       _savedMode = initialMode,
       super((mode: initialMode, failure: null));

  final SettingsRepository _repository;
  AppThemeMode _savedMode;
  Future<void> _pendingSave = Future.value();
  int _latestSelection = 0;

  Future<void> setThemeMode(AppThemeMode mode) {
    if (state.mode == mode) return _pendingSave;

    final selection = ++_latestSelection;
    emit((mode: mode, failure: null));
    _pendingSave = _pendingSave.then((_) async {
      try {
        await _repository.saveThemeMode(mode);
        _savedMode = mode;
      } catch (error, stackTrace) {
        final failure = reportUnexpectedFailure(error, stackTrace);
        if (!isClosed && selection == _latestSelection) {
          emit((mode: _savedMode, failure: failure));
        }
      }
    });
    return _pendingSave;
  }
}
