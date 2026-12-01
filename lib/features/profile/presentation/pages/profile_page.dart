import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/di/injection_container.dart';
import 'package:wua_mobile/core/l10n/l10n.dart';
import 'package:wua_mobile/core/router/route_names.dart';
import 'package:wua_mobile/core/services/services.dart';
import 'package:wua_mobile/core/theme/colors.dart';
import 'package:wua_mobile/core/theme/spacing.dart';
import 'package:wua_mobile/core/theme/theme_extensions.dart';
import 'package:wua_mobile/features/authentication/domain/entities/user_entity.dart';
import 'package:wua_mobile/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:wua_mobile/features/authentication/presentation/bloc/auth_event.dart';
import 'package:wua_mobile/features/authentication/presentation/bloc/auth_state.dart';
import 'package:wua_mobile/features/profile/presentation/widgets/app_settings_bottom_sheet.dart';
import 'package:wua_mobile/features/profile/presentation/widgets/change_password_bottom_sheet.dart';
import 'package:wua_mobile/features/profile/presentation/widgets/help_support_bottom_sheet.dart';
import 'package:wua_mobile/features/profile/presentation/widgets/my_profile_bottom_sheet.dart';
import 'package:wua_mobile/features/profile/presentation/widgets/profile_menu_item.dart';
import 'package:wua_mobile/features/profile/presentation/widgets/profile_skeleton.dart';
import 'package:wua_mobile/shared/widgets/wua_scaffold.dart';

/// Regional WUA Profile & Account management screen.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthBloc>(
      create: (context) => sl<AuthBloc>()..add(const AuthCheckRequested()),
      child: const _ProfilePageView(),
    );
  }
}

class _ProfilePageView extends StatefulWidget {
  const _ProfilePageView();

  @override
  State<_ProfilePageView> createState() => _ProfilePageViewState();
}

class _ProfilePageViewState extends State<_ProfilePageView> {
  UserEntity? _cachedUser;

