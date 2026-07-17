import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../data/models/doctor.dart';
import 'status_badge.dart';

/// A doctor row for the reception "Doctor Status" panel: avatar, name,
/// specialty and an availability badge (PRD §12).
class DoctorStatusTile extends StatelessWidget {
  final Doctor doctor;
  const DoctorStatusTile({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.tintIndigoBg,
            child: Text(
              _initials(doctor.name),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doctor.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                Text(
                  doctor.specialty,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: StatusBadge.availability(doctor.availability),
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.replaceAll('Dr. ', '').trim().split(' ');
    if (parts.isEmpty) return '?';
    return parts.first.characters.first.toUpperCase();
  }
}
