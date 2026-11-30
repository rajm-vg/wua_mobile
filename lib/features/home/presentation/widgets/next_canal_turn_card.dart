import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/l10n/l10n.dart';
import 'package:wua_mobile/core/router/route_names.dart';
import 'package:wua_mobile/core/theme/radius.dart';
import 'package:wua_mobile/core/theme/spacing.dart';
import 'package:wua_mobile/core/theme/theme_extensions.dart';
import 'package:wua_mobile/features/water_usage/domain/entities/water_usage_entity.dart';

/// Next Canal Turn • Wari scheduling card with mint border, timeline CTA, and outlet flow metrics.
/// All colors sourced declaratively from [BuildContext.colors] without manual isDark checks.
class NextCanalTurnCard extends StatelessWidget {
  const NextCanalTurnCard({
    super.key,
    this.turn,
    this.isEmpty = false,
  });

  final IrrigationTurnEntity? turn;
  final bool isEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

    if (isEmpty || turn == null) {
      return Container(
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: colors.turnCardBorder,
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.cardShadow,
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: colors.surfaceVariant,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.water_drop_outlined,
                size: 36,
                color: colors.turnCardTitle,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.noTurnsFound,
              style: context.titleSmall.bold.withColor(colors.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              'No upcoming canal turns scheduled for this rotation period.',
              textAlign: TextAlign.center,
              style: context.caption.withColor(colors.textSecondary),
            ),
          ],
        ),
      );
    }

    final scheduleDateText = turn!.formattedDate.isNotEmpty
        ? turn!.formattedDate
        : 'N/A';

    final days = turn!.scheduledStartTime.difference(DateTime.now()).inDays;

    final badgeText = days > 0
        ? 'In $days Days'
        : (days == 0 ? 'Today' : TurnStatus.toLabel(turn!.status));

    final durationText = turn!.formattedTimeRange.isNotEmpty
        ? turn!.formattedTimeRange
        : 'N/A';

    final gateText = turn!.gateNo.isNotEmpty ? turn!.gateNo : 'N/A';

    final outletText = turn!.outletNo.isNotEmpty
        ? 'Outlet No. ${turn!.outletNo} • ${turn!.dischargeCusecs.toStringAsFixed(0)} Cusecs Flow'
        : 'N/A';

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.turnCardBorder,
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Status Dot + Title + "In 2 Days" Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: Color(0xFF00C853),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    l10n.nextCanalTurnTitle,
                    style: context.labelMedium.extraBold.withColor(
                      colors.turnCardTitle,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.turnCardBadgeBg,
                  borderRadius: AppRadius.borderRadiusFull,
                ),
                child: Text(
                  badgeText,
                  style: context.labelSmall.bold.withColor(
                    colors.turnCardBadgeText,
                  ).withSize(11),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),
          Divider(
            color: colors.divider,
            height: 1,
          ),
          const SizedBox(height: AppSpacing.sm),

          // Date & Timeline CTA
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    size: 22,
                    color: colors.turnCardTitle,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    scheduleDateText,
                    style: context.titleMedium.bold.withColor(
                      colors.textPrimary,
                    ).withSize(17),
                  ),
                ],
              ),
              OutlinedButton(
                onPressed: () => context.push(RouteNames.waterUsage),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: colors.turnCardTimelineBorder,
                    width: 1.2,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.borderRadiusFull,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.timeline,
                      style: context.labelSmall.bold.withColor(
                        colors.turnCardTimelineText,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: colors.turnCardTimelineText,
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.xs),

          // Duration Row
          Row(
            children: [
              Icon(
                Icons.access_time_rounded,
                size: 18,
                color: colors.turnCardTitle,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                durationText,
                style: context.bodyMedium.medium.withColor(
                  colors.textPrimary,
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          // Gate & Outlet Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  borderRadius: AppRadius.borderRadiusXs,
                  border: Border.all(
                    color: colors.cardBorder,
                  ),
                ),
                child: Text(
                  gateText,
                  style: context.labelSmall.bold.withColor(
                    colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  outletText,
                  style: context.caption.medium.withColor(
                    colors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
