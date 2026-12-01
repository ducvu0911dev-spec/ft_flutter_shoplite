import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_dependencies.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/domain/repositories/auth_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = AppDependencies.create();
  runApp(ShopLiteApp(authRepository: dependencies.authRepository));
}

class ShopLiteApp extends StatefulWidget {
  const ShopLiteApp({super.key, this.authRepository});

  // Available to future auth presentation; no login or storage calls in widgets.
  final AuthRepository? authRepository;

  @override
  State<ShopLiteApp> createState() => _ShopLiteAppState();
}

class _ShopLiteAppState extends State<ShopLiteApp> {
  // Keep navigation state through theme changes and widget rebuilds.
  late final GoRouter _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'ShopLite',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: _router,
    );
  }
}
