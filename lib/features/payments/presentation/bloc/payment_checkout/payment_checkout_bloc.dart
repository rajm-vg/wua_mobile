import 'dart:async';
import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wua_mobile/core/constants/env_config.dart';
import 'package:wua_mobile/core/errors/exceptions.dart';
import 'package:wua_mobile/core/events/app_refresh_notifier.dart';
import 'package:wua_mobile/core/logger/app_logger.dart';
import 'package:wua_mobile/core/storage/secure_storage_service.dart';
import 'package:wua_mobile/features/authentication/data/datasources/auth_local_datasource.dart';
import 'package:wua_mobile/features/bills/domain/entities/bill_entity.dart';
import 'package:wua_mobile/features/payments/data/datasources/easebuzz_sdk_service.dart';
import 'package:wua_mobile/features/payments/data/datasources/payment_remote_datasource.dart';
import 'package:wua_mobile/features/payments/data/datasources/razorpay_sdk_service.dart';
import 'package:wua_mobile/features/payments/data/models/easebuzz_order_model.dart';
import 'package:wua_mobile/features/payments/data/models/easebuzz_verify_model.dart';
import 'package:wua_mobile/features/payments/domain/entities/payment_entity.dart';
import 'package:wua_mobile/features/payments/domain/usecases/process_payment_usecase.dart';
import 'package:wua_mobile/features/payments/presentation/bloc/payment_checkout/payment_checkout_event.dart';
import 'package:wua_mobile/features/payments/presentation/bloc/payment_checkout/payment_checkout_state.dart';

