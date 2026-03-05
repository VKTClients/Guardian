import '../../entities/panic_event.dart';
import '../../repositories/panic_repository.dart';

class TriggerPanicUseCase {
  final PanicRepository _repository;

  TriggerPanicUseCase(this._repository);

  Future<PanicEvent> call({
    required double latitude,
    required double longitude,
    double? accuracy,
    int? batteryLevel,
    PanicTriggerType triggerType = PanicTriggerType.manual,
  }) async {
    // Validate coordinates
    if (latitude < -90 || latitude > 90) {
      throw ArgumentError('Invalid latitude: $latitude');
    }
    if (longitude < -180 || longitude > 180) {
      throw ArgumentError('Invalid longitude: $longitude');
    }

    return _repository.triggerPanic(
      latitude: latitude,
      longitude: longitude,
      accuracy: accuracy,
      batteryLevel: batteryLevel,
      triggerType: triggerType,
    );
  }
}
