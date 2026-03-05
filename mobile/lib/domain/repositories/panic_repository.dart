import '../entities/panic_event.dart';

abstract class PanicRepository {
  Future<PanicEvent> triggerPanic({
    required double latitude,
    required double longitude,
    double? accuracy,
    int? batteryLevel,
    PanicTriggerType triggerType = PanicTriggerType.manual,
  });
  
  Future<void> resolvePanic(String panicId, {String? notes});
  
  Future<void> cancelPanic(String panicId);
  
  Future<PanicEvent?> getActivePanic();
  
  Future<List<PanicEvent>> getPanicHistory({int limit = 20});
  
  Future<void> syncPendingPanics();
  
  Future<void> updatePanicStatus(String panicId, PanicStatus status);
  
  Stream<PanicEvent> get panicUpdates;
}
