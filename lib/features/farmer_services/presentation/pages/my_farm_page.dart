import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/di/injection_container.dart';
import 'package:wua_mobile/core/l10n/l10n.dart';
import 'package:wua_mobile/core/theme/colors.dart';
import 'package:wua_mobile/core/theme/spacing.dart';
import 'package:wua_mobile/core/theme/theme_extensions.dart';
import 'package:wua_mobile/features/farmer_services/data/datasources/farmer_services_remote_datasource.dart';
import 'package:wua_mobile/features/farmer_services/data/models/farm_details_model.dart';
import 'package:wua_mobile/features/farmer_services/data/services/current_user_helper.dart';
import 'package:wua_mobile/shared/widgets/shimmer.dart';
import 'package:wua_mobile/shared/widgets/wua_scaffold.dart';

/// Dedicated "My Farm, Land & Family" screen backed by
/// `/api/society-farmers/{id}`, `/api/farm-details`, and `/api/family-details`.
class MyFarmPage extends StatefulWidget {
  const MyFarmPage({super.key, this.remoteDataSource});

  final FarmerServicesRemoteDataSource? remoteDataSource;

  @override
  State<MyFarmPage> createState() => _MyFarmPageState();
}

class _MyFarmPageState extends State<MyFarmPage> {
  bool _isLoading = true;
  String? _error;
  SocietyFarmerProfileModel? _profile;
  List<FarmDetailsModel> _farms = const [];
  List<FamilyMemberModel> _family = const [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final remote =
          widget.remoteDataSource ?? sl<FarmerServicesRemoteDataSource>();
      final user = await resolveCurrentUser(context);
      final memberId = resolveFarmerMemberId(user);

      if (memberId == null) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _error = 'Farmer member profile is not linked to this account.';
        });
        return;
      }

      final results = await Future.wait([
        remote.getFarmerProfile(memberId),
        remote.getFarmDetails(memberId),
        remote.getFamilyDetails(memberId),
      ]);

      if (!mounted) return;
      setState(() {
        _profile = results[0] as SocietyFarmerProfileModel?;
        _farms = results[1] as List<FarmDetailsModel>;
        _family = results[2] as List<FamilyMemberModel>;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = formatServiceError(e, 'Unable to load farm & family records.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return WuaScaffold(
      title: l10n.myFarmAndLand,
      subtitle: l10n.plotRecordsAndFamily,
      showBackButton: true,
      scrollable: true,
      onRefresh: _loadData,
      errorMessage: _error,
      onRetry: _loadData,
      body: _isLoading
          ? _buildSkeleton()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_profile != null) ...[
                  _buildFarmerOverviewCard(context, _profile!),
                  const SizedBox(height: AppSpacing.md),
                ],
                _SectionTitle(
                  title: l10n.landAndSurveyPlots(_farms.length),
                  icon: Icons.landscape_rounded,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_farms.isEmpty)
                  _EmptyInfoCard(
                    message: l10n.noPlotRecordsFound,
                  )
                else
                  ..._farms.map((f) => _FarmPlotCard(farm: f)),
                const SizedBox(height: AppSpacing.md),
                _SectionTitle(
                  title: l10n.familyAndNominees(_family.length),
                  icon: Icons.family_restroom_rounded,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_family.isEmpty)
                  _EmptyInfoCard(
                    message: l10n.noFamilyRecordsAvailable,
                  )
                else
                  ..._family.map((m) => _FamilyMemberCard(member: m)),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
    );
  }

  Widget _buildSkeleton() {
    return const Column(
      children: [
        ShimmerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerText(width: 150, height: 18),
              SizedBox(height: 10),
              ShimmerText(width: 220, height: 14),
              SizedBox(height: 10),
              ShimmerContainer(width: double.infinity, height: 48),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.md),
        ShimmerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerText(width: 120, height: 16),
              SizedBox(height: 8),
              ShimmerText(width: 180, height: 14),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFarmerOverviewCard(
    BuildContext context,
    SocietyFarmerProfileModel p,
  ) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.agriculture_rounded,
                color: AppColors.canalGreen,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  p.name,
                  style: context.titleMedium.bold.withColor(colors.textPrimary),
                ),
              ),
              if (p.registrationNo != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.canalGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    p.registrationNo!,
                    style: context.caption.bold.withColor(AppColors.canalGreen),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _InfoChip(
                label: context.l10n.surveyNo,
                value: p.surveyNo ?? 'N/A',
              ),
              _InfoChip(
                label: context.l10n.totalArea,
                value: '${p.farmArea.toStringAsFixed(2)} ${context.l10n.acresUnit}',
              ),
              _InfoChip(
                label: context.l10n.primaryCrop,
                value: p.typeOfCrop ?? 'N/A',
              ),
              _InfoChip(
                label: context.l10n.irrigation,
                value: p.irrigationMethod ?? 'N/A',
              ),
              _InfoChip(
                label: context.l10n.waterSource,
                value: p.waterSource ?? 'N/A',
              ),
              _InfoChip(
                label: context.l10n.villageLabel,
                value: p.village ?? 'N/A',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.canalGreen),
        const SizedBox(width: 8),
        Text(
          title,
          style: context.titleSmall.bold.withColor(colors.textPrimary),
        ),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: context.caption.withSize(11)),
        Text(
          value,
          style: context.bodySmall.semiBold.withColor(colors.textPrimary),
        ),
      ],
    );
  }
}

class _FarmPlotCard extends StatelessWidget {
  const _FarmPlotCard({required this.farm});

  final FarmDetailsModel farm;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Survey / Gat: ${farm.surveyNo ?? 'N/A'}',
                style: context.labelLarge.bold.withColor(colors.textPrimary),
              ),
              Text(
                '${farm.area.toStringAsFixed(2)} Acres',
                style: context.labelMedium.bold.withColor(AppColors.canalGreen),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Village: ${farm.village ?? 'N/A'}  •  Source: ${farm.source ?? 'Canal'}',
            style: context.caption.withColor(colors.textSecondary),
          ),
          if (farm.rateType != null || farm.motor != null) ...[
            const SizedBox(height: 4),
            Text(
              'Rate Type: ${farm.rateType ?? 'Standard'}${farm.motor != null ? '  •  Motor: ${farm.motor} HP' : ''}',
              style: context.caption.withColor(colors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _FamilyMemberCard extends StatelessWidget {
  const _FamilyMemberCard({required this.member});

  final FamilyMemberModel member;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.canalGreen.withValues(alpha: 0.12),
            child: const Icon(
              Icons.person_outline_rounded,
              color: AppColors.canalGreen,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  style: context.labelLarge.bold.withColor(colors.textPrimary),
                ),
                Text(
                  '${member.relation ?? 'Family Member'}${member.age != null ? '  •  Age ${member.age}' : ''}',
                  style: context.caption.withColor(colors.textSecondary),
                ),
              ],
            ),
          ),
          if (member.status != null)
            Text(
              member.status!,
              style: context.caption.semiBold.withColor(AppColors.canalGreen),
            ),
        ],
      ),
    );
  }
}

class _EmptyInfoCard extends StatelessWidget {
  const _EmptyInfoCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Text(
        message,
        style: context.bodySmall.withColor(colors.textSecondary),
      ),
    );
  }
}
