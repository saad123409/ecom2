/// Admin Shell - Main layout with sidebar navigation
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../theme/admin_theme.dart';
import '../router/admin_router.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/notifications/widgets/notification_bell.dart';

/// Sidebar collapsed state provider
final sidebarCollapsedProvider = StateProvider<bool>((ref) => false);

/// Admin shell with sidebar navigation
class AdminShell extends ConsumerWidget {
  final Widget child;

  const AdminShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCollapsed = ref.watch(sidebarCollapsedProvider);
    final currentPath = GoRouterState.of(context).matchedLocation;

    return Scaffold(
      body: Row(
        children: [
          // Sidebar
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: isCollapsed
                ? AdminTheme.sidebarCollapsedWidth
                : AdminTheme.sidebarWidth,
            child: _Sidebar(
              isCollapsed: isCollapsed,
              currentPath: currentPath,
              onToggle: () {
                ref.read(sidebarCollapsedProvider.notifier).state = !isCollapsed;
              },
            ),
          ),

          // Main content
          Expanded(
            child: Column(
              children: [
                // Top bar
                _TopBar(),

                // Page content
                Expanded(
                  child: child,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sidebar navigation
class _Sidebar extends ConsumerWidget {
  final bool isCollapsed;
  final String currentPath;
  final VoidCallback onToggle;

  const _Sidebar({
    required this.isCollapsed,
    required this.currentPath,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      color: AdminTheme.sidebarColor,
      child: Column(
        children: [
          // Logo header
          Container(
            height: 64,
            padding: EdgeInsets.symmetric(
              horizontal: isCollapsed ? 16 : 20,
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      'assets/icons/app_icon.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                if (!isCollapsed) ...[
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Shopistr',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const Divider(color: Colors.white12, height: 1),

          // Navigation items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                _NavItem(
                  icon: LucideIcons.layoutDashboard,
                  label: 'Dashboard',
                  path: AdminRoutes.dashboard,
                  currentPath: currentPath,
                  isCollapsed: isCollapsed,
                ),
                _NavItem(
                  icon: LucideIcons.package,
                  label: 'Products',
                  path: AdminRoutes.products,
                  currentPath: currentPath,
                  isCollapsed: isCollapsed,
                ),
                _NavItem(
                  icon: LucideIcons.layoutGrid,
                  label: 'Categories',
                  path: AdminRoutes.categories,
                  currentPath: currentPath,
                  isCollapsed: isCollapsed,
                ),
                _NavItem(
                  icon: LucideIcons.warehouse,
                  label: 'Inventory',
                  path: AdminRoutes.inventory,
                  currentPath: currentPath,
                  isCollapsed: isCollapsed,
                ),
                _NavItem(
                  icon: LucideIcons.shoppingBag,
                  label: 'Orders',
                  path: AdminRoutes.orders,
                  currentPath: currentPath,
                  isCollapsed: isCollapsed,
                ),
                _NavItem(
                  icon: LucideIcons.barChart3,
                  label: 'Analytics',
                  path: AdminRoutes.analytics,
                  currentPath: currentPath,
                  isCollapsed: isCollapsed,
                ),

                const SizedBox(height: 16),
                if (!isCollapsed)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'SETTINGS',
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),

                _NavItem(
                  icon: LucideIcons.settings,
                  label: 'Settings',
                  path: AdminRoutes.settings,
                  currentPath: currentPath,
                  isCollapsed: isCollapsed,
                ),
              ],
            ),
          ),

          // Collapse toggle
          const Divider(color: Colors.white12, height: 1),
          InkWell(
            onTap: onToggle,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment:
                    isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.end,
                children: [
                  Icon(
                    isCollapsed
                        ? LucideIcons.panelLeftOpen
                        : LucideIcons.panelLeftClose,
                    color: Colors.white54,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Navigation item
class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String path;
  final String currentPath;
  final bool isCollapsed;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.path,
    required this.currentPath,
    required this.isCollapsed,
  });

  bool get isActive {
    if (path == AdminRoutes.dashboard) {
      return currentPath == path;
    }
    return currentPath.startsWith(path);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isCollapsed ? 12 : 12,
        vertical: 2,
      ),
      child: Tooltip(
        message: isCollapsed ? label : '',
        preferBelow: false,
        waitDuration: const Duration(milliseconds: 500),
        child: Material(
          color: isActive ? Colors.white.withAlpha(20) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: () => context.go(path),
            borderRadius: BorderRadius.circular(8),
            hoverColor: Colors.white.withAlpha(10),
            child: Container(
              height: 44,
              padding: EdgeInsets.symmetric(
                horizontal: isCollapsed ? 0 : 12,
              ),
              child: Row(
                mainAxisAlignment:
                    isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: isActive ? Colors.white : Colors.white60,
                  ),
                  if (!isCollapsed) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          color: isActive ? Colors.white : Colors.white70,
                          fontSize: 14,
                          fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Top bar with search and user menu
class _TopBar extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adminUser = ref.watch(adminUserProvider);

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AdminTheme.surfaceColor,
        border: Border(
          bottom: BorderSide(color: AdminTheme.borderColor),
        ),
      ),
      child: Row(
        children: [
          // Search bar
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              height: 40,
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search products, orders...',
                  prefixIcon: const Icon(LucideIcons.search, size: 18),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AdminTheme.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AdminTheme.borderColor),
                  ),
                  filled: true,
                  fillColor: AdminTheme.backgroundColor,
                ),
              ),
            ),
          ),

          const Spacer(),

          // Notifications
          const NotificationBell(),

          const SizedBox(width: 8),

          // User menu
          PopupMenuButton<String>(
            offset: const Offset(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AdminTheme.borderColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: AdminTheme.secondaryColor,
                    child: Text(
                      adminUser?.displayName?.substring(0, 1).toUpperCase() ?? 'A',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    adminUser?.displayName ?? 'Admin',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(LucideIcons.chevronDown, size: 16),
                ],
              ),
            ),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(LucideIcons.user, size: 18),
                    SizedBox(width: 12),
                    Text('Profile'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(LucideIcons.settings, size: 18),
                    SizedBox(width: 12),
                    Text('Settings'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(LucideIcons.logOut, size: 18, color: Colors.red),
                    SizedBox(width: 12),
                    Text('Logout', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
            onSelected: (value) async {
              switch (value) {
                case 'logout':
                  await ref.read(adminAuthProvider.notifier).signOut();
                  if (context.mounted) {
                    context.go(AdminRoutes.login);
                  }
                  break;
                case 'settings':
                  context.go(AdminRoutes.settings);
                  break;
              }
            },
          ),
        ],
      ),
    );
  }
}
