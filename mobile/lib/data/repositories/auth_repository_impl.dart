import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/local/auth_local_datasource.dart';
import '../datasources/remote/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<void> requestOtp(String phoneNumber) async {
    // Extract country code if included
    String countryCode = '+27';
    String cleanNumber = phoneNumber;
    
    if (phoneNumber.startsWith('+')) {
      // Parse country code
      if (phoneNumber.startsWith('+27')) {
        countryCode = '+27';
        cleanNumber = phoneNumber.substring(3);
      } else if (phoneNumber.startsWith('+254')) {
        countryCode = '+254';
        cleanNumber = phoneNumber.substring(4);
      }
    }
    
    await remoteDataSource.requestOtp(cleanNumber, countryCode);
  }

  @override
  Future<AuthResult> verifyOtp(String phoneNumber, String otp) async {
    String countryCode = '+27';
    String cleanNumber = phoneNumber;
    
    if (phoneNumber.startsWith('+')) {
      if (phoneNumber.startsWith('+27')) {
        countryCode = '+27';
        cleanNumber = phoneNumber.substring(3);
      }
    }

    final response = await remoteDataSource.verifyOtp(
      phoneNumber: cleanNumber,
      countryCode: countryCode,
      otp: otp,
      deviceId: 'device_${DateTime.now().millisecondsSinceEpoch}',
      platform: 'android',
    );

    final userData = response['user'] as Map<String, dynamic>;
    final user = User(
      id: userData['id'],
      phoneNumber: userData['phone_number'],
      phoneCountryCode: userData['phone_country_code'] ?? '+27',
      displayName: userData['display_name'],
      profileImageUrl: userData['profile_image_url'],
      isVerified: userData['is_verified'] ?? true,
      createdAt: DateTime.parse(userData['created_at']),
    );

    return AuthResult(
      user: user,
      accessToken: response['access_token'],
      refreshToken: response['refresh_token'],
      isNewUser: response['is_new_user'] ?? false,
    );
  }

  @override
  Future<void> refreshToken() async {
    final refreshToken = await localDataSource.getRefreshToken();
    if (refreshToken == null) {
      throw Exception('No refresh token available');
    }

    final response = await remoteDataSource.refreshToken(refreshToken);
    
    await localDataSource.saveTokens(
      accessToken: response['access_token'],
      refreshToken: response['refresh_token'],
    );
  }

  @override
  Future<void> logout() async {
    try {
      await remoteDataSource.logout();
    } finally {
      await localDataSource.clearSession();
    }
  }

  @override
  Future<User?> getCurrentUser() async {
    return localDataSource.getUser();
  }

  @override
  Future<bool> isAuthenticated() async {
    return localDataSource.hasValidSession();
  }
}
