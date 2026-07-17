import 'package:flutter/material.dart';

import '../data/models/token_status.dart';

/// A small pill showing a queue status or doctor availability. Reused across
/// every table, card and dashboard so status colours stay consistent.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final bool dot;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.dot = false,
  });

  factory StatusBadge.token(TokenStatus status) =>
      StatusBadge(label: status.label, color: status.color);

  factory StatusBadge.availability(DoctorAvailability status) =>
      StatusBadge(label: status.label, color: status.color, dot: true);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dot ? 10 : 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}
