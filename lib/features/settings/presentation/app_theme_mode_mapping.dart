import 'package:flutter/material.dart';

import '../domain/entities/app_theme_mode.dart';

extension AppThemeModeMapping on AppThemeMode {
  ThemeMode get flutterThemeMode => switch (this) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
  };
}
