import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wua_mobile/core/l10n/l10n.dart';
import 'package:wua_mobile/core/theme/app_theme.dart';
import 'package:wua_mobile/features/authentication/domain/entities/user_entity.dart';
import 'package:wua_mobile/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:wua_mobile/features/authentication/presentation/bloc/auth_event.dart';
import 'package:wua_mobile/features/authentication/presentation/bloc/auth_state.dart';
import 'package:wua_mobile/features/bills/domain/entities/bill_entity.dart';
import 'package:wua_mobile/features/bills/domain/repositories/bill_repository.dart';
import 'package:wua_mobile/features/farmer_services/data/datasources/farmer_services_remote_datasource.dart';
import 'package:wua_mobile/features/farmer_services/data/models/farm_details_model.dart';
import 'package:wua_mobile/features/farmer_services/data/models/farmer_document_model.dart';
import 'package:wua_mobile/features/farmer_services/data/models/society_info_model.dart';
import 'package:wua_mobile/features/farmer_services/data/models/water_rate_model.dart';
import 'package:wua_mobile/features/farmer_services/presentation/pages/farmer_documents_page.dart';
import 'package:wua_mobile/features/farmer_services/presentation/pages/farmer_ledger_page.dart';
import 'package:wua_mobile/features/farmer_services/presentation/pages/my_farm_page.dart';
import 'package:wua_mobile/features/farmer_services/presentation/pages/water_rates_page.dart';
import 'package:wua_mobile/features/farmer_services/presentation/pages/wua_directory_page.dart';
import 'package:wua_mobile/features/payments/domain/entities/payment_entity.dart';
import 'package:wua_mobile/features/payments/domain/repositories/payment_repository.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockFarmerServicesRemoteDataSource extends Mock
    implements FarmerServicesRemoteDataSource {}

class MockBillRepository extends Mock implements BillRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

