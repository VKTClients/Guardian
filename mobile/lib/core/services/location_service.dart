import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:logger/logger.dart';

import '../constants/app_constants.dart';

enum LocationAccuracyMode {
  high,      // Driving mode - 5s interval
  balanced,  // Commuting mode - 30s interval
  low,       // Background mode - significant changes only
}

class LocationService {
  final Logger _logger = Logger();
  
  StreamSubscription<Position>? _positionSubscription;
  final StreamController<Position> _positionController = 
      StreamController<Position>.broadcast();
  
  Position? _lastKnownPosition;
  LocationAccuracyMode _currentMode = LocationAccuracyMode.balanced;

  Stream<Position> get positionStream => _positionController.stream;
  Position? get lastKnownPosition => _lastKnownPosition;

  Future<bool> checkPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _logger.w('Location services are disabled');
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _logger.w('Location permission denied');
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _logger.e('Location permission permanently denied');
      return false;
    }

    return true;
  }

  Future<Position?> getCurrentPosition({
    Duration timeout = AppConstants.panicLocationTimeout,
  }) async {
    try {
      final hasPermission = await checkPermission();
      if (!hasPermission) {
        // Return last known position if available
        return _lastKnownPosition ?? await _getLastKnownPosition();
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: timeout,
      );

      _lastKnownPosition = position;
      return position;
    } catch (e) {
      _logger.e('Error getting current position: $e');
      // Fallback to last known position
      return _lastKnownPosition ?? await _getLastKnownPosition();
    }
  }

  Future<Position?> _getLastKnownPosition() async {
    try {
      final position = await Geolocator.getLastKnownPosition();
      if (position != null) {
        _lastKnownPosition = position;
      }
      return position;
    } catch (e) {
      _logger.e('Error getting last known position: $e');
      return null;
    }
  }

  Future<void> startTracking(LocationAccuracyMode mode) async {
    _currentMode = mode;
    await stopTracking();

    final hasPermission = await checkPermission();
    if (!hasPermission) {
      _logger.w('Cannot start tracking - no permission');
      return;
    }

    final settings = _getLocationSettings(mode);
    
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: settings,
    ).listen(
      (position) {
        _lastKnownPosition = position;
        _positionController.add(position);
      },
      onError: (error) {
        _logger.e('Location stream error: $error');
      },
    );

    _logger.i('Started location tracking in ${mode.name} mode');
  }

  Future<void> stopTracking() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    _logger.i('Stopped location tracking');
  }

  void setMode(LocationAccuracyMode mode) {
    if (_currentMode != mode) {
      startTracking(mode);
    }
  }

  LocationSettings _getLocationSettings(LocationAccuracyMode mode) {
    switch (mode) {
      case LocationAccuracyMode.high:
        return const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        );
      case LocationAccuracyMode.balanced:
        return const LocationSettings(
          accuracy: LocationAccuracy.medium,
          distanceFilter: 50,
        );
      case LocationAccuracyMode.low:
        return const LocationSettings(
          accuracy: LocationAccuracy.low,
          distanceFilter: 200,
        );
    }
  }

  Future<double> distanceBetween(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) async {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }

  void dispose() {
    stopTracking();
    _positionController.close();
  }
}
