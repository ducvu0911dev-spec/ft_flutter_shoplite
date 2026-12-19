import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/theme/app_theme.dart';
import 'package:shoplite/core/widgets/app_button.dart';
import 'package:shoplite/features/auth/domain/entities/auth_user.dart';
import 'package:shoplite/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:shoplite/features/auth/presentation/bloc/auth_event.dart';
import 'package:shoplite/features/auth/presentation/bloc/auth_state.dart';
import 'package:shoplite/features/auth/presentation/pages/login_page.dart';

import '../../../../support/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;
  late AuthBloc bloc;

  Future<void> show(
    WidgetTester tester, {
    ThemeData? theme,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      BlocProvider(
        create: (_) {
          bloc = AuthBloc(repository: repository)..add(const AuthStarted());
          return bloc;
        },
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const LoginPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester) async {
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'test@example.invalid',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'test-password');
  }

  setUp(() {
    repository = FakeAuthRepository();
  });

  testWidgets('empty fields show required errors and make no request', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(find.text('Enter your email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(repository.loginCalls, 0);
  });

  testWidgets('whitespace-only email is invalid even with a password', (
    tester,
  ) async {
    await show(tester);
    await tester.enterText(find.byType(TextFormField).at(0), '   ');
    await tester.enterText(find.byType(TextFormField).at(1), 'test-password');
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(find.text('Enter your email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsNothing);
    expect(repository.loginCalls, 0);
  });

  testWidgets('empty password prevents a request with a valid email', (
    tester,
  ) async {
    await show(tester);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'test@example.invalid',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(find.text('Enter your email.'), findsNothing);
    expect(repository.loginCalls, 0);
  });

  testWidgets('invalid email formats show a field error without a request', (
    tester,
  ) async {
    await show(tester);
    await tester.enterText(find.byType(TextFormField).at(1), 'test-password');
    for (final email in [
      'test-user',
      '@example.com',
      'test@',
      'test@example com',
      'two@@example.com',
    ]) {
      await tester.enterText(find.byType(TextFormField).at(0), email);
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(repository.loginCalls, 0);
    }
  });

  testWidgets('email longer than 254 characters is rejected locally', (
    tester,
  ) async {
    await show(tester);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      '${'a' * 243}@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'test-password');
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(find.text('Email must be at most 254 characters.'), findsOneWidget);
    expect(repository.loginCalls, 0);
  });

  testWidgets(
    'overlong password is rejected without trimming or truncating it',
    (tester) async {
      await show(tester);
      final password = 'p' * 129;
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'test@example.invalid',
      );
      await tester.enterText(find.byType(TextFormField).at(1), password);
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      expect(
        find.text('Password must be at most 128 characters.'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
        password,
      );
      expect(repository.loginCalls, 0);
    },
  );

  testWidgets(
    'maximum allowed email/password lengths are submitted unchanged',
    (tester) async {
      await show(tester);
      final email = '${'a' * 64}@${'b' * 63}.${'c' * 63}.${'d' * 61}';
      final password = 'p' * 128;
      expect(email.length, 254);
      repository.onLogin = (submittedEmail, submittedPassword) async {
        expect(submittedEmail, email);
        expect(submittedPassword, password);
        return authTestUser;
      };
      await tester.enterText(find.byType(TextFormField).at(0), email);
      await tester.enterText(find.byType(TextFormField).at(1), password);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(repository.loginCalls, 1);
      expect(bloc.state.status, AuthStatus.authenticated);
    },
  );

  testWidgets('login identifier is labeled Email with an email keyboard', (
    tester,
  ) async {
    await show(tester);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Username'), findsNothing);
    final email = tester.widget<TextField>(find.byType(TextField).at(0));
    expect(email.keyboardType, TextInputType.emailAddress);
    expect(email.autocorrect, false);
    expect(email.enableSuggestions, false);
  });

  testWidgets('password starts hidden and visibility can be toggled', (
    tester,
  ) async {
    await show(tester);
    TextField password() =>
        tester.widget<TextField>(find.byType(TextField).at(1));
    expect(password().obscureText, true);
    expect(password().enableSuggestions, false);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(password().obscureText, false);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(password().obscureText, true);
    expect(repository.loginCalls, 0);
  });

  testWidgets(
    'double submit sends one request and shows a disabled loading button',
    (tester) async {
      final pending = Completer<AuthUser>();
      repository.onLogin = (_, _) => pending.future;
      await show(tester);
      await fill(tester);
      await tester.tap(find.text('Sign in'));
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      expect(repository.loginCalls, 1);
      expect(tester.widget<AppButton>(find.byType(AppButton)).isLoading, true);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      for (final field in tester.widgetList<TextField>(
        find.byType(TextField),
      )) {
        expect(field.enabled, false);
      }
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      expect(repository.loginCalls, 1);
      pending.completeError(const NetworkFailure());
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
        'test@example.invalid',
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
        'test-password',
      );
    },
  );

  for (final failure in <AppFailure>[
    const InvalidCredentialsFailure(),
    const NetworkFailure(),
    const TimeoutFailure(),
    const ServerFailure(503),
  ]) {
    testWidgets(
      '${failure.runtimeType} shows a SnackBar and allows editing/retry',
      (tester) async {
        repository.onLogin = (_, _) async => throw failure;
        await show(tester);
        await fill(tester);
        await tester.tap(find.text('Sign in'));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.text(failure.message), findsOneWidget);
        expect(
          find.widgetWithText(SnackBarAction, 'Retry'),
          failure.isRecoverable ? findsOneWidget : findsNothing,
        );
        expect(
          tester.widget<TextField>(find.byType(TextField).at(1)).enabled,
          true,
        );
        // A local UI rebuild must not show a second error or perform a request.
        await tester.tap(find.byTooltip('Show password'));
        await tester.pump();
        expect(find.byType(SnackBar), findsOneWidget);
        expect(repository.loginCalls, 1);
        repository.onLogin = (email, password) async {
          expect(email, 'changed@example.invalid');
          expect(password, ' Changed Password ');
          return authTestUser;
        };
        await tester.enterText(
          find.byType(TextFormField).at(0),
          ' changed@example.invalid ',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          ' Changed Password ',
        );
        await tester.tap(
          find.text(failure.isRecoverable ? 'Retry' : 'Sign in'),
        );
        await tester.pumpAndSettle();
        expect(bloc.state.status, AuthStatus.authenticated);
        expect(repository.loginCalls, 2);
        expect(find.text(failure.message), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('the same failure can be shown again on a new attempt', (
    tester,
  ) async {
    repository.onLogin = (_, _) async =>
        throw const InvalidCredentialsFailure();
    await show(tester);
    await fill(tester);
    for (var attempt = 0; attempt < 2; attempt++) {
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.text(const InvalidCredentialsFailure().message),
        findsOneWidget,
      );
    }
    expect(repository.loginCalls, 2);
  });

  testWidgets('keyboard next focuses password and done submits', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(find.byType(TextFormField).at(0));
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'test@example.invalid',
    );
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    final password = tester.widget<TextField>(find.byType(TextField).at(1));
    expect(password.focusNode!.hasFocus, true);
    await tester.enterText(find.byType(TextFormField).at(1), 'test-password');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(repository.loginCalls, 1);
    expect(bloc.state.status, AuthStatus.authenticated);
  });

  testWidgets(
    'controllers and focus nodes are disposed when the page is removed',
    (tester) async {
      await show(tester);
      final fields = tester
          .widgetList<TextField>(find.byType(TextField))
          .toList();
      final controllers = fields.map((field) => field.controller!).toList();
      final focusNodes = fields.map((field) => field.focusNode!).toList();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      for (final controller in controllers) {
        expect(() => controller.addListener(() {}), throwsFlutterError);
      }
      for (final focus in focusNodes) {
        expect(() => focus.addListener(() {}), throwsFlutterError);
      }
      expect(tester.takeException(), isNull);
    },
  );

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets(
      'narrow ${theme.brightness.name} form supports enlarged text without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await show(tester, theme: theme, textScale: 2);
        await tester.scrollUntilVisible(
          find.text('Sign in'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Sign in'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
