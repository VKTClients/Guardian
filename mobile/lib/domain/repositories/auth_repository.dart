import '../entities/user.dart';

abstract class AuthRepository {
  Future<void> requestOtp(String phoneNumber);
  Future<AuthResult> verifyOtp(String phoneNumber, String otp);
  Future<void> refreshToken();
  Future<void> logout();
  Future<User?> getCurrentUser();
  Future<bool> isAuthenticated();
}

class AuthResult {
  final User user;
  final String accessToken;
  final String refreshToken;
  final bool isNewUser;

  AuthResult({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
    this.isNewUser = false,
  });
}
