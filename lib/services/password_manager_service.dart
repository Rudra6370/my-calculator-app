import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Service for managing secure password storage with biometric authentication
class PasswordManagerService {
  static final PasswordManagerService _instance = PasswordManagerService._internal();
  factory PasswordManagerService() => _instance;
  PasswordManagerService._internal();

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );

  final LocalAuthentication _localAuth = LocalAuthentication();

  /// Key for storing master PIN
  static const String _masterPinKey = 'master_pin_set';
  static const String _masterPinHashKey = 'master_pin_hash';

  /// Check if biometric authentication is available on the device
  Future<bool> isBiometricAvailable() async {
    try {
      return await _localAuth.canCheckBiometrics;
    } catch (e) {
      return false;
    }
  }

  /// Authenticate user using biometrics (fingerprint, face, etc.)
  Future<bool> authenticateWithBiometrics() async {
    try {
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Authenticate to access stored passwords',
        options: const AuthenticationOptions(
          biometricOnly: false, // Allow device PIN as fallback
          stickyAuth: true,
        ),
      );
      return didAuthenticate;
    } catch (e) {
      return false;
    }
  }

  /// Save a password securely with optional biometric protection
  /// Returns true if successful, false otherwise
  Future<bool> savePassword({
    required String serviceName,
    required String username,
    required String password,
    bool requireBiometric = false,
  }) async {
    try {
      // If biometric is required, authenticate first
      if (requireBiometric) {
        final authenticated = await authenticateWithBiometrics();
        if (!authenticated) {
          return false;
        }
      }

      // Store credentials securely
      await _secureStorage.write(
        key: '${serviceName}_username',
        value: username,
      );
      await _secureStorage.write(
        key: '${serviceName}_password',
        value: password,
      );
      await _secureStorage.write(
        key: '${serviceName}_biometric',
        value: requireBiometric.toString(),
      );

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Retrieve a stored password
  /// Returns a map with 'username' and 'password' keys, or null if not found
  Future<Map<String, String>?> getPassword(String serviceName) async {
    try {
      final username = await _secureStorage.read(key: '${serviceName}_username');
      final password = await _secureStorage.read(key: '${serviceName}_password');
      final biometricRequired = await _secureStorage.read(key: '${serviceName}_biometric');

      if (username == null || password == null) {
        return null;
      }

      // If biometric is required, authenticate before revealing password
      if (biometricRequired == 'true') {
        final authenticated = await authenticateWithBiometrics();
        if (!authenticated) {
          return null;
        }
      }

      return {
        'username': username,
        'password': password,
      };
    } catch (e) {
      return null;
    }
  }

  /// Get all stored service names
  Future<List<String>> getAllServices() async {
    try {
      // Read all keys from secure storage
      final allKeys = await _secureStorage.readAll();
      
      // Filter for service name keys (ending with _username)
      final serviceKeys = allKeys.keys
          .where((key) => key.endsWith('_username'))
          .map((key) => key.replaceAll('_username', ''))
          .toList();
      
      return serviceKeys;
    } catch (e) {
      return [];
    }
  }

  /// Delete a stored password
  Future<bool> deletePassword(String serviceName) async {
    try {
      await _secureStorage.delete(key: '${serviceName}_username');
      await _secureStorage.delete(key: '${serviceName}_password');
      await _secureStorage.delete(key: '${serviceName}_biometric');
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Update an existing password
  Future<bool> updatePassword({
    required String serviceName,
    required String username,
    required String password,
    bool requireBiometric = false,
  }) async {
    return await savePassword(
      serviceName: serviceName,
      username: username,
      password: password,
      requireBiometric: requireBiometric,
    );
  }

  /// Check if a service has stored credentials
  Future<bool> hasCredentials(String serviceName) async {
    final username = await _secureStorage.read(key: '${serviceName}_username');
    final password = await _secureStorage.read(key: '${serviceName}_password');
    return username != null && password != null;
  }

  /// Check if a service requires biometric authentication to view
  /// This does NOT trigger authentication - it only reads the stored flag
  Future<bool> isBiometricRequiredForService(String serviceName) async {
    try {
      final biometricRequired = await _secureStorage.read(
        key: '${serviceName}_biometric',
      );
      return biometricRequired == 'true';
    } catch (e) {
      return false;
    }
  }

  /// Clear all stored passwords (use with caution)
  Future<void> clearAll() async {
    final services = await getAllServices();
    for (final service in services) {
      await deletePassword(service);
    }
  }

  /// Check if master PIN has been set
  Future<bool> hasMasterPin() async {
    try {
      final pinSet = await _secureStorage.read(key: _masterPinKey);
      return pinSet == 'true';
    } catch (e) {
      return false;
    }
  }

  /// Set master PIN (first time setup)
  Future<bool> setMasterPin(String pin) async {
    if (pin.length != 4 || !RegExp(r'^\d{4}$').hasMatch(pin)) {
      return false;
    }
    try {
      // Hash the PIN for storage
      final bytes = utf8.encode(pin);
      final hash = sha256.convert(bytes);
      await _secureStorage.write(
        key: _masterPinHashKey,
        value: hash.toString(),
      );
      await _secureStorage.write(
        key: _masterPinKey,
        value: 'true',
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Verify master PIN
  Future<bool> verifyMasterPin(String pin) async {
    if (pin.length != 4 || !RegExp(r'^\d{4}$').hasMatch(pin)) {
      return false;
    }
    try {
      final storedHash = await _secureStorage.read(key: _masterPinHashKey);
      if (storedHash == null) {
        return false;
      }
      final bytes = utf8.encode(pin);
      final inputHash = sha256.convert(bytes);
      return inputHash.toString() == storedHash;
    } catch (e) {
      return false;
    }
  }

  /// Change master PIN (requires old PIN)
  Future<bool> changeMasterPin(String oldPin, String newPin) async {
    if (!await verifyMasterPin(oldPin)) {
      return false;
    }
    return await setMasterPin(newPin);
  }

  /// Authenticate using master PIN (backup method)
  Future<bool> authenticateWithMasterPin(String pin) async {
    return await verifyMasterPin(pin);
  }
}