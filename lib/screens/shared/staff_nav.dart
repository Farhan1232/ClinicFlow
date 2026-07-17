import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_icons.dart';
import '../../providers/providers.dart';
import '../../widgets/app_shell.dart';

/// Reception sidebar destinations (matches the reference reception UI).
const receptionDestinations = <NavDestinationData>[
  NavDestinationData(AppIcons.dashboard, 'Dashboard', Routes.reception),
  NavDestinationData(AppIcons.newToken, 'New Token', Routes.newToken),
  NavDestinationData(AppIcons.queue, 'Queue', Routes.queue),
  NavDestinationData(AppIcons.doctors, 'Doctors', Routes.doctors),
  NavDestinationData(AppIcons.settings, 'Settings', Routes.settings),
];

/// Admin sidebar destinations.
const adminDestinations = <NavDestinationData>[
  NavDestinationData(AppIcons.dashboard, 'Overview', Routes.admin),
  NavDestinationData(AppIcons.staff, 'Staff', Routes.manageStaff),
  NavDestinationData(AppIcons.reports, 'Reports', Routes.reports),
  NavDestinationData(AppIcons.settings, 'Settings', Routes.settings),
];

Future<void> signOut(BuildContext context, WidgetRef ref) async {
  await ref.read(authRepositoryProvider).signOut();
  if (context.mounted) context.go(Routes.login);
}

void goTo(BuildContext context, NavDestinationData d) => context.go(d.route);
