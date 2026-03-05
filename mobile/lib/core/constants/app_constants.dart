class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'Guardian';
  static const String appVersion = '1.0.0';

  // API
  static const String baseUrl = 'https://api.guardian.co.za/api/v1';
  static const Duration apiTimeout = Duration(seconds: 30);
  static const int maxRetries = 3;

  // SMS Gateway
  static const String smsGatewayNumber = '+27XXXXXXXXX'; // Configure per deployment
  static const String smsPayloadPrefix = 'GUARDIAN|v1|';

  // Panic Settings
  static const Duration panicCountdownDuration = Duration(seconds: 3);
  static const int panicSmsRetryAttempts = 3;
  static const Duration panicSmsRetryDelay = Duration(seconds: 5);
  static const Duration panicLocationTimeout = Duration(seconds: 10);

  // Location Settings
  static const int locationHistoryMaxPoints = 100;
  static const Duration drivingModeLocationInterval = Duration(seconds: 5);
  static const Duration commutingModeLocationInterval = Duration(seconds: 30);
  static const Duration backgroundLocationInterval = Duration(minutes: 5);
  static const double significantDistanceMeters = 200;

  // Map Settings
  static const int maxTileCacheSizeMB = 50;
  static const int maxTileCount = 500;
  static const double defaultZoom = 14.0;
  static const double minZoom = 8.0;
  static const double maxZoom = 18.0;

  // Cache Settings
  static const Duration riskZoneCacheValidity = Duration(hours: 6);
  static const Duration emergencyGuidesCacheValidity = Duration(days: 7);

  // Subscription
  static const int subscriptionPriceZAR = 2900; // R29.00 in cents
  static const int trialDurationDays = 7;

  // Storage Keys
  static const String userBoxKey = 'user_box';
  static const String contactsBoxKey = 'contacts_box';
  static const String panicQueueBoxKey = 'panic_queue_box';
  static const String settingsBoxKey = 'settings_box';
  static const String riskZonesBoxKey = 'risk_zones_box';
  static const String locationHistoryBoxKey = 'location_history_box';

  // Secure Storage Keys
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String deviceKeyKey = 'device_key';
  static const String encryptionKeyKey = 'encryption_key';

  // Performance Limits
  static const int maxMemoryMB = 120;
  static const int maxImageCacheMB = 20;
  static const int maxRiskZonesMB = 10;
}

class ApiEndpoints {
  ApiEndpoints._();

  // Auth
  static const String otpRequest = '/auth/otp/request';
  static const String otpVerify = '/auth/otp/verify';
  static const String refreshToken = '/auth/refresh';
  static const String logout = '/auth/logout';

  // Panic
  static const String panicTrigger = '/panic/trigger';
  static const String panicStatus = '/panic/status';
  static const String panicResolve = '/panic/resolve';
  static const String panicHistory = '/panic/history';

  // Contacts
  static const String contacts = '/contacts';
  static String contactById(String id) => '/contacts/$id';

  // Zones
  static const String riskZones = '/zones/risk';
  static const String reportIncident = '/zones/report';
  static const String heatmap = '/zones/heatmap';

  // WhatsApp
  static const String whatsappBlast = '/whatsapp/blast';
  static const String whatsappStatus = '/whatsapp/status';

  // Subscription
  static const String subscriptionStatus = '/subscription/status';
  static const String subscriptionCreate = '/subscription/create';

  // User
  static const String userProfile = '/user/profile';
  static const String userSettings = '/user/settings';

  // Geofences
  static const String geofences = '/geofences';
  static String geofenceById(String id) => '/geofences/$id';

  // Family Circle
  static const String familyCircles = '/family/circles';
  static const String familyMembers = '/family/members';
}
