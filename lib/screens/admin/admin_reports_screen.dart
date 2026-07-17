import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/utils/day_key.dart';
import '../../data/models/clinic_settings.dart';
import '../../providers/providers.dart';
import '../../widgets/app_cards.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/states.dart';
import '../../widgets/stat_card.dart';
import '../shared/staff_nav.dart';

/// Simple daily report (PRD §20): today's totals, completed, average wait and
/// skipped/no-show counts. Recomputed live as the queue changes.
class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    // Watching tokens makes the FutureBuilder re-run as the queue changes.
    final tokensAsync = ref.watch(todayTokensProvider);
    final repo = ref.watch(queueRepositoryProvider);
    if (user == null) return const LoadingView();

    return AppShell(
      title: 'Reports',
      destinations: adminDestinations,
      currentRoute: Routes.reports,
      onSelect: (d) => goTo(context, d),
      user: user,
      onSignOut: () => signOut(context, ref),
      body: tokensAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (_) => FutureBuilder<DailyReport>(
          future: repo.todayReport(),
          builder: (context, snap) {
            if (!snap.hasData) return const LoadingView();
            final r = snap.data!;
            final cards = [
              StatCard(
                label: "Today's Patients",
                value: '${r.totalPatients}',
                icon: AppIcons.staff,
                accent: AppColors.primary,
                accentBg: AppColors.tintIndigoBg,
              ),
              StatCard(
                label: 'Completed',
                value: '${r.completed}',
                icon: AppIcons.completed,
                accent: AppColors.inConsultation,
                accentBg: AppColors.tintGreenBg,
              ),
              StatCard(
                label: 'Avg Wait Time',
                value: '${r.averageWaitMinutes}',
                unit: 'mins',
                icon: AppIcons.clock,
                accent: AppColors.waiting,
                accentBg: AppColors.tintBlueBg,
              ),
              StatCard(
                label: 'Skipped / No Show',
                value: '${r.skippedOrNoShow}',
                icon: AppIcons.noShow,
                accent: AppColors.noShow,
                accentBg: const Color(0xFFFDECEC),
              ),
            ];
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    const Text('Daily Report',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    Flexible(
                      child: Text(
                        DayKey.pretty(DateTime.now()),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Generated from today\'s queue activity.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 18),
                LayoutBuilder(builder: (context, c) {
                  final cols =
                      c.maxWidth >= 900 ? 4 : (c.maxWidth >= 560 ? 2 : 1);
                  const gap = 14.0;
                  final w = (c.maxWidth - gap * (cols - 1)) / cols;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final card in cards)
                        SizedBox(width: w, child: card),
                    ],
                  );
                }),
                const SizedBox(height: 20),
                const SectionCard(
                  child: Row(
                    children: [
                      Icon(AppIcons.info,
                          color: AppColors.textSecondary, size: 16),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'v1 reports cover today only. Date-range analytics and exports are a future phase (PRD §20).',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
