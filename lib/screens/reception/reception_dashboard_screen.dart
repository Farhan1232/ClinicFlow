import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/utils/day_key.dart';
import '../../data/models/token.dart';
import '../../data/models/token_status.dart';
import '../../data/repositories/queue_logic.dart';
import '../../providers/providers.dart';
import '../../widgets/app_cards.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/buttons.dart';
import '../../widgets/doctor_status_tile.dart';
import '../../widgets/queue_list.dart';
import '../../widgets/states.dart';
import '../../widgets/stat_card.dart';
import '../shared/staff_nav.dart';

class ReceptionDashboardScreen extends ConsumerWidget {
  const ReceptionDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final tokensAsync = ref.watch(todayTokensProvider);
    final doctorsAsync = ref.watch(doctorsProvider);

    if (user == null) return const LoadingView();

    return AppShell(
      title: 'Dashboard',
      destinations: receptionDestinations,
      currentRoute: Routes.reception,
      onSelect: (d) => goTo(context, d),
      user: user,
      onSignOut: () => signOut(context, ref),
      actions: [
        _DateChip(),
        const SizedBox(width: 12),
      ],
      floatingActionButton: MediaQuery.sizeOf(context).width < 900
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              onPressed: () => context.go(Routes.newToken),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('New Token',
                  style: TextStyle(color: Colors.white)),
            )
          : null,
      body: tokensAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (tokens) => _Body(
          userName: user.name,
          tokens: tokens,
          doctorsAsync: doctorsAsync,
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  final String userName;
  final List<QueueToken> tokens;
  final AsyncValue doctorsAsync;

  const _Body({
    required this.userName,
    required this.tokens,
    required this.doctorsAsync,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).valueOrNull;
    final avgConsult = settings?.averageConsultationMinutes ?? 8;

    final active = tokens.where((t) => t.status != TokenStatus.cancelled);
    final total = active.length;
    final waitingTokens =
        tokens.where((t) => t.status == TokenStatus.waiting).toList();
    final waiting = waitingTokens.length;
    final completed =
        tokens.where((t) => t.status == TokenStatus.completed).length;

    // Average estimated wait across all waiting patients, computed from the
    // live queue (per-doctor waiting-ahead × avg consult) — always consistent
    // with the actual queue state (PRD §6, §11).
    int avgWait = 0;
    if (waitingTokens.isNotEmpty) {
      var sum = 0;
      for (final t in waitingTokens) {
        final docTokens =
            tokens.where((x) => x.doctorId == t.doctorId).toList();
        sum += QueueLogic.estimatedWaitMinutes(
          doctorTokens: docTokens,
          forToken: t,
          averageConsultationMinutes: avgConsult,
        );
      }
      avgWait = (sum / waitingTokens.length).round();
    }

    // Ordered by real queue position so a re-queued/recalled patient shows in
    // the correct place.
    final currentQueue = tokens.where((t) => t.status.isActive).toList()
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _Greeting(name: userName),
        const SizedBox(height: 18),
        _StatGrid(
          total: total,
          waiting: waiting,
          completed: completed,
          avgWait: avgWait,
        ),
        const SizedBox(height: 20),
        if (isWide)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                    flex: 3,
                    child: _CurrentQueue(tokens: currentQueue)),
                const SizedBox(width: 20),
                Expanded(flex: 2, child: _DoctorStatus(async: doctorsAsync)),
              ],
            ),
          )
        else ...[
          _CurrentQueue(tokens: currentQueue),
          const SizedBox(height: 20),
          _DoctorStatus(async: doctorsAsync),
        ],
      ],
    );
  }
}

class _Greeting extends StatelessWidget {
  final String name;
  const _Greeting({required this.name});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Good morning, ${name.split(' ').first}! ☀️',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          "Here's what's happening in your clinic today.",
          style: TextStyle(color: AppColors.textSecondary, fontSize: 14.5),
        ),
      ],
    );
  }
}

class _StatGrid extends StatelessWidget {
  final int total, waiting, completed, avgWait;
  const _StatGrid({
    required this.total,
    required this.waiting,
    required this.completed,
    required this.avgWait,
  });

  @override
  Widget build(BuildContext context) {
    final cards = [
      StatCard(
        label: "Today's Tokens",
        value: '$total',
        unit: 'Total',
        icon: AppIcons.ticket,
        accent: AppColors.primary,
        accentBg: AppColors.tintIndigoBg,
      ),
      StatCard(
        label: 'Waiting',
        value: '$waiting',
        unit: 'Patients',
        icon: AppIcons.waiting,
        accent: AppColors.called,
        accentBg: AppColors.tintAmberBg,
      ),
      StatCard(
        label: 'Completed',
        value: '$completed',
        unit: 'Patients',
        icon: AppIcons.completed,
        accent: AppColors.inConsultation,
        accentBg: AppColors.tintGreenBg,
      ),
      StatCard(
        label: 'Avg Wait Time',
        value: '$avgWait',
        unit: 'mins',
        icon: AppIcons.clock,
        accent: AppColors.waiting,
        accentBg: AppColors.tintBlueBg,
      ),
    ];

    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 900
          ? 4
          : c.maxWidth >= 560
              ? 2
              : 1;
      const gap = 14.0;
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final card in cards) SizedBox(width: w, child: card),
        ],
      );
    });
  }
}

class _CurrentQueue extends StatelessWidget {
  final List<QueueToken> tokens;
  const _CurrentQueue({required this.tokens});

  @override
  Widget build(BuildContext context) {
    final preview = tokens.take(6).toList();
    return SectionCard(
      title: 'Current Queue',
      trailing: TextButton(
        onPressed: () => context.go(Routes.queue),
        child: const Text('View All Queue →'),
      ),
      child: preview.isEmpty
          ? const EmptyState(
              icon: AppIcons.position,
              title: 'No patients yet today',
              message: 'Generate a token to start the queue.',
            )
          : QueueList(tokens: preview),
    );
  }
}

class _DoctorStatus extends StatelessWidget {
  final AsyncValue async;
  const _DoctorStatus({required this.async});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Doctor Status',
      child: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (doctors) {
          if (doctors.isEmpty) {
            return const EmptyState(
                icon: AppIcons.doctors,
                title: 'No doctors configured');
          }
          return Column(
            children: [
              for (final d in doctors) DoctorStatusTile(doctor: d),
              const SizedBox(height: 8),
              GradientButton(
                label: 'New Token',
                icon: AppIcons.newToken,
                onPressed: () => context.go(Routes.newToken),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.calendar,
              size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              DayKey.pretty(DateTime.now()),
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
