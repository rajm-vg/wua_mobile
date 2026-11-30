import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/theme/spacing.dart';
import 'package:wua_mobile/core/theme/theme_extensions.dart';
import 'package:wua_mobile/shared/widgets/widgets.dart';

/// Shimmer skeleton card displayed while bills are loading.
class BillCardSkeleton extends StatelessWidget {
  const BillCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ShimmerCard(
      borderRadius: BorderRadius.circular(20),
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerContainer(
                width: 140,
                height: 18,
                borderRadius: BorderRadius.all(Radius.circular(8)),
              ),
              ShimmerContainer(
                width: 70,
                height: 24,
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Middle Amount Row
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerContainer(
                    width: 100,
                    height: 28,
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  SizedBox(height: 6),
                  ShimmerContainer(
                    width: 180,
                    height: 14,
                    borderRadius: BorderRadius.all(Radius.circular(6)),
                  ),
                ],
              ),
              ShimmerContainer(
                width: 90,
                height: 38,
                borderRadius: BorderRadius.all(Radius.circular(16)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(color: colors.divider, height: 1),
          const SizedBox(height: AppSpacing.sm),

          // Bottom Breakdown Skeleton
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              ShimmerContainer(
                width: 70,
                height: 16,
                borderRadius: BorderRadius.all(Radius.circular(6)),
              ),
              ShimmerContainer(
                width: 70,
                height: 16,
                borderRadius: BorderRadius.all(Radius.circular(6)),
              ),
              ShimmerContainer(
                width: 70,
                height: 16,
                borderRadius: BorderRadius.all(Radius.circular(6)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Full-screen shimmer skeleton matching [BillsPage] loaded layout:
/// summary banner + search bar + filter chips + bill cards.
class BillsPageSkeleton extends StatelessWidget {
  const BillsPageSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        96,
      ),
      children: [
        // Summary card skeleton
        ShimmerCard(
          borderRadius: BorderRadius.circular(20),
          margin: const EdgeInsets.only(bottom: AppSpacing.md),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerText(width: 130, height: 13),
              SizedBox(height: 8),
              ShimmerContainer(
                width: 160,
                height: 32,
                borderRadius: BorderRadius.all(Radius.circular(8)),
              ),
              SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: ShimmerContainer(
                      height: 44,
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                  ),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ShimmerContainer(
                      height: 44,
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                  ),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ShimmerContainer(
                      height: 44,
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Search field skeleton
        const ShimmerCard(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          margin: EdgeInsets.only(bottom: AppSpacing.sm),
          borderRadius: BorderRadius.all(Radius.circular(16)),
          child: Row(
            children: [
              ShimmerCircle(size: 20),
              SizedBox(width: AppSpacing.sm),
              ShimmerText(width: 180, height: 14),
            ],
          ),
        ),

        // Filter chips row
        const Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.md),
          child: Shimmer(
            child: Row(
              children: [
                ShimmerContainer(
                  width: 60,
                  height: 32,
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
                SizedBox(width: 8),
                ShimmerContainer(
                  width: 78,
                  height: 32,
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
                SizedBox(width: 8),
                ShimmerContainer(
                  width: 78,
                  height: 32,
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
                SizedBox(width: 8),
                ShimmerContainer(
                  width: 64,
                  height: 32,
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
              ],
            ),
          ),
        ),

        const BillCardSkeleton(),
        const BillCardSkeleton(),
        const BillCardSkeleton(),
      ],
    );
  }
}
