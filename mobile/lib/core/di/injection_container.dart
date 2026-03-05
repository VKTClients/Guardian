import 'package:get_it/get_it.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';

import '../constants/app_constants.dart';
import '../network/api_client.dart';
import '../network/interceptors/auth_interceptor.dart';
import '../network/interceptors/retry_interceptor.dart';
import '../../data/datasources/local/auth_local_datasource.dart';
import '../../data/datasources/local/panic_local_datasource.dart';
import '../../data/datasources/local/contacts_local_datasource.dart';
import '../../data/datasources/local/settings_local_datasource.dart';
import '../../data/datasources/remote/auth_remote_datasource.dart';
import '../../data/datasources/remote/panic_remote_datasource.dart';
import '../../data/datasources/remote/contacts_remote_datasource.dart';
import '../../data/datasources/remote/zones_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/panic_repository_impl.dart';
import '../../data/repositories/contacts_repository_impl.dart';
import '../../data/repositories/zones_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/panic_repository.dart';
import '../../domain/repositories/contacts_repository.dart';
import '../../domain/repositories/zones_repository.dart';
import '../../domain/usecases/auth/request_otp_usecase.dart';
import '../../domain/usecases/auth/verify_otp_usecase.dart';
import '../../domain/usecases/auth/logout_usecase.dart';
import '../../domain/usecases/panic/trigger_panic_usecase.dart';
import '../../domain/usecases/panic/resolve_panic_usecase.dart';
import '../../domain/usecases/contacts/get_contacts_usecase.dart';
import '../../domain/usecases/contacts/add_contact_usecase.dart';
import '../../presentation/blocs/auth/auth_bloc.dart';
import '../../presentation/blocs/panic/panic_bloc.dart';
import '../../presentation/blocs/location/location_bloc.dart';
import '../../presentation/blocs/app_mode/app_mode_bloc.dart';
import '../services/location_service.dart';
import '../services/sms_service.dart';
import '../services/encryption_service.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // External
  await _initExternal();

  // Core
  _initCore();

  // Data Sources
  _initDataSources();

  // Repositories
  _initRepositories();

  // Use Cases
  _initUseCases();

  // Blocs
  _initBlocs();

  // Services
  _initServices();
}

Future<void> _initExternal() async {
  // Secure Storage
  const secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );
  sl.registerLazySingleton<FlutterSecureStorage>(() => secureStorage);

  // Dio
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: AppConstants.apiTimeout,
      receiveTimeout: AppConstants.apiTimeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );
  sl.registerLazySingleton<Dio>(() => dio);
}

void _initCore() {
  // API Client
  sl.registerLazySingleton<ApiClient>(
    () => ApiClient(sl<Dio>()),
  );

  // Interceptors
  sl.registerLazySingleton<AuthInterceptor>(
    () => AuthInterceptor(sl<FlutterSecureStorage>()),
  );
  sl.registerLazySingleton<RetryInterceptor>(
    () => RetryInterceptor(),
  );

  // Add interceptors to Dio
  sl<Dio>().interceptors.addAll([
    sl<AuthInterceptor>(),
    sl<RetryInterceptor>(),
    LogInterceptor(requestBody: true, responseBody: true),
  ]);
}

void _initDataSources() {
  // Local
  sl.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(sl<FlutterSecureStorage>()),
  );
  sl.registerLazySingleton<PanicLocalDataSource>(
    () => PanicLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<ContactsLocalDataSource>(
    () => ContactsLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<SettingsLocalDataSource>(
    () => SettingsLocalDataSourceImpl(),
  );

  // Remote
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<PanicRemoteDataSource>(
    () => PanicRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<ContactsRemoteDataSource>(
    () => ContactsRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<ZonesRemoteDataSource>(
    () => ZonesRemoteDataSourceImpl(sl<ApiClient>()),
  );
}

void _initRepositories() {
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: sl<AuthRemoteDataSource>(),
      localDataSource: sl<AuthLocalDataSource>(),
    ),
  );
  sl.registerLazySingleton<PanicRepository>(
    () => PanicRepositoryImpl(
      remoteDataSource: sl<PanicRemoteDataSource>(),
      localDataSource: sl<PanicLocalDataSource>(),
      smsService: sl<SmsService>(),
      encryptionService: sl<EncryptionService>(),
    ),
  );
  sl.registerLazySingleton<ContactsRepository>(
    () => ContactsRepositoryImpl(
      remoteDataSource: sl<ContactsRemoteDataSource>(),
      localDataSource: sl<ContactsLocalDataSource>(),
    ),
  );
  sl.registerLazySingleton<ZonesRepository>(
    () => ZonesRepositoryImpl(
      remoteDataSource: sl<ZonesRemoteDataSource>(),
    ),
  );
}

void _initUseCases() {
  // Auth
  sl.registerLazySingleton(() => RequestOtpUseCase(sl<AuthRepository>()));
  sl.registerLazySingleton(() => VerifyOtpUseCase(sl<AuthRepository>()));
  sl.registerLazySingleton(() => LogoutUseCase(sl<AuthRepository>()));

  // Panic
  sl.registerLazySingleton(() => TriggerPanicUseCase(sl<PanicRepository>()));
  sl.registerLazySingleton(() => ResolvePanicUseCase(sl<PanicRepository>()));

  // Contacts
  sl.registerLazySingleton(() => GetContactsUseCase(sl<ContactsRepository>()));
  sl.registerLazySingleton(() => AddContactUseCase(sl<ContactsRepository>()));
}

void _initBlocs() {
  sl.registerFactory<AuthBloc>(
    () => AuthBloc(
      requestOtpUseCase: sl<RequestOtpUseCase>(),
      verifyOtpUseCase: sl<VerifyOtpUseCase>(),
      logoutUseCase: sl<LogoutUseCase>(),
      authLocalDataSource: sl<AuthLocalDataSource>(),
    ),
  );

  sl.registerFactory<PanicBloc>(
    () => PanicBloc(
      triggerPanicUseCase: sl<TriggerPanicUseCase>(),
      resolvePanicUseCase: sl<ResolvePanicUseCase>(),
      locationService: sl<LocationService>(),
    ),
  );

  sl.registerFactory<LocationBloc>(
    () => LocationBloc(
      locationService: sl<LocationService>(),
    ),
  );

  sl.registerFactory<AppModeBloc>(
    () => AppModeBloc(
      settingsLocalDataSource: sl<SettingsLocalDataSource>(),
    ),
  );
}

void _initServices() {
  sl.registerLazySingleton<LocationService>(
    () => LocationService(),
  );
  sl.registerLazySingleton<SmsService>(
    () => SmsService(),
  );
  sl.registerLazySingleton<EncryptionService>(
    () => EncryptionService(sl<FlutterSecureStorage>()),
  );
}