  String _getInitials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed == 'N/A') return '-';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed
        .substring(0, trimmed.length > 2 ? 2 : trimmed.length)
        .toUpperCase();
  }

  Future<void> _showLogoutDialog(BuildContext context) async {
    final colors = context.colors;
    final l10n = context.l10n;
    final authBloc = context.read<AuthBloc>();

    final result = await showDialog<AuthState>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: (dlgContext, state) {
            if (state is AuthUnauthenticated || state is AuthFailure) {
              if (Navigator.of(dlgContext).canPop()) {
                Navigator.of(dlgContext).pop(state);
              }
            }
          },
          builder: (dlgContext, state) {
            final isLoading = state is AuthLoading;

            return PopScope(
              canPop: !isLoading,
              child: AlertDialog(
                backgroundColor: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                title: Text(
                  l10n.logoutConfirmTitle,
                  style: context.titleLarge.bold.withColor(colors.textPrimary),
                ),
                content: Text(
                  l10n.logoutConfirmMessage,
                  style: context.bodyMedium.regular.withColor(
                    colors.textSecondary,
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isLoading
                        ? null
                        : () => Navigator.of(dlgContext).pop(),
                    child: Text(
                      l10n.cancel,
                      style: TextStyle(color: colors.textSecondary),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: isLoading
                        ? null
                        : () => authBloc.add(const AuthLogoutRequested()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(l10n.logout),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );

    if (!context.mounted) return;

    if (result is AuthUnauthenticated) {
      // Navigate only after logout finishes clearing tokens so AppRouter._guard
      // sees hasToken() == false and stays on /login instead of bouncing to /.
      GoRouter.maybeOf(context)?.goNamed(RouteNames.login);
    } else if (result is AuthFailure) {
      SnackBarService.showError(result.message, context: context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is AuthAuthenticated) {
          _cachedUser = state.user;
        }
        final user = state is AuthAuthenticated ? state.user : _cachedUser;
        final displayName = user?.name.isNotEmpty == true ? user!.name : 'N/A';
        final initials = _getInitials(displayName);
        final roleLabel = user != null
            ? (user.roles.isNotEmpty
                  ? user.roles.first
                  : user.role.name.toUpperCase())
            : 'N/A';
        final organizationLabel = user?.village?.isNotEmpty == true
            ? '${user!.village!} WUA${user.societyId != null ? ' (#${user.societyId})' : ''}'
            : (user?.societyId != null
                  ? 'WUA Society #${user!.societyId}'
                  : 'N/A');

        return WuaScaffold(
          title: 'Profile',
          useSafeArea: true,
          safeAreaBottom: false,
          padding: EdgeInsets.zero,
          scrollable: true,
          systemUiOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: colors.headerBackground,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 28),

              // 1. Avatar Circle & Farmer Details
              if (user == null &&
                  (state is AuthInitial || state is AuthLoading))
                const ProfileHeroSkeleton()
              else
                _ProfileHeroAvatar(
                  initials: initials,
                  displayName: displayName,
                  roleLabel: roleLabel,
                  organizationLabel: organizationLabel,
                ),

              const SizedBox(height: 24),

              // 2. Menu Options Card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Container(
                  decoration: BoxDecoration(
                    color: colors.cardBackground,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: colors.cardBorder),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Column(
                      children: [
                        // My Profile
                        ProfileMenuItem(
                          icon: Icons.person_outline_rounded,
                          title: 'My Profile',
                          onTap: () =>
                              MyProfileBottomSheet.show(context, user: user),
                        ),

                        // My Farm & Land
                        ProfileMenuItem(
                          icon: Icons.agriculture_rounded,
                          title: context.l10n.myFarmAndLand,
                          onTap: () => context.push('/${RouteNames.myFarm}'),
                        ),

                        // Account Ledger
                        ProfileMenuItem(
                          icon: Icons.account_balance_wallet_outlined,
                          title: context.l10n.accountLedger,
                          onTap: () => context.push('/${RouteNames.ledger}'),
                        ),

                        // Water Rate Card
                        ProfileMenuItem(
                          icon: Icons.water_drop_outlined,
                          title: context.l10n.waterRateCard,
                          onTap: () =>
                              context.push('/${RouteNames.waterRates}'),
                        ),

                        // WUA Directory
                        ProfileMenuItem(
                          icon: Icons.groups_outlined,
                          title: context.l10n.wuaDirectoryAndBank,
                          onTap: () =>
                              context.push('/${RouteNames.wuaDirectory}'),
                        ),

                        // Documents & KYC
                        ProfileMenuItem(
                          icon: Icons.folder_shared_outlined,
                          title: context.l10n.documentsAndKyc,
                          onTap: () =>
                              context.push('/${RouteNames.documents}'),
                        ),

                        // Change Password
                        ProfileMenuItem(
                          icon: Icons.lock_outline_rounded,
                          title: 'Change Password',
                          onTap: () => ChangePasswordBottomSheet.show(context),
                        ),

                        // Language / भाषा
                        ValueListenableBuilder<Locale?>(
                          valueListenable: appLocaleNotifier,
                          builder: (context, currentLocale, _) {
                            final isMarathi =
                                currentLocale?.languageCode == 'mr' ||
                                currentLocale?.languageCode == 'hi';
                            return ProfileMenuItem(
                              icon: Icons.language_rounded,
                              title: 'Language / भाषा',
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isMarathi ? 'मराठी' : 'English',
                                    style: context.bodySmall.medium.withColor(
                                      colors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                    color: colors.textSecondary.withValues(
                                      alpha: 0.6,
                                    ),
                                  ),
                                ],
                              ),
                              onTap: () => context.toggleLocale(),
                            );
                          },
                        ),

                        // Notifications
                        ProfileMenuItem(
                          icon: Icons.notifications_none_rounded,
                          title: context.l10n.notifications,
                          onTap: () {
                            try {
                              context.pushNamed(RouteNames.notifications);
                            } catch (_) {
                              context.push('/notifications');
                            }
                          },
                        ),

                        // App Settings
                        ProfileMenuItem(
                          icon: Icons.settings_outlined,
                          title: context.l10n.appSettings,
                          onTap: () => AppSettingsBottomSheet.show(context),
                        ),

                        // Help & Support
                        ProfileMenuItem(
                          icon: Icons.help_outline_rounded,
                          title: context.l10n.helpAndSupport,
                          onTap: () => HelpSupportBottomSheet.show(context),
                        ),

                        // Logout
                        ProfileMenuItem(
                          icon: Icons.logout_rounded,
                          iconColor: const Color(0xFFEF4444),
                          title: context.l10n.logout,
                          titleColor: const Color(0xFFEF4444),
                          trailing: const SizedBox.shrink(),
                          showDivider: false,
                          onTap: () => unawaited(_showLogoutDialog(context)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom spacing for floating navigation bar
              const SizedBox(height: 104),
            ],
          ),
        );
      },
    );
  }
}

class _ProfileHeroAvatar extends StatelessWidget {
  const _ProfileHeroAvatar({
    required this.initials,
    required this.displayName,
    required this.roleLabel,
    required this.organizationLabel,
  });

  final String initials;
  final String displayName;
  final String roleLabel;
  final String organizationLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      children: [
        // Circular Avatar
        Container(
          width: 92,
          height: 92,
          decoration: const BoxDecoration(
            color: Color(0xFFE2EEF1),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              initials,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Color(0xFF2C4A56),
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Farmer Name
        Text(
          displayName,
          style: context.titleMedium.bold
              .withColor(colors.textPrimary)
              .copyWith(fontSize: 18),
        ),
        const SizedBox(height: 4),

        // WUA Role
        Text(
          roleLabel,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF6B8B9B),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),

        // Association & Sub-basin location
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            organizationLabel,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: colors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