class PaymentCheckoutBloc
    extends Bloc<PaymentCheckoutEvent, PaymentCheckoutState> {
  PaymentCheckoutBloc({
    this.processPaymentUseCase,
    required BillEntity initialBill,
    this.paymentRemoteDataSource,
    this.easebuzzSdkService,
    this.razorpaySdkService,
    this.authLocalDataSource,
    this.secureStorage,
    String? initialMethod,
  }) : super(
         PaymentCheckoutState(
           bill: initialBill,
           selectedMethod: _parseInitialMethod(initialMethod),
         ),
       ) {
    on<InitPaymentCheckoutEvent>(_onInitCheckout);
    on<LoadActivePaymentProviderEvent>(_onLoadActivePaymentProvider);
    on<SelectPaymentProviderEvent>(_onSelectPaymentProvider);
    on<SelectPaymentMethodEvent>(_onSelectMethod);
    on<SelectUpiSubModeEvent>(_onSelectUpiSubMode);
    on<SelectUpiAppEvent>(_onSelectUpiApp);
    on<UpdateUpiVpaEvent>(_onUpdateUpiVpa);
    on<VerifyUpiVpaEvent>(_onVerifyUpiVpa);
    on<SelectBankEvent>(_onSelectBank);
    on<UpdateCardDetailsEvent>(_onUpdateCardDetails);
    on<AdvanceProcessingStageEvent>(_onAdvanceProcessingStage);
    on<ExecutePaymentEvent>(_onExecutePayment);
    on<ResetPaymentCheckoutEvent>(_onResetCheckout);
    on<UpdatePaymentAmountEvent>(_onUpdatePaymentAmount);
    on<RecoverPendingPaymentEvent>(_onRecoverPendingPayment);
  }

  final ProcessPaymentUseCase? processPaymentUseCase;
  final PaymentRemoteDataSource? paymentRemoteDataSource;
  final EasebuzzSdkService? easebuzzSdkService;
  final RazorpaySdkService? razorpaySdkService;
  final AuthLocalDataSource? authLocalDataSource;
  final SecureStorageService? secureStorage;

  static PaymentMethodType _parseInitialMethod(String? method) {
    if (method == null) return PaymentMethodType.upi;
    final lower = method.toLowerCase();
    if (lower.contains('netbanking') || lower.contains('bank')) {
      return PaymentMethodType.netBanking;
    } else if (lower.contains('card') || lower.contains('debit')) {
      return PaymentMethodType.card;
    }
    return PaymentMethodType.upi;
  }

  void _onInitCheckout(
    InitPaymentCheckoutEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) {
    emit(
      PaymentCheckoutState(
        bill: event.bill,
        selectedMethod: _parseInitialMethod(event.initialMethod),
      ),
    );
  }

  Future<void> _onLoadActivePaymentProvider(
    LoadActivePaymentProviderEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) async {
    final remote = paymentRemoteDataSource;
    if (remote == null) return;

    emit(state.copyWith(isLoadingProvider: true));
    try {
      final active = await remote.getActivePaymentProvider();
      emit(
        state.copyWith(
          selectedProvider: PaymentGatewayProviderX.fromApi(active),
          isLoadingProvider: false,
        ),
      );
    } catch (e) {
      AppLogger.warning(
        'Failed to fetch active payment provider ($e), keeping ${state.selectedProvider.apiValue}.',
      );
      emit(state.copyWith(isLoadingProvider: false));
    }
  }

  void _onSelectPaymentProvider(
    SelectPaymentProviderEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) {
    emit(state.copyWith(selectedProvider: event.provider, errorMessage: null));
  }

  void _onSelectMethod(
    SelectPaymentMethodEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) {
    emit(state.copyWith(selectedMethod: event.method, errorMessage: null));
  }

  void _onSelectUpiSubMode(
    SelectUpiSubModeEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) {
    emit(state.copyWith(upiSubMode: event.mode, errorMessage: null));
  }

  void _onSelectUpiApp(
    SelectUpiAppEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) {
    emit(state.copyWith(selectedUpiApp: event.appName, errorMessage: null));
  }

  void _onUpdateUpiVpa(
    UpdateUpiVpaEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) {
    emit(
      state.copyWith(
        upiVpa: event.vpa,
        isVpaVerified: false,
        clearVerifiedName: true,
        errorMessage: null,
      ),
    );
  }

  void _onVerifyUpiVpa(
    VerifyUpiVpaEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) {
    final vpa = event.vpa.trim();
    if (vpa.contains('@') && vpa.length >= 5) {
      emit(
        state.copyWith(
          upiVpa: vpa,
          isVpaVerified: true,
          vpaVerifiedName: vpa,
          errorMessage: null,
        ),
      );
    } else {
      emit(
        state.copyWith(
          upiVpa: vpa,
          isVpaVerified: false,
          clearVerifiedName: true,
        ),
      );
    }
  }

  void _onSelectBank(
    SelectBankEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) {
    emit(state.copyWith(selectedBank: event.bankName, errorMessage: null));
  }

  void _onUpdateCardDetails(
    UpdateCardDetailsEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) {
    emit(
      state.copyWith(
        cardNumber: event.cardNumber ?? state.cardNumber,
        cardHolder: event.cardHolder ?? state.cardHolder,
        cardExpiry: event.cardExpiry ?? state.cardExpiry,
        cardCvv: event.cardCvv ?? state.cardCvv,
        saveCard: event.saveCard ?? state.saveCard,
        errorMessage: null,
      ),
    );
  }

  void _onAdvanceProcessingStage(
    AdvanceProcessingStageEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) {
    emit(state.copyWith(processingStage: event.stage));
  }

  Future<void> _onExecutePayment(
    ExecutePaymentEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) async {
    final selectedProvider = state.selectedProvider;
    AppLogger.bloc(
      '⚡ [PAYMENT CHECKOUT BLOC] Starting ${selectedProvider.displayName} payment flow',
    );

    final remote = paymentRemoteDataSource;
    if (remote == null ||
        (selectedProvider == PaymentGatewayProvider.razorpay &&
            razorpaySdkService == null) ||
        (selectedProvider == PaymentGatewayProvider.easebuzz &&
            easebuzzSdkService == null)) {
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.failure,
          errorMessage:
              '${selectedProvider.displayName} payment gateway is not configured.',
        ),
      );
      return;
    }

    final maxPayable = state.maxPayableAmount;
    final amountToPay = state.effectivePaymentAmount;

    if (maxPayable <= 0) {
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.failure,
          errorMessage: 'No payable outstanding amount found for this bill.',
        ),
      );
      return;
    }

    if (amountToPay <= 0 || amountToPay > maxPayable) {
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.methodSelection,
          errorMessage:
              'Please enter a valid payment amount between ₹ 1 and ₹ ${maxPayable.toStringAsFixed(2)}.',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        step: PaymentCheckoutStep.processing,
        processingStage: 1,
        errorMessage: null,
      ),
    );

    try {
      AppLogger.bloc(
        '⚡ [PAYMENT CHECKOUT BLOC] Initiating ${selectedProvider.displayName} Gateway Order',
      );
      // Omit memberId/societyId here so backend does not run its incomplete
      // auto-sync (which lacks fiscalYear & bankLedgerId). We post the full
      // receipt entry after SDK success + server-side verification succeed.
      final order = await remote.createPaymentOrder(
        EasebuzzOrderRequest(
          amount: amountToPay,
          currency: 'INR',
          description: 'Water bill payment',
          provider: selectedProvider.apiValue,
          billId: int.tryParse(state.bill.id),
        ),
      );

      final effectiveProvider = order.provider.trim().isNotEmpty
          ? PaymentGatewayProviderX.fromApi(order.provider)
          : selectedProvider;

      if (effectiveProvider == PaymentGatewayProvider.razorpay) {
        await _executeRazorpayFlow(
          remote: remote,
          sdk: razorpaySdkService!,
          order: order,
          amountToPay: amountToPay,
          customRemarks: event.customRemarks,
          emit: emit,
        );
      } else {
        await _executeEasebuzzFlow(
          remote: remote,
          sdk: easebuzzSdkService!,
          order: order,
          amountToPay: amountToPay,
          customRemarks: event.customRemarks,
          emit: emit,
        );
      }
    } on UnauthorizedException catch (e) {
      AppLogger.error('❌ [PAYMENT CHECKOUT BLOC] Unauthorized: ${e.message}');
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.failure,
          errorMessage: e.message.isNotEmpty
              ? e.message
              : 'Session expired. Please log in again.',
        ),
      );
    } on NetworkException catch (e) {
      AppLogger.error('❌ [PAYMENT CHECKOUT BLOC] Network error: ${e.message}');
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.failure,
          errorMessage: e.message,
        ),
      );
    } on TimeoutException catch (e) {
      AppLogger.error('❌ [PAYMENT CHECKOUT BLOC] Timeout: ${e.message}');
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.failure,
          errorMessage: e.message,
        ),
      );
    } on ServerException catch (e) {
      AppLogger.error('❌ [PAYMENT CHECKOUT BLOC] Server error: ${e.message}');
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.failure,
          errorMessage: e.message,
        ),
      );
    } catch (e) {
      AppLogger.error(
        '❌ [PAYMENT CHECKOUT BLOC] ${selectedProvider.displayName} checkout error: $e',
      );
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.failure,
          errorMessage: '${selectedProvider.displayName} payment failed: $e',
        ),
      );
    }
  }

  Future<void> _executeRazorpayFlow({
    required PaymentRemoteDataSource remote,
    required RazorpaySdkService sdk,
    required EasebuzzOrderResponse order,
    required double amountToPay,
    required String? customRemarks,
    required Emitter<PaymentCheckoutState> emit,
  }) async {
    final keyId = (order.keyId ?? '').trim();
    final orderId = order.orderId.trim();
    if (keyId.isEmpty || orderId.isEmpty || orderId.startsWith('order_mock_')) {
      AppLogger.error(
        '❌ [PAYMENT CHECKOUT BLOC] Invalid Razorpay order: keyId="$keyId", orderId="$orderId"',
      );
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.failure,
          errorMessage: orderId.startsWith('order_mock_')
              ? 'Backend returned a mock Razorpay order ($orderId). Please verify Razorpay API keys on the server.'
              : 'Unable to initialize Razorpay payment session (missing key or order ID).',
        ),
      );
      return;
    }

    String? prefillName = state.bill.consumerName;
    String? prefillEmail;
    String? prefillContact;
    if (authLocalDataSource != null) {
      try {
        final user = await authLocalDataSource!.getCachedUser();
        if (prefillName == null || prefillName.trim().isEmpty) {
          prefillName = user.name;
        }
        prefillEmail = user.email;
        prefillContact = user.phone;
      } catch (_) {}
    }

    emit(state.copyWith(processingStage: 2));
    final amountInPaise = (amountToPay * 100).round();
    AppLogger.bloc(
      '⚡ [PAYMENT CHECKOUT BLOC] Launching Razorpay SDK (orderId: $orderId, amountInPaise: $amountInPaise)',
    );

    final sdkResult = await sdk.openCheckout(
      keyId: keyId,
      amountInPaise: amountInPaise,
      orderId: orderId,
      currency: order.currency,
      name: 'VG WUA Water Resource',
      description: 'Water Bill ${state.bill.billNumber}',
      prefillName: prefillName,
      prefillEmail: prefillEmail,
      prefillContact: prefillContact,
      notes: {
        if (state.bill.id.isNotEmpty) 'billId': state.bill.id,
        'billNumber': state.bill.billNumber,
      },
    );

    if (sdkResult.isCancelled) {
      AppLogger.info(
        '⚡ [PAYMENT CHECKOUT BLOC] Razorpay payment cancelled by user',
      );
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.methodSelection,
          processingStage: 1,
          errorMessage:
              sdkResult.errorMessage ?? 'Payment cancelled by user.',
        ),
      );
      return;
    }

    if (!sdkResult.isSuccess) {
      AppLogger.warning(
        '⚡ [PAYMENT CHECKOUT BLOC] Razorpay payment failed: ${sdkResult.errorMessage}',
      );
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.failure,
          errorMessage: sdkResult.errorMessage ?? 'Razorpay checkout failed.',
        ),
      );
      return;
    }

    final verifyPayload = jsonEncode(sdkResult.rawPayload);
    final settledRemarks =
        customRemarks ?? 'Settled via Razorpay (${state.paymentModeDisplay})';

    await _verifyAndSettlePayment(
      remote: remote,
      provider: PaymentGatewayProvider.razorpay,
      transactionId: order.transactionId,
      orderId: sdkResult.orderId ?? orderId,
      paymentId: sdkResult.paymentId ?? order.transactionId,
      signature: sdkResult.signature ?? '',
      amount: amountToPay,
      verifyPayload: verifyPayload,
      remarks: settledRemarks,
      savePending: true,
      emit: emit,
    );
  }

  Future<void> _executeEasebuzzFlow({
    required PaymentRemoteDataSource remote,
    required EasebuzzSdkService sdk,
    required EasebuzzOrderResponse order,
    required double amountToPay,
    required String? customRemarks,
    required Emitter<PaymentCheckoutState> emit,
  }) async {
    final accessKey = order.accessKey.trim();
    if (accessKey.isEmpty ||
        accessKey.startsWith('access_key_mock_') ||
        !RegExp(r'^[a-zA-Z0-9]+$').hasMatch(accessKey)) {
      AppLogger.error(
        '❌ [PAYMENT CHECKOUT BLOC] Invalid Easebuzz accessKey received: "$accessKey"',
      );
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.failure,
          errorMessage: accessKey.isEmpty
              ? 'Unable to initialize Easebuzz payment session (empty access key).'
              : 'Backend returned an invalid/mock Easebuzz access key ($accessKey). Please verify Easebuzz merchant configuration on the server.',
        ),
      );
      return;
    }

    emit(state.copyWith(processingStage: 2));
    final payMode = EnvConfig.easebuzzPayMode;
    final keyPreview = accessKey.length > 8
        ? '${accessKey.substring(0, 4)}...${accessKey.substring(accessKey.length - 4)}'
        : accessKey;
    AppLogger.bloc(
      '⚡ [PAYMENT CHECKOUT BLOC] Launching Easebuzz SDK (payMode: $payMode, accessKey: $keyPreview, len: ${accessKey.length})',
    );

    final sdkResult = await sdk.payWithEasebuzz(
      accessKey: accessKey,
      payMode: payMode,
    );

    if (sdkResult.isCancelled) {
      AppLogger.info(
        '⚡ [PAYMENT CHECKOUT BLOC] Easebuzz payment cancelled by user',
      );
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.methodSelection,
          processingStage: 1,
          errorMessage:
              sdkResult.errorMessage ?? 'Payment cancelled by user.',
        ),
      );
      return;
    }

    if (sdkResult.isFailed) {
      AppLogger.warning(
        '⚡ [PAYMENT CHECKOUT BLOC] Easebuzz payment failed: ${sdkResult.errorMessage}',
      );
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.failure,
          errorMessage: sdkResult.errorMessage ?? 'Easebuzz checkout failed.',
        ),
      );
      return;
    }

    final verifyPayload =
        (sdkResult.paymentResponse != null &&
            sdkResult.paymentResponse!.isNotEmpty)
        ? jsonEncode(sdkResult.paymentResponse)
        : (sdkResult.rawResponse ?? '{}');

    final settledRemarks =
        customRemarks ?? 'Settled via Easebuzz (${state.paymentModeDisplay})';

    await _verifyAndSettlePayment(
      remote: remote,
      provider: PaymentGatewayProvider.easebuzz,
      transactionId: order.transactionId,
      orderId: order.orderId,
      paymentId: sdkResult.paymentId ?? order.transactionId,
      signature: sdkResult.signature ?? '',
      sdkTransactionId: sdkResult.transactionId,
      amount: amountToPay,
      verifyPayload: verifyPayload,
      remarks: settledRemarks,
      savePending: true,
      emit: emit,
    );
  }

  Future<void> _verifyAndSettlePayment({
    required PaymentRemoteDataSource remote,
    required PaymentGatewayProvider provider,
    required String transactionId,
    required String orderId,
    required String paymentId,
    required String signature,
    String? sdkTransactionId,
    required double amount,
    required String verifyPayload,
    required String remarks,
    required bool savePending,
    required Emitter<PaymentCheckoutState> emit,
  }) async {
    if (savePending && secureStorage != null) {
      try {
        await secureStorage!.savePendingPayment(
          jsonEncode({
            'billId': state.bill.id,
            'provider': provider.apiValue,
            'transactionId': transactionId,
            'orderId': orderId,
            'paymentId': paymentId,
            'signature': signature,
            'amount': amount,
            'payload': verifyPayload,
            'remarks': remarks,
          }),
        );
      } catch (_) {}
    }

    emit(state.copyWith(processingStage: 3));
    AppLogger.bloc(
      '⚡ [PAYMENT CHECKOUT BLOC] Verifying ${provider.displayName} transaction: $transactionId',
    );

    final verifyResult = await remote.verifyPaymentOrder(
      EasebuzzVerifyRequest(
        transactionId: transactionId,
        orderId: orderId,
        paymentId: paymentId,
        signature: signature,
        amount: amount,
        payload: verifyPayload,
      ),
    );

    if (!verifyResult.verified) {
      await secureStorage?.clearPendingPayment();
      AppLogger.error(
        '❌ [PAYMENT CHECKOUT BLOC] ${provider.displayName} verification failed: ${verifyResult.message}',
      );
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.failure,
          errorMessage:
              verifyResult.message ??
              'Payment verification failed with ${provider.displayName} gateway.',
        ),
      );
      return;
    }

    final verifiedPaymentId = verifyResult.paymentId ?? paymentId;
    final verifiedTxnId =
        verifyResult.transactionId ?? sdkTransactionId ?? transactionId;

    await remote.postReceiptEntry(
      amount: amount,
      transactionRefNo: verifiedPaymentId,
      farmerMemberId:
          state.bill.farmerMemberId ??
          int.tryParse(state.bill.consumerId ?? ''),
      societyId: state.bill.societyId,
      fiscalYear: state.bill.fiscalYear,
      season: state.bill.season,
      remarks: remarks,
    );

    await secureStorage?.clearPendingPayment();

    final settledPayment = PaymentEntity(
      id: verifiedPaymentId,
      paymentNumber: verifiedTxnId,
      status: PaymentStatus.success,
      amount: amount,
      paymentDate: DateTime.now(),
      billId: state.bill.id,
      billNumber: state.bill.billNumber,
      consumerId: state.bill.consumerId,
      consumerName: state.bill.consumerName,
      wuaSocietyName: state.bill.wuaSocietyName,
      season: state.bill.season,
      cropType: state.bill.cropType,
      paymentMode: '${provider.displayName} Gateway',
      gatewayTransactionId: verifiedPaymentId,
      bankReference: verifiedTxnId,
      gatewayName: provider.gatewayLabel,
      remarks: remarks,
      farmerMemberId:
          state.bill.farmerMemberId ??
          int.tryParse(state.bill.consumerId ?? ''),
      societyId: state.bill.societyId,
      fiscalYear: state.bill.fiscalYear,
    );

    AppLogger.info(
      '✅ [PAYMENT CHECKOUT BLOC] ${provider.displayName} payment verified: ${settledPayment.paymentNumber}',
    );
    paymentRefreshNotifier.value++;
    emit(
      state.copyWith(
        step: PaymentCheckoutStep.success,
        completedPayment: settledPayment,
      ),
    );
  }

  Future<void> _onRecoverPendingPayment(
    RecoverPendingPaymentEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) async {
    final storage = secureStorage;
    final remote = paymentRemoteDataSource;
    if (storage == null || remote == null) return;

    try {
      final raw = await storage.getPendingPayment();
      if (raw == null || raw.isEmpty) return;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      if (decoded['billId']?.toString() != state.bill.id) return;

      final provider = PaymentGatewayProviderX.fromApi(
        decoded['provider']?.toString() ?? 'EASEBUZZ',
      );
      final txnId = decoded['transactionId']?.toString() ?? '';
      final orderId = decoded['orderId']?.toString() ?? txnId;
      final paymentId = decoded['paymentId']?.toString() ?? txnId;
      final signature = decoded['signature']?.toString() ?? '';
      final amount = (decoded['amount'] as num?)?.toDouble() ?? 0.0;
      final payload = decoded['payload']?.toString() ?? '{}';
      final remarks =
          decoded['remarks']?.toString() ??
          'Settled via ${provider.displayName}';

      if (txnId.isEmpty || amount <= 0) {
        await storage.clearPendingPayment();
        return;
      }

      AppLogger.bloc(
        '⚡ [PAYMENT CHECKOUT BLOC] Recovering pending ${provider.displayName} txn: $txnId',
      );
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.processing,
          processingStage: 3,
          errorMessage: null,
        ),
      );

      final verifyResult = await remote.verifyPaymentOrder(
        EasebuzzVerifyRequest(
          transactionId: txnId,
          orderId: orderId,
          paymentId: paymentId,
          signature: signature,
          amount: amount,
          payload: payload,
        ),
      );

      if (!verifyResult.verified) {
        await storage.clearPendingPayment();
        emit(
          state.copyWith(
            step: PaymentCheckoutStep.methodSelection,
            processingStage: 1,
            errorMessage: verifyResult.message,
          ),
        );
        return;
      }

      final verifiedPaymentId = verifyResult.paymentId ?? paymentId;
      final verifiedTxnId = verifyResult.transactionId ?? txnId;

      await remote.postReceiptEntry(
        amount: amount,
        transactionRefNo: verifiedPaymentId,
        farmerMemberId:
            state.bill.farmerMemberId ??
            int.tryParse(state.bill.consumerId ?? ''),
        societyId: state.bill.societyId,
        fiscalYear: state.bill.fiscalYear,
        season: state.bill.season,
        remarks: remarks,
      );

      await storage.clearPendingPayment();
      paymentRefreshNotifier.value++;

      emit(
        state.copyWith(
          step: PaymentCheckoutStep.success,
          completedPayment: PaymentEntity(
            id: verifiedPaymentId,
            paymentNumber: verifiedTxnId,
            status: PaymentStatus.success,
            amount: amount,
            paymentDate: DateTime.now(),
            billId: state.bill.id,
            billNumber: state.bill.billNumber,
            consumerId: state.bill.consumerId,
            consumerName: state.bill.consumerName,
            wuaSocietyName: state.bill.wuaSocietyName,
            season: state.bill.season,
            cropType: state.bill.cropType,
            paymentMode: '${provider.displayName} Gateway',
            gatewayTransactionId: verifiedPaymentId,
            bankReference: verifiedTxnId,
            gatewayName: provider.gatewayLabel,
            remarks: remarks,
            farmerMemberId:
                state.bill.farmerMemberId ??
                int.tryParse(state.bill.consumerId ?? ''),
            societyId: state.bill.societyId,
            fiscalYear: state.bill.fiscalYear,
          ),
        ),
      );
    } catch (e) {
      AppLogger.warning('Pending payment recovery deferred: $e');
      emit(
        state.copyWith(
          step: PaymentCheckoutStep.methodSelection,
          processingStage: 1,
          errorMessage: 'A previous payment is pending settlement. Tap Pay to retry verification.',
        ),
      );
    }
  }

  void _onUpdatePaymentAmount(
    UpdatePaymentAmountEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) {
    emit(
      state.copyWith(
        customAmount: event.amount,
        clearCustomAmount: event.amount == null,
        errorMessage: null,
      ),
    );
  }

  void _onResetCheckout(
    ResetPaymentCheckoutEvent event,
    Emitter<PaymentCheckoutState> emit,
  ) {
    emit(
      state.copyWith(
        step: PaymentCheckoutStep.methodSelection,
        processingStage: 1,
        errorMessage: null,
      ),
    );
  }
}
