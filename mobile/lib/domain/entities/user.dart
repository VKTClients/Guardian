import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String id;
  final String phoneNumber;
  final String phoneCountryCode;
  final String? displayName;
  final String? profileImageUrl;
  final bool isVerified;
  final DateTime createdAt;
  final DateTime? lastSeenAt;

  const User({
    required this.id,
    required this.phoneNumber,
    this.phoneCountryCode = '+27',
    this.displayName,
    this.profileImageUrl,
    this.isVerified = false,
    required this.createdAt,
    this.lastSeenAt,
  });

  String get fullPhoneNumber => '$phoneCountryCode$phoneNumber';

  User copyWith({
    String? id,
    String? phoneNumber,
    String? phoneCountryCode,
    String? displayName,
    String? profileImageUrl,
    bool? isVerified,
    DateTime? createdAt,
    DateTime? lastSeenAt,
  }) {
    return User(
      id: id ?? this.id,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      phoneCountryCode: phoneCountryCode ?? this.phoneCountryCode,
      displayName: displayName ?? this.displayName,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt ?? this.createdAt,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        phoneNumber,
        phoneCountryCode,
        displayName,
        profileImageUrl,
        isVerified,
        createdAt,
        lastSeenAt,
      ];
}
