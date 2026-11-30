import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/theme/app_theme.dart';
import 'package:shoplite/core/widgets/app_button.dart';
import 'package:shoplite/core/widgets/empty_view.dart';
import 'package:shoplite/core/widgets/error_view.dart';
import 'package:shoplite/core/widgets/loading_view.dart';
import 'package:shoplite/core/widgets/widget_showcase_page.dart';

void main() {
  Future<void> show(WidgetTester tester, Widget child, ThemeData theme) =>
      tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(body: child),
        ),
      );

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    group('${theme.brightness.name} theme', () {
      testWidgets('button supports enabled, disabled, and loading states', (
        tester,
      ) async {
        var taps = 0;
        for (final state in ['enabled', 'disabled', 'loading']) {
          await show(
            tester,
            AppButton(
              label: 'Continue',
              onPressed: state == 'disabled' ? null : () => taps++,
              isLoading: state == 'loading',
            ),
            theme,
          );
          final button = tester.widget<FilledButton>(find.byType(FilledButton));
          expect(button.onPressed != null, state == 'enabled');
          expect(
            find.byType(CircularProgressIndicator),
            state == 'loading' ? findsOneWidget : findsNothing,
          );
          await tester.tap(find.text('Continue'));
          await tester.pump();
        }
        expect(taps, 1);
      });

      testWidgets('loading view centers its indicator and optional message', (
        tester,
      ) async {
        await show(tester, const LoadingView(), theme);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.byType(Text), findsNothing);
        expect(
          tester.getCenter(find.byType(CircularProgressIndicator)),
          tester.getCenter(find.byType(Scaffold)),
        );
        await show(tester, const LoadingView(message: 'Please wait'), theme);
        expect(find.text('Please wait'), findsOneWidget);
        expect(
          tester.widget<Text>(find.text('Please wait')).style,
          Theme.of(
            tester.element(find.text('Please wait')),
          ).textTheme.bodyLarge,
        );
      });

      testWidgets('error retry appears only with a callback and invokes it', (
        tester,
      ) async {
        await show(tester, const ErrorView(message: 'Failed'), theme);
        expect(find.text('Failed'), findsOneWidget);
        expect(find.byType(AppButton), findsNothing);
        var retries = 0;
        await show(
          tester,
          ErrorView(message: 'Failed', onRetry: () => retries++),
          theme,
        );
        await tester.tap(find.text('Try again'));
        expect(retries, 1);
        expect(
          tester.widget<Icon>(find.byIcon(Icons.error_outline)).color,
          theme.colorScheme.error,
        );
      });

      testWidgets(
        'failure retry respects recoverability for all failure types',
        (tester) async {
          var retries = 0;
          const failures = [
            NetworkFailure(),
            TimeoutFailure(),
            ServerFailure(503),
            ServerFailure(404),
            ParseFailure(),
            UnknownFailure(),
          ];
          for (final failure in failures) {
            await show(
              tester,
              ErrorView.fromFailure(failure, onRetry: () => retries++),
              theme,
            );
            expect(find.text(failure.message), findsOneWidget);
            expect(
              find.text('Try again'),
              failure.isRecoverable ? findsOneWidget : findsNothing,
            );
            if (failure.isRecoverable) await tester.tap(find.text('Try again'));
          }
          expect(retries, 3);
          await show(
            tester,
            const ErrorView.fromFailure(TimeoutFailure()),
            theme,
          );
          expect(find.byType(AppButton), findsNothing);
        },
      );

      testWidgets(
        'empty view renders icon/message and optional working action',
        (tester) async {
          await show(
            tester,
            const EmptyView(
              icon: Icons.inbox_outlined,
              message: 'Nothing here',
            ),
            theme,
          );
          expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
          expect(find.text('Nothing here'), findsOneWidget);
          expect(find.byType(AppButton), findsNothing);
          var taps = 0;
          await show(
            tester,
            EmptyView(
              icon: Icons.inbox_outlined,
              message: 'Nothing here',
              action: AppButton(label: 'Browse', onPressed: () => taps++),
            ),
            theme,
          );
          await tester.tap(find.text('Browse'));
          expect(taps, 1);
        },
      );

      for (final width in [320.0, 1200.0]) {
        testWidgets(
          'showcase renders all states without overflow at width $width',
          (tester) async {
            tester.view.physicalSize = Size(width, 900);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            await tester.pumpWidget(
              MaterialApp(theme: theme, home: const WidgetShowcasePage()),
            );
            expect(
              find.byType(AppButton, skipOffstage: false),
              findsNWidgets(8),
            );
            expect(
              find.byType(LoadingView, skipOffstage: false),
              findsNWidgets(2),
            );
            expect(
              find.byType(ErrorView, skipOffstage: false),
              findsNWidgets(9),
            );
            expect(
              find.byType(EmptyView, skipOffstage: false),
              findsNWidgets(2),
            );
            expect(tester.takeException(), isNull);
            await tester.scrollUntilVisible(
              find.text('Browse items'),
              500,
              scrollable: find.byType(Scrollable),
            );
            await tester.tap(find.text('Browse items'));
            await tester.pump();
            expect(find.text('Demo action completed.'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  }
}
