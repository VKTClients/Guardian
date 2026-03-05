import 'package:hive/hive.dart';

import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/emergency_contact.dart';

abstract class ContactsLocalDataSource {
  Future<List<EmergencyContact>> getContacts();
  Future<void> saveContacts(List<EmergencyContact> contacts);
  Future<void> addContact(EmergencyContact contact);
  Future<void> updateContact(EmergencyContact contact);
  Future<void> deleteContact(String contactId);
  Future<void> clearAll();
}

class ContactsLocalDataSourceImpl implements ContactsLocalDataSource {
  Future<Box> _getBox() async {
    return Hive.openBox(AppConstants.contactsBoxKey);
  }

  @override
  Future<List<EmergencyContact>> getContacts() async {
    final box = await _getBox();
    final values = box.values.toList();
    
    return values
        .map((data) => _mapToContact(Map<String, dynamic>.from(data)))
        .toList()
      ..sort((a, b) => a.priority.compareTo(b.priority));
  }

  @override
  Future<void> saveContacts(List<EmergencyContact> contacts) async {
    final box = await _getBox();
    await box.clear();
    
    for (final contact in contacts) {
      await box.put(contact.id, _contactToMap(contact));
    }
  }

  @override
  Future<void> addContact(EmergencyContact contact) async {
    final box = await _getBox();
    await box.put(contact.id, _contactToMap(contact));
  }

  @override
  Future<void> updateContact(EmergencyContact contact) async {
    final box = await _getBox();
    await box.put(contact.id, _contactToMap(contact));
  }

  @override
  Future<void> deleteContact(String contactId) async {
    final box = await _getBox();
    await box.delete(contactId);
  }

  @override
  Future<void> clearAll() async {
    final box = await _getBox();
    await box.clear();
  }

  Map<String, dynamic> _contactToMap(EmergencyContact contact) {
    return {
      'id': contact.id,
      'user_id': contact.userId,
      'contact_name': contact.contactName,
      'phone_number': contact.phoneNumber,
      'phone_country_code': contact.phoneCountryCode,
      'relationship': contact.relationship,
      'notify_via_sms': contact.notifyViaSms,
      'notify_via_whatsapp': contact.notifyViaWhatsapp,
      'notify_via_call': contact.notifyViaCall,
      'priority': contact.priority,
      'is_active': contact.isActive,
      'created_at': contact.createdAt.toIso8601String(),
      'updated_at': contact.updatedAt.toIso8601String(),
    };
  }

  EmergencyContact _mapToContact(Map<String, dynamic> map) {
    return EmergencyContact(
      id: map['id'],
      userId: map['user_id'],
      contactName: map['contact_name'],
      phoneNumber: map['phone_number'],
      phoneCountryCode: map['phone_country_code'] ?? '+27',
      relationship: map['relationship'],
      notifyViaSms: map['notify_via_sms'] ?? true,
      notifyViaWhatsapp: map['notify_via_whatsapp'] ?? true,
      notifyViaCall: map['notify_via_call'] ?? false,
      priority: map['priority'] ?? 1,
      isActive: map['is_active'] ?? true,
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
}
