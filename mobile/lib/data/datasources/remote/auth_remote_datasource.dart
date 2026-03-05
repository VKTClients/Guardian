import '../../../core/network/api_client.dart';
import '../../../core/constants/app_constants.dart';

abstract class AuthRemoteDataSource {
  Future<void> requestOtp(String phoneNumber, String countryCode);
  Future<Map<String, dynamic>> verifyOtp({
    required String phoneNumber,
    required String countryCode,
    required String otp,
    required String deviceId,
    String? deviceName,
    required String platform,
    String? fcmToken,
  });
  Future<Map<String, dynamic>> refreshToken(String refreshToken);
  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiClient _apiClient;

  AuthRemoteDataSourceImpl(this._apiClient);

  @override
  Future<void> requestOtp(String phoneNumber, String countryCode) async {
    await _apiClient.post(
      ApiEndpoints.otpRequest,
      data: {
        'phone_number': phoneNumber,
        'country_code': countryCode,
      },
    );
  }

  @override
  Future<Map<String, dynamic>> verifyOtp({
    required String phoneNumber,
    required String countryCode,
    required String otp,
    required String deviceId,
    String? deviceName,
    required String platform,
    String? fcmToken,
  }) async {
    final response = await _apiClient.post(
      ApiEndpoints.otpVerify,
      data: {
        'phone_number': phoneNumber,
        'country_code': countryCode,
        'otp': otp,
        'device_id': deviceId,
        'device_name': deviceName,
        'platform': platform,
        'fcm_token': fcmToken,
      },
    );
    return response.data as Map<String, dynamic>;
  }

  @override
  Future<Map<String, dynamic>> refreshToken(String refreshToken) async {
    final response = await _apiClient.post(
      ApiEndpoints.refreshToken,
      data: {'refresh_token': refreshToken},
    );
    return response.data as Map<String, dynamic>;
  }

  @override
  Future<void> logout() async {
    await _apiClient.post(ApiEndpoints.logout);
  }
}
