import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/di/injection_container.dart';
import 'package:wua_mobile/core/l10n/l10n.dart';
import 'package:wua_mobile/core/services/services.dart';
import 'package:wua_mobile/core/theme/colors.dart';
import 'package:wua_mobile/core/theme/spacing.dart';
import 'package:wua_mobile/core/theme/theme_extensions.dart';
import 'package:wua_mobile/features/bills/domain/entities/bill_entity.dart';
import 'package:wua_mobile/features/bills/domain/repositories/bill_repository.dart';
import 'package:wua_mobile/features/farmer_services/data/datasources/farmer_services_remote_datasource.dart';
import 'package:wua_mobile/features/farmer_services/data/services/current_user_helper.dart';
import 'package:wua_mobile/features/farmer_services/data/services/pdf_share_helper.dart';
import 'package:wua_mobile/features/payments/domain/entities/payment_entity.dart';
import 'package:wua_mobile/features/payments/domain/repositories/payment_repository.dart';
import 'package:wua_mobile/shared/widgets/shimmer.dart';
import 'package:wua_mobile/shared/widgets/wua_scaffold.dart';

class _LedgerEntry {
  const _LedgerEntry({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isCredit,
    required this.date,
  });

  final String title;
  final String subtitle;
  final double amount;
  final bool isCredit;
  final DateTime date;
}

/// Farmer Account Ledger combining bills (debits) and receipts (credits),
/// with official Jasper PDF / statement export.
class FarmerLedgerPage extends StatefulWidget {
  const FarmerLedgerPage({
    super.key,
    this.billRepository,
    this.paymentRepository,
    this.remoteDataSource,
  });

  final BillRepository? billRepository;
  final PaymentRepository? paymentRepository;
  final FarmerServicesRemoteDataSource? remoteDataSource;

  @override
  State<FarmerLedgerPage> createState() => _FarmerLedgerPageState();
}

class _FarmerLedgerPageState extends State<FarmerLedgerPage> {
  bool _isLoading = true;
  bool _isExporting = false;
  String? _error;
  List<_LedgerEntry> _entries = const [];
  double _totalBilled = 0;
  double _totalPaid = 0;
  int? _accountId;

  @override
  void initState() {
    super.initState();
    _loadLedger();
  }

  Future<void> _loadLedger() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final billRepo = widget.billRepository ?? sl<BillRepository>();
      final paymentRepo = widget.paymentRepository ?? sl<PaymentRepository>();
      final remote =
          widget.remoteDataSource ?? sl<FarmerServicesRemoteDataSource>();
      final user = await resolveCurrentUser(context);
      final memberId = resolveFarmerMemberId(user);

      final billsFuture = billRepo.getBills();
      final paymentsFuture = paymentRepo.getPayments();
      final profileFuture = memberId != null
          ? remote.getFarmerProfile(memberId)
          : Future.value(null);

      final billsEither = await billsFuture;
      final paymentsEither = await paymentsFuture;
      final profile = await profileFuture;

      String? billsFailureMsg;
      String? paymentsFailureMsg;
      final bills = billsEither.fold((failure) {
        billsFailureMsg = failure.message;
        return const <BillEntity>[];
      }, (list) => list);
      final payments = paymentsEither.fold((failure) {
        paymentsFailureMsg = failure.message;
        return const <PaymentEntity>[];
      }, (list) => list);

