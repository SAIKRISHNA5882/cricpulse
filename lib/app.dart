import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';

class CricPulseApp extends ConsumerWidget {
  const CricPulseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'CricPulse — Live Cricket Scoring & Portal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.daylight,
      darkTheme: AppTheme.daylight,
      themeMode: ThemeMode.light,
      routerConfig: appRouter,
    );
  }
}
