import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';

import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/user.dart';

abstract class AuthLocalDataSource {
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });
  Future<String?> getAccessToken();
  Future<String?> getRefreshToken();
  Future<void> saveUser(User user);
  Future<User?> getUser();
  Future<bool> hasValidSession();
  Future<void> clearSession();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final FlutterSecureStorage _secureStorage;

  AuthLocalDataSourceImpl(this._secureStorage);

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _secureStorage.write(
      key: AppConstants.accessTokenKey,
      value: accessToken,
    );
    await _secureStorage.write(
      key: AppConstants.refreshTokenKey,
      value: refreshToken,
    );
  }

  @override
  Future<String?> getAccessToken() async {
    return _secureStorage.read(key: AppConstants.accessTokenKey);
  }

  @override
  Future<String?> getRefreshToken() async {
    return _secureStorage.read(key: AppConstants.refreshTokenKey);
  }

  @override
  Future<void> saveUser(User user) async {
    final box = await Hive.openBox(AppConstants.userBoxKey);
    await box.put('current_user', {
      'id': user.id,
      'phone_number': user.phoneNumber,
      'phone_country_code': user.phoneCountryCode,
      'display_name': user.displayName,
      'profile_image_url': user.profileImageUrl,
      'is_verified': user.isVerified,
      'created_at': user.createdAt.toIso8601String(),
      'last_seen_at': user.lastSeenAt?.toIso8601String(),
    });
  }

  @override
  Future<User?> getUser() async {
    final box = await Hive.openBox(AppConstants.userBoxKey);
    final data = box.get('current_user');
    
    if (data == null) return null;
    
    return User(
      id: data['id'],
      phoneNumber: data['phone_number'],
      phoneCountryCode: data['phone_country_code'] ?? '+27',
      displayName: data['display_name'],
      profileImageUrl: data['profile_image_url'],
      isVerified: data['is_verified'] ?? false,
      createdAt: DateTime.parse(data['created_at']),
      lastSeenAt: data['last_seen_at'] != null
          ? DateTime.parse(data['last_seen_at'])
          : null,
    );
  }

  @override
  Future<bool> hasValidSession() async {
    final accessToken = await getAccessToken();
    final user = await getUser();
    return accessToken != null && user != null;
  }

  @override
  Future<void> clearSession() async {
    await _secureStorage.delete(key: AppConstants.accessTokenKey);
    await _secureStorage.delete(key: AppConstants.refreshTokenKey);
    
    final box = await Hive.openBox(AppConstants.userBoxKey);
    await box.delete('current_user');
  }
}
