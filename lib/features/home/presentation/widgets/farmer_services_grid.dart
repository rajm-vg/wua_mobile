import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/l10n/l10n.dart';
import 'package:wua_mobile/core/router/route_names.dart';
import 'package:wua_mobile/core/services/services.dart';
import 'package:wua_mobile/core/theme/colors.dart';
import 'package:wua_mobile/core/theme/radius.dart';
import 'package:wua_mobile/core/theme/spacing.dart';
import 'package:wua_mobile/core/theme/theme_extensions.dart';

class _ServiceItem {
  const _ServiceItem({
    required this.title,
    required this.icon,
    required this.iconBgColor,
    this.route,
    this.comingSoonMessage,
  });

  final String title;
  final IconData icon;
  final Color iconBgColor;
  final String? route;
  final String? comingSoonMessage;
}

/// 4-column quick action grid matching the regional WUA Farmer Services row.
/// Sourced directly from [BuildContext.colors] without manual isDark checks.
class FarmerServicesGrid extends StatelessWidget {
  const FarmerServicesGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final services = [
      _ServiceItem(
        title: l10n.payBill,
        icon: Icons.credit_card_rounded,
        iconBgColor: AppColors.headerTeal,
        route: '/${RouteNames.bills}',
      ),
      _ServiceItem(
        title: l10n.canalWari,
        icon: Icons.schedule_rounded,
        iconBgColor: AppColors.canalGreen,
        route: '/${RouteNames.waterUsage}',
      ),
      _ServiceItem(
        title: l10n.allBills,
        icon: Icons.description_rounded,
        iconBgColor: const Color(0xFFE65100),
        route: '/${RouteNames.bills}',
      ),
      _ServiceItem(
        title: l10n.myFarm,
        icon: Icons.agriculture_rounded,
        iconBgColor: const Color(0xFF0288D1),
        route: '/${RouteNames.myFarm}',
      ),
    ];

    final moreServices = [
      _ServiceItem(
        title: l10n.ledgerShort,
        icon: Icons.account_balance_wallet_rounded,
        iconBgColor: const Color(0xFF5E35B1),
        route: '/${RouteNames.ledger}',
      ),
      _ServiceItem(
        title: l10n.waterRatesShort,
        icon: Icons.water_drop_outlined,
        iconBgColor: const Color(0xFF00838F),
        comingSoonMessage: l10n.waterRatesComingSoon,
      ),
      _ServiceItem(
        title: l10n.directoryShort,
        icon: Icons.groups_rounded,
        iconBgColor: const Color(0xFF2E7D32),
        route: '/${RouteNames.wuaDirectory}',
      ),
      _ServiceItem(
        title: l10n.documentsShort,
        icon: Icons.folder_shared_rounded,
        iconBgColor: const Color(0xFF6D4C41),
        comingSoonMessage: l10n.documentsComingSoon,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.farmerServices, style: context.badgeText),
        const SizedBox(height: AppSpacing.sm),
        _buildRow(context, services),
        const SizedBox(height: AppSpacing.sm),
        _buildRow(context, moreServices),
      ],
    );
  }

  Widget _buildRow(BuildContext context, List<_ServiceItem> items) {
    final colors = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: items.map((service) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Material(
              color: colors.serviceCardBg,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () {
                  if (service.comingSoonMessage != null) {
                    SnackBarService.showInfo(
                      service.comingSoonMessage!,
                      context: context,
                    );
                  } else if (service.route != null) {
                    context.push(service.route!);
                  }
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.md,
                    horizontal: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.serviceCardBorder),
                    boxShadow: [
                      BoxShadow(
                        color: colors.serviceCardShadow,
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: service.iconBgColor,
                          borderRadius: AppRadius.borderRadiusMd,
                          boxShadow: [
                            BoxShadow(
                              color: service.iconBgColor.withValues(
                                alpha: 0.35,
                              ),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          service.icon,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        service.title,
                        style: context.labelSmall.bold.withColor(
                          colors.serviceTitle,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
