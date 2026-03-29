import 'package:flutter/foundation.dart';

class VaultUnlockService {
  static final VaultUnlockService _instance = VaultUnlockService._internal();
  factory VaultUnlockService() => _instance;
  VaultUnlockService._internal();

  // In-memory flag for session-based unlock (no persistence)
  bool _isUnlocked = false;

  /// Check if the vault is currently unlocked (session only)
  /// Returns false always since we removed persistence - user must watch ad each session
  Future<bool> isVaultUnlocked() async {
    return _isUnlocked;
  }

  /// Unlock the vault for current session only (no time limit, but resets on app restart)
  Future<void> unlockVault() async {
    _isUnlocked = true;
    debugPrint('Vault unlocked for current session (no persistence)');
  }

  /// Lock the vault immediately
  Future<void> lockVault() async {
    _isUnlocked = false;
    debugPrint('Vault locked');
  }

  /// Reset vault unlock status (for testing)
  Future<void> resetVault() async {
    _isUnlocked = false;
  }
}