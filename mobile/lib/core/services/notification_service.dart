import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:logger/logger.dart';

class NotificationService {
  static final Logger _logger = Logger();
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  static const String _panicChannelId = 'panic_alerts';
  static const String _panicChannelName = 'Panic Alerts';
  static const String _geofenceChannelId = 'geofence_alerts';
  static const String _geofenceChannelName = 'Geofence Alerts';
  static const String _generalChannelId = 'general';
  static const String _generalChannelName = 'General Notifications';

  static Future<void> initialize() async {
    // Request permission
    await _requestPermission();

    // Initialize local notifications
    await _initializeLocalNotifications();

    // Initialize Firebase Messaging
    await _initializeFirebaseMessaging();
  }

  static Future<void> _requestPermission() async {
    final settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: true,
      badge: true,
      carPlay: false,
      criticalAlert: true, // For panic alerts
      provisional: false,
      sound: true,
    );

    _logger.i('Notification permission: ${settings.authorizationStatus}');
  }

  static Future<void> _initializeLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      requestCriticalPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create notification channels (Android)
    await _createNotificationChannels();
  }

  static Future<void> _createNotificationChannels() async {
    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      // Panic alerts channel (critical)
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _panicChannelId,
          _panicChannelName,
          description: 'Critical panic and emergency alerts',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          enableLights: true,
        ),
      );

      // Geofence alerts channel
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _geofenceChannelId,
          _geofenceChannelName,
          description: 'Geofence entry/exit alerts',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );

      // General channel
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _generalChannelId,
          _generalChannelName,
          description: 'General app notifications',
          importance: Importance.defaultImportance,
        ),
      );
    }
  }

  static Future<void> _initializeFirebaseMessaging() async {
    // Get FCM token
    final token = await _firebaseMessaging.getToken();
    _logger.i('FCM Token: $token');

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_handleBackgroundMessage);

    // Handle notification taps when app is in background
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    // Check for initial message (app opened from terminated state)
    final initialMessage = await _firebaseMessaging.getInitialMessage();
    if (initialMessage != null) {
      _handleMessageOpenedApp(initialMessage);
    }
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    _logger.i('Foreground message: ${message.messageId}');

    final notification = message.notification;
    if (notification != null) {
      showLocalNotification(
        title: notification.title ?? 'Guardian',
        body: notification.body ?? '',
        payload: jsonEncode(message.data),
        channelId: _getChannelForMessage(message),
      );
    }
  }

  @pragma('vm:entry-point')
  static Future<void> _handleBackgroundMessage(RemoteMessage message) async {
    _logger.i('Background message: ${message.messageId}');
    // Handle background message processing
  }

  static void _handleMessageOpenedApp(RemoteMessage message) {
    _logger.i('Message opened app: ${message.messageId}');
    // Navigate based on message data
    final data = message.data;
    if (data['type'] == 'panic') {
      // Navigate to panic screen
    } else if (data['type'] == 'geofence') {
      // Navigate to radar screen
    }
  }

  static void _onNotificationTapped(NotificationResponse response) {
    _logger.i('Notification tapped: ${response.payload}');
    if (response.payload != null) {
      final data = jsonDecode(response.payload!);
      // Handle navigation based on payload
    }
  }

  static String _getChannelForMessage(RemoteMessage message) {
    final type = message.data['type'];
    switch (type) {
      case 'panic':
        return _panicChannelId;
      case 'geofence':
        return _geofenceChannelId;
      default:
        return _generalChannelId;
    }
  }

  static Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
    String channelId = _generalChannelId,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelId == _panicChannelId
          ? _panicChannelName
          : channelId == _geofenceChannelId
              ? _geofenceChannelName
              : _generalChannelName,
      importance: channelId == _panicChannelId ? Importance.max : Importance.high,
      priority: channelId == _panicChannelId ? Priority.max : Priority.high,
      fullScreenIntent: channelId == _panicChannelId,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  static Future<void> showPanicNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    await showLocalNotification(
      title: title,
      body: body,
      payload: payload,
      channelId: _panicChannelId,
    );
  }

  static Future<void> showGeofenceNotification({
    required String zoneName,
    required bool isEntering,
  }) async {
    await showLocalNotification(
      title: isEntering ? '⚠️ Entering Risk Zone' : '✓ Leaving Risk Zone',
      body: isEntering
          ? 'You are entering $zoneName. Stay alert.'
          : 'You have left $zoneName.',
      channelId: _geofenceChannelId,
    );
  }

  static Future<String?> getFcmToken() async {
    return _firebaseMessaging.getToken();
  }

  static Future<void> subscribeToTopic(String topic) async {
    await _firebaseMessaging.subscribeToTopic(topic);
  }

  static Future<void> unsubscribeFromTopic(String topic) async {
    await _firebaseMessaging.unsubscribeFromTopic(topic);
  }
}
