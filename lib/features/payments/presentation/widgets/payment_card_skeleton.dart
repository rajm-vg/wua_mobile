import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/theme/spacing.dart';
import 'package:wua_mobile/shared/widgets/widgets.dart';

/// Shimmer skeleton card displayed while payments are loading.
class PaymentCardSkeleton extends StatelessWidget {
  const PaymentCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerCard(
      borderRadius: BorderRadius.circular(20),
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerContainer(
                width: 130,
                height: 16,
                borderRadius: BorderRadius.all(Radius.circular(6)),
              ),
              ShimmerContainer(
                width: 80,
                height: 22,
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerContainer(
                    width: 90,
                    height: 26,
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  SizedBox(height: 6),
                  ShimmerContainer(
                    width: 150,
                    height: 14,
                    borderRadius: BorderRadius.all(Radius.circular(6)),
                  ),
                ],
              ),
              ShimmerContainer(
                width: 90,
                height: 36,
                borderRadius: BorderRadius.all(Radius.circular(16)),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerText(width: 100, height: 12),
              ShimmerText(width: 80, height: 12),
            ],
          ),
        ],
      ),
    );
  }
}

/// Full-screen shimmer skeleton matching [PaymentsPage] loaded layout:
/// summary banner + search & filter bar + filter chips + payment cards.
class PaymentsPageSkeleton extends StatelessWidget {
  const PaymentsPageSkeleton({super.key});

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
              ShimmerText(width: 120, height: 13),
              SizedBox(height: 8),
              ShimmerContainer(
                width: 150,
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

        // Search + filter button row skeleton
        const Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: ShimmerCard(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 14,
                  ),
                  margin: EdgeInsets.zero,
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  child: Row(
                    children: [
                      ShimmerCircle(size: 20),
                      SizedBox(width: AppSpacing.sm),
                      ShimmerText(width: 160, height: 14),
                    ],
                  ),
                ),
              ),
              SizedBox(width: AppSpacing.sm),
              ShimmerCard(
                padding: EdgeInsets.all(14),
                margin: EdgeInsets.zero,
                borderRadius: BorderRadius.all(Radius.circular(16)),
                child: ShimmerCircle(size: 20),
              ),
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
                  width: 84,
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
                  width: 70,
                  height: 32,
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
              ],
            ),
          ),
        ),

        const PaymentCardSkeleton(),
        const PaymentCardSkeleton(),
        const PaymentCardSkeleton(),
      ],
    );
  }
}