void main() {
  late MockAuthBloc mockAuthBloc;
  late MockFarmerServicesRemoteDataSource mockRemote;
  late MockBillRepository mockBillRepo;
  late MockPaymentRepository mockPaymentRepo;

  final tUser = UserEntity(
    id: '1',
    name: 'Ramesh Patil',
    email: 'ramesh@example.com',
    phone: '9876543210',
    role: UserRole.farmer,
    isVerified: true,
    createdAt: DateTime(2025, 1, 1),
    societyId: 12,
    refTable: 'society_farmer',
    refTableId: 501,
  );

  setUp(() {
    mockAuthBloc = MockAuthBloc();
    mockRemote = MockFarmerServicesRemoteDataSource();
    mockBillRepo = MockBillRepository();
    mockPaymentRepo = MockPaymentRepository();

    when(() => mockAuthBloc.state).thenReturn(AuthAuthenticated(user: tUser));
  });

  Widget wrap(Widget child) {
    return BlocProvider<AuthBloc>.value(
      value: mockAuthBloc,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );
  }

  group('Farmer Services Models', () {
    test('parses FarmDetailsModel, FamilyMemberModel, SocietyInfoModel, WaterRateModel, FarmerDocumentModel', () {
      final farm = FarmDetailsModel.fromJson(const {
        'id': 1,
        'village': 'Pimpalgaon',
        'surveyNo': '42/1',
        'area': 3.5,
        'source': 'Canal',
        'rateType': 'Flow',
        'motor': 5,
      });
      expect(farm.surveyNo, '42/1');
      expect(farm.area, 3.5);

      final family = FamilyMemberModel.fromJson(const {
        'id': 2,
        'name': 'Suresh Patil',
        'relation': 'Son',
        'age': 24,
      });
      expect(family.name, 'Suresh Patil');
      expect(family.relation, 'Son');

      final society = SocietyInfoModel.fromJson(const {
        'id': 12,
        'sName': 'Ganga WUA #12',
        'sRegistrationNo': 'REG/12',
      });
      expect(society.name, 'Ganga WUA #12');

      final rate = WaterRateModel.fromJson(const {
        'id': 9,
        'sCrop': 'Sugarcane',
        'sSeason': 'Rabi',
        'nRate': 450.0,
        'sUnit': 'Acre',
      });
      expect(rate.crop, 'Sugarcane');
      expect(rate.rate, 450.0);

      final doc = FarmerDocumentModel.fromJson(const {
        'id': 5,
        'fileName': '7_12_extract.pdf',
        'docType': 'FARMER_KYC',
        'fileUuid': 'uuid-123',
      });
      expect(doc.fileName, '7_12_extract.pdf');
      expect(doc.fileUuid, 'uuid-123');
    });
  });

  group('Farmer Services Pages', () {
    testWidgets('MyFarmPage renders overview, farm plots, and family members', (
      tester,
    ) async {
      when(() => mockRemote.getFarmerProfile(501)).thenAnswer(
        (_) async => const SocietyFarmerProfileModel(
          id: 501,
          name: 'Ramesh Patil',
          registrationNo: 'REG-501',
          surveyNo: '42/1',
          farmArea: 3.5,
          typeOfCrop: 'Wheat',
        ),
      );
      when(() => mockRemote.getFarmDetails(501)).thenAnswer(
        (_) async => const [
          FarmDetailsModel(
            id: 1,
            village: 'Pimpalgaon',
            surveyNo: '42/1',
            area: 3.5,
            source: 'Canal',
          ),
        ],
      );
      when(() => mockRemote.getFamilyDetails(501)).thenAnswer(
        (_) async => const [
          FamilyMemberModel(id: 1, name: 'Suresh Patil', relation: 'Son', age: 24),
        ],
      );

      await tester.pumpWidget(wrap(MyFarmPage(remoteDataSource: mockRemote)));
      await tester.pumpAndSettle();

      expect(find.text('Ramesh Patil'), findsOneWidget);
      expect(find.text('Survey / Gat: 42/1'), findsOneWidget);
      expect(find.text('Suresh Patil'), findsOneWidget);
    });

    testWidgets('WaterRatesPage renders seasons and crop tariff', (
      tester,
    ) async {
      when(() => mockRemote.getWaterRates(societyId: 12)).thenAnswer(
        (_) async => const [
          WaterRateModel(
            id: 1,
            crop: 'Wheat',
            season: 'Rabi',
            rate: 320,
            unit: 'Acre',
          ),
        ],
      );
      when(() => mockRemote.getSeasons(12)).thenAnswer(
        (_) async => const [
          SeasonMasterModel(id: 1, season: 'Rabi 2025-26', status: 'Active'),
        ],
      );

      await tester.pumpWidget(wrap(WaterRatesPage(remoteDataSource: mockRemote)));
      await tester.pumpAndSettle();

      expect(find.text('Rabi 2025-26'), findsOneWidget);
      expect(find.text('Wheat'), findsOneWidget);
      expect(find.text('₹ 320'), findsOneWidget);
    });

    testWidgets('WaterRatesPage renders friendly empty state when no rates exist', (
      tester,
    ) async {
      when(() => mockRemote.getWaterRates(societyId: 12))
          .thenAnswer((_) async => const []);
      when(() => mockRemote.getSeasons(12)).thenAnswer((_) async => const []);

      await tester.pumpWidget(wrap(WaterRatesPage(remoteDataSource: mockRemote)));
      await tester.pumpAndSettle();

      expect(find.text('No Water Tariff Published Yet'), findsOneWidget);
      expect(find.text('Refresh Rates'), findsOneWidget);
    });

    testWidgets('WuaDirectoryPage renders society, bank, and executive body', (
      tester,
    ) async {
      when(() => mockRemote.getSociety(12)).thenAnswer(
        (_) async => const SocietyInfoModel(
          id: 12,
          name: 'Ganga WUA #12',
          registrationNo: 'REG/12',
        ),
      );
      when(() => mockRemote.getExecutiveBody(12)).thenAnswer(
        (_) async => const [
          ExecutiveMemberModel(
            id: 1,
            name: 'Anil Deshmukh',
            designation: 'President',
            mobile: '9999999999',
          ),
        ],
      );
      when(() => mockRemote.getSocietyBankDetails(12)).thenAnswer(
        (_) async => const [
          BankAccountModel(
            id: 1,
            bankName: 'Bank of Maharashtra',
            accountNo: '1234567890',
            ifscCode: 'MAHB0001234',
          ),
        ],
      );

      await tester.pumpWidget(
        wrap(WuaDirectoryPage(remoteDataSource: mockRemote)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ganga WUA #12'), findsOneWidget);
      expect(find.text('Bank of Maharashtra'), findsOneWidget);
      expect(find.text('Anil Deshmukh'), findsOneWidget);
    });

    testWidgets('FarmerLedgerPage combines bills and receipts', (tester) async {
      when(() => mockBillRepo.getBills()).thenAnswer(
        (_) async => const Right([
          BillEntity(
            id: '1',
            billNumber: 'BILL-001',
            status: BillStatus.pending,
            totalAmount: 1000,
            outstandingAmount: 400,
          ),
        ]),
      );
      when(() => mockPaymentRepo.getPayments()).thenAnswer(
        (_) async => Right([
          PaymentEntity(
            id: 'p1',
            paymentNumber: 'REC-001',
            status: PaymentStatus.success,
            amount: 600,
            paymentDate: DateTime(2026, 1, 10),
          ),
        ]),
      );
      when(() => mockRemote.getFarmerProfile(501)).thenAnswer((_) async => null);

      await tester.pumpWidget(
        wrap(
          FarmerLedgerPage(
            billRepository: mockBillRepo,
            paymentRepository: mockPaymentRepo,
            remoteDataSource: mockRemote,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bill BILL-001'), findsOneWidget);
      expect(find.text('Receipt REC-001'), findsOneWidget);
      expect(find.text('₹ 400.00'), findsOneWidget);
    });

    testWidgets(
      'FarmerLedgerPage renders without an ancestor AuthBloc provider',
      (tester) async {
        when(() => mockBillRepo.getBills()).thenAnswer(
          (_) async => const Right([]),
        );
        when(() => mockPaymentRepo.getPayments()).thenAnswer(
          (_) async => const Right([]),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: FarmerLedgerPage(
              billRepository: mockBillRepo,
              paymentRepository: mockPaymentRepo,
              remoteDataSource: mockRemote,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Account Ledger'), findsOneWidget);
        expect(find.text('Transactions (0)'), findsOneWidget);
      },
    );

    testWidgets('FarmerDocumentsPage renders documents list', (tester) async {
      when(() => mockRemote.getDocuments(refTableId: 501, societyId: 12))
          .thenAnswer(
            (_) async => const [
              FarmerDocumentModel(
                id: 1,
                fileName: '7_12_extract.pdf',
                docType: 'FARMER_KYC',
                docStatus: 'VERIFIED',
              ),
            ],
          );

      await tester.pumpWidget(
        wrap(FarmerDocumentsPage(remoteDataSource: mockRemote)),
      );
      await tester.pumpAndSettle();

      expect(find.text('7_12_extract.pdf'), findsOneWidget);
    });
  });
}
