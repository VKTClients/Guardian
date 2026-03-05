import 'dart:convert';
import 'dart:typed_data';
import 'package:encrypt/encrypt.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logger/logger.dart';

import '../constants/app_constants.dart';

class EncryptionService {
  final FlutterSecureStorage _secureStorage;
  final Logger _logger = Logger();

  Key? _encryptionKey;
  IV? _iv;

  EncryptionService(this._secureStorage);

  Future<void> initialize() async {
    await _loadOrGenerateKey();
  }

  Future<void> _loadOrGenerateKey() async {
    try {
      String? storedKey = await _secureStorage.read(
        key: AppConstants.encryptionKeyKey,
      );

      if (storedKey != null) {
        _encryptionKey = Key.fromBase64(storedKey);
      } else {
        // Generate new 256-bit key
        _encryptionKey = Key.fromSecureRandom(32);
        await _secureStorage.write(
          key: AppConstants.encryptionKeyKey,
          value: _encryptionKey!.base64,
        );
      }

      // Use fixed IV for deterministic encryption (or generate per message)
      _iv = IV.fromLength(16);
    } catch (e) {
      _logger.e('Error initializing encryption: $e');
      rethrow;
    }
  }

  Future<String> encryptPanicPayload({
    required String userId,
    required double latitude,
    required double longitude,
    required double accuracy,
    required int timestamp,
    required int batteryLevel,
  }) async {
    if (_encryptionKey == null) {
      await _loadOrGenerateKey();
    }

    final payload = {
      'uid': userId,
      'lat': latitude,
      'lng': longitude,
      'acc': accuracy,
      'ts': timestamp,
      'bat': batteryLevel,
    };

    final jsonPayload = jsonEncode(payload);
    
    // Generate HMAC signature
    final hmacKey = utf8.encode(_encryptionKey!.base64);
    final hmac = Hmac(sha256, hmacKey);
    final signature = hmac.convert(utf8.encode(jsonPayload));

    payload['sig'] = signature.toString();

    // Encrypt with AES-256-GCM
    final encrypter = Encrypter(AES(_encryptionKey!, mode: AESMode.gcm));
    final iv = IV.fromSecureRandom(12); // GCM uses 12-byte IV
    
    final encrypted = encrypter.encrypt(jsonEncode(payload), iv: iv);

    // Combine IV + encrypted data
    final combined = Uint8List.fromList([
      ...iv.bytes,
      ...encrypted.bytes,
    ]);

    return base64Encode(combined);
  }

  Future<Map<String, dynamic>?> decryptPanicPayload(String encryptedData) async {
    if (_encryptionKey == null) {
      await _loadOrGenerateKey();
    }

    try {
      final combined = base64Decode(encryptedData);
      
      // Extract IV (first 12 bytes) and encrypted data
      final iv = IV(Uint8List.fromList(combined.sublist(0, 12)));
      final encryptedBytes = combined.sublist(12);

      final encrypter = Encrypter(AES(_encryptionKey!, mode: AESMode.gcm));
      final decrypted = encrypter.decrypt(
        Encrypted(Uint8List.fromList(encryptedBytes)),
        iv: iv,
      );

      final payload = jsonDecode(decrypted) as Map<String, dynamic>;

      // Verify HMAC signature
      final signature = payload.remove('sig') as String?;
      if (signature != null) {
        final hmacKey = utf8.encode(_encryptionKey!.base64);
        final hmac = Hmac(sha256, hmacKey);
        final expectedSignature = hmac.convert(utf8.encode(jsonEncode(payload)));
        
        if (signature != expectedSignature.toString()) {
          _logger.w('HMAC signature mismatch');
          return null;
        }
      }

      return payload;
    } catch (e) {
      _logger.e('Error decrypting payload: $e');
      return null;
    }
  }

  String hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  String generateDeviceFingerprint({
    required String deviceId,
    required String platform,
    required String osVersion,
  }) {
    final data = '$deviceId|$platform|$osVersion';
    final bytes = utf8.encode(data);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
}
