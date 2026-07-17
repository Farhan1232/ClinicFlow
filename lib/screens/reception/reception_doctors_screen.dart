import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_icons.dart';
import '../../data/models/token_status.dart';
import '../../providers/providers.dart';
import '../../widgets/app_cards.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/doctor_status_tile.dart';
import '../../widgets/states.dart';
import '../shared/staff_nav.dart';

/// Read-only doctor status board for the receptionist (PRD §12 — reception can
/// view but not change doctor availability).
class ReceptionDoctorsScreen extends ConsumerWidget {
  const ReceptionDoctorsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final doctorsAsync = ref.watch(doctorsProvider);
    final tokens = ref.watch(todayTokensProvider).valueOrNull ?? [];
    if (user == null) return const LoadingView();

    return AppShell(
      title: 'Doctors',
      destinations: receptionDestinations,
      currentRoute: Routes.doctors,
      onSelect: (d) => goTo(context, d),
      user: user,
      onSignOut: () => signOut(context, ref),
      body: doctorsAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (doctors) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: SectionCard(
                title: 'Doctor Availability',
                child: doctors.isEmpty
                    ? const EmptyState(
                        icon: AppIcons.doctors,
                        title: 'No doctors configured')
                    : Column(
                        children: [
                          for (final d in doctors) ...[
                            Row(
                              children: [
                                Expanded(child: DoctorStatusTile(doctor: d)),
                                Text(
                                  '${tokens.where((t) => t.doctorId == d.id && t.status == TokenStatus.waiting).length} waiting',
                                  style: const TextStyle(
                                    color: Color(0xFF6B7192),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
