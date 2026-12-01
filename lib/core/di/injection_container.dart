import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wua_mobile/core/logger/app_logger.dart';
import 'package:wua_mobile/core/network/api_client.dart';
import 'package:wua_mobile/core/network/network_info.dart';
import 'package:wua_mobile/core/network/network_module.dart';
import 'package:wua_mobile/core/router/app_router.dart';
import 'package:wua_mobile/core/services/services.dart';
import 'package:wua_mobile/core/storage/preference_storage_service.dart';
import 'package:wua_mobile/core/storage/secure_storage_service.dart';
// Feature imports — uncomment as features are implemented.
import 'package:wua_mobile/features/authentication/authentication.dart';
import 'package:wua_mobile/features/bills/bills.dart';
import 'package:wua_mobile/features/farmer_services/data/datasources/farmer_services_remote_datasource.dart';
import 'package:wua_mobile/features/notifications/notifications.dart';
import 'package:wua_mobile/features/payments/payments.dart';
import 'package:wua_mobile/features/water_usage/water_usage.dart';

/// Global service locator instance.
final GetIt sl = GetIt.instance;

/// Initializes all dependencies.
/// Must be called before [runApp].
Future<void> initDependencies() async {
  AppLogger.info('Initializing dependencies…');

  // ─── External ───────────────────────────────────────────────
  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(sharedPreferences);
  sl.registerLazySingleton<Connectivity>(Connectivity.new);

  // ─── Core: Storage ──────────────────────────────────────────
  sl.registerLazySingleton<SecureStorageService>(SecureStorageService.new);
  sl.registerLazySingleton<PreferenceStorageService>(
    () => PreferenceStorageService(prefs: sl<SharedPreferences>()),
  );
  sl.registerLazySingleton<SnackBarService>(SnackBarService.new);

  // ─── Core: Network ─────────────────────────────────────────
  sl.registerLazySingleton<NetworkInfo>(
    () => NetworkInfoImpl(connectivity: sl<Connectivity>()),
  );
  sl.registerLazySingleton<ApiClient>(
    () => NetworkModule.provideApiClient(
      secureStorage: sl<SecureStorageService>(),
      onTokenExpired: () {
        AppLogger.warning('Token expired — triggering logout.');
        unawaited(
          sl<SecureStorageService>().clearAll().then((_) {
            if (sl.isRegistered<AppRouter>()) {
              sl<AppRouter>().refresh();
            }
          }),
        );
      },
    ),
  );

  // ─── Core: Router ──────────────────────────────────────────
  sl.registerLazySingleton<AppRouter>(
    () => AppRouter(secureStorage: sl<SecureStorageService>()),
  );

  // ─── Feature: Authentication ───────────────────────────────
  await _initAuthenticationFeature();

  // ─── Feature: Bills ────────────────────────────────────────
  await _initBillsFeature();

  // ─── Feature: Payments ─────────────────────────────────────
  await _initPaymentsFeature();

  // ─── Feature: Notifications ────────────────────────────────
  await _initNotificationsFeature();

  // ─── Feature: Water Usage ──────────────────────────────────
  await _initWaterUsageFeature();

  // ─── Feature: Farmer Services ──────────────────────────────
  sl.registerLazySingleton<FarmerServicesRemoteDataSource>(
    () => FarmerServicesRemoteDataSourceImpl(apiClient: sl()),
  );

  AppLogger.info('Dependencies initialized ✓');
}

// ═══════════════════════════════════════════════════════════════
// Feature DI registration methods
// ═══════════════════════════════════════════════════════════════

Future<void> _initAuthenticationFeature() async {
  // Data Sources
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(apiClient: sl()),
  );
  sl.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(secureStorage: sl()),
  );

  // Repository
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      networkInfo: sl(),
    ),
  );

  // Use Cases
  sl.registerLazySingleton(() => LoginUseCase(sl()));
  sl.registerLazySingleton(() => RegisterUseCase(sl()));
  sl.registerLazySingleton(() => LogoutUseCase(sl()));
  sl.registerLazySingleton(() => GetCachedUserUseCase(sl()));

  // Bloc
  sl.registerFactory(
    () => AuthBloc(
      loginUseCase: sl(),
      registerUseCase: sl(),
      logoutUseCase: sl(),
      getCachedUserUseCase: sl(),
    ),
  );
}

