import '../../../core/network/api_client.dart';
import '../../../core/constants/app_constants.dart';

abstract class PanicRemoteDataSource {
  Future<Map<String, dynamic>> triggerPanic({
    required double latitude,
    required double longitude,
    double? accuracyMeters,
    double? altitudeMeters,
    int? batteryLevel,
    String? networkType,
    required String triggerType,
    String? deviceId,
  });
  Future<Map<String, dynamic>> resolvePanic(String panicId, {String? notes});
  Future<Map<String, dynamic>> getPanicStatus(String panicId);
  Future<Map<String, dynamic>?> getActivePanic();
  Future<List<Map<String, dynamic>>> getPanicHistory({int limit = 20});
}

class PanicRemoteDataSourceImpl implements PanicRemoteDataSource {
  final ApiClient _apiClient;

  PanicRemoteDataSourceImpl(this._apiClient);

  @override
  Future<Map<String, dynamic>> triggerPanic({
    required double latitude,
    required double longitude,
    double? accuracyMeters,
    double? altitudeMeters,
    int? batteryLevel,
    String? networkType,
    required String triggerType,
    String? deviceId,
  }) async {
    final response = await _apiClient.post(
      ApiEndpoints.panicTrigger,
      data: {
        'latitude': latitude,
        'longitude': longitude,
        'accuracy_meters': accuracyMeters,
        'altitude_meters': altitudeMeters,
        'battery_level': batteryLevel,
        'network_type': networkType,
        'trigger_type': triggerType,
        'device_id': deviceId,
      },
    );
    return response.data as Map<String, dynamic>;
  }

  @override
  Future<Map<String, dynamic>> resolvePanic(String panicId, {String? notes}) async {
    final response = await _apiClient.post(
      '${ApiEndpoints.panicTrigger.replaceAll('/trigger', '/resolve')}/$panicId',
      data: {'notes': notes},
    );
    return response.data as Map<String, dynamic>;
  }

  @override
  Future<Map<String, dynamic>> getPanicStatus(String panicId) async {
    final response = await _apiClient.get(
      '${ApiEndpoints.panicStatus}/$panicId',
    );
    return response.data as Map<String, dynamic>;
  }

  @override
  Future<Map<String, dynamic>?> getActivePanic() async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.panicTrigger.replaceAll('/trigger', '/active'),
      );
      return response.data as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getPanicHistory({int limit = 20}) async {
    final response = await _apiClient.get(
      ApiEndpoints.panicHistory,
      queryParameters: {'limit': limit},
    );
    return (response.data as List).cast<Map<String, dynamic>>();
  }
}
