import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/token_status.dart';
import '../../providers/providers.dart';
import '../../screens/admin/admin_dashboard_screen.dart';
import '../../screens/admin/admin_reports_screen.dart';
import '../../screens/admin/manage_staff_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/doctor/doctor_dashboard_screen.dart';
import '../../screens/patient/patient_entry_screen.dart';
import '../../screens/patient/patient_lookup_screen.dart';
import '../../screens/reception/new_token_screen.dart';
import '../../screens/reception/queue_management_screen.dart';
import '../../screens/reception/reception_dashboard_screen.dart';
import '../../screens/reception/reception_doctors_screen.dart';
import '../../screens/reception/settings_screen.dart';
import '../../screens/splash/splash_screen.dart';

class Routes {
  static const splash = '/';
  static const login = '/login';

  // Patient (no login)
  static const patient = '/patient';
  static const patientLookup = '/patient/lookup';

  // Reception
  static const reception = '/reception';
  static const newToken = '/reception/new-token';
  static const queue = '/reception/queue';
  static const doctors = '/reception/doctors';
  static const settings = '/reception/settings';

  // Doctor
  static const doctor = '/doctor';

  // Admin
  static const admin = '/admin';
  static const manageStaff = '/admin/staff';
  static const reports = '/admin/reports';
}

/// Home route for a signed-in user, by role (PRD §7).
String homeForRole(UserRole role) => switch (role) {
      UserRole.receptionist => Routes.reception,
      UserRole.doctor => Routes.doctor,
      UserRole.admin => Routes.admin,
    };

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: _AuthRefresh(ref),
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final loc = state.matchedLocation;

      // Splash handles its own navigation.
      if (loc == Routes.splash) return null;

      // Patient flow is always open (no login).
      final isPatient =
          loc == Routes.patient || loc.startsWith('/patient/');
      if (isPatient) return null;

      // Still resolving auth → let splash/loading handle it.
      if (auth.isLoading) return null;

      final user = auth.valueOrNull;
      final onLogin = loc == Routes.login;

      if (user == null) {
        return onLogin ? null : Routes.login;
      }

      // Signed in but on login → send to their dashboard.
      if (onLogin) return homeForRole(user.role);

      // Guard cross-role access: keep users within their own section.
      if (!_allowedForRole(user.role, loc)) {
        return homeForRole(user.role);
      }
      return null;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(path: Routes.login, builder: (_, __) => const LoginScreen()),

      // Patient
      GoRoute(
          path: Routes.patient, builder: (_, __) => const PatientEntryScreen()),
      GoRoute(
          path: Routes.patientLookup,
          builder: (_, state) =>
              PatientLookupScreen(tokenId: state.extra as String?)),

      // Reception
      GoRoute(
          path: Routes.reception,
          builder: (_, __) => const ReceptionDashboardScreen()),
      GoRoute(
          path: Routes.newToken, builder: (_, __) => const NewTokenScreen()),
      GoRoute(
          path: Routes.queue,
          builder: (_, __) => const QueueManagementScreen()),
      GoRoute(
          path: Routes.doctors,
          builder: (_, __) => const ReceptionDoctorsScreen()),
      GoRoute(
          path: Routes.settings, builder: (_, __) => const SettingsScreen()),

      // Doctor
      GoRoute(
          path: Routes.doctor,
          builder: (_, __) => const DoctorDashboardScreen()),

      // Admin
      GoRoute(
          path: Routes.admin,
          builder: (_, __) => const AdminDashboardScreen()),
      GoRoute(
          path: Routes.manageStaff,
          builder: (_, __) => const ManageStaffScreen()),
      GoRoute(
          path: Routes.reports,
          builder: (_, __) => const AdminReportsScreen()),
    ],
  );
});

bool _allowedForRole(UserRole role, String loc) {
  switch (role) {
    case UserRole.receptionist:
      return loc.startsWith('/reception');
    case UserRole.doctor:
      return loc == Routes.doctor;
    case UserRole.admin:
      // Admin can reach admin section, plus shared settings/reports.
      return loc.startsWith('/admin') || loc == Routes.settings;
  }
}

/// Bridges Riverpod auth changes into GoRouter's refresh mechanism.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Ref ref) {
    ref.listen(authStateProvider, (_, __) => notifyListeners());
  }
}
