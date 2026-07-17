import '../../core/config/app_config.dart';

/// Clinic-wide settings (PRD §17 `settings`).
class ClinicSettings {
  final String clinicName;
  final int averageConsultationMinutes;

  const ClinicSettings({
    this.clinicName = 'ClinicFlow',
    this.averageConsultationMinutes =
        AppConfig.defaultAverageConsultationMinutes,
  });

  Map<String, dynamic> toMap() => {
        'clinicName': clinicName,
        'averageConsultationMinutes': averageConsultationMinutes,
      };

  factory ClinicSettings.fromMap(Map<String, dynamic> map) {
    return ClinicSettings(
      clinicName: map['clinicName'] as String? ?? 'ClinicFlow',
      averageConsultationMinutes:
          (map['averageConsultationMinutes'] as num?)?.toInt() ??
              AppConfig.defaultAverageConsultationMinutes,
    );
  }
}

/// Simple end-of-day report figures (PRD §20).
class DailyReport {
  final String date;
  final int totalPatients;
  final int completed;
  final int skippedOrNoShow;
  final int averageWaitMinutes;

  const DailyReport({
    required this.date,
    required this.totalPatients,
    required this.completed,
    required this.skippedOrNoShow,
    required this.averageWaitMinutes,
  });
}
