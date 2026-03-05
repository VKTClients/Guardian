import '../../repositories/auth_repository.dart';

class RequestOtpUseCase {
  final AuthRepository _repository;

  RequestOtpUseCase(this._repository);

  Future<void> call(String phoneNumber) async {
    // Validate phone number format
    final cleanedNumber = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
    if (cleanedNumber.length < 9 || cleanedNumber.length > 15) {
      throw ArgumentError('Invalid phone number format');
    }
    
    await _repository.requestOtp(cleanedNumber);
  }
}
