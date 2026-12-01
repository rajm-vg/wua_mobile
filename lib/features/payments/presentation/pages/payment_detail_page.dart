import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/di/injection_container.dart';
import 'package:wua_mobile/core/extensions/extensions.dart';
import 'package:wua_mobile/features/bills/domain/entities/bill_entity.dart';
import 'package:wua_mobile/features/bills/presentation/widgets/bill_receipt_sheet.dart';
import 'package:wua_mobile/features/farmer_services/data/services/pdf_share_helper.dart';
import 'package:wua_mobile/features/payments/domain/entities/payment_entity.dart';
import 'package:wua_mobile/features/payments/presentation/bloc/payments_bloc.dart';
import 'package:wua_mobile/features/payments/presentation/bloc/payments_event.dart';
import 'package:wua_mobile/features/payments/presentation/bloc/payments_state.dart';
import 'package:wua_mobile/shared/widgets/wua_scaffold.dart';

/// Detailed view for an individual payment transaction.
/// Supports both mobile screens and responsive web layouts.
class PaymentDetailPage extends StatelessWidget {
  const PaymentDetailPage({
    super.key,
    required this.paymentId,
    this.initialPayment,
  });

  final String paymentId;
  final PaymentEntity? initialPayment;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PaymentsBloc>(
      create: (context) {
        final bloc = sl<PaymentsBloc>();
        if (initialPayment == null) {
          bloc.add(LoadPaymentDetailEvent(paymentId));
        }
        return bloc;
      },
      child: _PaymentDetailPageView(
        paymentId: paymentId,
        initialPayment: initialPayment,
      ),
    );
  }
}

class _PaymentDetailPageView extends StatelessWidget {
  const _PaymentDetailPageView({required this.paymentId, this.initialPayment});

