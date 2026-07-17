import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../data/models/doctor.dart';
import '../../data/models/token.dart';
import '../../data/models/token_status.dart';
import '../../data/repositories/queue_logic.dart';
import '../../providers/providers.dart';
import '../../widgets/app_cards.dart';
import '../../widgets/buttons.dart';
import '../../widgets/states.dart';
import '../../widgets/status_badge.dart';
import '../shared/staff_nav.dart';

class DoctorDashboardScreen extends ConsumerWidget {
  const DoctorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user == null) return const LoadingView();
    final doctorId = user.doctorId;
    if (doctorId == null) {
      return const Scaffold(
        body: EmptyState(
          icon: AppIcons.staff,
          title: 'No doctor profile linked',
          message: 'Ask an admin to link this account to a doctor record.',
        ),
      );
    }

    final queueAsync = ref.watch(doctorQueueProvider(doctorId));
    final doctors = ref.watch(doctorsProvider).valueOrNull ?? [];
    final doctor = doctors.where((d) => d.id == doctorId).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.tintIndigoBg,
              child: Text(
                (doctor?.name ?? user.name)
                    .replaceAll('Dr. ', '')
                    .characters
                    .first,
                style: const TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(doctor?.name ?? user.name,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                Text(
                  doctor?.specialty ?? 'Doctor',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (doctor != null) _AvailabilityToggle(doctor: doctor),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(AppIcons.logout, size: 18),
            onPressed: () => signOut(context, ref),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: queueAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (tokens) => _DoctorBody(doctorId: doctorId, tokens: tokens),
      ),
    );
  }
}

class _AvailabilityToggle extends ConsumerWidget {
  final Doctor doctor;
  const _AvailabilityToggle({required this.doctor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final serving = doctor.availability == DoctorAvailability.inConsultation;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: serving
          ? StatusBadge.availability(doctor.availability)
          : InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                final next = doctor.availability == DoctorAvailability.available
                    ? DoctorAvailability.onBreak
                    : DoctorAvailability.available;
                ref
                    .read(queueRepositoryProvider)
                    .setDoctorAvailability(doctor.id, next);
              },
              child: StatusBadge.availability(doctor.availability),
            ),
    );
  }
}

class _DoctorBody extends ConsumerWidget {
  final String doctorId;
  final List<QueueToken> tokens;
  const _DoctorBody({required this.doctorId, required this.tokens});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(queueRepositoryProvider);
    final current = QueueLogic.currentInConsultation(tokens);
    final called = QueueLogic.currentCalled(tokens);
    final waiting = tokens
        .where((t) => t.status == TokenStatus.waiting)
        .toList()
      ..sort((a, b) => a.tokenNumber.compareTo(b.tokenNumber));
    final skipped = tokens
        .where((t) =>
            t.status == TokenStatus.skipped || t.status == TokenStatus.noShow)
        .toList();

    final nextEnabled = QueueLogic.nextAction(tokens) != null;
    final skipEnabled = QueueLogic.skipTarget(tokens) != null;
    final completeEnabled = QueueLogic.completeTarget(tokens) != null;
    final recallTarget = skipped.isNotEmpty ? skipped.first : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _PatientCard(
          label: 'CURRENT PATIENT',
          token: current,
          badge: current != null
              ? StatusBadge.token(TokenStatus.inConsultation)
              : null,
          emptyText: 'No patient in consultation',
          big: true,
        ),
        const SizedBox(height: 14),
        _PatientCard(
          label: 'NEXT PATIENT',
          token: called,
          badge:
              called != null ? StatusBadge.token(TokenStatus.called) : null,
          emptyText: 'No patient called yet',
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: ActionButton(
                label: 'Next',
                icon: AppIcons.next,
                color: AppColors.available,
                onPressed: nextEnabled
                    ? () => repo.advanceNext(doctorId)
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ActionButton(
                label: 'Skip',
                icon: AppIcons.skip,
                color: AppColors.skipped,
                onPressed:
                    skipEnabled ? () => repo.skipCurrent(doctorId) : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ActionButton(
                label: 'Recall',
                icon: AppIcons.recall,
                color: AppColors.waiting,
                onPressed: recallTarget != null
                    ? () => repo.recall(recallTarget.id)
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ActionButton(
                label: 'Complete',
                icon: AppIcons.complete,
                color: AppColors.primary,
                onPressed: completeEnabled
                    ? () => repo.completeCurrent(doctorId)
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SectionCard(
          title: 'Waiting (${waiting.length})',
          child: waiting.isEmpty
              ? const EmptyState(
                  icon: AppIcons.position,
                  title: 'No patients waiting')
              : Column(
                  children: [
                    for (final t in waiting) _MiniRow(token: t),
                  ],
                ),
        ),
        if (skipped.isNotEmpty) ...[
          const SizedBox(height: 16),
          SectionCard(
            title: 'Skipped / No Show (${skipped.length})',
            child: Column(
              children: [
                for (final t in skipped)
                  _MiniRow(
                    token: t,
                    trailing: TextButton.icon(
                      onPressed: () => repo.recall(t.id),
                      icon: const Icon(AppIcons.recall, size: 14),
                      label: const Text('Recall'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PatientCard extends StatelessWidget {
  final String label;
  final QueueToken? token;
  final Widget? badge;
  final String emptyText;
  final bool big;

  const _PatientCard({
    required this.label,
    required this.token,
    required this.badge,
    required this.emptyText,
    this.big = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  letterSpacing: 0.6,
                ),
              ),
              if (badge != null) badge!,
            ],
          ),
          const SizedBox(height: 12),
          if (token == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                emptyText,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 15,
                ),
              ),
            )
          else ...[
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                token!.display,
                maxLines: 1,
                style: TextStyle(
                  fontSize: big ? 52 : 38,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  height: 1,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(AppIcons.person,
                    size: 15, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    token!.patientName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(AppIcons.phone,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Text(
                  token!.phone,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniRow extends StatelessWidget {
  final QueueToken token;
  final Widget? trailing;
  const _MiniRow({required this.token, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Text(
            token.display,
            style: const TextStyle(
                fontWeight: FontWeight.w800, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              token.patientName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          if (trailing != null)
            trailing!
          else
            StatusBadge.token(token.status),
        ],
      ),
    );
  }
}
