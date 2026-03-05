import '../../domain/entities/emergency_contact.dart';
import '../../domain/repositories/contacts_repository.dart';
import '../datasources/local/contacts_local_datasource.dart';
import '../datasources/remote/contacts_remote_datasource.dart';

class ContactsRepositoryImpl implements ContactsRepository {
  final ContactsRemoteDataSource remoteDataSource;
  final ContactsLocalDataSource localDataSource;

  ContactsRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<List<EmergencyContact>> getContacts() async {
    try {
      // Try remote first
      final response = await remoteDataSource.getContacts();
      final contacts = response.map(_mapResponseToContact).toList();
      
      // Cache locally
      await localDataSource.saveContacts(contacts);
      
      return contacts;
    } catch (e) {
      // Fall back to local cache
      return localDataSource.getContacts();
    }
  }

  @override
  Future<EmergencyContact> addContact(EmergencyContact contact) async {
    final response = await remoteDataSource.addContact({
      'contact_name': contact.contactName,
      'phone_number': contact.phoneNumber,
      'phone_country_code': contact.phoneCountryCode,
      'relationship': contact.relationship,
      'notify_via_sms': contact.notifyViaSms,
      'notify_via_whatsapp': contact.notifyViaWhatsapp,
      'notify_via_call': contact.notifyViaCall,
      'priority': contact.priority,
    });

    final newContact = _mapResponseToContact(response);
    await localDataSource.addContact(newContact);
    
    return newContact;
  }

  @override
  Future<EmergencyContact> updateContact(EmergencyContact contact) async {
    final response = await remoteDataSource.updateContact(
      contact.id,
      {
        'contact_name': contact.contactName,
        'phone_number': contact.phoneNumber,
        'phone_country_code': contact.phoneCountryCode,
        'relationship': contact.relationship,
        'notify_via_sms': contact.notifyViaSms,
        'notify_via_whatsapp': contact.notifyViaWhatsapp,
        'notify_via_call': contact.notifyViaCall,
        'priority': contact.priority,
        'is_active': contact.isActive,
      },
    );

    final updatedContact = _mapResponseToContact(response);
    await localDataSource.updateContact(updatedContact);
    
    return updatedContact;
  }

  @override
  Future<void> deleteContact(String contactId) async {
    await remoteDataSource.deleteContact(contactId);
    await localDataSource.deleteContact(contactId);
  }

  @override
  Future<void> reorderContacts(List<String> contactIds) async {
    final response = await remoteDataSource.reorderContacts(contactIds);
    final contacts = response.map(_mapResponseToContact).toList();
    await localDataSource.saveContacts(contacts);
  }

  @override
  Future<void> syncContacts() async {
    final response = await remoteDataSource.getContacts();
    final contacts = response.map(_mapResponseToContact).toList();
    await localDataSource.saveContacts(contacts);
  }

  EmergencyContact _mapResponseToContact(Map<String, dynamic> response) {
    return EmergencyContact(
      id: response['id'],
      userId: response['user_id'] ?? '',
      contactName: response['contact_name'],
      phoneNumber: response['phone_number'],
      phoneCountryCode: response['phone_country_code'] ?? '+27',
      relationship: response['relationship'],
      notifyViaSms: response['notify_via_sms'] ?? true,
      notifyViaWhatsapp: response['notify_via_whatsapp'] ?? true,
      notifyViaCall: response['notify_via_call'] ?? false,
      priority: response['priority'] ?? 1,
      isActive: response['is_active'] ?? true,
      createdAt: DateTime.parse(response['created_at']),
      updatedAt: DateTime.parse(response['updated_at']),
    );
  }
}
