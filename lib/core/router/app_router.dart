import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/logger/app_logger.dart';
import 'package:wua_mobile/core/router/route_names.dart';
import 'package:wua_mobile/core/storage/secure_storage_service.dart';
import 'package:wua_mobile/features/authentication/authentication.dart';
import 'package:wua_mobile/features/bills/bills.dart';
import 'package:wua_mobile/features/farmer_services/presentation/pages/farmer_documents_page.dart';
import 'package:wua_mobile/features/farmer_services/presentation/pages/farmer_ledger_page.dart';
import 'package:wua_mobile/features/farmer_services/presentation/pages/my_farm_page.dart';
import 'package:wua_mobile/features/farmer_services/presentation/pages/water_rates_page.dart';
import 'package:wua_mobile/features/farmer_services/presentation/pages/wua_directory_page.dart';
import 'package:wua_mobile/features/home/home.dart';
import 'package:wua_mobile/features/notifications/notifications.dart';
import 'package:wua_mobile/features/payments/payments.dart';
import 'package:wua_mobile/features/profile/profile.dart';
import 'package:wua_mobile/features/splash/splash.dart';
import 'package:wua_mobile/features/water_usage/water_usage.dart';
import 'package:wua_mobile/shared/widgets/widgets.dart';

class _AuthRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Application router configuration using go_router.
///
/// Features:
/// - Auth-guarded routes via [redirect]
/// - Named routes for type-safe navigation
/// - Deep link ready
/// - Centralized navigation logging
class AppRouter {
  AppRouter({required this._secureStorage});
  final SecureStorageService _secureStorage;
  final _AuthRefreshNotifier _authRefreshNotifier = _AuthRefreshNotifier();

  /// Re-evaluates route guards when authentication state changes.
  void refresh() => _authRefreshNotifier.notify();

  late final GoRouter router = GoRouter(
    initialLocation: '/splash',
    debugLogDiagnostics: true,
    refreshListenable: _authRefreshNotifier,
    redirect: _guard,
    routes: [
      // ─── Splash / Onboarding ────────────────────────────────
      GoRoute(
        path: '/splash',
        name: RouteNames.splash,
        builder: (context, state) => const AnimatedSplashPage(),
      ),
      GoRoute(
        path: '/onboarding',
        name: RouteNames.onboarding,
        builder: (context, state) =>
            const _PlaceholderPage(title: 'Onboarding'),
      ),

      // ─── Auth Routes ───────────────────────────────────────
      GoRoute(
        path: '/login',
        name: RouteNames.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        name: RouteNames.register,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/forgot-password',
        name: RouteNames.forgotPassword,
        builder: (context, state) => const ForgotPasswordPage(),
      ),

      // ─── Easebuzz Payment Checkout ────────────────────────────────────────
      GoRoute(
        path: '/payments/checkout',
        name: RouteNames.paymentCheckout,
        builder: (context, state) {
          final bill = state.extra is BillEntity
              ? state.extra as BillEntity
              : null;
          final initialMethod = state.uri.queryParameters['method'];
          return PaymentCheckoutPage(bill: bill, initialMethod: initialMethod);
        },
      ),

      // ─── Main Shell (authenticated) ────────────────────────
      ShellRoute(
        builder: (context, state, child) {
          return MainShell(child: child);
        },
        routes: [
          GoRoute(
            path: '/',
            name: RouteNames.home,
            builder: (context, state) => const HomePage(),
            routes: [
              // Profile
              GoRoute(
                path: 'profile',
                name: RouteNames.profile,
                builder: (context, state) => const ProfilePage(),
              ),

              // Bills
              GoRoute(
                path: 'bills',
                name: RouteNames.bills,
                builder: (context, state) => const BillsPage(),
                routes: [
                  GoRoute(
                    path: ':id',
                    name: RouteNames.billDetail,
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      final initialBill = state.extra is BillEntity
                          ? state.extra as BillEntity
                          : null;
                      return BillDetailPage(
                        billId: id,
                        initialBill: initialBill,
                      );
                    },
                  ),
                ],
              ),

              // Payments
              GoRoute(
                path: 'payments',
                name: RouteNames.payments,
                builder: (context, state) => const PaymentsPage(),
                routes: [
                  GoRoute(
                    path: ':id',
                    redirect: (context, state) {
                      final id = state.pathParameters['id'];
                      if (id == 'checkout' ||
                          id == 'upi-app' ||
                          id == 'gateway') {
                        return '/payments/checkout?${state.uri.query}';
                      }
                      return null;
                    },
                    name: RouteNames.paymentDetail,
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      final initialPayment = state.extra is PaymentEntity
                          ? state.extra as PaymentEntity
                          : null;
                      return PaymentDetailPage(
                        paymentId: id,
                        initialPayment: initialPayment,
                      );
                    },
                  ),
                ],
              ),

              // Notifications
              GoRoute(
                path: 'notifications',
                name: RouteNames.notifications,
                builder: (context, state) => const NotificationsPage(),
              ),

              // Water Usage
              GoRoute(
                path: 'water-usage',
                name: RouteNames.waterUsage,
                builder: (context, state) => const WaterUsagePage(),
              ),

              // Farmer Services
              GoRoute(
                path: 'my-farm',
                name: RouteNames.myFarm,
                builder: (context, state) => const MyFarmPage(),
              ),
              GoRoute(
                path: 'ledger',
                name: RouteNames.ledger,
                builder: (context, state) => const FarmerLedgerPage(),
              ),
              GoRoute(
                path: 'water-rates',
                name: RouteNames.waterRates,
                builder: (context, state) => const WaterRatesPage(),
              ),
              GoRoute(
                path: 'wua-directory',
                name: RouteNames.wuaDirectory,
                builder: (context, state) => const WuaDirectoryPage(),
              ),
              GoRoute(
                path: 'documents',
                name: RouteNames.documents,
                builder: (context, state) => const FarmerDocumentsPage(),
              ),
            ],
          ),
          GoRoute(path: '/home', redirect: (context, state) => '/'),
        ],
      ),
    ],
    errorBuilder: (context, state) =>
        _PlaceholderPage(title: '404 – ${state.uri}'),
  );

  /// Route guard: redirects unauthenticated users to login.
  Future<String?> _guard(BuildContext context, GoRouterState state) async {
    final isLoggedIn = await _secureStorage.hasToken();
    final isAuthRoute =
        state.matchedLocation == '/login' ||
        state.matchedLocation == '/register' ||
        state.matchedLocation == '/forgot-password' ||
        state.matchedLocation == '/splash' ||
        state.matchedLocation == '/onboarding';

    AppLogger.navigation(
      'Guard: path=${state.matchedLocation}, isLoggedIn=$isLoggedIn',
    );

    if (!isLoggedIn && !isAuthRoute) {
      return '/login';
    }

    if (isLoggedIn && isAuthRoute && state.matchedLocation != '/splash') {
      return '/';
    }

    return null;
  }
}

/// Temporary placeholder used during architecture setup.
/// Each feature module will replace these with real pages.
class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return WuaScaffold(
      title: title,
      showLanguageToggle: true,
      body: Center(
        child: Text(title, style: Theme.of(context).textTheme.headlineMedium),
      ),
    );
  }
}
