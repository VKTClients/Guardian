import 'package:hive/hive.dart';

import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/panic_event.dart';

abstract class PanicLocalDataSource {
  Future<void> savePanicEvent(PanicEvent event);
  Future<PanicEvent?> getActivePanic();
  Future<List<PanicEvent>> getPendingPanics();
  Future<void> markAsSynced(String panicId);
  Future<void> deletePanic(String panicId);
  Future<void> clearAll();
}

class PanicLocalDataSourceImpl implements PanicLocalDataSource {
  Future<Box> _getBox() async {
    return Hive.openBox(AppConstants.panicQueueBoxKey);
  }

  @override
  Future<void> savePanicEvent(PanicEvent event) async {
    final box = await _getBox();
    await box.put(event.id, _eventToMap(event));
  }

  @override
  Future<PanicEvent?> getActivePanic() async {
    final box = await _getBox();
    final values = box.values.toList();
    
    for (final data in values) {
      final event = _mapToEvent(Map<String, dynamic>.from(data));
      if (event.isActive) {
        return event;
      }
    }
    
    return null;
  }

  @override
  Future<List<PanicEvent>> getPendingPanics() async {
    final box = await _getBox();
    final values = box.values.toList();
    
    return values
        .map((data) => _mapToEvent(Map<String, dynamic>.from(data)))
        .where((event) => !event.isSynced)
        .toList();
  }

  @override
  Future<void> markAsSynced(String panicId) async {
    final box = await _getBox();
    final data = box.get(panicId);
    
    if (data != null) {
      final map = Map<String, dynamic>.from(data);
      map['is_synced'] = true;
      await box.put(panicId, map);
    }
  }

  @override
  Future<void> deletePanic(String panicId) async {
    final box = await _getBox();
    await box.delete(panicId);
  }

  @override
  Future<void> clearAll() async {
    final box = await _getBox();
    await box.clear();
  }

  Map<String, dynamic> _eventToMap(PanicEvent event) {
    return {
      'id': event.id,
      'user_id': event.userId,
      'device_id': event.deviceId,
      'latitude': event.latitude,
      'longitude': event.longitude,
      'accuracy_meters': event.accuracyMeters,
      'altitude_meters': event.altitudeMeters,
      'location_timestamp': event.locationTimestamp?.toIso8601String(),
      'trigger_type': event.triggerType.name,
      'status': event.status.name,
      'battery_level': event.batteryLevel,
      'network_type': event.networkType,
      'triggered_at': event.triggeredAt.toIso8601String(),
      'acknowledged_at': event.acknowledgedAt?.toIso8601String(),
      'resolved_at': event.resolvedAt?.toIso8601String(),
      'resolution_notes': event.resolutionNotes,
      'is_synced': event.isSynced,
    };
  }

  PanicEvent _mapToEvent(Map<String, dynamic> map) {
    return PanicEvent(
      id: map['id'],
      userId: map['user_id'],
      deviceId: map['device_id'],
      latitude: map['latitude'],
      longitude: map['longitude'],
      accuracyMeters: map['accuracy_meters'],
      altitudeMeters: map['altitude_meters'],
      locationTimestamp: map['location_timestamp'] != null
          ? DateTime.parse(map['location_timestamp'])
          : null,
      triggerType: PanicTriggerType.values.firstWhere(
        (e) => e.name == map['trigger_type'],
        orElse: () => PanicTriggerType.manual,
      ),
      status: PanicStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => PanicStatus.triggered,
      ),
      batteryLevel: map['battery_level'],
      networkType: map['network_type'],
      triggeredAt: DateTime.parse(map['triggered_at']),
      acknowledgedAt: map['acknowledged_at'] != null
          ? DateTime.parse(map['acknowledged_at'])
          : null,
      resolvedAt: map['resolved_at'] != null
          ? DateTime.parse(map['resolved_at'])
          : null,
      resolutionNotes: map['resolution_notes'],
      isSynced: map['is_synced'] ?? false,
    );
  }
}
