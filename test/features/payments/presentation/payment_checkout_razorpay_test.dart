import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wua_mobile/features/bills/domain/entities/bill_entity.dart';
import 'package:wua_mobile/features/payments/data/datasources/payment_remote_datasource.dart';
import 'package:wua_mobile/features/payments/data/datasources/razorpay_sdk_service.dart';
import 'package:wua_mobile/features/payments/data/models/easebuzz_order_model.dart';
import 'package:wua_mobile/features/payments/data/models/easebuzz_verify_model.dart';
import 'package:wua_mobile/features/payments/presentation/bloc/payment_checkout/payment_checkout_bloc.dart';
import 'package:wua_mobile/features/payments/presentation/bloc/payment_checkout/payment_checkout_event.dart';
import 'package:wua_mobile/features/payments/presentation/bloc/payment_checkout/payment_checkout_state.dart';

class MockPaymentRemoteDataSource extends Mock
    implements PaymentRemoteDataSource {}

class MockRazorpaySdkService extends Mock implements RazorpaySdkService {}

class FakeEasebuzzOrderRequest extends Fake implements EasebuzzOrderRequest {}

class FakeEasebuzzVerifyRequest extends Fake implements EasebuzzVerifyRequest {}

void main() {
  late MockPaymentRemoteDataSource mockRemoteDataSource;
  late MockRazorpaySdkService mockRazorpayService;

  const tBill = BillEntity(
    id: '105',
    billNumber: 'WUA/PANI/2024/105',
    status: BillStatus.pending,
    totalAmount: 1240.0,
    outstandingAmount: 1240.0,
    consumerId: '501',
    consumerName: 'Ramesh Patil',
    wuaSocietyName: 'Ganga-Godavari WUA #12',
    season: 'Rabi Season (2024-25)',
    cropType: 'Wheat',
  );

  setUpAll(() {
    registerFallbackValue(FakeEasebuzzOrderRequest());
    registerFallbackValue(FakeEasebuzzVerifyRequest());
  });

  setUp(() {
    mockRemoteDataSource = MockPaymentRemoteDataSource();
    mockRazorpayService = MockRazorpaySdkService();
  });

  PaymentCheckoutBloc buildBloc() {
    return PaymentCheckoutBloc(
      paymentRemoteDataSource: mockRemoteDataSource,
      razorpaySdkService: mockRazorpayService,
      initialBill: tBill,
    );
  }

  group('PaymentCheckoutBloc with Razorpay SDK', () {
    const orderResponse = EasebuzzOrderResponse(
      transactionId: 'TXN_RZP_105',
      orderId: 'order_rzp_105',
      amount: 1240.0,
      currency: 'INR',
      accessKey: '',
      keyId: 'rzp_test_key123',
      provider: 'RAZORPAY',
    );

    const sdkSuccess = RazorpaySdkResult(
      isSuccess: true,
      paymentId: 'pay_rzp_105',
      orderId: 'order_rzp_105',
      signature: 'sig_rzp_105',
      rawPayload: {
        'razorpay_payment_id': 'pay_rzp_105',
        'razorpay_order_id': 'order_rzp_105',
        'razorpay_signature': 'sig_rzp_105',
      },
    );

    const verifyResponse = EasebuzzVerifyResponse(
      verified: true,
      transactionId: 'TXN_RZP_105',
      paymentId: 'pay_rzp_105',
      status: 'SUCCESS',
    );

    const sdkCancelled = RazorpaySdkResult(
      isSuccess: false,
      isCancelled: true,
      errorMessage: 'Payment was cancelled by user.',
    );

    blocTest<PaymentCheckoutBloc, PaymentCheckoutState>(
      'executes successful Razorpay order, checkout, verification, and receipt sync',
      build: () {
        when(() => mockRemoteDataSource.createPaymentOrder(any()))
            .thenAnswer((_) async => orderResponse);
        when(
          () => mockRazorpayService.openCheckout(
            keyId: 'rzp_test_key123',
            amountInPaise: 124000,
            orderId: 'order_rzp_105',
            currency: 'INR',
            name: any(named: 'name'),
            description: any(named: 'description'),
            prefillName: any(named: 'prefillName'),
            prefillEmail: any(named: 'prefillEmail'),
            prefillContact: any(named: 'prefillContact'),
            notes: any(named: 'notes'),
          ),
        ).thenAnswer((_) async => sdkSuccess);
        when(() => mockRemoteDataSource.verifyPaymentOrder(any()))
            .thenAnswer((_) async => verifyResponse);
        when(
          () => mockRemoteDataSource.postReceiptEntry(
            amount: any(named: 'amount'),
            transactionRefNo: any(named: 'transactionRefNo'),
            farmerMemberId: any(named: 'farmerMemberId'),
            societyId: any(named: 'societyId'),
            fiscalYear: any(named: 'fiscalYear'),
            season: any(named: 'season'),
            remarks: any(named: 'remarks'),
          ),
        ).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) {
        bloc.add(
          const SelectPaymentProviderEvent(PaymentGatewayProvider.razorpay),
        );
        bloc.add(const ExecutePaymentEvent());
      },
      expect: () => [
        isA<PaymentCheckoutState>().having(
          (s) => s.selectedProvider,
          'provider',
          PaymentGatewayProvider.razorpay,
        ),
        isA<PaymentCheckoutState>()
            .having((s) => s.step, 'step', PaymentCheckoutStep.processing)
            .having((s) => s.processingStage, 'stage', 1),
        isA<PaymentCheckoutState>()
            .having((s) => s.step, 'step', PaymentCheckoutStep.processing)
            .having((s) => s.processingStage, 'stage', 2),
        isA<PaymentCheckoutState>()
            .having((s) => s.step, 'step', PaymentCheckoutStep.processing)
            .having((s) => s.processingStage, 'stage', 3),
        isA<PaymentCheckoutState>()
            .having((s) => s.step, 'step', PaymentCheckoutStep.success)
            .having(
              (s) => s.completedPayment?.gatewayName,
              'gatewayName',
              'Razorpay Payment Gateway',
            ),
      ],
      verify: (_) {
        verify(() => mockRemoteDataSource.createPaymentOrder(any())).called(1);
        verify(
          () => mockRazorpayService.openCheckout(
            keyId: 'rzp_test_key123',
            amountInPaise: 124000,
            orderId: 'order_rzp_105',
            currency: 'INR',
            name: any(named: 'name'),
            description: any(named: 'description'),
            prefillName: any(named: 'prefillName'),
            prefillEmail: any(named: 'prefillEmail'),
            prefillContact: any(named: 'prefillContact'),
            notes: any(named: 'notes'),
          ),
        ).called(1);
        verify(() => mockRemoteDataSource.verifyPaymentOrder(any())).called(1);
        verify(
          () => mockRemoteDataSource.postReceiptEntry(
            amount: 1240.0,
            transactionRefNo: 'pay_rzp_105',
            farmerMemberId: 501,
            societyId: any(named: 'societyId'),
            fiscalYear: any(named: 'fiscalYear'),
            season: 'Rabi Season (2024-25)',
            remarks: any(named: 'remarks'),
          ),
        ).called(1);
      },
    );

    blocTest<PaymentCheckoutBloc, PaymentCheckoutState>(
      'reverts to methodSelection when user cancels Razorpay payment',
      build: () {
        when(() => mockRemoteDataSource.createPaymentOrder(any()))
            .thenAnswer((_) async => orderResponse);
        when(
          () => mockRazorpayService.openCheckout(
            keyId: 'rzp_test_key123',
            amountInPaise: 124000,
            orderId: 'order_rzp_105',
            currency: 'INR',
            name: any(named: 'name'),
            description: any(named: 'description'),
            prefillName: any(named: 'prefillName'),
            prefillEmail: any(named: 'prefillEmail'),
            prefillContact: any(named: 'prefillContact'),
            notes: any(named: 'notes'),
          ),
        ).thenAnswer((_) async => sdkCancelled);
        return buildBloc();
      },
      act: (bloc) {
        bloc.add(
          const SelectPaymentProviderEvent(PaymentGatewayProvider.razorpay),
        );
        bloc.add(const ExecutePaymentEvent());
      },
      expect: () => [
        isA<PaymentCheckoutState>().having(
          (s) => s.selectedProvider,
          'provider',
          PaymentGatewayProvider.razorpay,
        ),
        isA<PaymentCheckoutState>()
            .having((s) => s.step, 'step', PaymentCheckoutStep.processing)
            .having((s) => s.processingStage, 'stage', 1),
        isA<PaymentCheckoutState>()
            .having((s) => s.step, 'step', PaymentCheckoutStep.processing)
            .having((s) => s.processingStage, 'stage', 2),
        isA<PaymentCheckoutState>()
            .having((s) => s.step, 'step', PaymentCheckoutStep.methodSelection)
            .having((s) => s.errorMessage, 'msg', contains('cancelled')),
      ],
    );
  });
}
