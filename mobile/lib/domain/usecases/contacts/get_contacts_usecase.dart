import '../../entities/emergency_contact.dart';
import '../../repositories/contacts_repository.dart';

class GetContactsUseCase {
  final ContactsRepository _repository;

  GetContactsUseCase(this._repository);

  Future<List<EmergencyContact>> call() async {
    final contacts = await _repository.getContacts();
    // Sort by priority
    contacts.sort((a, b) => a.priority.compareTo(b.priority));
    return contacts;
  }
}
