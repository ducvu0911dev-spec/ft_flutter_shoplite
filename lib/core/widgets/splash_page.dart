import 'package:flutter/material.dart';

import 'loading_view.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(child: LoadingView(message: 'Restoring your session…')),
    );
  }
}
