import '../../repositories/auth_repository.dart';

class VerifyOtpUseCase {
  final AuthRepository _repository;

  VerifyOtpUseCase(this._repository);

  Future<AuthResult> call(String phoneNumber, String otp) async {
    // Validate OTP format
    final cleanedOtp = otp.replaceAll(RegExp(r'[^\d]'), '');
    if (cleanedOtp.length != 6) {
      throw ArgumentError('OTP must be 6 digits');
    }
    
    final cleanedNumber = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
    
    return _repository.verifyOtp(cleanedNumber, cleanedOtp);
  }
}
