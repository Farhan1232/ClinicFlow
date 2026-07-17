import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../data/models/token.dart';
import '../../data/models/token_status.dart';
import '../../providers/providers.dart';
import '../../widgets/app_cards.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/queue_list.dart';
import '../../widgets/states.dart';
import '../shared/staff_nav.dart';

class QueueManagementScreen extends ConsumerStatefulWidget {
  const QueueManagementScreen({super.key});

  @override
  ConsumerState<QueueManagementScreen> createState() =>
      _QueueManagementScreenState();
}

class _QueueManagementScreenState
    extends ConsumerState<QueueManagementScreen> {
  String _search = '';
  String _doctorFilter = 'all';
  String _statusFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final tokensAsync = ref.watch(todayTokensProvider);
    final doctors = ref.watch(doctorsProvider).valueOrNull ?? [];
    if (user == null) return const LoadingView();

    return AppShell(
      title: 'Queue Management',
      destinations: receptionDestinations,
      currentRoute: Routes.queue,
      onSelect: (d) => goTo(context, d),
      user: user,
      onSignOut: () => signOut(context, ref),
      body: tokensAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (tokens) {
          final filtered = tokens.where((t) {
            final q = _search.toLowerCase();
            final matchesSearch = q.isEmpty ||
                t.patientName.toLowerCase().contains(q) ||
                t.display.toLowerCase().contains(q) ||
                t.phone.contains(q);
            final matchesDoctor =
                _doctorFilter == 'all' || t.doctorId == _doctorFilter;
            final matchesStatus = _statusFilter == 'all' ||
                t.status.name == _statusFilter;
            return matchesSearch && matchesDoctor && matchesStatus;
          }).toList();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              SectionCard(
                child: Column(
                  children: [
                    _Filters(
                      doctors: doctors,
                      doctorFilter: _doctorFilter,
                      statusFilter: _statusFilter,
                      onSearch: (v) => setState(() => _search = v),
                      onDoctor: (v) =>
                          setState(() => _doctorFilter = v ?? 'all'),
                      onStatus: (v) =>
                          setState(() => _statusFilter = v ?? 'all'),
                    ),
                    const SizedBox(height: 16),
                    if (filtered.isEmpty)
                      const EmptyState(
                        icon: AppIcons.search,
                        title: 'No matching tokens',
                        message: 'Try adjusting your search or filters.',
                      )
                    else
                      QueueList(
                        tokens: filtered,
                        actionBuilder: (t) => _RowActions(token: t),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  final List doctors;
  final String doctorFilter;
  final String statusFilter;
  final ValueChanged<String> onSearch;
  final ValueChanged<String?> onDoctor;
  final ValueChanged<String?> onStatus;

  const _Filters({
    required this.doctors,
    required this.doctorFilter,
    required this.statusFilter,
    required this.onSearch,
    required this.onDoctor,
    required this.onStatus,
  });

  @override
  Widget build(BuildContext context) {
    final search = TextField(
      onChanged: onSearch,
      decoration: const InputDecoration(
        hintText: 'Search by name, token or phone…',
        prefixIcon: Icon(AppIcons.search, size: 16),
      ),
    );

    final doctorDd = DropdownButtonFormField<String>(
      initialValue: doctorFilter,
      isExpanded: true,
      decoration: const InputDecoration(),
      items: [
        const DropdownMenuItem(value: 'all', child: Text('All Doctors')),
        for (final d in doctors)
          DropdownMenuItem(value: d.id as String, child: Text(d.name)),
      ],
      onChanged: onDoctor,
    );

    final statusDd = DropdownButtonFormField<String>(
      initialValue: statusFilter,
      isExpanded: true,
      decoration: const InputDecoration(),
      items: [
        const DropdownMenuItem(value: 'all', child: Text('All Status')),
        for (final s in TokenStatus.values)
          DropdownMenuItem(value: s.name, child: Text(s.label)),
      ],
      onChanged: onStatus,
    );

    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= 720) {
        return Row(
          children: [
            Expanded(flex: 3, child: search),
            const SizedBox(width: 12),
            Expanded(flex: 2, child: doctorDd),
            const SizedBox(width: 12),
            Expanded(flex: 2, child: statusDd),
          ],
        );
      }
      return Column(
        children: [
          search,
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: doctorDd),
              const SizedBox(width: 12),
              Expanded(child: statusDd),
            ],
          ),
        ],
      );
    });
  }
}

class _RowActions extends ConsumerWidget {
  final QueueToken token;
  const _RowActions({required this.token});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(queueRepositoryProvider);
    final canEdit = token.status == TokenStatus.waiting;
    final canCancel = !token.status.isTerminal;
    final canRestore = token.status == TokenStatus.cancelled ||
        token.status == TokenStatus.noShow;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canEdit)
          _iconBtn(
            icon: AppIcons.edit,
            color: AppColors.waiting,
            tooltip: 'Edit patient',
            onTap: () => _editDialog(context, ref),
          ),
        if (canCancel)
          _iconBtn(
            icon: AppIcons.cancel,
            color: AppColors.danger,
            tooltip: 'Cancel token',
            onTap: () => _confirmCancel(context, repo),
          ),
        if (canRestore)
          _iconBtn(
            icon: AppIcons.restore,
            color: AppColors.success,
            tooltip: 'Restore to queue',
            onTap: () => repo.restoreToken(token.id),
          ),
      ],
    );
  }

  Widget _iconBtn({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, size: 19, color: color),
        onPressed: onTap,
      ),
    );
  }

  Future<void> _confirmCancel(BuildContext context, repo) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel token?'),
        content: Text(
            'Cancel ${token.display} — ${token.patientName}? This removes them from the active queue (no hard delete).'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel token'),
          ),
        ],
      ),
    );
    if (ok == true) await repo.cancelToken(token.id);
  }

  Future<void> _editDialog(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController(text: token.patientName);
    final phone = TextEditingController(text: token.phone);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Edit ${token.display}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Patient Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
              ],
              decoration: const InputDecoration(labelText: 'Mobile Number'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(queueRepositoryProvider).editTokenPatient(
            token.id,
            patientName: name.text,
            phone: phone.text,
          );
    }
  }
}
