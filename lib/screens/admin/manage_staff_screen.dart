import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../data/models/app_user.dart';
import '../../data/models/token_status.dart';
import '../../data/repositories/auth_repository.dart';
import '../../providers/providers.dart';
import '../../widgets/app_cards.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/buttons.dart';
import '../../widgets/states.dart';
import '../shared/staff_nav.dart';

/// Admin creates and lists Doctor / Receptionist accounts (PRD §7). Self
/// sign-up is disabled, so this is the only way staff accounts are made.
class ManageStaffScreen extends ConsumerWidget {
  const ManageStaffScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final staffAsync = ref.watch(staffProvider);
    if (user == null) return const LoadingView();

    return AppShell(
      title: 'Staff Accounts',
      destinations: adminDestinations,
      currentRoute: Routes.manageStaff,
      onSelect: (d) => goTo(context, d),
      user: user,
      onSignOut: () => signOut(context, ref),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        onPressed: () => _openCreate(context, ref),
        icon: const Icon(AppIcons.addStaff, size: 16, color: Colors.white),
        label:
            const Text('Add Staff', style: TextStyle(color: Colors.white)),
      ),
      body: staffAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (staff) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: SectionCard(
                title: 'All Staff (${staff.length})',
                child: staff.isEmpty
                    ? const EmptyState(
                        icon: AppIcons.staff,
                        title: 'No staff accounts yet',
                        message: 'Add a receptionist or doctor to begin.')
                    : Column(
                        children: [
                          for (final s in staff) _StaffTile(user: s),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openCreate(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CreateStaffSheet(ref: ref),
    );
  }
}

class _StaffTile extends StatelessWidget {
  final AppUser user;
  const _StaffTile({required this.user});

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (user.role) {
      UserRole.receptionist => (AppIcons.receptionist, AppColors.waiting),
      UserRole.doctor => (AppIcons.doctor, AppColors.inConsultation),
      UserRole.admin => (AppIcons.admin, AppColors.violet),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(user.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12.5)),
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              user.role.label,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateStaffSheet extends StatefulWidget {
  final WidgetRef ref;
  const _CreateStaffSheet({required this.ref});

  @override
  State<_CreateStaffSheet> createState() => _CreateStaffSheetState();
}

class _CreateStaffSheetState extends State<_CreateStaffSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _specialty = TextEditingController();
  UserRole _role = UserRole.receptionist;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _specialty.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await widget.ref.read(authRepositoryProvider).createStaff(
            name: _name.text,
            email: _email.text,
            password: _password.text,
            role: _role,
            specialty: _role == UserRole.doctor ? _specialty.text : null,
          );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_name.text} added as ${_role.label}'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } on AuthFailure catch (e) {
      _err(e.message);
    } catch (e) {
      _err('$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _err(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(m), backgroundColor: AppColors.danger),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(22),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text('Add Staff Account',
                    style: TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Create a receptionist or doctor login.',
                    style: TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: 20),
                SegmentedButton<UserRole>(
                  segments: const [
                    ButtonSegment(
                        value: UserRole.receptionist,
                        label: Text('Receptionist'),
                        icon: Icon(AppIcons.receptionist, size: 14)),
                    ButtonSegment(
                        value: UserRole.doctor,
                        label: Text('Doctor'),
                        icon: Icon(AppIcons.doctor, size: 14)),
                  ],
                  selected: {_role},
                  onSelectionChanged: (s) => setState(() => _role = s.first),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(AppIcons.person, size: 18),
                  ),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Enter a name'
                      : null,
                ),
                const SizedBox(height: 12),
                if (_role == UserRole.doctor) ...[
                  TextFormField(
                    controller: _specialty,
                    decoration: const InputDecoration(
                      labelText: 'Specialty',
                      prefixIcon: Icon(AppIcons.doctor, size: 18),
                      hintText: 'e.g. Dental Surgeon',
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(AppIcons.email, size: 18),
                  ),
                  validator: (v) => (v == null || !v.contains('@'))
                      ? 'Enter a valid email'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  decoration: const InputDecoration(
                    labelText: 'Temporary Password',
                    prefixIcon: Icon(AppIcons.password, size: 18),
                  ),
                  validator: (v) => (v == null || v.length < 6)
                      ? 'At least 6 characters'
                      : null,
                ),
                const SizedBox(height: 24),
                GradientButton(
                  label: 'Create Account',
                  icon: AppIcons.complete,
                  loading: _loading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
