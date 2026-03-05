import '../../domain/entities/risk_zone.dart';
import '../../domain/repositories/zones_repository.dart';
import '../datasources/remote/zones_remote_datasource.dart';

class ZonesRepositoryImpl implements ZonesRepository {
  final ZonesRemoteDataSource remoteDataSource;

  ZonesRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<RiskZone>> getRiskZones({
    double? latitude,
    double? longitude,
    double? radiusKm,
  }) async {
    final response = await remoteDataSource.getRiskZones(
      latitude: latitude,
      longitude: longitude,
      radiusKm: radiusKm,
    );
    return response.map(_mapResponseToZone).toList();
  }

  @override
  Future<RiskZone> getZoneById(String zoneId) async {
    final zones = await getRiskZones();
    return zones.firstWhere((z) => z.id == zoneId);
  }

  @override
  Future<void> reportIncident({
    required double latitude,
    required double longitude,
    required String category,
    required ZoneSeverity severity,
    String? description,
    List<String>? mediaUrls,
  }) async {
    await remoteDataSource.reportIncident({
      'latitude': latitude,
      'longitude': longitude,
      'category': category,
      'severity': severity.name,
      'description': description,
    });
  }

  @override
  Future<Map<String, dynamic>> getHeatmapData({
    required double minLat,
    required double maxLat,
    required double minLng,
    required double maxLng,
  }) async {
    return remoteDataSource.getHeatmap(
      minLat: minLat,
      maxLat: maxLat,
      minLng: minLng,
      maxLng: maxLng,
    );
  }

  @override
  Future<void> cacheZones(List<RiskZone> zones) async {
    // TODO: Implement local caching with Hive
  }

  @override
  Future<List<RiskZone>> getCachedZones() async {
    // TODO: Implement local cache retrieval
    return [];
  }

  @override
  Future<DateTime?> getLastSyncTime() async {
    // TODO: Implement sync time tracking
    return null;
  }

  RiskZone _mapResponseToZone(Map<String, dynamic> response) {
    return RiskZone(
      id: response['id'],
      name: response['name'],
      description: response['description'],
      boundary: (response['boundary'] as List?)
              ?.map((coord) => (coord as List).cast<double>())
              .toList() ??
          [],
      centerLatitude: response['center_latitude'] != null
          ? (response['center_latitude'] as num).toDouble()
          : null,
      centerLongitude: response['center_longitude'] != null
          ? (response['center_longitude'] as num).toDouble()
          : null,
      severity: ZoneSeverity.values.firstWhere(
        (s) => s.name == response['severity'],
        orElse: () => ZoneSeverity.medium,
      ),
      source: ZoneSource.values.firstWhere(
        (s) => s.name == response['source'],
        orElse: () => ZoneSource.official,
      ),
      category: response['category'],
      isTimeSensitive: response['is_time_sensitive'] ?? false,
      highRiskStartHour: response['high_risk_start_hour'],
      highRiskEndHour: response['high_risk_end_hour'],
      validFrom: DateTime.now(),
      incidentCount: response['incident_count'] ?? 0,
      lastIncidentAt: response['last_incident_at'] != null
          ? DateTime.parse(response['last_incident_at'])
          : null,
    );
  }
}
