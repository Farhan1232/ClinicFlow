import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase is the single backend for ClinicFlow.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // The daily-reset check runs once a staff member is authenticated (see
  // ClinicFlowApp) — not here — so it never hits Firestore before login, where
  // the security rules correctly reject an unauthenticated write (PRD §14).
  runApp(const ProviderScope(child: ClinicFlowApp()));
}
