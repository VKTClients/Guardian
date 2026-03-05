import 'package:hive/hive.dart';

import '../../domain/entities/user.dart';

part 'user_model.g.dart';

@HiveType(typeId: 0)
class UserModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String phoneNumber;

  @HiveField(2)
  final String phoneCountryCode;

  @HiveField(3)
  final String? displayName;

  @HiveField(4)
  final String? profileImageUrl;

  @HiveField(5)
  final bool isVerified;

  @HiveField(6)
  final DateTime createdAt;

  @HiveField(7)
  final DateTime? lastSeenAt;

  UserModel({
    required this.id,
    required this.phoneNumber,
    required this.phoneCountryCode,
    this.displayName,
    this.profileImageUrl,
    required this.isVerified,
    required this.createdAt,
    this.lastSeenAt,
  });

  factory UserModel.fromEntity(User user) {
    return UserModel(
      id: user.id,
      phoneNumber: user.phoneNumber,
      phoneCountryCode: user.phoneCountryCode,
      displayName: user.displayName,
      profileImageUrl: user.profileImageUrl,
      isVerified: user.isVerified,
      createdAt: user.createdAt,
      lastSeenAt: user.lastSeenAt,
    );
  }

  User toEntity() {
    return User(
      id: id,
      phoneNumber: phoneNumber,
      phoneCountryCode: phoneCountryCode,
      displayName: displayName,
      profileImageUrl: profileImageUrl,
      isVerified: isVerified,
      createdAt: createdAt,
      lastSeenAt: lastSeenAt,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      phoneNumber: json['phone_number'],
      phoneCountryCode: json['phone_country_code'] ?? '+27',
      displayName: json['display_name'],
      profileImageUrl: json['profile_image_url'],
      isVerified: json['is_verified'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
      lastSeenAt: json['last_seen_at'] != null
          ? DateTime.parse(json['last_seen_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phone_number': phoneNumber,
      'phone_country_code': phoneCountryCode,
      'display_name': displayName,
      'profile_image_url': profileImageUrl,
      'is_verified': isVerified,
      'created_at': createdAt.toIso8601String(),
      'last_seen_at': lastSeenAt?.toIso8601String(),
    };
  }
}