      if (billsFailureMsg != null && paymentsFailureMsg != null) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _error = billsFailureMsg ?? paymentsFailureMsg;
        });
        return;
      }

      final entries = <_LedgerEntry>[];
      double billed = 0;
      double paid = 0;

      for (final b in bills) {
        billed += b.totalAmount;
        entries.add(
          _LedgerEntry(
            title: 'Bill ${b.billNumber}',
            subtitle: '${b.season} • ${b.cropType}',
            amount: b.totalAmount,
            isCredit: false,
            date: b.billDate ?? b.dueDate ?? DateTime.now(),
          ),
        );
      }

      for (final p in payments) {
        if (p.status == PaymentStatus.success) {
          paid += p.amount;
          entries.add(
            _LedgerEntry(
              title: 'Receipt ${p.paymentNumber}',
              subtitle: '${p.paymentMode} • ${p.gatewayName}',
              amount: p.amount,
              isCredit: true,
              date: p.paymentDate,
            ),
          );
        }
      }

      entries.sort((a, b) => b.date.compareTo(a.date));

      if (!mounted) return;
      setState(() {
        _entries = entries;
        _totalBilled = billed;
        _totalPaid = paid;
        _accountId = profile?.farmerReceivableAc;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = formatServiceError(e, 'Unable to load farmer ledger.');
      });
    }
  }

  Future<void> _exportStatement() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      final user = await resolveCurrentUser(context);
      final societyId = user?.societyId;
      final remote =
          widget.remoteDataSource ?? sl<FarmerServicesRemoteDataSource>();

      if (societyId != null && _accountId != null) {
        try {
          final now = DateTime.now();
          final fyStart = now.month >= 4 ? now.year : now.year - 1;
          final fiscalYear = '$fyStart-${fyStart + 1}';
          final bytes = await remote.downloadReportPdf(
            name: 'Ledger',
            societyId: societyId,
            fiscalYear: fiscalYear,
            accountId: _accountId,
          );
          await PdfShareHelper.shareBytes(
            bytes: bytes,
            fileName: 'WUA_Ledger_$fiscalYear.pdf',
            text: 'WUA Farmer Account Ledger ($fiscalYear)',
          );
          return;
        } catch (_) {
          // Fallback to clean text statement when Jasper server is unreachable.
        }
      }

      final dateFmt = DateFormat('dd MMM yyyy');
      final buffer = StringBuffer()
        ..writeln('WUA FARMER ACCOUNT STATEMENT')
        ..writeln('Farmer: ${user?.name ?? 'Member'}')
        ..writeln('Total Billed: ₹ ${_totalBilled.toStringAsFixed(2)}')
        ..writeln('Total Paid:   ₹ ${_totalPaid.toStringAsFixed(2)}')
        ..writeln(
          'Net Balance:  ₹ ${(_totalBilled - _totalPaid).toStringAsFixed(2)}',
        )
        ..writeln('----------------------------------------');

      for (final e in _entries) {
        final sign = e.isCredit ? '+' : '-';
        buffer.writeln(
          '${dateFmt.format(e.date)} | $sign₹ ${e.amount.toStringAsFixed(2)} | ${e.title}',
        );
      }

      await PdfShareHelper.shareText(
        text: buffer.toString(),
        subject: 'WUA Farmer Account Statement',
      );
    } catch (e) {
      if (mounted) {
        SnackBarService.showError('Export failed: $e', context: context);
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final netBalance = _totalBilled - _totalPaid;
    final dateFmt = DateFormat('dd MMM yyyy');

    return WuaScaffold(
      title: l10n.accountLedger,
      subtitle: l10n.billsAndReceiptsStatement,
      showBackButton: true,
      scrollable: true,
      onRefresh: _loadLedger,
      errorMessage: _error,
      onRetry: _loadLedger,
      actions: [
        IconButton(
          tooltip: l10n.exportShareStatement,
          icon: _isExporting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.ios_share_rounded),
          onPressed: _isLoading || _isExporting ? null : _exportStatement,
        ),
      ],
      body: _isLoading
          ? _buildSkeleton()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSummaryCard(context, netBalance),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.transactionsCount(_entries.length),
                  style: context.titleSmall.bold.withColor(
                    context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(l10n.noBillingOrPaymentEntries),
                    ),
                  )
                else
                  ..._entries.map(
                    (e) => _LedgerEntryTile(entry: e, dateFmt: dateFmt),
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
              ShimmerText(width: 120, height: 14),
              SizedBox(height: 8),
              ShimmerContainer(width: 160, height: 28),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.sm),
        ShimmerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerText(width: 150, height: 15),
              SizedBox(height: 6),
              ShimmerText(width: 200, height: 12),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(BuildContext context, double netBalance) {
    final colors = context.colors;
    final l10n = context.l10n;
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
          Text(l10n.netOutstandingBalance, style: context.caption),
          const SizedBox(height: 4),
          Text(
            '₹ ${netBalance.toStringAsFixed(2)}',
            style: context.headlineSmall.bold.withColor(
              netBalance > 0 ? AppColors.warning : AppColors.canalGreen,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _SummaryPill(
                  label: l10n.totalBilled,
                  amount: _totalBilled,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _SummaryPill(
                  label: l10n.totalPaid,
                  amount: _totalPaid,
                  color: AppColors.canalGreen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.caption.withSize(11)),
          const SizedBox(height: 2),
          Text(
            '₹ ${amount.toStringAsFixed(0)}',
            style: context.labelLarge.bold.withColor(color),
          ),
        ],
      ),
    );
  }
}

class _LedgerEntryTile extends StatelessWidget {
  const _LedgerEntryTile({required this.entry, required this.dateFmt});

  final _LedgerEntry entry;
  final DateFormat dateFmt;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = entry.isCredit ? AppColors.canalGreen : AppColors.warning;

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
            radius: 18,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(
              entry.isCredit
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              size: 18,
              color: color,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: context.labelLarge.bold.withColor(colors.textPrimary),
                ),
                Text(
                  '${dateFmt.format(entry.date)}  •  ${entry.subtitle}',
                  style: context.caption.withColor(colors.textSecondary),
                ),
              ],
            ),
          ),
          Text(
            '${entry.isCredit ? '+' : '-'}₹ ${entry.amount.toStringAsFixed(0)}',
            style: context.labelLarge.bold.withColor(color),
          ),
        ],
      ),
    );
  }
}
