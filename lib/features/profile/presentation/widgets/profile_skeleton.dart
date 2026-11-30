import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/theme/spacing.dart';
import 'package:wua_mobile/shared/widgets/shimmer.dart';

/// Shimmer placeholder matching the hero avatar block on [ProfilePage].
class ProfileHeroSkeleton extends StatelessWidget {
  const ProfileHeroSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Shimmer(
        child: Column(
          children: [
            ShimmerCircle(size: 92),
            SizedBox(height: 14),
            ShimmerContainer(
              width: 160,
              height: 22,
              borderRadius: BorderRadius.all(Radius.circular(8)),
            ),
            SizedBox(height: 8),
            ShimmerContainer(
              width: 96,
              height: 22,
              borderRadius: BorderRadius.all(Radius.circular(11)),
            ),
            SizedBox(height: 8),
            ShimmerText(width: 140, height: 13),
          ],
        ),
      ),
    );
  }
}
