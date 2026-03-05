import 'package:equatable/equatable.dart';

enum PanicStatus {
  triggered,
  smsSent,
  smsDelivered,
  contactsNotified,
  acknowledged,
  escalated,
  resolved,
  falseAlarm,
}

enum PanicTriggerType {
  manual,
  timer,
  geofence,
  shake,
  voice,
}

class PanicEvent extends Equatable {
  final String id;
  final String userId;
  final String? deviceId;
  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final double? altitudeMeters;
  final DateTime? locationTimestamp;
  final PanicTriggerType triggerType;
  final PanicStatus status;
  final int? batteryLevel;
  final String? networkType;
  final DateTime triggeredAt;
  final DateTime? acknowledgedAt;
  final DateTime? resolvedAt;
  final String? resolutionNotes;
  final bool isSynced;

  const PanicEvent({
    required this.id,
    required this.userId,
    this.deviceId,
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    this.altitudeMeters,
    this.locationTimestamp,
    this.triggerType = PanicTriggerType.manual,
    this.status = PanicStatus.triggered,
    this.batteryLevel,
    this.networkType,
    required this.triggeredAt,
    this.acknowledgedAt,
    this.resolvedAt,
    this.resolutionNotes,
    this.isSynced = false,
  });

  bool get isActive =>
      status != PanicStatus.resolved && status != PanicStatus.falseAlarm;

  PanicEvent copyWith({
    String? id,
    String? userId,
    String? deviceId,
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    double? altitudeMeters,
    DateTime? locationTimestamp,
    PanicTriggerType? triggerType,
    PanicStatus? status,
    int? batteryLevel,
    String? networkType,
    DateTime? triggeredAt,
    DateTime? acknowledgedAt,
    DateTime? resolvedAt,
    String? resolutionNotes,
    bool? isSynced,
  }) {
    return PanicEvent(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      deviceId: deviceId ?? this.deviceId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      altitudeMeters: altitudeMeters ?? this.altitudeMeters,
      locationTimestamp: locationTimestamp ?? this.locationTimestamp,
      triggerType: triggerType ?? this.triggerType,
      status: status ?? this.status,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      networkType: networkType ?? this.networkType,
      triggeredAt: triggeredAt ?? this.triggeredAt,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      resolutionNotes: resolutionNotes ?? this.resolutionNotes,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        deviceId,
        latitude,
        longitude,
        accuracyMeters,
        altitudeMeters,
        locationTimestamp,
        triggerType,
        status,
        batteryLevel,
        networkType,
        triggeredAt,
        acknowledgedAt,
        resolvedAt,
        resolutionNotes,
        isSynced,
      ];
}
