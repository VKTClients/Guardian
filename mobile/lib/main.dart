import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_core/firebase_core.dart';

import 'core/di/injection_container.dart' as di;
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/services/notification_service.dart';
import 'core/services/background_service.dart';
import 'presentation/blocs/auth/auth_bloc.dart';
import 'presentation/blocs/panic/panic_bloc.dart';
import 'presentation/blocs/location/location_bloc.dart';
import 'presentation/blocs/app_mode/app_mode_bloc.dart';

/// Global error state for initialization failures
String? _initError;

void main() async {
  // Catch all Flutter errors
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('Flutter error: ${details.exception}');
  };

  // Catch all async errors
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Force portrait orientation
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // System UI overlay
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    // Initialize core services with error handling
    await _initializeApp();

    runApp(const GuardianApp());
  }, (error, stack) {
    debugPrint('Uncaught error: $error');
    debugPrint('Stack trace: $stack');
  });
}

Future<void> _initializeApp() async {
  try {
    // Initialize Hive for local storage (critical - app won't work without it)
    await Hive.initFlutter();
  } catch (e) {
    _initError = 'Failed to initialize local storage: $e';
    debugPrint(_initError);
  }

  // Initialize Firebase (non-critical - app can work offline)
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase initialization failed (app will work offline): $e');
  }

  try {
    // Initialize dependency injection
    await di.init();
  } catch (e) {
    _initError = 'Failed to initialize services: $e';
    debugPrint(_initError);
  }

  // Initialize notifications (non-critical)
  try {
    await NotificationService.initialize();
  } catch (e) {
    debugPrint('Notification service initialization failed: $e');
  }

  // Initialize background service (non-critical for basic functionality)
  try {
    await BackgroundService.initialize();
  } catch (e) {
    debugPrint('Background service initialization failed: $e');
  }
}

class GuardianApp extends StatelessWidget {
  const GuardianApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (_) => di.sl<AuthBloc>()..add(AuthCheckRequested()),
        ),
        BlocProvider<PanicBloc>(
          create: (_) => di.sl<PanicBloc>(),
        ),
        BlocProvider<LocationBloc>(
          create: (_) => di.sl<LocationBloc>(),
        ),
        BlocProvider<AppModeBloc>(
          create: (_) => di.sl<AppModeBloc>(),
        ),
      ],
      child: MaterialApp.router(
        title: 'Guardian',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        routerConfig: AppRouter.router,
      ),
    );
  }
}
