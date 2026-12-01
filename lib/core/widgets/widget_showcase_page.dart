import 'package:flutter/material.dart';

import '../error/app_failure.dart';
import 'app_button.dart';
import 'empty_view.dart';
import 'error_view.dart';
import 'loading_view.dart';

/// Registered by the router only in debug mode.
class WidgetShowcasePage extends StatelessWidget {
  const WidgetShowcasePage({super.key});

  static void _showFeedback(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Demo action completed.')));
  }

  @override
  Widget build(BuildContext context) {
    void demoAction() => _showFeedback(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Widget showcase')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Shared UI states',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Preview reusable widgets in the current system theme.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  _ShowcaseSection(
                    title: 'AppButton',
                    children: [
                      _ShowcaseCard(
                        title: 'Enabled',
                        child: AppButton(
                          label: 'Continue',
                          onPressed: demoAction,
                        ),
                      ),
                      const _ShowcaseCard(
                        title: 'Disabled',
                        child: AppButton(label: 'Continue', onPressed: null),
                      ),
                      _ShowcaseCard(
                        title: 'Loading · taps disabled',
                        child: AppButton(
                          label: 'Continue',
                          onPressed: demoAction,
                          isLoading: true,
                        ),
                      ),
                    ],
                  ),
                  const _ShowcaseSection(
                    title: 'LoadingView',
                    children: [
                      _ShowcaseCard(
                        title: 'Indicator only',
                        child: LoadingView(),
                      ),
                      _ShowcaseCard(
                        title: 'With message',
                        child: LoadingView(message: 'Loading your items…'),
                      ),
                    ],
                  ),
                  _ShowcaseSection(
                    title: 'ErrorView',
                    children: [
                      const _ShowcaseCard(
                        title: 'Message only',
                        child: ErrorView(message: 'Something went wrong.'),
                      ),
                      _ShowcaseCard(
                        title: 'With retry',
                        child: ErrorView(
                          message: 'Unable to load your items.',
                          onRetry: demoAction,
                        ),
                      ),
                      const _ShowcaseCard(
                        title: 'Recoverable · no callback',
                        child: ErrorView.fromFailure(TimeoutFailure()),
                      ),
                      _ShowcaseCard(
                        title: 'Network · retry available',
                        child: ErrorView.fromFailure(
                          const NetworkFailure(),
                          onRetry: demoAction,
                        ),
                      ),
                      _ShowcaseCard(
                        title: 'Timeout · retry available',
                        child: ErrorView.fromFailure(
                          const TimeoutFailure(),
                          onRetry: demoAction,
                        ),
                      ),
                      _ShowcaseCard(
                        title: 'Server 503 · retry available',
                        child: ErrorView.fromFailure(
                          const ServerFailure(503),
                          onRetry: demoAction,
                        ),
                      ),
                      _ShowcaseCard(
                        title: 'Server 404 · retry hidden',
                        child: ErrorView.fromFailure(
                          const ServerFailure(404),
                          onRetry: demoAction,
                        ),
                      ),
                      _ShowcaseCard(
                        title: 'Parse · retry hidden',
                        child: ErrorView.fromFailure(
                          const ParseFailure(),
                          onRetry: demoAction,
                        ),
                      ),
                      _ShowcaseCard(
                        title: 'Unknown · retry hidden',
                        child: ErrorView.fromFailure(
                          const UnknownFailure(),
                          onRetry: demoAction,
                        ),
                      ),
                    ],
                  ),
                  _ShowcaseSection(
                    title: 'EmptyView',
                    children: [
                      const _ShowcaseCard(
                        title: 'Message only',
                        child: EmptyView(
                          icon: Icons.shopping_bag_outlined,
                          message: 'No items yet.',
                        ),
                      ),
                      _ShowcaseCard(
                        title: 'With action',
                        child: EmptyView(
                          icon: Icons.shopping_bag_outlined,
                          message: 'No items yet.',
                          action: AppButton(
                            label: 'Browse items',
                            onPressed: demoAction,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShowcaseSection extends StatelessWidget {
  const _ShowcaseSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 1000
                  ? 3
                  : constraints.maxWidth >= 650
                  ? 2
                  : 1;
              final width =
                  (constraints.maxWidth - (columns - 1) * 16) / columns;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final child in children)
                    SizedBox(width: width, child: child),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ShowcaseCard extends StatelessWidget {
  const _ShowcaseCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 12),
            Center(child: child),
          ],
        ),
      ),
    );
  }
}
