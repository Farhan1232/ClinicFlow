import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../data/models/token.dart';
import '../../providers/providers.dart';
import '../../widgets/brand.dart';
import '../../widgets/buttons.dart';

enum _LookupMode { token, phone }

/// No-login patient entry (PRD §13, §16). Look up by Token Number or Mobile
/// Number with an explicit "Check Status" button (not search-as-you-type).
class PatientEntryScreen extends ConsumerStatefulWidget {
  const PatientEntryScreen({super.key});

  @override
  ConsumerState<PatientEntryScreen> createState() =>
      _PatientEntryScreenState();
}

class _PatientEntryScreenState extends ConsumerState<PatientEntryScreen> {
  final _controller = TextEditingController();
  _LookupMode _mode = _LookupMode.token;
  bool _searching = false;
  String? _message;
  List<QueueToken> _matches = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    FocusScope.of(context).unfocus();
    final input = _controller.text.trim();
    if (input.isEmpty) {
      setState(() => _message = 'Please enter your token or mobile number.');
      return;
    }
    setState(() {
      _searching = true;
      _message = null;
      _matches = [];
    });
    final repo = ref.read(queueRepositoryProvider);
    final results = _mode == _LookupMode.token
        ? await repo.lookupByToken(input)
        : await repo.lookupByPhone(input);

    if (!mounted) return;
    setState(() => _searching = false);

    if (results.isEmpty) {
      setState(() => _message = 'No active token found for today.');
      return;
    }
    if (results.length == 1) {
      _open(results.first);
      return;
    }
    // Multiple active tokens for one phone (e.g. family members) — PRD §13.
    setState(() => _matches = results);
  }

  void _open(QueueToken token) {
    context.push(Routes.patientLookup, extra: token.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.splashGradient),
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded,
                      color: Colors.white),
                  onPressed: () => context.canPop()
                      ? context.pop()
                      : context.go(Routes.login),
                ),
              ),
              const Spacer(),
              const AppLogo(size: 76, onDark: true),
              const SizedBox(height: 18),
              const Text(
                'Check My Queue Status',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'No login needed — enter your details below.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
              ),
              const SizedBox(height: 28),
              Expanded(
                flex: 3,
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(22),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SegmentedButton<_LookupMode>(
                          segments: const [
                            ButtonSegment(
                                value: _LookupMode.token,
                                label: Text('Token No.'),
                                icon: Icon(AppIcons.ticket, size: 15)),
                            ButtonSegment(
                                value: _LookupMode.phone,
                                label: Text('Mobile No.'),
                                icon: Icon(AppIcons.phone, size: 15)),
                          ],
                          selected: {_mode},
                          onSelectionChanged: (s) => setState(() {
                            _mode = s.first;
                            _controller.clear();
                            _message = null;
                            _matches = [];
                          }),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: _controller,
                          keyboardType: _mode == _LookupMode.phone
                              ? TextInputType.phone
                              : TextInputType.text,
                          textCapitalization: TextCapitalization.characters,
                          inputFormatters: _mode == _LookupMode.phone
                              ? [
                                  FilteringTextInputFormatter.allow(
                                      RegExp(r'[0-9+ ]'))
                                ]
                              : null,
                          onSubmitted: (_) => _check(),
                          decoration: InputDecoration(
                            hintText: _mode == _LookupMode.token
                                ? 'e.g. D-021 or 21'
                                : 'e.g. 9876543210',
                            prefixIcon: Icon(
                                _mode == _LookupMode.token
                                    ? AppIcons.ticket
                                    : AppIcons.phone,
                                size: 18),
                          ),
                        ),
                        const SizedBox(height: 18),
                        GradientButton(
                          label: 'Check Status',
                          icon: AppIcons.search,
                          loading: _searching,
                          onPressed: _check,
                        ),
                        if (_message != null) ...[
                          const SizedBox(height: 18),
                          _InfoMessage(message: _message!),
                        ],
                        if (_matches.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Multiple tokens found — pick yours:',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary),
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final t in _matches) _MatchTile(token: t, onTap: () => _open(t)),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoMessage extends StatelessWidget {
  final String message;
  const _InfoMessage({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.tintAmberBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(AppIcons.info, color: AppColors.warning, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF9A6A00),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchTile extends StatelessWidget {
  final QueueToken token;
  final VoidCallback onTap;
  const _MatchTile({required this.token, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Text(token.display,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        fontSize: 16)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(token.patientName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              const TextStyle(fontWeight: FontWeight.w600)),
                      Text(token.doctorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 12.5)),
                    ],
                  ),
                ),
                const Icon(AppIcons.chevron,
                    color: AppColors.textMuted, size: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
