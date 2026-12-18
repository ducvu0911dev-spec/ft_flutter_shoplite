import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/network/fault_injection_interceptor.dart';

class SettingsDebugTools extends StatefulWidget {
  const SettingsDebugTools({super.key, required this.faultInjection});

  final FaultInjectionInterceptor faultInjection;

  @override
  State<SettingsDebugTools> createState() => _SettingsDebugToolsState();
}

class _SettingsDebugToolsState extends State<SettingsDebugTools> {
  Key? _syncProbeKey;

  void _throwAsyncError() {
    unawaited(
      Future<void>.microtask(() => throw StateError('Debug async error')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 32),
        Text('Developer tools', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        const Text('Network fault mode'),
        DropdownButton<FaultInjectionMode>(
          value: widget.faultInjection.mode,
          items: [
            for (final mode in FaultInjectionMode.values)
              DropdownMenuItem(value: mode, child: Text(mode.name)),
          ],
          onChanged: (mode) {
            if (mode == null) return;
            setState(() => widget.faultInjection.mode = mode);
          },
        ),
        OutlinedButton(
          onPressed: () => setState(() => _syncProbeKey = UniqueKey()),
          child: const Text('Throw sync error'),
        ),
        OutlinedButton(
          onPressed: _throwAsyncError,
          child: const Text('Throw async error'),
        ),
        if (_syncProbeKey case final key?) _SyncErrorProbe(key: key),
      ],
    );
  }
}

class _SyncErrorProbe extends StatefulWidget {
  const _SyncErrorProbe({super.key});

  @override
  State<_SyncErrorProbe> createState() => _SyncErrorProbeState();
}

class _SyncErrorProbeState extends State<_SyncErrorProbe> {
  bool _hasThrown = false;

  @override
  Widget build(BuildContext context) {
    if (_hasThrown) return const SizedBox.shrink();
    _hasThrown = true;
    throw StateError('Debug sync build error');
  }
}
