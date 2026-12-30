import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../screens/auth_screen.dart';

/// Enforces compulsory Email & Password login before creating a match,
/// creating a tournament, or scoring live.
class RequireAuthGate extends ConsumerWidget {
  const RequireAuthGate({
    super.key,
    required this.child,
    required this.reasonMessage,
    this.redirectTo,
  });

  final Widget child;
  final String reasonMessage;
  final String? redirectTo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    if (!auth.initialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (auth.requiresLogin) {
      return AuthScreen(
        redirectTo: redirectTo,
        reasonMessage: reasonMessage,
      );
    }

    return child;
  }
}
