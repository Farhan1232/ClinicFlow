import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../data/models/doctor.dart';
import '../../data/models/token.dart';
import '../../data/repositories/queue_repository.dart';
import '../../providers/providers.dart';
import '../../widgets/app_cards.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/buttons.dart';
import '../../widgets/states.dart';
import '../shared/staff_nav.dart';

class NewTokenScreen extends ConsumerStatefulWidget {
  const NewTokenScreen({super.key});

  @override
  ConsumerState<NewTokenScreen> createState() => _NewTokenScreenState();
}

class _NewTokenScreenState extends ConsumerState<NewTokenScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String? _doctorId;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_doctorId == null) {
      _snack('Please select a doctor.', AppColors.danger);
      return;
    }
    setState(() => _loading = true);
    try {
      final token = await ref.read(queueRepositoryProvider).createToken(
            patientName: _name.text,
            phone: _phone.text,
            doctorId: _doctorId!,
          );
      if (mounted) await _showTokenDialog(token, isNew: true);
    } on DuplicateTokenError catch (e) {
      if (mounted) await _showTokenDialog(e.existing, isNew: false);
    } catch (e) {
      _snack('$e', AppColors.danger);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  Future<void> _showTokenDialog(QueueToken token, {required bool isNew}) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _TokenResultDialog(token: token, isNew: isNew),
    );
    if (isNew) {
      _formKey.currentState!.reset();
      _name.clear();
      _phone.clear();
      setState(() => _doctorId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final doctorsAsync = ref.watch(doctorsProvider);
    if (user == null) return const LoadingView();

    return AppShell(
      title: 'New Token',
      destinations: receptionDestinations,
      currentRoute: Routes.newToken,
      onSelect: (d) => goTo(context, d),
      user: user,
      onSignOut: () => signOut(context, ref),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SectionCard(
              title: 'Register Walk-in Patient',
              child: doctorsAsync.when(
                loading: () => const LoadingView(),
                error: (e, _) => ErrorView(e),
                data: (doctors) => Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      _label('Patient Name'),
                      TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Amit Verma',
                          prefixIcon: Icon(AppIcons.person, size: 18),
                        ),
                        validator: (v) => (v == null || v.trim().length < 2)
                            ? 'Enter the patient name'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      _label('Mobile Number'),
                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                          LengthLimitingTextInputFormatter(15),
                        ],
                        decoration: const InputDecoration(
                          hintText: 'e.g. 9876543210',
                          prefixIcon: Icon(AppIcons.phone, size: 18),
                        ),
                        validator: (v) {
                          final digits =
                              (v ?? '').replaceAll(RegExp(r'\D'), '');
                          return digits.length < 10
                              ? 'Enter a valid mobile number'
                              : null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _label('Assign Doctor'),
                      _DoctorPicker(
                        doctors: doctors,
                        value: _doctorId,
                        onChanged: (v) => setState(() => _doctorId = v),
                      ),
                      const SizedBox(height: 26),
                      GradientButton(
                        label: 'Generate Token',
                        icon: AppIcons.ticket,
                        loading: _loading,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
            color: AppColors.textPrimary,
          ),
        ),
      );
}

class _DoctorPicker extends StatelessWidget {
  final List<Doctor> doctors;
  final String? value;
  final ValueChanged<String?> onChanged;

  const _DoctorPicker({
    required this.doctors,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: const InputDecoration(
        prefixIcon: Icon(AppIcons.doctors, size: 18),
        hintText: 'Select a doctor',
      ),
      items: [
        for (final d in doctors)
          DropdownMenuItem(
            value: d.id,
            child: Text('${d.name}  ·  ${d.specialty}'),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

class _TokenResultDialog extends StatelessWidget {
  final QueueToken token;
  final bool isNew;
  const _TokenResultDialog({required this.token, required this.isNew});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isNew
                    ? AppColors.tintGreenBg
                    : AppColors.tintAmberBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isNew ? AppIcons.completed : AppIcons.info,
                color: isNew ? AppColors.success : AppColors.warning,
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isNew ? 'Token Generated' : 'Already in Queue',
              style: const TextStyle(
                  fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              isNew
                  ? 'Share this token with the patient.'
                  : 'This phone already has an active token today.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 22),
              decoration: BoxDecoration(
                gradient: AppColors.brandGradient,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Text(
                    token.display,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                  Text(
                    token.patientName,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 15),
                  ),
                  Text(
                    token.doctorName,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
