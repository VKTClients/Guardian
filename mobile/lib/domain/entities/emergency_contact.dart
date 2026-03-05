import 'package:equatable/equatable.dart';

class EmergencyContact extends Equatable {
  final String id;
  final String userId;
  final String contactName;
  final String phoneNumber;
  final String phoneCountryCode;
  final String? relationship;
  final bool notifyViaSms;
  final bool notifyViaWhatsapp;
  final bool notifyViaCall;
  final int priority;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const EmergencyContact({
    required this.id,
    required this.userId,
    required this.contactName,
    required this.phoneNumber,
    this.phoneCountryCode = '+27',
    this.relationship,
    this.notifyViaSms = true,
    this.notifyViaWhatsapp = true,
    this.notifyViaCall = false,
    this.priority = 1,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  String get fullPhoneNumber => '$phoneCountryCode$phoneNumber';

  EmergencyContact copyWith({
    String? id,
    String? userId,
    String? contactName,
    String? phoneNumber,
    String? phoneCountryCode,
    String? relationship,
    bool? notifyViaSms,
    bool? notifyViaWhatsapp,
    bool? notifyViaCall,
    int? priority,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return EmergencyContact(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      contactName: contactName ?? this.contactName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      phoneCountryCode: phoneCountryCode ?? this.phoneCountryCode,
      relationship: relationship ?? this.relationship,
      notifyViaSms: notifyViaSms ?? this.notifyViaSms,
      notifyViaWhatsapp: notifyViaWhatsapp ?? this.notifyViaWhatsapp,
      notifyViaCall: notifyViaCall ?? this.notifyViaCall,
      priority: priority ?? this.priority,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        contactName,
        phoneNumber,
        phoneCountryCode,
        relationship,
        notifyViaSms,
        notifyViaWhatsapp,
        notifyViaCall,
        priority,
        isActive,
        createdAt,
        updatedAt,
      ];
}
