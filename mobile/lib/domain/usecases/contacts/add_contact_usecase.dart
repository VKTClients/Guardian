import '../../entities/emergency_contact.dart';
import '../../repositories/contacts_repository.dart';

class AddContactUseCase {
  final ContactsRepository _repository;

  AddContactUseCase(this._repository);

  Future<EmergencyContact> call(EmergencyContact contact) async {
    // Validate contact
    if (contact.contactName.trim().isEmpty) {
      throw ArgumentError('Contact name cannot be empty');
    }
    
    final cleanedNumber = contact.phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
    if (cleanedNumber.length < 9 || cleanedNumber.length > 15) {
      throw ArgumentError('Invalid phone number format');
    }

    return _repository.addContact(contact);
  }
}
