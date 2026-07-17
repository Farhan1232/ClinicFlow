import 'package:flutter/material.dart';

/// Central colour palette for ClinicFlow, derived from the reference UI
/// (indigo→violet gradients, dark navy sidebar, soft grey canvas).
class AppColors {
  const AppColors._();

  // Brand / primary
  static const Color primary = Color(0xFF5B5BF5); // indigo
  static const Color primaryDark = Color(0xFF4338CA);
  static const Color violet = Color(0xFF8B5CF6);
  static const Color indigoDeep = Color(0xFF312E81);

  /// Signature button / header gradient.
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
  );

  /// Splash / logo backdrop gradient (deep navy → violet).
  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF312E81), Color(0xFF4F46E5), Color(0xFF7C3AED)],
  );

  /// Dark sidebar gradient for wide (reception/admin) layouts.
  static const LinearGradient sidebarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1E1B4B), Color(0xFF312E81)],
  );

  // Canvas / surfaces
  static const Color canvas = Color(0xFFF5F6FB);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFE8EAF2);

  // Text
  static const Color textPrimary = Color(0xFF1A1D2E);
  static const Color textSecondary = Color(0xFF6B7192);
  static const Color textMuted = Color(0xFF9AA0BC);
  static const Color onSidebar = Color(0xFFE7E8FF);
  static const Color onSidebarMuted = Color(0xFF9FA3D4);

  // Semantic status colours (queue lifecycle)
  static const Color waiting = Color(0xFF3B82F6); // blue
  static const Color called = Color(0xFFF59E0B); // amber
  static const Color inConsultation = Color(0xFF10B981); // green
  static const Color completed = Color(0xFF64748B); // slate
  static const Color skipped = Color(0xFFF97316); // orange
  static const Color noShow = Color(0xFFEF4444); // red
  static const Color cancelled = Color(0xFF94A3B8); // grey

  // Doctor availability
  static const Color available = Color(0xFF10B981);
  static const Color onBreak = Color(0xFFF59E0B);
  static const Color offline = Color(0xFF94A3B8);

  // Feedback
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);

  // Stat-card accent tints
  static const Color tintIndigoBg = Color(0xFFEEF0FF);
  static const Color tintAmberBg = Color(0xFFFEF6E7);
  static const Color tintGreenBg = Color(0xFFE7F8F1);
  static const Color tintBlueBg = Color(0xFFE8F1FE);
}
