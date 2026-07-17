import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/day_key.dart';
import '../data/models/token.dart';
import 'status_badge.dart';

/// Renders a list of tokens responsively: a proper column table on wide
/// layouts (reference "Queue Management") and stacked cards on phones. An
/// optional [actionBuilder] adds per-row action buttons.
class QueueList extends StatelessWidget {
  final List<QueueToken> tokens;
  final Widget Function(QueueToken token)? actionBuilder;
  final bool showDoctor;

  const QueueList({
    super.key,
    required this.tokens,
    this.actionBuilder,
    this.showDoctor = true,
  });

  static const double _wide = 760;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= _wide;
    return isWide ? _table(context) : _cards();
  }

  Widget _table(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              _h('Token', flex: 2),
              _h('Patient Name', flex: 3),
              if (showDoctor) _h('Doctor', flex: 3),
              _h('Time', flex: 2),
              _h('Status', flex: 3),
              if (actionBuilder != null) _h('Actions', flex: 2),
            ],
          ),
        ),
        ...tokens.map((t) => Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              decoration: const BoxDecoration(
                border:
                    Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      t.display,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  _cell(t.patientName, flex: 3, bold: true),
                  if (showDoctor) _cell(t.doctorName, flex: 3),
                  _cell(DayKey.time(t.createdAt), flex: 2),
                  Expanded(
                    flex: 3,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: StatusBadge.token(t.status),
                      ),
                    ),
                  ),
                  if (actionBuilder != null)
                    Expanded(
                      flex: 2,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: actionBuilder!(t),
                        ),
                      ),
                    ),
                ],
              ),
            )),
      ],
    );
  }

  Widget _cards() {
    return Column(
      children: tokens
          .map((t) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          t.display,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: AppColors.primary,
                          ),
                        ),
                        const Spacer(),
                        StatusBadge.token(t.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t.patientName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${showDoctor ? '${t.doctorName}  ·  ' : ''}${DayKey.time(t.createdAt)}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    if (actionBuilder != null) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: actionBuilder!(t),
                      ),
                    ],
                  ],
                ),
              ))
          .toList(),
    );
  }

  Widget _h(String label, {required int flex}) => Expanded(
        flex: flex,
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
            letterSpacing: 0.2,
          ),
        ),
      );

  Widget _cell(String value, {required int flex, bool bold = false}) =>
      Expanded(
        flex: flex,
        child: Text(
          value,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: bold ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
            fontSize: 14,
          ),
        ),
      );
}
