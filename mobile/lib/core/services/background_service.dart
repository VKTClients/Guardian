import 'dart:async';
import 'dart:ui';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_background_service_android/flutter_background_service_android.dart';
import 'package:workmanager/workmanager.dart';
import 'package:logger/logger.dart';

class BackgroundService {
  static final Logger _logger = Logger();

  static const String _syncPanicsTask = 'syncPendingPanics';
  static const String _refreshZonesTask = 'refreshRiskZones';
  static const String _uploadLocationTask = 'uploadLocationHistory';

  static Future<void> initialize() async {
    // Initialize Workmanager for periodic tasks
    await Workmanager().initialize(
      _callbackDispatcher,
      isInDebugMode: false,
    );

    // Register periodic tasks
    await _registerPeriodicTasks();

    // Initialize foreground service for panic mode
    await _initializeForegroundService();
  }

  static Future<void> _registerPeriodicTasks() async {
    // Sync pending panics every 15 minutes
    await Workmanager().registerPeriodicTask(
      _syncPanicsTask,
      _syncPanicsTask,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: false, // Panic sync is critical
      ),
      existingWorkPolicy: ExistingWorkPolicy.keep,
    );

    // Refresh risk zones every 6 hours
    await Workmanager().registerPeriodicTask(
      _refreshZonesTask,
      _refreshZonesTask,
      frequency: const Duration(hours: 6),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
      existingWorkPolicy: ExistingWorkPolicy.keep,
    );

    // Upload location history every hour
    await Workmanager().registerPeriodicTask(
      _uploadLocationTask,
      _uploadLocationTask,
      frequency: const Duration(hours: 1),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
      existingWorkPolicy: ExistingWorkPolicy.keep,
    );
  }

  static Future<void> _initializeForegroundService() async {
    final service = FlutterBackgroundService();

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: _onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: 'guardian_foreground',
        initialNotificationTitle: 'Guardian Active',
        initialNotificationContent: 'Monitoring your safety',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: _onStart,
        onBackground: _onIosBackground,
      ),
    );
  }

  @pragma('vm:entry-point')
  static Future<bool> _onIosBackground(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();
    return true;
  }

  @pragma('vm:entry-point')
  static void _onStart(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();

    if (service is AndroidServiceInstance) {
      service.on('setAsForeground').listen((event) {
        service.setAsForegroundService();
      });

      service.on('setAsBackground').listen((event) {
        service.setAsBackgroundService();
      });
    }

    service.on('stopService').listen((event) {
      service.stopSelf();
    });

    // Panic mode location tracking
    service.on('startPanicTracking').listen((event) async {
      _logger.i('Starting panic mode location tracking');
      // Implement continuous location updates during panic
    });

    // Periodic update while in foreground
    Timer.periodic(const Duration(seconds: 30), (timer) async {
      if (service is AndroidServiceInstance) {
        if (await service.isForegroundService()) {
          service.setForegroundNotificationInfo(
            title: 'Guardian Active',
            content: 'Last update: ${DateTime.now().toIso8601String()}',
          );
        }
      }

      // Send location update
      service.invoke('locationUpdate', {
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  static Future<void> startForegroundService() async {
    final service = FlutterBackgroundService();
    await service.startService();
  }

  static Future<void> stopForegroundService() async {
    final service = FlutterBackgroundService();
    service.invoke('stopService');
  }

  static Future<void> startPanicTracking() async {
    final service = FlutterBackgroundService();
    service.invoke('startPanicTracking');
  }

  static Future<bool> isRunning() async {
    final service = FlutterBackgroundService();
    return await service.isRunning();
  }
}

@pragma('vm:entry-point')
void _callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    final logger = Logger();
    logger.i('Background task: $task');

    try {
      switch (task) {
        case BackgroundService._syncPanicsTask:
          await _syncPendingPanics();
          break;
        case BackgroundService._refreshZonesTask:
          await _refreshRiskZones();
          break;
        case BackgroundService._uploadLocationTask:
          await _uploadLocationHistory();
          break;
      }
      return true;
    } catch (e) {
      logger.e('Background task error: $e');
      return false;
    }
  });
}

Future<void> _syncPendingPanics() async {
  // TODO: Implement sync logic
  // 1. Read pending panics from Hive
  // 2. Try to send via API
  // 3. Mark as synced on success
}

Future<void> _refreshRiskZones() async {
  // TODO: Implement refresh logic
  // 1. Fetch latest zones from API
  // 2. Update local cache
  // 3. Update geofences
}

Future<void> _uploadLocationHistory() async {
  // TODO: Implement upload logic
  // 1. Read location history from Hive
  // 2. Batch upload to API
  // 3. Clear uploaded entries
}
