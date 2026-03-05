import 'package:hive/hive.dart';

import '../../../core/constants/app_constants.dart';

abstract class SettingsLocalDataSource {
  Future<String?> getAppMode();
  Future<void> saveAppMode(String mode);
  Future<Map<String, dynamic>> getSettings();
  Future<void> saveSettings(Map<String, dynamic> settings);
  Future<void> clearAll();
}

class SettingsLocalDataSourceImpl implements SettingsLocalDataSource {
  Box? _cachedBox;

  Future<Box> _getBox() async {
    if (_cachedBox != null && _cachedBox!.isOpen) {
      return _cachedBox!;
    }
    try {
      _cachedBox = await Hive.openBox(AppConstants.settingsBoxKey);
      return _cachedBox!;
    } catch (e) {
      // If box is corrupted, delete and recreate
      await Hive.deleteBoxFromDisk(AppConstants.settingsBoxKey);
      _cachedBox = await Hive.openBox(AppConstants.settingsBoxKey);
      return _cachedBox!;
    }
  }

  @override
  Future<String?> getAppMode() async {
    try {
      final box = await _getBox();
      return box.get('app_mode');
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> saveAppMode(String mode) async {
    try {
      final box = await _getBox();
      await box.put('app_mode', mode);
    } catch (e) {
      // Silently fail - non-critical
    }
  }

  @override
  Future<Map<String, dynamic>> getSettings() async {
    try {
      final box = await _getBox();
      final data = box.get('user_settings');
      
      if (data == null) {
        return _defaultSettings;
      }
      
      return Map<String, dynamic>.from(data);
    } catch (e) {
      return _defaultSettings;
    }
  }

  @override
  Future<void> saveSettings(Map<String, dynamic> settings) async {
    try {
      final box = await _getBox();
      await box.put('user_settings', settings);
    } catch (e) {
      // Silently fail - non-critical
    }
  }

  @override
  Future<void> clearAll() async {
    try {
      final box = await _getBox();
      await box.clear();
    } catch (e) {
      // Silently fail
    }
  }

  Map<String, dynamic> get _defaultSettings => {
    'shake_to_panic': true,
    'geofence_alerts': true,
    'audio_alerts': false,
    'countdown_seconds': 3,
    'lock_screen_panic': false,
    'haptic_feedback': true,
    'dark_mode': false,
  };
}
