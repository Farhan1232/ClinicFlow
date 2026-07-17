import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../data/models/app_user.dart';
import 'brand.dart';

/// A single sidebar destination.
class NavDestinationData {
  final IconData icon;
  final String label;
  final String route;
  const NavDestinationData(this.icon, this.label, this.route);
}

/// Responsive scaffold for staff (reception / admin) roles: a dark gradient
/// sidebar on wide layouts (tablet, matching the reference) that collapses to
/// a drawer on phones. [onSelect] routes to the destination.
class AppShell extends StatelessWidget {
  final String title;
  final List<NavDestinationData> destinations;
  final String currentRoute;
  final void Function(NavDestinationData) onSelect;
  final AppUser user;
  final VoidCallback onSignOut;
  final Widget body;
  final Widget? floatingActionButton;
  final List<Widget> actions;

  const AppShell({
    super.key,
    required this.title,
    required this.destinations,
    required this.currentRoute,
    required this.onSelect,
    required this.user,
    required this.onSignOut,
    required this.body,
    this.floatingActionButton,
    this.actions = const [],
  });

  static const double _wideBreakpoint = 900;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= _wideBreakpoint;

    final sidebar = _Sidebar(
      destinations: destinations,
      currentRoute: currentRoute,
      onSelect: (d) {
        if (!isWide) Navigator.of(context).maybePop();
        onSelect(d);
      },
      user: user,
      onSignOut: onSignOut,
    );

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(width: 260, child: sidebar),
            Expanded(
              child: Column(
                children: [
                  _TopBar(title: title, actions: actions),
                  Expanded(child: body),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: floatingActionButton,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: actions,
      ),
      drawer: Drawer(
        width: 260,
        backgroundColor: Colors.transparent,
        child: sidebar,
      ),
      body: body,
      floatingActionButton: floatingActionButton,
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final List<Widget> actions;
  const _TopBar({required this.title, required this.actions});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          ...actions,
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final List<NavDestinationData> destinations;
  final String currentRoute;
  final void Function(NavDestinationData) onSelect;
  final AppUser user;
  final VoidCallback onSignOut;

  const _Sidebar({
    required this.destinations,
    required this.currentRoute,
    required this.onSelect,
    required this.user,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.sidebarGradient),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
              child: Row(
                children: [
                  const AppLogo(size: 40, onDark: true),
                  const SizedBox(width: 12),
                  Text(
                    'ClinicFlow',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  for (final d in destinations)
                    _NavItem(
                      data: d,
                      selected: d.route == currentRoute,
                      onTap: () => onSelect(d),
                    ),
                ],
              ),
            ),
            const Divider(color: Colors.white24, height: 1),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.violet,
                    child: Text(
                      user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          user.role.label,
                          style: const TextStyle(
                            color: AppColors.onSidebarMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onSignOut,
                    icon: const Icon(AppIcons.logout,
                        color: AppColors.onSidebarMuted, size: 18),
                    tooltip: 'Sign out',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final NavDestinationData data;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem(
      {required this.data, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: Center(
                    child: Icon(data.icon,
                        size: 17,
                        color: selected
                            ? Colors.white
                            : AppColors.onSidebarMuted),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    data.label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? Colors.white : AppColors.onSidebar,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
