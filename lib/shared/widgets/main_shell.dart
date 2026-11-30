import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/l10n/l10n.dart';
import 'package:wua_mobile/core/theme/theme_extensions.dart';
import 'package:wua_mobile/shared/widgets/double_swipe_to_exit.dart';
import 'package:wua_mobile/shared/widgets/floating_glass_nav_bar.dart';

/// Persistent shell container providing the floating bottom navigation bar.
/// Sourced directly from [BuildContext.colors] without manual isDark checks.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.child});

  final Widget child;

  int _calculateSelectedIndex(BuildContext context) {
    final config = GoRouter.of(context).routerDelegate.currentConfiguration;
    final location = config.lastOrNull?.matchedLocation ?? config.uri.path;
    final normalized = location.startsWith('/') ? location : '/$location';

    if (normalized.startsWith('/bills')) {
      return 1;
    }
    if (normalized.startsWith('/payments')) {
      return 2;
    }
    if (normalized.startsWith('/profile')) {
      return 3;
    }
    return 0; // Default to Dashboard (Home)
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/');
        break;
      case 1:
        context.go('/bills');
        break;
      case 2:
        context.go('/payments');
        break;
      case 3:
        context.go('/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: GoRouter.of(context).routerDelegate,
      builder: (context, _) {
        final colors = context.colors;
        final l10n = AppLocalizations.of(context);
        final selectedIndex = _calculateSelectedIndex(context);

        return DoubleSwipeToExit(
          child: Scaffold(
            backgroundColor: colors.background,
            extendBody: true,
            body: child,
            bottomNavigationBar: FloatingGlassNavBar(
              selectedIndex: selectedIndex,
              onItemSelected: (index) => _onItemTapped(index, context),
              items: [
                FloatingNavItem(
                  icon: Icons.grid_view_rounded,
                  label: l10n?.navDashboard ?? 'Dashboard',
                ),
                FloatingNavItem(
                  icon: Icons.credit_card_outlined,
                  label: l10n?.navBills ?? 'Bills',
                ),
                FloatingNavItem(
                  icon: Icons.receipt_long_rounded,
                  label: l10n?.navPayments ?? 'Payments',
                ),
                FloatingNavItem(
                  icon: Icons.person_outline_rounded,
                  label: l10n?.navProfile ?? 'Profile',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
