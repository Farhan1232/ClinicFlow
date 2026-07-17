import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../data/models/token_status.dart';
import '../../providers/providers.dart';
import '../../widgets/app_cards.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/doctor_status_tile.dart';
import '../../widgets/states.dart';
import '../../widgets/stat_card.dart';
import '../shared/staff_nav.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final tokens = ref.watch(todayTokensProvider).valueOrNull ?? [];
    final staff = ref.watch(staffProvider).valueOrNull ?? [];
    final doctorsAsync = ref.watch(doctorsProvider);
    if (user == null) return const LoadingView();

    final total =
        tokens.where((t) => t.status != TokenStatus.cancelled).length;
    final completed =
        tokens.where((t) => t.status == TokenStatus.completed).length;
    final noShow = tokens
        .where((t) =>
            t.status == TokenStatus.noShow || t.status == TokenStatus.skipped)
        .length;

    return AppShell(
      title: 'Admin Overview',
      destinations: adminDestinations,
      currentRoute: Routes.admin,
      onSelect: (d) => goTo(context, d),
      user: user,
      onSignOut: () => signOut(context, ref),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Clinic Overview',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            "Today's activity and account management.",
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 560 ? 2 : 1);
            const gap = 14.0;
            final w = (c.maxWidth - gap * (cols - 1)) / cols;
            final cards = [
              StatCard(
                label: "Today's Patients",
                value: '$total',
                icon: AppIcons.staff,
                accent: AppColors.primary,
                accentBg: AppColors.tintIndigoBg,
              ),
              StatCard(
                label: 'Completed',
                value: '$completed',
                icon: AppIcons.completed,
                accent: AppColors.inConsultation,
                accentBg: AppColors.tintGreenBg,
              ),
              StatCard(
                label: 'Skipped / No Show',
                value: '$noShow',
                icon: AppIcons.noShow,
                accent: AppColors.noShow,
                accentBg: const Color(0xFFFDECEC),
              ),
              StatCard(
                label: 'Staff Accounts',
                value: '${staff.length}',
                icon: AppIcons.staff,
                accent: AppColors.waiting,
                accentBg: AppColors.tintBlueBg,
              ),
            ];
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [for (final c in cards) SizedBox(width: w, child: c)],
            );
          }),
          const SizedBox(height: 20),
          LayoutBuilder(builder: (context, c) {
            final manage = _QuickAction(
              icon: AppIcons.addStaff,
              label: 'Manage Staff',
              onTap: () => context.go(Routes.manageStaff),
            );
            final reports = _QuickAction(
              icon: AppIcons.reports,
              label: 'View Reports',
              onTap: () => context.go(Routes.reports),
            );
            // Stack vertically on narrow phones so labels never get crushed.
            if (c.maxWidth < 480) {
              return Column(
                children: [
                  manage,
                  const SizedBox(height: 12),
                  reports,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: manage),
                const SizedBox(width: 12),
                Expanded(child: reports),
              ],
            );
          }),
          const SizedBox(height: 20),
          SectionCard(
            title: 'Doctor Status',
            child: doctorsAsync.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(e),
              data: (doctors) => doctors.isEmpty
                  ? const EmptyState(
                      icon: AppIcons.doctors,
                      title: 'No doctors yet')
                  : Column(
                      children: [
                        for (final d in doctors) DoctorStatusTile(doctor: d),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickAction(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.tintIndigoBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const Icon(AppIcons.chevron,
                  size: 14, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