Future<void> _initBillsFeature() async {
  // Data Sources
  sl.registerLazySingleton<BillRemoteDataSource>(
    () => BillRemoteDataSourceImpl(apiClient: sl(), authLocalDataSource: sl()),
  );

  // Repository
  sl.registerLazySingleton<BillRepository>(
    () => BillRepositoryImpl(remoteDataSource: sl(), networkInfo: sl()),
  );

  // Use Cases
  sl.registerLazySingleton(() => GetBillsUseCase(sl()));
  sl.registerLazySingleton(() => GetBillByIdUseCase(sl()));

  // Bloc
  sl.registerFactory(
    () => BillsBloc(getBillsUseCase: sl(), getBillByIdUseCase: sl()),
  );
}

Future<void> _initPaymentsFeature() async {
  // Data Sources
  sl.registerLazySingleton<EasebuzzSdkService>(
    EasebuzzSdkServiceImpl.new,
  );
  sl.registerLazySingleton<RazorpaySdkService>(
    RazorpaySdkServiceImpl.new,
  );
  sl.registerLazySingleton<PaymentRemoteDataSource>(
    () => PaymentRemoteDataSourceImpl(apiClient: sl(), authLocalDataSource: sl()),
  );

  // Repository
  sl.registerLazySingleton<PaymentRepository>(
    () => PaymentRepositoryImpl(remoteDataSource: sl(), networkInfo: sl()),
  );

  // Use Cases
  sl.registerLazySingleton(() => GetPaymentsUseCase(sl()));
  sl.registerLazySingleton(() => GetPaymentByIdUseCase(sl()));
  sl.registerLazySingleton(
    () => ProcessPaymentUseCase(paymentRepository: sl(), billRepository: sl()),
  );

  // Bloc
  sl.registerFactory(
    () => PaymentsBloc(getPaymentsUseCase: sl(), getPaymentByIdUseCase: sl()),
  );
}

Future<void> _initWaterUsageFeature() async {
  // Data Sources
  sl.registerLazySingleton<WaterUsageRemoteDataSource>(
    () => WaterUsageRemoteDataSourceImpl(apiClient: sl(), authLocalDataSource: sl()),
  );

  // Repository
  sl.registerLazySingleton<WaterUsageRepository>(
    () => WaterUsageRepositoryImpl(remoteDataSource: sl(), networkInfo: sl()),
  );

  // Use Cases
  sl.registerLazySingleton(() => GetWaterUsageUseCase(sl()));
  sl.registerLazySingleton(() => RequestTurnSwapUseCase(sl()));

  // Bloc
  sl.registerFactory(
    () => WaterUsageBloc(
      getWaterUsageUseCase: sl(),
      requestTurnSwapUseCase: sl(),
    ),
  );
}

Future<void> _initNotificationsFeature() async {
  // Data Sources
  sl.registerLazySingleton<NotificationRemoteDataSource>(
    () => NotificationRemoteDataSourceImpl(apiClient: sl()),
  );

  // Repository
  sl.registerLazySingleton<NotificationRepository>(
    () => NotificationRepositoryImpl(remoteDataSource: sl(), networkInfo: sl()),
  );

  // Use Cases
  sl.registerLazySingleton(() => GetNotificationsUseCase(sl()));
  sl.registerLazySingleton(() => MarkNotificationReadUseCase(sl()));
  sl.registerLazySingleton(() => MarkAllNotificationsReadUseCase(sl()));
  sl.registerLazySingleton(() => DeleteNotificationUseCase(sl()));

  // Bloc
  sl.registerFactory(
    () => NotificationsBloc(
      getNotificationsUseCase: sl(),
      markNotificationReadUseCase: sl(),
      markAllNotificationsReadUseCase: sl(),
      deleteNotificationUseCase: sl(),
    ),
  );
}
