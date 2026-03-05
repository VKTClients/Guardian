import 'dart:async';
import 'package:telephony/telephony.dart';
import 'package:logger/logger.dart';

import '../constants/app_constants.dart';

enum SmsStatus {
  pending,
  sent,
  delivered,
  failed,
}

class SmsResult {
  final SmsStatus status;
  final String? messageId;
  final String? error;

  SmsResult({
    required this.status,
    this.messageId,
    this.error,
  });
}

class SmsService {
  final Logger _logger = Logger();
  final Telephony _telephony = Telephony.instance;

  Future<bool> checkPermission() async {
    final permissionsGranted = await _telephony.requestPhoneAndSmsPermissions;
    return permissionsGranted ?? false;
  }

  Future<SmsResult> sendPanicSms({
    required String encryptedPayload,
    String? gatewayNumber,
  }) async {
    final targetNumber = gatewayNumber ?? AppConstants.smsGatewayNumber;
    final message = '${AppConstants.smsPayloadPrefix}$encryptedPayload';

    return _sendWithRetry(
      phoneNumber: targetNumber,
      message: message,
      maxRetries: AppConstants.panicSmsRetryAttempts,
    );
  }

  Future<SmsResult> sendAlertToContact({
    required String phoneNumber,
    required String message,
  }) async {
    return _sendWithRetry(
      phoneNumber: phoneNumber,
      message: message,
      maxRetries: 2,
    );
  }

  Future<SmsResult> _sendWithRetry({
    required String phoneNumber,
    required String message,
    required int maxRetries,
  }) async {
    int attempts = 0;
    SmsResult? lastResult;

    while (attempts < maxRetries) {
      attempts++;
      _logger.i('SMS attempt $attempts to $phoneNumber');

      try {
        final hasPermission = await checkPermission();
        if (!hasPermission) {
          return SmsResult(
            status: SmsStatus.failed,
            error: 'SMS permission not granted',
          );
        }

        final completer = Completer<SmsResult>();

        await _telephony.sendSms(
          to: phoneNumber,
          message: message,
          statusListener: (status) {
            if (status == SendStatus.SENT) {
              _logger.i('SMS sent successfully');
              if (!completer.isCompleted) {
                completer.complete(SmsResult(
                  status: SmsStatus.sent,
                  messageId: DateTime.now().millisecondsSinceEpoch.toString(),
                ));
              }
            } else if (status == SendStatus.DELIVERED) {
              _logger.i('SMS delivered');
              if (!completer.isCompleted) {
                completer.complete(SmsResult(
                  status: SmsStatus.delivered,
                  messageId: DateTime.now().millisecondsSinceEpoch.toString(),
                ));
              }
            }
          },
        );

        // Wait for status with timeout
        lastResult = await completer.future.timeout(
          const Duration(seconds: 30),
          onTimeout: () => SmsResult(
            status: SmsStatus.sent,
            messageId: DateTime.now().millisecondsSinceEpoch.toString(),
          ),
        );

        if (lastResult.status == SmsStatus.sent ||
            lastResult.status == SmsStatus.delivered) {
          return lastResult;
        }
      } catch (e) {
        _logger.e('SMS send error: $e');
        lastResult = SmsResult(
          status: SmsStatus.failed,
          error: e.toString(),
        );
      }

      // Wait before retry
      if (attempts < maxRetries) {
        await Future.delayed(AppConstants.panicSmsRetryDelay);
      }
    }

    return lastResult ?? SmsResult(
      status: SmsStatus.failed,
      error: 'Max retries exceeded',
    );
  }

  Future<List<SmsMessage>> getInboxMessages({int count = 10}) async {
    try {
      final messages = await _telephony.getInboxSms(
        columns: [SmsColumn.ADDRESS, SmsColumn.BODY, SmsColumn.DATE],
        sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.DESC)],
      );
      return messages.take(count).toList();
    } catch (e) {
      _logger.e('Error getting inbox messages: $e');
      return [];
    }
  }
}
