import '../../../core/network/api_client.dart';
import '../../../core/constants/app_constants.dart';

abstract class ZonesRemoteDataSource {
  Future<List<Map<String, dynamic>>> getRiskZones({
    double? latitude,
    double? longitude,
    double? radiusKm,
  });
  Future<Map<String, dynamic>> reportIncident(Map<String, dynamic> incident);
  Future<Map<String, dynamic>> getHeatmap({
    required double minLat,
    required double maxLat,
    required double minLng,
    required double maxLng,
  });
  Future<List<Map<String, dynamic>>> getIncidents({
    double? latitude,
    double? longitude,
    double? radiusKm,
    int limit = 50,
  });
}

class ZonesRemoteDataSourceImpl implements ZonesRemoteDataSource {
  final ApiClient _apiClient;

  ZonesRemoteDataSourceImpl(this._apiClient);

  @override
  Future<List<Map<String, dynamic>>> getRiskZones({
    double? latitude,
    double? longitude,
    double? radiusKm,
  }) async {
    final queryParams = <String, dynamic>{};
    if (latitude != null) queryParams['latitude'] = latitude;
    if (longitude != null) queryParams['longitude'] = longitude;
    if (radiusKm != null) queryParams['radius_km'] = radiusKm;

    final response = await _apiClient.get(
      ApiEndpoints.riskZones,
      queryParameters: queryParams,
    );
    return (response.data as List).cast<Map<String, dynamic>>();
  }

  @override
  Future<Map<String, dynamic>> reportIncident(Map<String, dynamic> incident) async {
    final response = await _apiClient.post(
      ApiEndpoints.reportIncident,
      data: incident,
    );
    return response.data as Map<String, dynamic>;
  }

  @override
  Future<Map<String, dynamic>> getHeatmap({
    required double minLat,
    required double maxLat,
    required double minLng,
    required double maxLng,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.heatmap,
      queryParameters: {
        'min_lat': minLat,
        'max_lat': maxLat,
        'min_lng': minLng,
        'max_lng': maxLng,
      },
    );
    return response.data as Map<String, dynamic>;
  }

  @override
  Future<List<Map<String, dynamic>>> getIncidents({
    double? latitude,
    double? longitude,
    double? radiusKm,
    int limit = 50,
  }) async {
    final queryParams = <String, dynamic>{'limit': limit};
    if (latitude != null) queryParams['latitude'] = latitude;
    if (longitude != null) queryParams['longitude'] = longitude;
    if (radiusKm != null) queryParams['radius_km'] = radiusKm;

    final response = await _apiClient.get(
      '${ApiEndpoints.riskZones.replaceAll('/risk', '/incidents')}',
      queryParameters: queryParams,
    );
    return (response.data as List).cast<Map<String, dynamic>>();
  }
}
