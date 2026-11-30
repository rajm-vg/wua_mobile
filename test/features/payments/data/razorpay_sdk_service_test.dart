import 'package:flutter_test/flutter_test.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:wua_mobile/features/payments/data/datasources/razorpay_sdk_service.dart';

void main() {
  group('RazorpaySdkResult', () {
    test('fromSuccess maps paymentId, orderId, and signature', () {
      final response = PaymentSuccessResponse(
        'pay_rzp_001',
        'order_rzp_001',
        'sig_rzp_001',
        null,
      );

      final result = RazorpaySdkResult.fromSuccess(response);

      expect(result.isSuccess, isTrue);
      expect(result.isCancelled, isFalse);
      expect(result.paymentId, 'pay_rzp_001');
      expect(result.orderId, 'order_rzp_001');
      expect(result.signature, 'sig_rzp_001');
      expect(result.rawPayload, {
        'razorpay_payment_id': 'pay_rzp_001',
        'razorpay_order_id': 'order_rzp_001',
        'razorpay_signature': 'sig_rzp_001',
      });
    });

    test('fromFailure marks PAYMENT_CANCELLED as cancelled', () {
      final response = PaymentFailureResponse(
        Razorpay.PAYMENT_CANCELLED,
        'User cancelled payment',
        null,
      );

      final result = RazorpaySdkResult.fromFailure(response);

      expect(result.isSuccess, isFalse);
      expect(result.isCancelled, isTrue);
      expect(result.errorCode, Razorpay.PAYMENT_CANCELLED);
      expect(result.errorMessage, 'Payment was cancelled by user.');
    });

    test('fromFailure marks network/gateway error as failed, not cancelled', () {
      final response = PaymentFailureResponse(
        Razorpay.NETWORK_ERROR,
        'Network error occurred',
        null,
      );

      final result = RazorpaySdkResult.fromFailure(response);

      expect(result.isSuccess, isFalse);
      expect(result.isCancelled, isFalse);
      expect(result.errorCode, Razorpay.NETWORK_ERROR);
      expect(result.errorMessage, 'Network error occurred');
    });
  });
}
