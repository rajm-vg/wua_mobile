import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:wua_mobile/core/logger/app_logger.dart';

/// Parsed outcome returned after the Razorpay Checkout SDK finishes.
class RazorpaySdkResult extends Equatable {
  const RazorpaySdkResult({
    required this.isSuccess,
    this.isCancelled = false,
    this.paymentId,
    this.orderId,
    this.signature,
    this.errorCode,
    this.errorMessage,
    this.rawPayload = const {},
  });

  factory RazorpaySdkResult.fromSuccess(PaymentSuccessResponse response) {
    return RazorpaySdkResult(
      isSuccess: true,
      paymentId: response.paymentId,
      orderId: response.orderId,
      signature: response.signature,
      rawPayload: {
        'razorpay_payment_id': response.paymentId,
        'razorpay_order_id': response.orderId,
        'razorpay_signature': response.signature,
      },
    );
  }

  factory RazorpaySdkResult.fromFailure(PaymentFailureResponse response) {
    final code = response.code;
    final message = response.message ?? 'Payment failed';
    final isCancelled =
        code == Razorpay.PAYMENT_CANCELLED ||
        message.toLowerCase().contains('cancel');
    return RazorpaySdkResult(
      isSuccess: false,
      isCancelled: isCancelled,
      errorCode: code,
      errorMessage: isCancelled ? 'Payment was cancelled by user.' : message,
      rawPayload: {
        'code': code,
        'message': response.message,
        if (response.error != null) 'error': response.error,
      },
    );
  }

  final bool isSuccess;
  final bool isCancelled;
  final String? paymentId;
  final String? orderId;
  final String? signature;
  final int? errorCode;
  final String? errorMessage;
  final Map<String, dynamic> rawPayload;

  @override
  List<Object?> get props => [
    isSuccess,
    isCancelled,
    paymentId,
    orderId,
    signature,
    errorCode,
    errorMessage,
    rawPayload,
  ];
}

/// Abstraction over the Razorpay Flutter SDK for testability and DI.
abstract class RazorpaySdkService {
  Future<RazorpaySdkResult> openCheckout({
    required String keyId,
    required int amountInPaise,
    required String orderId,
    String currency = 'INR',
    String name = 'VG WUA Water Resource',
    String description = 'Water Bill Payment',
    String? prefillName,
    String? prefillEmail,
    String? prefillContact,
    Map<String, dynamic>? notes,
  });
}

class RazorpaySdkServiceImpl implements RazorpaySdkService {
  RazorpaySdkServiceImpl({Razorpay Function()? razorpayFactory})
    : _razorpayFactory = razorpayFactory ?? Razorpay.new;

  final Razorpay Function() _razorpayFactory;

  @override
  Future<RazorpaySdkResult> openCheckout({
    required String keyId,
    required int amountInPaise,
    required String orderId,
    String currency = 'INR',
    String name = 'VG WUA Water Resource',
    String description = 'Water Bill Payment',
    String? prefillName,
    String? prefillEmail,
    String? prefillContact,
    Map<String, dynamic>? notes,
  }) async {
    final razorpay = _razorpayFactory();
    final completer = Completer<RazorpaySdkResult>();

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (
      PaymentSuccessResponse response,
    ) {
      AppLogger.info(
        '✅ [RAZORPAY SDK] Success: paymentId=${response.paymentId}, orderId=${response.orderId}',
      );
      if (!completer.isCompleted) {
        completer.complete(RazorpaySdkResult.fromSuccess(response));
      }
    });

    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (
      PaymentFailureResponse response,
    ) {
      AppLogger.warning(
        '⚠️ [RAZORPAY SDK] Error: code=${response.code}, message=${response.message}',
      );
      if (!completer.isCompleted) {
        completer.complete(RazorpaySdkResult.fromFailure(response));
      }
    });

    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (
      ExternalWalletResponse response,
    ) {
      AppLogger.info(
        '📱 [RAZORPAY SDK] External wallet selected: ${response.walletName}',
      );
      if (!completer.isCompleted) {
        completer.complete(
          RazorpaySdkResult(
            isSuccess: false,
            errorMessage:
                'External wallet selected (${response.walletName ?? 'Wallet'}). Please retry if payment did not complete.',
            rawPayload: {'externalWallet': response.walletName},
          ),
        );
      }
    });

    final options = <String, dynamic>{
      'key': keyId,
      'amount': amountInPaise,
      'currency': currency,
      'name': name,
      'description': description,
      'order_id': orderId,
      'prefill': {
        if (prefillName != null && prefillName.isNotEmpty) 'name': prefillName,
        if (prefillEmail != null && prefillEmail.isNotEmpty)
          'email': prefillEmail,
        if (prefillContact != null && prefillContact.isNotEmpty)
          'contact': prefillContact,
      },
      if (notes != null && notes.isNotEmpty) 'notes': notes,
      'theme': {'color': '#1565C0'},
    };

    try {
      AppLogger.info(
        '💳 [RAZORPAY SDK] Opening checkout (orderId=$orderId, amount=$amountInPaise paise)',
      );
      razorpay.open(options);
      return await completer.future;
    } catch (e) {
      AppLogger.error('❌ [RAZORPAY SDK] Failed to open checkout: $e');
      return RazorpaySdkResult(
        isSuccess: false,
        errorMessage: 'Unable to launch Razorpay checkout: $e',
      );
    } finally {
      razorpay.clear();
    }
  }
}
