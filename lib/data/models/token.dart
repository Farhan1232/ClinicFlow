import 'token_status.dart';

/// A single patient's queue token for the day (PRD §8, §17 `tokens`).
class QueueToken {
  final String id;
  final int tokenNumber; // global daily sequence: 1 → "D-001"
  final String patientName;
  final String phone;
  final String doctorId;
  final String doctorName; // denormalised for display
  final TokenStatus status;
  final DateTime createdAt;
  final String date; // yyyy-MM-dd bucket
  final int skipCount; // 0, 1, or 2 → drives Skip → No Show

  /// Position within the queue. Lower = closer to the front. Set to the token
  /// number on creation (arrival order); rewritten to move a token to the
  /// back (Skip re-queue / Restore) or the front (Recall). PRD §8–§10.
  final double orderIndex;
  final DateTime? calledAt;
  final DateTime? completedAt;

  const QueueToken({
    required this.id,
    required this.tokenNumber,
    required this.patientName,
    required this.phone,
    required this.doctorId,
    required this.doctorName,
    required this.status,
    required this.createdAt,
    required this.date,
    this.skipCount = 0,
    this.orderIndex = 0,
    this.calledAt,
    this.completedAt,
  });

  /// Formatted display token, e.g. `D-007`.
  String get display => 'D-${tokenNumber.toString().padLeft(3, '0')}';

  QueueToken copyWith({
    String? id,
    int? tokenNumber,
    String? patientName,
    String? phone,
    String? doctorId,
    String? doctorName,
    TokenStatus? status,
    DateTime? createdAt,
    String? date,
    int? skipCount,
    double? orderIndex,
    DateTime? calledAt,
    DateTime? completedAt,
  }) {
    return QueueToken(
      id: id ?? this.id,
      tokenNumber: tokenNumber ?? this.tokenNumber,
      patientName: patientName ?? this.patientName,
      phone: phone ?? this.phone,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      date: date ?? this.date,
      skipCount: skipCount ?? this.skipCount,
      orderIndex: orderIndex ?? this.orderIndex,
      calledAt: calledAt ?? this.calledAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'tokenNumber': tokenNumber,
        'patientName': patientName,
        'phone': phone,
        'doctorId': doctorId,
        'doctorName': doctorName,
        'status': status.wire,
        'createdAt': createdAt.toIso8601String(),
        'date': date,
        'skipCount': skipCount,
        'orderIndex': orderIndex,
        'calledAt': calledAt?.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
      };

  factory QueueToken.fromMap(String id, Map<String, dynamic> map) {
    final number = (map['tokenNumber'] as num?)?.toInt() ?? 0;
    return QueueToken(
      id: id,
      tokenNumber: number,
      patientName: map['patientName'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      doctorId: map['doctorId'] as String? ?? '',
      doctorName: map['doctorName'] as String? ?? '',
      status: TokenStatus.fromWire(map['status'] as String?),
      createdAt: _parseDate(map['createdAt']) ?? DateTime(2000),
      date: map['date'] as String? ?? '',
      skipCount: (map['skipCount'] as num?)?.toInt() ?? 0,
      // Fall back to arrival order for tokens written before orderIndex existed.
      orderIndex: (map['orderIndex'] as num?)?.toDouble() ?? number.toDouble(),
      calledAt: _parseDate(map['calledAt']),
      completedAt: _parseDate(map['completedAt']),
    );
  }

  /// Accepts Firestore Timestamps (duck-typed via `toDate()`) as well as ISO
  /// strings, so the model is resilient to how a field was written.
  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    try {
      return (value as dynamic).toDate() as DateTime; // Firestore Timestamp
    } catch (_) {
      return null;
    }
  }
}
