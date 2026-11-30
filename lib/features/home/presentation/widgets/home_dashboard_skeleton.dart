import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/theme/spacing.dart';
import 'package:wua_mobile/core/theme/theme_extensions.dart';
import 'package:wua_mobile/shared/widgets/shimmer.dart';

/// Shimmer placeholder matching [PaniPattiBillCard] on the Home dashboard.
class HomeBillCardSkeleton extends StatelessWidget {
  const HomeBillCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ShimmerCard(
      borderRadius: BorderRadius.circular(20),
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerContainer(
                width: 120,
                height: 22,
                borderRadius: BorderRadius.all(Radius.circular(11)),
              ),
              ShimmerContainer(
                width: 84,
                height: 22,
                borderRadius: BorderRadius.all(Radius.circular(11)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const ShimmerText(width: 110, height: 12),
          const SizedBox(height: 6),
          const ShimmerContainer(
            width: 145,
            height: 30,
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          const SizedBox(height: 6),
          const ShimmerText(width: 190, height: 13),
          const SizedBox(height: AppSpacing.md),
          Divider(color: colors.divider, height: 1),
          const SizedBox(height: AppSpacing.md),
          const ShimmerContainer(
            width: double.infinity,
            height: 44,
            borderRadius: BorderRadius.all(Radius.circular(14)),
          ),
        ],
      ),
    );
  }
}

/// Shimmer placeholder matching [WaterMetricsRow] on the Home dashboard.
class HomeMetricsRowSkeleton extends StatelessWidget {
  const HomeMetricsRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: _MetricTileSkeleton()),
        SizedBox(width: AppSpacing.sm),
        Expanded(child: _MetricTileSkeleton()),
      ],
    );
  }
}

class _MetricTileSkeleton extends StatelessWidget {
  const _MetricTileSkeleton();

  @override
  Widget build(BuildContext context) {
    return ShimmerCard(
      borderRadius: BorderRadius.circular(18),
      margin: EdgeInsets.zero,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ShimmerCircle(size: 32),
              SizedBox(width: 8),
              Expanded(child: ShimmerText(height: 12)),
            ],
          ),
          SizedBox(height: AppSpacing.sm),
          ShimmerContainer(
            width: 88,
            height: 22,
            borderRadius: BorderRadius.all(Radius.circular(6)),
          ),
          SizedBox(height: 6),
          ShimmerText(width: 72, height: 11),
        ],
      ),
    );
  }
}

/// Shimmer placeholder matching [RecentActivityCard] on the Home dashboard.
class HomeRecentActivitySkeleton extends StatelessWidget {
  const HomeRecentActivitySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerCard(
      borderRadius: BorderRadius.circular(20),
      margin: EdgeInsets.zero,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerText(width: 120, height: 14),
              ShimmerContainer(
                width: 72,
                height: 22,
                borderRadius: BorderRadius.all(Radius.circular(11)),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.md),
          Row(
            children: [
              ShimmerCircle(size: 40),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerText(width: 140, height: 14),
                    SizedBox(height: 6),
                    ShimmerText(width: 100, height: 12),
                  ],
                ),
              ),
              ShimmerContainer(
                width: 68,
                height: 20,
                borderRadius: BorderRadius.all(Radius.circular(6)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
