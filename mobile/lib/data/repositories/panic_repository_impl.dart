import 'dart:async';
import 'package:uuid/uuid.dart';

import '../../domain/entities/panic_event.dart';
import '../../domain/repositories/panic_repository.dart';
import '../datasources/local/panic_local_datasource.dart';
import '../datasources/remote/panic_remote_datasource.dart';
import '../../core/services/sms_service.dart';
import '../../core/services/encryption_service.dart';

class PanicRepositoryImpl implements PanicRepository {
  final PanicRemoteDataSource remoteDataSource;
  final PanicLocalDataSource localDataSource;
  final SmsService smsService;
  final EncryptionService encryptionService;

  final _panicUpdatesController = StreamController<PanicEvent>.broadcast();

  PanicRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.smsService,
    required this.encryptionService,
  });

  @override
  Stream<PanicEvent> get panicUpdates => _panicUpdatesController.stream;

  @override
  Future<PanicEvent> triggerPanic({
    required double latitude,
    required double longitude,
    double? accuracy,
    int? batteryLevel,
    PanicTriggerType triggerType = PanicTriggerType.manual,
  }) async {
    final panicId = const Uuid().v4();
    final now = DateTime.now();

    // Create local panic event first (offline-first)
    final panicEvent = PanicEvent(
      id: panicId,
      userId: '', // Will be filled from auth
      latitude: latitude,
      longitude: longitude,
      accuracyMeters: accuracy,
      batteryLevel: batteryLevel,
      triggerType: triggerType,
      status: PanicStatus.triggered,
      triggeredAt: now,
      isSynced: false,
    );

    // Save locally immediately
    await localDataSource.savePanicEvent(panicEvent);
    _panicUpdatesController.add(panicEvent);

    // Try to send via API first
    try {
      final response = await remoteDataSource.triggerPanic(
        latitude: latitude,
        longitude: longitude,
        accuracyMeters: accuracy,
        batteryLevel: batteryLevel,
        triggerType: triggerType.name,
      );

      final syncedEvent = panicEvent.copyWith(
        id: response['id'],
        status: PanicStatus.values.firstWhere(
          (s) => s.name == response['status'],
          orElse: () => PanicStatus.smsSent,
        ),
        isSynced: true,
      );

      await localDataSource.savePanicEvent(syncedEvent);
      _panicUpdatesController.add(syncedEvent);
      return syncedEvent;
    } catch (e) {
      // API failed - fall back to SMS
      await _sendPanicViaSms(panicEvent);
      return panicEvent;
    }
  }

  Future<void> _sendPanicViaSms(PanicEvent event) async {
    try {
      // Encrypt payload
      final encryptedPayload = await encryptionService.encryptPanicPayload(
        userId: event.userId,
        latitude: event.latitude,
        longitude: event.longitude,
        accuracy: event.accuracyMeters ?? 0,
        timestamp: event.triggeredAt.millisecondsSinceEpoch ~/ 1000,
        batteryLevel: event.batteryLevel ?? 0,
      );

      // Send via SMS
      final result = await smsService.sendPanicSms(
        encryptedPayload: encryptedPayload,
      );

      if (result.status == SmsStatus.sent || result.status == SmsStatus.delivered) {
        final updatedEvent = event.copyWith(status: PanicStatus.smsSent);
        await localDataSource.savePanicEvent(updatedEvent);
        _panicUpdatesController.add(updatedEvent);
      }
    } catch (e) {
      // SMS also failed - keep in queue for retry
      final queuedEvent = event.copyWith(status: PanicStatus.triggered);
      await localDataSource.savePanicEvent(queuedEvent);
    }
  }

  @override
  Future<void> resolvePanic(String panicId, {String? notes}) async {
    try {
      await remoteDataSource.resolvePanic(panicId, notes: notes);
    } catch (e) {
      // Handle offline resolution
    }

    await localDataSource.deletePanic(panicId);
  }

  @override
  Future<void> cancelPanic(String panicId) async {
    await localDataSource.deletePanic(panicId);
  }

  @override
  Future<PanicEvent?> getActivePanic() async {
    // Check local first
    final localPanic = await localDataSource.getActivePanic();
    if (localPanic != null) return localPanic;

    // Try remote
    try {
      final response = await remoteDataSource.getActivePanic();
      if (response != null) {
        return _mapResponseToEvent(response);
      }
    } catch (e) {
      // Offline - no active panic
    }

    return null;
  }

  @override
  Future<List<PanicEvent>> getPanicHistory({int limit = 20}) async {
    try {
      final response = await remoteDataSource.getPanicHistory(limit: limit);
      return response.map(_mapResponseToEvent).toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<void> syncPendingPanics() async {
    final pendingPanics = await localDataSource.getPendingPanics();

    for (final panic in pendingPanics) {
      try {
        await remoteDataSource.triggerPanic(
          latitude: panic.latitude,
          longitude: panic.longitude,
          accuracyMeters: panic.accuracyMeters,
          batteryLevel: panic.batteryLevel,
          triggerType: panic.triggerType.name,
        );
        await localDataSource.markAsSynced(panic.id);
      } catch (e) {
        // Will retry later
      }
    }
  }

  @override
  Future<void> updatePanicStatus(String panicId, PanicStatus status) async {
    // Update local status
    final panic = await localDataSource.getActivePanic();
    if (panic != null && panic.id == panicId) {
      final updated = panic.copyWith(status: status);
      await localDataSource.savePanicEvent(updated);
      _panicUpdatesController.add(updated);
    }
  }

  PanicEvent _mapResponseToEvent(Map<String, dynamic> response) {
    return PanicEvent(
      id: response['id'],
      userId: response['user_id'],
      latitude: (response['latitude'] as num).toDouble(),
      longitude: (response['longitude'] as num).toDouble(),
      accuracyMeters: response['accuracy_meters'] != null
          ? (response['accuracy_meters'] as num).toDouble()
          : null,
      triggerType: PanicTriggerType.values.firstWhere(
        (t) => t.name == response['trigger_type'],
        orElse: () => PanicTriggerType.manual,
      ),
      status: PanicStatus.values.firstWhere(
        (s) => s.name == response['status'],
        orElse: () => PanicStatus.triggered,
      ),
      batteryLevel: response['battery_level'],
      triggeredAt: DateTime.parse(response['triggered_at']),
      acknowledgedAt: response['acknowledged_at'] != null
          ? DateTime.parse(response['acknowledged_at'])
          : null,
      resolvedAt: response['resolved_at'] != null
          ? DateTime.parse(response['resolved_at'])
          : null,
      resolutionNotes: response['resolution_notes'],
      isSynced: true,
    );
  }

  void dispose() {
    _panicUpdatesController.close();
  }
}
