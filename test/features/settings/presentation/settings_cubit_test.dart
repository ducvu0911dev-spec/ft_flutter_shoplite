import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/settings/domain/entities/app_theme_mode.dart';
import 'package:shoplite/features/settings/presentation/cubit/settings_cubit.dart';

import '../../../support/fake_settings_repository.dart';

void main() {
  test('rapid theme selections emit immediately and save in order', () async {
    final firstSave = Completer<void>();
    final firstStarted = Completer<void>();
    final saves = <AppThemeMode>[];
    final repository = FakeSettingsRepository()
      ..onSave = (mode) async {
        saves.add(mode);
        if (mode == AppThemeMode.dark) {
          firstStarted.complete();
          await firstSave.future;
        }
      };
    final cubit = SettingsCubit(
      repository: repository,
      initialMode: repository.loadThemeMode(),
    );
    addTearDown(cubit.close);

    final dark = cubit.setThemeMode(AppThemeMode.dark);
    expect(cubit.state.mode, AppThemeMode.dark);
    await firstStarted.future;
    final light = cubit.setThemeMode(AppThemeMode.light);
    expect(cubit.state.mode, AppThemeMode.light);
    expect(saves, [AppThemeMode.dark]);

    firstSave.complete();
    await Future.wait([dark, light]);
    expect(saves, [AppThemeMode.dark, AppThemeMode.light]);
    expect(repository.loadThemeMode(), AppThemeMode.light);
  });

  test('a failed save rolls back only when its selection is current', () async {
    final newerSave = Completer<void>();
    final newerStarted = Completer<void>();
    final repository = FakeSettingsRepository()
      ..onSave = (mode) async {
        if (mode == AppThemeMode.dark) throw StateError('Save failed');
        newerStarted.complete();
        await newerSave.future;
      };
    final cubit = SettingsCubit(
      repository: repository,
      initialMode: AppThemeMode.system,
    );
    addTearDown(cubit.close);

    final dark = cubit.setThemeMode(AppThemeMode.dark);
    final light = cubit.setThemeMode(AppThemeMode.light);
    await dark;
    await newerStarted.future;
    expect(cubit.state.mode, AppThemeMode.light);
    expect(cubit.state.failure, isNull);

    newerSave.completeError(StateError('Save failed'));
    await light;
    expect(cubit.state, (
      mode: AppThemeMode.system,
      failure: const UnknownFailure(),
    ));
    expect(repository.loadThemeMode(), AppThemeMode.system);
  });
}
