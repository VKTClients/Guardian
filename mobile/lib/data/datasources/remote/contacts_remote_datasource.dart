import '../../../core/network/api_client.dart';
import '../../../core/constants/app_constants.dart';

abstract class ContactsRemoteDataSource {
  Future<List<Map<String, dynamic>>> getContacts();
  Future<Map<String, dynamic>> addContact(Map<String, dynamic> contact);
  Future<Map<String, dynamic>> updateContact(String contactId, Map<String, dynamic> data);
  Future<void> deleteContact(String contactId);
  Future<List<Map<String, dynamic>>> reorderContacts(List<String> contactIds);
}

class ContactsRemoteDataSourceImpl implements ContactsRemoteDataSource {
  final ApiClient _apiClient;

  ContactsRemoteDataSourceImpl(this._apiClient);

  @override
  Future<List<Map<String, dynamic>>> getContacts() async {
    final response = await _apiClient.get(ApiEndpoints.contacts);
    return (response.data as List).cast<Map<String, dynamic>>();
  }

  @override
  Future<Map<String, dynamic>> addContact(Map<String, dynamic> contact) async {
    final response = await _apiClient.post(
      ApiEndpoints.contacts,
      data: contact,
    );
    return response.data as Map<String, dynamic>;
  }

  @override
  Future<Map<String, dynamic>> updateContact(
    String contactId,
    Map<String, dynamic> data,
  ) async {
    final response = await _apiClient.patch(
      ApiEndpoints.contactById(contactId),
      data: data,
    );
    return response.data as Map<String, dynamic>;
  }

  @override
  Future<void> deleteContact(String contactId) async {
    await _apiClient.delete(ApiEndpoints.contactById(contactId));
  }

  @override
  Future<List<Map<String, dynamic>>> reorderContacts(List<String> contactIds) async {
    final response = await _apiClient.post(
      '${ApiEndpoints.contacts}/reorder',
      data: {'contact_ids': contactIds},
    );
    return (response.data as List).cast<Map<String, dynamic>>();
  }
}
