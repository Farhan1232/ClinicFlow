import 'package:intl/intl.dart';

/// Helpers for the per-day queue bucket (`yyyy-MM-dd`) used for daily reset
/// and history archiving (PRD §14).
class DayKey {
  const DayKey._();

  static final DateFormat _fmt = DateFormat('yyyy-MM-dd');

  static String of(DateTime date) => _fmt.format(date);

  static String today() => _fmt.format(DateTime.now());

  static String pretty(DateTime date) => DateFormat('MMM d, yyyy').format(date);

  static String time(DateTime date) => DateFormat('hh:mm a').format(date);
}
