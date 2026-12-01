import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/di/injection_container.dart';
import 'package:wua_mobile/core/l10n/l10n.dart';
import 'package:wua_mobile/core/theme/colors.dart';
import 'package:wua_mobile/core/theme/spacing.dart';
import 'package:wua_mobile/core/theme/theme_extensions.dart';
import 'package:wua_mobile/features/farmer_services/data/datasources/farmer_services_remote_datasource.dart';
import 'package:wua_mobile/features/farmer_services/data/models/water_rate_model.dart';
import 'package:wua_mobile/features/farmer_services/data/services/current_user_helper.dart';
import 'package:wua_mobile/shared/widgets/shimmer.dart';
import 'package:wua_mobile/shared/widgets/wua_scaffold.dart';

/// Displays seasonal crop water tariff & active irrigation seasons from
/// `/api/rate-masters` and `/api/season-masters`.
class WaterRatesPage extends StatefulWidget {
  const WaterRatesPage({super.key, this.remoteDataSource});

  final FarmerServicesRemoteDataSource? remoteDataSource;

  @override
  State<WaterRatesPage> createState() => _WaterRatesPageState();
}

class _WaterRatesPageState extends State<WaterRatesPage> {
  bool _isLoading = true;
  String? _error;
  List<WaterRateModel> _rates = const [];
  List<SeasonMasterModel> _seasons = const [];
  String _selectedSeason = 'All';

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
      final societyId = user?.societyId;

      if (societyId == null) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _error = 'No WUA society linked to this account.';
        });
        return;
      }

      final results = await Future.wait([
        remote.getWaterRates(societyId: societyId),
        remote.getSeasons(societyId),
      ]);

      if (!mounted) return;
      setState(() {
        _rates = results[0] as List<WaterRateModel>;
        _seasons = results[1] as List<SeasonMasterModel>;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = formatServiceError(e, 'Unable to load water tariff rates.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final seasonFilters = <String>{
      'All',
      ..._rates.map((r) => r.season?.trim() ?? '').where((s) => s.isNotEmpty),
    }.toList();

    final filteredRates = _selectedSeason == 'All'
        ? _rates
        : _rates
              .where(
                (r) =>
                    (r.season ?? '').toLowerCase() ==
                    _selectedSeason.toLowerCase(),
              )
              .toList();

    return WuaScaffold(
      title: l10n.waterRateCard,
      subtitle: l10n.seasonalCropTariff,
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
                if (_seasons.isNotEmpty) ...[
                  Text(
                    l10n.activeIrrigationSeasons,
                    style: context.titleSmall.bold.withColor(
                      context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ..._seasons.map((s) => _SeasonCard(season: s)),
                  const SizedBox(height: AppSpacing.md),
                ],
                Text(
                  l10n.cropWaterTariff(filteredRates.length),
                  style: context.titleSmall.bold.withColor(
                    context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (seasonFilters.length > 1) ...[
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: seasonFilters.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final label = seasonFilters[index];
                        final selected = _selectedSeason == label;
                        return ChoiceChip(
                          label: Text(label),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => _selectedSeason = label),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (filteredRates.isEmpty)
                  _WaterRatesEmptyCard(
                    isFiltered: _selectedSeason != 'All',
                    selectedSeason: _selectedSeason,
                    onResetFilter: () =>
                        setState(() => _selectedSeason = 'All'),
                    onRefresh: _loadData,
                  )
                else
                  ...filteredRates.map((r) => _RateCard(rate: r)),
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
              ShimmerText(width: 140, height: 16),
              SizedBox(height: 8),
              ShimmerText(width: 210, height: 13),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.sm),
        ShimmerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerText(width: 120, height: 16),
              SizedBox(height: 8),
              ShimmerText(width: 180, height: 13),
            ],
          ),
        ),
      ],
    );
  }
}

class _SeasonCard extends StatelessWidget {
  const _SeasonCard({required this.season});

  final SeasonMasterModel season;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dateFmt = DateFormat('dd MMM yyyy');
    final range = season.startDate != null && season.endDate != null
        ? '${dateFmt.format(season.startDate!)} – ${dateFmt.format(season.endDate!)}'
        : 'Schedule pending';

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
          const Icon(
            Icons.calendar_month_rounded,
            color: AppColors.canalGreen,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  season.season,
                  style: context.labelLarge.bold.withColor(colors.textPrimary),
                ),
                Text(
                  range,
                  style: context.caption.withColor(colors.textSecondary),
                ),
                if (season.billDueDate != null)
                  Text(
                    'Bill Due: ${dateFmt.format(season.billDueDate!)}',
                    style: context.caption.semiBold.withColor(
                      AppColors.warning,
                    ),
                  ),
              ],
            ),
          ),
          if (season.status != null)
            Text(
              season.status!,
              style: context.caption.bold.withColor(AppColors.canalGreen),
            ),
        ],
      ),
    );
  }
}

class _RateCard extends StatelessWidget {
  const _RateCard({required this.rate});

  final WaterRateModel rate;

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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rate.crop ?? 'General Crop',
                  style: context.labelLarge.bold.withColor(colors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (rate.season != null) rate.season!,
                    if (rate.rotation != null) 'Rotation: ${rate.rotation!}',
                    if (rate.fiscalYear != null) 'FY ${rate.fiscalYear!}',
                  ].join('  •  '),
                  style: context.caption.withColor(colors.textSecondary),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹ ${rate.rate.toStringAsFixed(rate.rate.truncateToDouble() == rate.rate ? 0 : 2)}',
                style: context.titleMedium.bold.withColor(AppColors.canalGreen),
              ),
              if (rate.unit != null)
                Text('per ${rate.unit!}', style: context.caption.withSize(11)),
            ],
          ),
        ],
      ),
    );
  }
}

class _WaterRatesEmptyCard extends StatelessWidget {
  const _WaterRatesEmptyCard({
    required this.isFiltered,
    required this.selectedSeason,
    required this.onResetFilter,
    required this.onRefresh,
  });

  final bool isFiltered;
  final String selectedSeason;
  final VoidCallback onResetFilter;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.canalGreen.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.water_drop_outlined,
              size: 32,
              color: AppColors.canalGreen,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            isFiltered
                ? context.l10n.noRatesForSeason(selectedSeason)
                : context.l10n.noWaterTariffPublished,
            style: context.titleMedium.bold.withColor(colors.textPrimary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isFiltered
                ? context.l10n.noRatesForSeasonDesc
                : context.l10n.noWaterTariffPublishedDesc,
            style: context.bodySmall.withColor(colors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: isFiltered ? onResetFilter : onRefresh,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.canalGreen,
              side: const BorderSide(color: AppColors.canalGreen),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            icon: Icon(
              isFiltered ? Icons.filter_alt_off_rounded : Icons.refresh_rounded,
              size: 18,
            ),
            label: Text(
              isFiltered
                  ? context.l10n.showAllSeasons
                  : context.l10n.refreshRates,
            ),
          ),
        ],
      ),
    );
  }
}
