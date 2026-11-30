import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/constants/env_config.dart';
import 'package:wua_mobile/core/di/injection_container.dart';
import 'package:wua_mobile/core/errors/errors.dart';
import 'package:wua_mobile/core/l10n/l10n.dart';
import 'package:wua_mobile/core/logger/app_logger.dart';
import 'package:wua_mobile/core/router/app_router.dart';
import 'package:wua_mobile/core/services/services.dart';
import 'package:wua_mobile/core/storage/preference_storage_service.dart';
import 'package:wua_mobile/core/theme/app_theme.dart';
import 'package:wua_mobile/core/theme/colors.dart';

/// Application entry point.
///
/// Startup sequence:
/// 1. Ensure Flutter binding
/// 2. Initialize global error handling
/// 3. Load environment configuration
/// 4. Initialize dependency injection
/// 5. Configure Bloc observer
/// 6. Lock orientation
/// 7. Run app
/// Default application entry point (uses `--dart-define=ENV=...`, defaulting to `dev`).
Future<void> main() async {
  await bootstrap(EnvConfig.resolveEnvironment());
}

/// Shared flavor bootstrapper invoked by `main_dev.dart`, `main_qa.dart`,
/// `main_preprod.dart`, `main_prod.dart`, and `main.dart`.
Future<void> bootstrap(AppEnvironment environment) async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Global Error Handling ───────────────────────────────────
  GlobalErrorHandler.initialize();

  // ── Environment ─────────────────────────────────────────────
  EnvConfig.setEnvironment(environment);
  await dotenv.load(fileName: EnvConfig.envFileName);

  AppLogger.info(
    'Environment: ${EnvConfig.buildFlavor} (${EnvConfig.envFileName})',
  );
  AppLogger.info('Base URL: ${EnvConfig.baseUrl}');

  // ── Dependency Injection ────────────────────────────────────
  await initDependencies();

  // ── Locale Initialization ───────────────────────────────────
  final prefs = sl<PreferenceStorageService>();
  final savedLanguage = prefs.getLanguage();
  appLocaleNotifier.value = Locale(savedLanguage);

  // ── Bloc Observer ───────────────────────────────────────────
  Bloc.observer = AppBlocObserver();

  // ── System UI ───────────────────────────────────────────────
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: AppColors.headerTeal,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );

  // ── Run ─────────────────────────────────────────────────────
  runApp(const WuaApp());
}

/// Root widget for the WUA application.
class WuaApp extends StatelessWidget {
  const WuaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final appRouter = sl<AppRouter>();

    return ValueListenableBuilder<Locale?>(
      valueListenable: appLocaleNotifier,
      builder: (context, currentLocale, _) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: appThemeModeNotifier,
          builder: (context, currentThemeMode, _) {
            return MaterialApp.router(
              title: 'MahaSinchan WUA',
              scaffoldMessengerKey: SnackBarService.scaffoldMessengerKey,
              debugShowCheckedModeBanner: false,
              locale: currentLocale,

              // Localization
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,

              // Theme
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: currentThemeMode,

              // Router
              routerConfig: appRouter.router,
            );
          },
        );
      },
    );
  }
}
