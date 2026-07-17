import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/models/app_user.dart';
import 'providers/providers.dart';

class ClinicFlowApp extends ConsumerStatefulWidget {
  const ClinicFlowApp({super.key});

  @override
  ConsumerState<ClinicFlowApp> createState() => _ClinicFlowAppState();
}

class _ClinicFlowAppState extends ConsumerState<ClinicFlowApp> {
  bool _dailyResetDone = false;

  @override
  Widget build(BuildContext context) {
    // Run the daily-reset check the first time a staff member is authenticated
    // this session (PRD §14). Doing it post-login means the write happens with
    // staff credentials, satisfying the Firestore security rules.
    ref.listen<AsyncValue<AppUser?>>(authStateProvider, (prev, next) {
      final user = next.valueOrNull;
      if (user != null && !_dailyResetDone) {
        _dailyResetDone = true;
        ref.read(queueRepositoryProvider).ensureDailyReset().catchError((_) {});
      }
    });

    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
    );
  }
}
