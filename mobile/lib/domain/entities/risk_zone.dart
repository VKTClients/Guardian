import 'package:equatable/equatable.dart';

enum ZoneSeverity {
  low,
  medium,
  high,
  critical,
}

enum ZoneSource {
  official,
  userReported,
  aggregated,
  partner,
}

class RiskZone extends Equatable {
  final String id;
  final String? name;
  final String? description;
  final List<List<double>> boundary; // List of [lat, lng] coordinates
  final double? centerLatitude;
  final double? centerLongitude;
  final ZoneSeverity severity;
  final ZoneSource source;
  final String? category;
  final bool isTimeSensitive;
  final int? highRiskStartHour;
  final int? highRiskEndHour;
  final DateTime validFrom;
  final DateTime? validUntil;
  final bool isActive;
  final int incidentCount;
  final DateTime? lastIncidentAt;

  const RiskZone({
    required this.id,
    this.name,
    this.description,
    required this.boundary,
    this.centerLatitude,
    this.centerLongitude,
    this.severity = ZoneSeverity.medium,
    this.source = ZoneSource.official,
    this.category,
    this.isTimeSensitive = false,
    this.highRiskStartHour,
    this.highRiskEndHour,
    required this.validFrom,
    this.validUntil,
    this.isActive = true,
    this.incidentCount = 0,
    this.lastIncidentAt,
  });

  bool get isCurrentlyHighRisk {
    if (!isTimeSensitive) return true;
    
    final now = DateTime.now();
    final currentHour = now.hour;
    
    if (highRiskStartHour != null && highRiskEndHour != null) {
      if (highRiskStartHour! <= highRiskEndHour!) {
        return currentHour >= highRiskStartHour! && currentHour < highRiskEndHour!;
      } else {
        // Overnight range (e.g., 22:00 - 06:00)
        return currentHour >= highRiskStartHour! || currentHour < highRiskEndHour!;
      }
    }
    
    return true;
  }

  RiskZone copyWith({
    String? id,
    String? name,
    String? description,
    List<List<double>>? boundary,
    double? centerLatitude,
    double? centerLongitude,
    ZoneSeverity? severity,
    ZoneSource? source,
    String? category,
    bool? isTimeSensitive,
    int? highRiskStartHour,
    int? highRiskEndHour,
    DateTime? validFrom,
    DateTime? validUntil,
    bool? isActive,
    int? incidentCount,
    DateTime? lastIncidentAt,
  }) {
    return RiskZone(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      boundary: boundary ?? this.boundary,
      centerLatitude: centerLatitude ?? this.centerLatitude,
      centerLongitude: centerLongitude ?? this.centerLongitude,
      severity: severity ?? this.severity,
      source: source ?? this.source,
      category: category ?? this.category,
      isTimeSensitive: isTimeSensitive ?? this.isTimeSensitive,
      highRiskStartHour: highRiskStartHour ?? this.highRiskStartHour,
      highRiskEndHour: highRiskEndHour ?? this.highRiskEndHour,
      validFrom: validFrom ?? this.validFrom,
      validUntil: validUntil ?? this.validUntil,
      isActive: isActive ?? this.isActive,
      incidentCount: incidentCount ?? this.incidentCount,
      lastIncidentAt: lastIncidentAt ?? this.lastIncidentAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        boundary,
        centerLatitude,
        centerLongitude,
        severity,
        source,
        category,
        isTimeSensitive,
        highRiskStartHour,
        highRiskEndHour,
        validFrom,
        validUntil,
        isActive,
        incidentCount,
        lastIncidentAt,
      ];
}
