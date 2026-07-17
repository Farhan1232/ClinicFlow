import 'token_status.dart';

/// A doctor profile (PRD §17 `doctors`).
class Doctor {
  final String id;
  final String name;
  final String specialty;
  final DoctorAvailability availability;

  /// The doctor's last *manual* status (Available / On Break). Availability
  /// auto-switches to In Consultation while serving and reverts to this
  /// afterwards (PRD §12).
  final DoctorAvailability lastManualStatus;

  const Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    this.availability = DoctorAvailability.offline,
    this.lastManualStatus = DoctorAvailability.available,
  });

  Doctor copyWith({
    String? name,
    String? specialty,
    DoctorAvailability? availability,
    DoctorAvailability? lastManualStatus,
  }) {
    return Doctor(
      id: id,
      name: name ?? this.name,
      specialty: specialty ?? this.specialty,
      availability: availability ?? this.availability,
      lastManualStatus: lastManualStatus ?? this.lastManualStatus,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'specialty': specialty,
        'availabilityStatus': availability.wire,
        'lastManualStatus': lastManualStatus.wire,
      };

  factory Doctor.fromMap(String id, Map<String, dynamic> map) {
    return Doctor(
      id: id,
      name: map['name'] as String? ?? '',
      specialty: map['specialty'] as String? ?? '',
      availability: DoctorAvailability.fromWire(map['availabilityStatus'] as String?),
      lastManualStatus:
          DoctorAvailability.fromWire(map['lastManualStatus'] as String?),
    );
  }
}
