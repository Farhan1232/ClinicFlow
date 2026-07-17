import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../data/models/token.dart';
import '../../data/models/token_status.dart';
import '../../data/repositories/queue_logic.dart';
import '../../providers/providers.dart';
import '../../widgets/app_cards.dart';
import '../../widgets/states.dart';
import '../../widgets/status_badge.dart';

/// Live "My Queue Status" screen (PRD §13, §18.3). Subscribes to the queue so
/// position, estimated wait and current-serving token update in real time —
/// no push notifications, on-screen status only (PRD §4.2).
class PatientLookupScreen extends ConsumerWidget {
  final String? tokenId;
  const PatientLookupScreen({super.key, this.tokenId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokensAsync = ref.watch(todayTokensProvider);
    final settings = ref.watch(settingsProvider).valueOrNull;
    final avgConsult = settings?.averageConsultationMinutes ?? 8;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('My Queue Status',
            style: TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.patient),
        ),
      ),
      body: tokensAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (tokens) {
          final token = tokens.where((t) => t.id == tokenId).firstOrNull;
          if (token == null || !token.status.isActive) {
            return const EmptyState(
              icon: AppIcons.search,
              title: 'No active token found for today',
              message: 'Your token may have been completed or is no longer '
                  'active. Please check with reception.',
            );
          }
          final doctorTokens =
              tokens.where((t) => t.doctorId == token.doctorId).toList();
          final pos = QueueLogic.patientPosition(doctorTokens, token);
          final wait = QueueLogic.estimatedWaitMinutes(
            doctorTokens: doctorTokens,
            forToken: token,
            averageConsultationMinutes: avgConsult,
          );
          final serving = QueueLogic.currentInConsultation(doctorTokens) ??
              QueueLogic.currentCalled(doctorTokens);

          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _TokenHero(token: token),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: InfoTile(
                      icon: AppIcons.position,
                      label: 'Queue Position',
                      value: token.status == TokenStatus.waiting
                          ? '${pos.position} / ${pos.total} in queue'
                          : token.status.label,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InfoTile(
                      icon: AppIcons.clock,
                      label: 'Estimated Wait',
                      value: token.status == TokenStatus.waiting
                          ? '~ $wait mins'
                          : '—',
                      accent: AppColors.called,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InfoTile(
                      icon: AppIcons.info,
                      label: 'Status',
                      value: token.status.label,
                      accent: token.status.color,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InfoTile(
                      icon: AppIcons.serving,
                      label: 'Currently Serving',
                      value: serving?.display ?? '—',
                      accent: AppColors.inConsultation,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _NotifyBanner(status: token.status),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  'Updates automatically • ${token.doctorName}',
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 12.5),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TokenHero extends StatelessWidget {
  final QueueToken token;
  const _TokenHero({required this.token});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Text('Your Token',
              style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              token.display,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 62,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                height: 1,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              token.patientName,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
          StatusBadge.token(token.status),
        ],
      ),
    );
  }
}

class _NotifyBanner extends StatelessWidget {
  final TokenStatus status;
  const _NotifyBanner({required this.status});

  @override
  Widget build(BuildContext context) {
    final called =
        status == TokenStatus.called || status == TokenStatus.inConsultation;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: called ? AppColors.tintGreenBg : AppColors.tintAmberBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            AppIcons.bell,
            size: 18,
            color: called ? AppColors.success : AppColors.warning,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              called
                  ? "It's your turn — please proceed to the doctor's room."
                  : 'Keep this screen open — your status updates automatically '
                      'when your token is about to be called.',
              style: TextStyle(
                color: called ? const Color(0xFF0B7A54) : const Color(0xFF9A6A00),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
