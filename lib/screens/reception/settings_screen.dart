import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../data/models/clinic_settings.dart';
import '../../data/models/token_status.dart';
import '../../providers/providers.dart';
import '../../widgets/app_cards.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/buttons.dart';
import '../../widgets/states.dart';
import '../shared/staff_nav.dart';

/// Clinic settings — name and the average consultation time that drives the
/// estimated-wait formula (PRD §11, §17). Shared by reception and admin.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _name = TextEditingController();
  final _minutes = TextEditingController();
  bool _initialised = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final minutes = int.tryParse(_minutes.text.trim()) ??
        AppConfig.defaultAverageConsultationMinutes;
    setState(() => _saving = true);
    await ref.read(queueRepositoryProvider).updateSettings(
          ClinicSettings(
            clinicName: _name.text.trim().isEmpty
                ? 'ClinicFlow'
                : _name.text.trim(),
            averageConsultationMinutes: minutes.clamp(1, 120),
          ),
        );
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Settings saved'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final settingsAsync = ref.watch(settingsProvider);
    if (user == null) return const LoadingView();

    final destinations = user.role == UserRole.admin
        ? adminDestinations
        : receptionDestinations;

    return AppShell(
      title: 'Settings',
      destinations: destinations,
      currentRoute: Routes.settings,
      onSelect: (d) => goTo(context, d),
      user: user,
      onSignOut: () => signOut(context, ref),
      body: settingsAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (settings) {
          if (!_initialised) {
            _name.text = settings.clinicName;
            _minutes.text = '${settings.averageConsultationMinutes}';
            _initialised = true;
          }
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: SectionCard(
                  title: 'Clinic Settings',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      const Text('Clinic Name',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _name,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(AppIcons.clinic, size: 18),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text('Average Consultation Time (minutes)',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      const Text(
                        'Used to estimate patient wait times.',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 12.5),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _minutes,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        decoration: const InputDecoration(
                          prefixIcon: Icon(AppIcons.clock, size: 18),
                          suffixText: 'min',
                        ),
                      ),
                      const SizedBox(height: 26),
                      GradientButton(
                        label: 'Save Settings',
                        icon: AppIcons.save,
                        loading: _saving,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
