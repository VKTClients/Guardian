import '../entities/risk_zone.dart';

abstract class ZonesRepository {
  Future<List<RiskZone>> getRiskZones({
    double? latitude,
    double? longitude,
    double? radiusKm,
  });
  
  Future<RiskZone> getZoneById(String zoneId);
  
  Future<void> reportIncident({
    required double latitude,
    required double longitude,
    required String category,
    required ZoneSeverity severity,
    String? description,
    List<String>? mediaUrls,
  });
  
  Future<Map<String, dynamic>> getHeatmapData({
    required double minLat,
    required double maxLat,
    required double minLng,
    required double maxLng,
  });
  
  Future<void> cacheZones(List<RiskZone> zones);
  
  Future<List<RiskZone>> getCachedZones();
  
  Future<DateTime?> getLastSyncTime();
}
