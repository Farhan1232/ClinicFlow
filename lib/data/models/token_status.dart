import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Queue lifecycle states (PRD §9).
///
/// Waiting → Called → In Consultation → Completed, with Skip/Recall/No-Show
/// side paths. `cancelled` is a reception-side removal (PRD §10).
enum TokenStatus {
  waiting,
  called,
  inConsultation,
  completed,
  skipped,
  noShow,
  cancelled;

  String get wire => name;

  static TokenStatus fromWire(String? value) {
    return TokenStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => TokenStatus.waiting,
    );
  }

  String get label => switch (this) {
        TokenStatus.waiting => 'Waiting',
        TokenStatus.called => 'Called',
        TokenStatus.inConsultation => 'In Consultation',
        TokenStatus.completed => 'Completed',
        TokenStatus.skipped => 'Skipped',
        TokenStatus.noShow => 'No Show',
        TokenStatus.cancelled => 'Cancelled',
      };

  Color get color => switch (this) {
        TokenStatus.waiting => AppColors.waiting,
        TokenStatus.called => AppColors.called,
        TokenStatus.inConsultation => AppColors.inConsultation,
        TokenStatus.completed => AppColors.completed,
        TokenStatus.skipped => AppColors.skipped,
        TokenStatus.noShow => AppColors.noShow,
        TokenStatus.cancelled => AppColors.cancelled,
      };

  /// Is the token still part of the live, active queue?
  bool get isActive =>
      this == TokenStatus.waiting ||
      this == TokenStatus.called ||
      this == TokenStatus.inConsultation;

  /// Counts toward "waiting" tallies and estimated-wait math.
  bool get isWaiting => this == TokenStatus.waiting;

  bool get isTerminal =>
      this == TokenStatus.completed ||
      this == TokenStatus.cancelled ||
      this == TokenStatus.noShow;
}

/// Doctor availability (PRD §12).
enum DoctorAvailability {
  available,
  onBreak,
  inConsultation,
  offline;

  String get wire => name;

  static DoctorAvailability fromWire(String? value) {
    return DoctorAvailability.values.firstWhere(
      (s) => s.name == value,
      orElse: () => DoctorAvailability.offline,
    );
  }

  String get label => switch (this) {
        DoctorAvailability.available => 'Available',
        DoctorAvailability.onBreak => 'On Break',
        DoctorAvailability.inConsultation => 'In Consultation',
        DoctorAvailability.offline => 'Offline',
      };

  Color get color => switch (this) {
        DoctorAvailability.available => AppColors.available,
        DoctorAvailability.onBreak => AppColors.onBreak,
        DoctorAvailability.inConsultation => AppColors.inConsultation,
        DoctorAvailability.offline => AppColors.offline,
      };

  /// Manual toggle states the doctor can set directly.
  bool get isManual =>
      this == DoctorAvailability.available || this == DoctorAvailability.onBreak;
}

/// Staff roles (PRD §6).
enum UserRole {
  receptionist,
  doctor,
  admin;

  String get wire => name;

  static UserRole fromWire(String? value) {
    return UserRole.values.firstWhere(
      (r) => r.name == value,
      orElse: () => UserRole.receptionist,
    );
  }

  String get label => switch (this) {
        UserRole.receptionist => 'Receptionist',
        UserRole.doctor => 'Doctor',
        UserRole.admin => 'Admin',
      };
}
