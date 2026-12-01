import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/di/injection_container.dart';
import 'package:wua_mobile/core/l10n/l10n.dart';
import 'package:wua_mobile/core/services/services.dart';
import 'package:wua_mobile/core/theme/colors.dart';
import 'package:wua_mobile/core/theme/spacing.dart';
import 'package:wua_mobile/core/theme/theme_extensions.dart';
import 'package:wua_mobile/features/farmer_services/data/datasources/farmer_services_remote_datasource.dart';
import 'package:wua_mobile/features/farmer_services/data/models/society_info_model.dart';
import 'package:wua_mobile/features/farmer_services/data/services/current_user_helper.dart';
import 'package:wua_mobile/shared/widgets/shimmer.dart';
import 'package:wua_mobile/shared/widgets/wua_scaffold.dart';

/// Displays the farmer's WUA Society info, official bank details, and
/// Executive Body / office-bearer contacts.
class WuaDirectoryPage extends StatefulWidget {
  const WuaDirectoryPage({super.key, this.remoteDataSource});

  final FarmerServicesRemoteDataSource? remoteDataSource;

  @override
  State<WuaDirectoryPage> createState() => _WuaDirectoryPageState();
}

class _WuaDirectoryPageState extends State<WuaDirectoryPage> {
  bool _isLoading = true;
  String? _error;
  SocietyInfoModel? _society;
  List<ExecutiveMemberModel> _members = const [];
  List<BankAccountModel> _banks = const [];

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
        remote.getSociety(societyId),
        remote.getExecutiveBody(societyId),
        remote.getSocietyBankDetails(societyId),
      ]);

      if (!mounted) return;
      setState(() {
        _society = results[0] as SocietyInfoModel?;
        _members = results[1] as List<ExecutiveMemberModel>;
        _banks = results[2] as List<BankAccountModel>;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = formatServiceError(e, 'Unable to load WUA directory.');
      });
    }
  }

  void _copyValue(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    SnackBarService.showSuccess('$label copied', context: context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

    return WuaScaffold(
      title: l10n.wuaDirectory,
      subtitle: l10n.societyBankOfficeBearers,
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
                if (_society != null) ...[
                  _buildSocietyCard(context, _society!),
                  const SizedBox(height: AppSpacing.md),
                ],
                Text(
                  l10n.officialWuaBankAccounts(_banks.length),
                  style: context.titleSmall.bold.withColor(colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_banks.isEmpty)
                  _DirectoryEmptyCard(message: l10n.noBankAccountsListed)
                else
                  ..._banks.map(
                    (b) => _BankCard(
                      bank: b,
                      onCopyAccount: b.accountNo != null
                          ? () => _copyValue(
                              context,
                              'Account Number',
                              b.accountNo!,
                            )
                          : null,
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.executiveBodyCount(_members.length),
                  style: context.titleSmall.bold.withColor(colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_members.isEmpty)
                  _DirectoryEmptyCard(message: l10n.noExecutiveMembersListed)
                else
                  ..._members.map(
                    (m) => _ExecutiveMemberCard(
                      member: m,
                      onCopyMobile: m.mobile != null
                          ? () => _copyValue(context, 'Phone', m.mobile!)
                          : null,
                    ),
                  ),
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
              ShimmerText(width: 180, height: 18),
              SizedBox(height: 8),
              ShimmerText(width: 220, height: 14),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.sm),
        ShimmerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerText(width: 140, height: 16),
              SizedBox(height: 8),
              ShimmerText(width: 190, height: 14),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSocietyCard(BuildContext context, SocietyInfoModel society) {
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
                Icons.water_rounded,
                color: AppColors.canalGreen,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  society.name,
                  style: context.titleMedium.bold.withColor(colors.textPrimary),
                ),
              ),
            ],
          ),
          if (society.registrationNo != null) ...[
            const SizedBox(height: 6),
            Text(
              'Reg. No: ${society.registrationNo!}',
              style: context.caption.semiBold.withColor(AppColors.canalGreen),
            ),
          ],
          if (society.address != null || society.village != null) ...[
            const SizedBox(height: 6),
            Text(
              [
                if (society.address != null) society.address!,
                if (society.village != null) society.village!,
                if (society.pincode != null) society.pincode!,
              ].join(', '),
              style: context.caption.withColor(colors.textSecondary),
            ),
          ],
          if (society.mobile != null || society.email != null) ...[
            const SizedBox(height: 6),
            Text(
              [
                if (society.mobile != null) society.mobile!,
                if (society.email != null) society.email!,
              ].join('  •  '),
              style: context.caption.withColor(colors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _BankCard extends StatelessWidget {
  const _BankCard({required this.bank, this.onCopyAccount});

  final BankAccountModel bank;
  final VoidCallback? onCopyAccount;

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
          const Icon(
            Icons.account_balance_rounded,
            color: AppColors.canalGreen,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bank.bankName,
                  style: context.labelLarge.bold.withColor(colors.textPrimary),
                ),
                if (bank.branchName != null)
                  Text(
                    'Branch: ${bank.branchName!}',
                    style: context.caption.withColor(colors.textSecondary),
                  ),
                Text(
                  'A/C: ${bank.accountNo ?? 'N/A'}  •  IFSC: ${bank.ifscCode ?? 'N/A'}',
                  style: context.caption.withColor(colors.textSecondary),
                ),
              ],
            ),
          ),
          if (onCopyAccount != null)
            IconButton(
              tooltip: 'Copy Account Number',
              icon: const Icon(Icons.copy_rounded, size: 18),
              onPressed: onCopyAccount,
            ),
        ],
      ),
    );
  }
}

class _ExecutiveMemberCard extends StatelessWidget {
  const _ExecutiveMemberCard({required this.member, this.onCopyMobile});

  final ExecutiveMemberModel member;
  final VoidCallback? onCopyMobile;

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
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            child: const Icon(
              Icons.badge_outlined,
              color: AppColors.primary,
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
                  member.designation ?? 'Committee Member',
                  style: context.caption.semiBold.withColor(
                    AppColors.canalGreen,
                  ),
                ),
                if (member.mobile != null)
                  Text(
                    member.mobile!,
                    style: context.caption.withColor(colors.textSecondary),
                  ),
              ],
            ),
          ),
          if (onCopyMobile != null)
            IconButton(
              tooltip: 'Copy Phone',
              icon: const Icon(Icons.copy_rounded, size: 18),
              onPressed: onCopyMobile,
            ),
        ],
      ),
    );
  }
}

class _DirectoryEmptyCard extends StatelessWidget {
  const _DirectoryEmptyCard({required this.message});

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