  final String paymentId;
  final PaymentEntity? initialPayment;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PaymentsBloc, PaymentsState>(
      builder: (context, state) {
        PaymentEntity? activePayment = initialPayment;
        bool isLoading = false;
        String? errorMessage;

        if (state is PaymentDetailLoading && activePayment == null) {
          isLoading = true;
        } else if (state is PaymentDetailLoaded) {
          activePayment = state.payment;
        } else if (state is PaymentDetailError && activePayment == null) {
          errorMessage = state.message;
        }

        final payment = activePayment;
        final l10n = context.l10n;

        return WuaScaffold(
          title: l10n.paymentReceipt,
          subtitle: payment != null
              ? payment.paymentNumber
              : l10n.receiptNumberParam(paymentId),
          showBackButton: true,
          scrollable: true,
          padding: EdgeInsets.zero,
          enableMaxConstraint: true,
          maxWidth: 960.0,
          isLoading: isLoading,
          errorMessage: errorMessage,
          onRetry: () {
            context.read<PaymentsBloc>().add(LoadPaymentDetailEvent(paymentId));
          },
          actions: payment != null
              ? [
                  IconButton(
                    tooltip: l10n.shareReceipt,
                    icon: const Icon(Icons.share_rounded),
                    onPressed: () {
                      final summary = [
                        'WRD Pani Patti Receipt',
                        'Receipt No: ${payment.paymentNumber}',
                        'Amount: ${payment.formattedAmount}',
                        'Status: ${payment.status}',
                        'Date: ${payment.formattedDateTime}',
                        if (payment.gatewayTransactionId != null)
                          'Ref ID: ${payment.gatewayTransactionId}',
                        if (payment.billNumber != null)
                          'Bill: ${payment.billNumber}',
                      ].join('\n');
                      Clipboard.setData(ClipboardData(text: summary));
                      HapticFeedback.selectionClick();
                      PdfShareHelper.shareText(
                        text: summary,
                        subject: 'Payment Receipt ${payment.paymentNumber}',
                      );
                    },
                  ),
                  if (payment.isSuccess)
                    IconButton(
                      tooltip: l10n.viewOfficialEReceipt,
                      icon: const Icon(Icons.receipt_long_rounded),
                      onPressed: () => _openOfficialReceipt(context, payment),
                    ),
                ]
              : null,
          body: payment == null
              ? const SizedBox.shrink()
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final isWideWeb = constraints.maxWidth >= 720;

                    if (isWideWeb) {
                      // Two-column layout on desktop/web
                      return Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left Column: Hero & Transaction Details
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildHeroBanner(context, payment),
                                  const SizedBox(height: AppSpacing.md),
                                  _buildTransactionDetailsCard(
                                    context,
                                    payment,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.lg),

                            // Right Column: Associated Bill & Action Panel
                            Expanded(
                              flex: 5,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildBillParticularsCard(context, payment),
                                  const SizedBox(height: AppSpacing.md),
                                  _buildActionCard(context, payment),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // Mobile single-column layout
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeroBanner(context, payment),
                          const SizedBox(height: AppSpacing.md),
                          _buildTransactionDetailsCard(context, payment),
                          const SizedBox(height: AppSpacing.md),
                          _buildBillParticularsCard(context, payment),
                          const SizedBox(height: AppSpacing.md),
                          _buildActionCard(context, payment),
                          const SizedBox(height: 40),
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }

  // ─── 1. Hero Status Card ─────────────────────────────────────

  Widget _buildHeroBanner(BuildContext context, PaymentEntity payment) {
    final colors = context.colors;
    final l10n = context.l10n;

    Color badgeBg;
    Color badgeFg;
    String statusTitle;
    IconData statusIcon;

    if (payment.isSuccess) {
      badgeBg = colors.success.withValues(alpha: 0.14);
      badgeFg = colors.success;
      statusTitle = l10n.paymentSuccessfulUpper;
      statusIcon = Icons.check_circle_rounded;
    } else if (payment.isFailed) {
      badgeBg = colors.error.withValues(alpha: 0.14);
      badgeFg = colors.error;
      statusTitle = l10n.paymentFailedUpper;
      statusIcon = Icons.cancel_rounded;
    } else {
      badgeBg = colors.warning.withValues(alpha: 0.14);
      badgeFg = colors.warning;
      statusTitle = l10n.processingUpper;
      statusIcon = Icons.timelapse_rounded;
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: payment.isFailed
              ? AppColors.error.withValues(alpha: 0.3)
              : colors.cardBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _hasValue(payment.season)
                      ? payment.season
                      : (payment.fiscalYear != null
                          ? 'FY ${payment.fiscalYear}'
                          : l10n.paymentReceipt),
                  style: context.titleMedium.bold.withColor(colors.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 14, color: badgeFg),
                    const SizedBox(width: 5),
                    Text(
                      statusTitle,
                      style: context.labelSmall.bold.withColor(badgeFg),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            payment.formattedAmount,
            style: context.displaySmall.bold
                .withColor(
                  payment.isSuccess
                      ? colors.success
                      : (payment.isFailed
                            ? colors.error
                            : colors.textPrimary),
                )
                .withSize(36),
          ),
          const SizedBox(height: 4),
          Text(payment.formattedDateTime, style: context.caption.medium),
          if (payment.remarks != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: payment.isFailed
                    ? AppColors.error.withValues(alpha: 0.08)
                    : colors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    payment.isFailed
                        ? Icons.error_outline_rounded
                        : Icons.info_outline_rounded,
                    size: 16,
                    color: payment.isFailed
                        ? AppColors.error
                        : colors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      payment.remarks!,
                      style: context.caption
                          .withSize(11.5)
                          .withColor(
                            payment.isFailed
                                ? AppColors.error
                                : colors.textSecondary,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _hasValue(String? value) {
    return value != null &&
        value.trim().isNotEmpty &&
        value.trim().toUpperCase() != 'N/A';
  }

  // ─── 2. Transaction Details Card ─────────────────────────────

  Widget _buildTransactionDetailsCard(
    BuildContext context,
    PaymentEntity payment,
  ) {
    final colors = context.colors;
    final l10n = context.l10n;

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.receipt_rounded,
                size: 20,
                color: colors.canalGreen,
              ),
              const SizedBox(width: 8),
              Text(l10n.transactionParticulars, style: context.sectionTitle.bold),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(color: colors.billDivider, height: 1),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(l10n.officialReceiptNo, payment.paymentNumber, context),
          if (_hasValue(payment.paymentMode))
            _buildInfoRow(l10n.paymentMode, payment.paymentMode, context),
          if (_hasValue(payment.gatewayName))
            _buildInfoRow(l10n.paymentGateway, payment.gatewayName, context),
          if (_hasValue(payment.gatewayTransactionId))
            _buildInfoRow(
              l10n.gatewayRefId,
              payment.gatewayTransactionId!,
              context,
            ),
          if (_hasValue(payment.bankReference))
            _buildInfoRow(
              l10n.bankReferenceNo,
              payment.bankReference!,
              context,
            ),
          if (_hasValue(payment.fiscalYear))
            _buildInfoRow(l10n.fiscalYear, payment.fiscalYear!, context),
          _buildInfoRow(
            l10n.paymentDateTime,
            payment.formattedDateTime,
            context,
          ),
        ],
      ),
    );
  }

  // ─── 3. Bill & Consumer Particulars Card ──────────────────────

  Widget _buildBillParticularsCard(
    BuildContext context,
    PaymentEntity payment,
  ) {
    final colors = context.colors;
    final l10n = context.l10n;

    final rows = <Widget>[
      if (_hasValue(payment.consumerName))
        _buildInfoRow(l10n.farmerName, payment.consumerName!, context),
      if (_hasValue(payment.consumerId))
        _buildInfoRow(l10n.kisanConsumerId, payment.consumerId!, context),
      if (_hasValue(payment.wuaSocietyName))
        _buildInfoRow(l10n.wuaSociety, payment.wuaSocietyName!, context),
      if (_hasValue(payment.billNumber))
        _buildInfoRow(l10n.billNumber, payment.billNumber!, context),
      if (_hasValue(payment.season))
        _buildInfoRow(l10n.season, payment.season, context),
      if (_hasValue(payment.cropType))
        _buildInfoRow(l10n.cropCultivated, payment.cropType, context),
    ];

    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.water_drop_rounded,
                size: 20,
                color: AppColors.waterCyan,
              ),
              const SizedBox(width: 8),
              Text(
                l10n.associatedBillFarmer,
                style: context.sectionTitle.bold,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(color: colors.billDivider, height: 1),
          const SizedBox(height: AppSpacing.sm),
          ...rows,
        ],
      ),
    );
  }

  // ─── 4. Action Card ──────────────────────────────────────────

  Widget _buildActionCard(BuildContext context, PaymentEntity payment) {
    final colors = context.colors;
    final l10n = context.l10n;

    if (payment.isSuccess) {
      return Container(
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.cardBorder),
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: () => _openOfficialReceipt(context, payment),
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.billCtaBg,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.receipt_long_rounded, size: 18),
              label: Text(l10n.viewOfficialEReceipt),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () {
                context.showSuccessSnackBar(
                  l10n.downloadingDigitalCertificate,
                );
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                side: BorderSide(color: colors.cardBorder),
              ),
              icon: const Icon(Icons.download_rounded, size: 16),
              label: Text(l10n.downloadPdfCertificate),
            ),
            if (payment.billId != null && payment.billId!.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              TextButton.icon(
                onPressed: () {
                  context.push('/bills/${payment.billId}');
                },
                icon: const Icon(Icons.description_outlined, size: 16),
                label: Text(l10n.viewLinkedBill),
              ),
            ],
          ],
        ),
      );
    }

    if (payment.isFailed) {
      return Container(
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.cardBorder),
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(l10n.retryFromBillsScreen),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  void _openOfficialReceipt(BuildContext context, PaymentEntity payment) {
    final bill = BillEntity(
      id: payment.billId ?? payment.id,
      billNumber: payment.billNumber ?? payment.paymentNumber,
      status: BillStatus.paid,
      consumerName: payment.consumerName,
      wuaSocietyName: payment.wuaSocietyName,
      season: payment.season,
      cropType: payment.cropType,
      totalAmount: payment.amount,
      paidAmount: payment.amount,
      paymentReference: payment.gatewayTransactionId,
      paymentDate: payment.paymentDate,
      paymentMethod: payment.paymentMode,
    );
    BillReceiptSheet.show(context, bill: bill);
  }

  Widget _buildInfoRow(String label, String value, BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: context.bodySmall.withColor(colors.textSecondary)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: context.bodySmall.medium.withColor(colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
