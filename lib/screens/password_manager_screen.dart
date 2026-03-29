import 'package:flutter/material.dart';
import '../services/password_manager_service.dart';
import '../services/ad_manager.dart';
import '../services/vault_unlock_service.dart';

class PasswordManagerScreen extends StatefulWidget {
  const PasswordManagerScreen({super.key});

  @override
  State<PasswordManagerScreen> createState() => _PasswordManagerScreenState();
}

class _PasswordManagerScreenState extends State<PasswordManagerScreen> {
  final PasswordManagerService _passwordService = PasswordManagerService();
  final AdManager _adManager = AdManager();
  final VaultUnlockService _vaultService = VaultUnlockService();
  
  // State variables
  List<String> _services = [];
  bool _isLoading = true;
  bool _biometricAvailable = false;
  bool _isUnlocked = false;
  bool _isFirstTime = false;
  bool _showBiometricScreen = false;
  bool _showVaultLockedScreen = false;
  Map<String, bool> _biometricStatus = {};
  bool _isAdLoading = false;
  
  // Animation controller for slide-down effect
  double _contentOpacity = 0.0;
  double _contentOffset = -50.0;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    if (!mounted) return;
    
    // Check if master PIN is set
    final hasMasterPin = await _passwordService.hasMasterPin();
    
    if (!mounted) return;
    
    if (!hasMasterPin) {
      // First time setup - show master PIN setup screen
      setState(() {
        _isFirstTime = true;
        _isLoading = false;
      });
      // Show setup dialog
      await _showMasterPinSetup();
    } else {
      // Check biometric availability
      await _checkBiometric();
      if (!mounted) return;
      
      // Check if vault is unlocked (2-hour window)
      final isUnlocked = await _vaultService.isVaultUnlocked();
      
      if (isUnlocked && mounted) {
        // Vault is already unlocked, proceed to main screen
        _unlockVault();
      } else if (mounted) {
        // Vault is locked - show vault locked screen with rewarded ad option
        setState(() {
          _showVaultLockedScreen = true;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _checkBiometric() async {
    final available = await _passwordService.isBiometricAvailable();
    if (mounted) {
      setState(() {
        _biometricAvailable = available;
      });
    }
  }

  Future<void> _showMasterPinSetup() async {
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _MasterPinSetupScreen(),
    );
    
    if (result != null && mounted) {
      final success = await _passwordService.setMasterPin(result);
      if (success) {
        _unlockVault();
      } else {
        // Retry setup
        if (mounted) {
          await _showMasterPinSetup();
        }
      }
    }
  }

  Future<void> _showMasterPinEntry() async {
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _MasterPinEntryScreen(),
    );
    
    if (result != null && mounted) {
      final success = await _passwordService.authenticateWithMasterPin(result);
      if (success) {
        _unlockVault();
      } else {
        // Invalid PIN - retry
        if (mounted) {
          _showSnackBar(context, 'Invalid PIN. Please try again.', const Color(0xFFf44336));
          await _showMasterPinEntry();
        }
      }
    }
  }

  void _unlockVault() {
    if (mounted) {
      setState(() {
        _isUnlocked = true;
        _showBiometricScreen = false;
        _showVaultLockedScreen = false;
        _isFirstTime = false;
      });
      // Animate content sliding down
      _animateContentReveal();
      // Load services
      _loadServices();
    }
  }

  void _animateContentReveal() {
    // Slide-down animation
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        setState(() {
          _contentOpacity = 1.0;
          _contentOffset = 0.0;
        });
      }
    });
  }

  Future<void> _loadServices() async {
    setState(() {
      _isLoading = true;
    });

    final services = await _passwordService.getAllServices();
    
    // Check biometric status for each service
    final Map<String, bool> status = {};
    for (final service in services) {
      final hasBiometric = await _passwordService.isBiometricRequiredForService(service);
      status[service] = hasBiometric;
    }

    if (mounted) {
      setState(() {
        _services = services;
        _biometricStatus = status;
        _isLoading = false;
      });
    }
  }

  Future<void> _addPassword() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _AddPasswordDialog(
        biometricAvailable: _biometricAvailable,
      ),
    );

    if (result != null) {
      final serviceName = result['serviceName'] as String;
      final username = result['username'] as String;
      final password = result['password'] as String;
      final requireBiometric = result['requireBiometric'] as bool;

      final success = await _passwordService.savePassword(
        serviceName: serviceName,
        username: username,
        password: password,
        requireBiometric: requireBiometric,
      );

      if (mounted) {
        if (success) {
          _showSnackBar(context, 'Password saved successfully', const Color(0xFF00ff88));
          await _loadServices();
        } else {
          _showSnackBar(context, 'Failed to save password', const Color(0xFFf44336));
        }
      }
    }
  }

  Future<void> _viewPassword(String serviceName) async {
    final credentials = await _passwordService.getPassword(serviceName);
    
    if (credentials == null) {
      if (mounted) {
        _showSnackBar(context, 'Authentication failed or no credentials found', const Color(0xFFf44336));
      }
      return;
    }

    if (mounted) {
      await showDialog(
        context: context,
        builder: (context) => _ViewPasswordDialog(
          serviceName: serviceName,
          username: credentials['username']!,
          password: credentials['password']!,
        ),
      );
    }
  }

  Future<void> _editPassword(String serviceName) async {
    final credentials = await _passwordService.getPassword(serviceName);
    
    if (credentials == null) {
      if (mounted) {
        _showSnackBar(context, 'Authentication failed or no credentials found', const Color(0xFFf44336));
      }
      return;
    }

    final hasBiometric = await _passwordService.isBiometricRequiredForService(serviceName);
    
    if (!mounted) return;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _AddPasswordDialog(
        biometricAvailable: _biometricAvailable,
        serviceName: serviceName,
        username: credentials['username']!,
        password: credentials['password']!,
        requireBiometric: hasBiometric,
        isEdit: true,
      ),
    );

    if (result != null) {
      final username = result['username'] as String;
      final password = result['password'] as String;
      final requireBiometric = result['requireBiometric'] as bool;

      final success = await _passwordService.updatePassword(
        serviceName: serviceName,
        username: username,
        password: password,
        requireBiometric: requireBiometric,
      );

      if (mounted) {
        if (success) {
          _showSnackBar(context, 'Password updated successfully', const Color(0xFF00ff88));
          await _loadServices();
        } else {
          _showSnackBar(context, 'Failed to update password', const Color(0xFFf44336));
        }
      }
    }
  }

  Future<void> _deletePassword(String serviceName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        title: const Text(
          'Delete Password',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete the password for "$serviceName"?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF00f3ff)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Color(0xFFf44336)),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await _passwordService.deletePassword(serviceName);
      if (mounted) {
        if (success) {
          _showSnackBar(context, 'Password deleted successfully', const Color(0xFF00ff88));
          await _loadServices();
        } else {
          _showSnackBar(context, 'Failed to delete password', const Color(0xFFf44336));
        }
      }
    }
  }

  void _showSnackBar(BuildContext context, String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Watch ad to unlock vault for 2 hours with timeout and loading state
  Future<void> _watchAdToUnlock() async {
    if (_isAdLoading) {
      return; // Prevent multiple calls
    }
    
    setState(() {
      _isAdLoading = true;
    });
    
    await _adManager.showRewardedAdWithTimeout(
      context,
      onRewardEarned: (rewarded) async {
        if (mounted) {
          setState(() {
            _isAdLoading = false;
          });
        }
        
        if (rewarded) {
          // User watched the ad, now require biometric authentication
          if (mounted) {
            setState(() {
              _showVaultLockedScreen = false;
              _showBiometricScreen = true;
            });
          }
        } else {
          if (mounted) {
            _showSnackBar(context, 'Ad not completed. Vault remains locked.', const Color(0xFFf44336));
          }
        }
      },
      onTimeout: (message) {
        if (mounted) {
          setState(() {
            _isAdLoading = false;
          });
          _showSnackBar(context, message, const Color(0xFFf44336));
        }
      },
    );
  }

  /// Retry loading rewarded ad
  void _retryAdLoad() {
    if (mounted) {
      setState(() {
        _adManager.reloadRewardedAd();
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    // Show vault locked screen if vault is locked
    if (_showVaultLockedScreen && !_isUnlocked) {
      return _VaultLockedScreen(
        adManager: _adManager,
        onWatchAd: _watchAdToUnlock,
        onRetryAd: _retryAdLoad,
        isAdLoading: _isAdLoading,
      );
    }

    if (_isFirstTime) {
      // First time setup - showing setup screen (handled in init)
      return Scaffold(
        backgroundColor: const Color(0xFF000000),
        body: const Center(
          child: CircularProgressIndicator(
            color: Color(0xFF00f3ff),
          ),
        ),
      );
    }

    if (_showBiometricScreen && !_isUnlocked) {
      // Show biometric unlock screen
      return _BiometricUnlockScreen(
        biometricAvailable: _biometricAvailable,
        onUsePassword: () async {
          setState(() {
            _showBiometricScreen = false;
          });
          await _showMasterPinEntry();
        },
        onAuthenticated: () {
          _unlockVault();
        },
      );
    }

    // Main password manager screen (only visible after unlock)
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        title: const Text(
          'Password Manager',
          style: TextStyle(
            color: Color(0xFF00f3ff),
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: const Color(0xFF000000),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Color(0xFF00f3ff),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.add,
              color: Color(0xFF00f3ff),
            ),
            onPressed: _addPassword,
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0.0, _contentOffset, 0.0),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFF000000),
          ),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 500),
            opacity: _contentOpacity,
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF00f3ff),
                    ),
                  )
                : _services.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.lock_outline,
                              size: 80,
                              color: Colors.white30,
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'No stored passwords',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (_biometricAvailable)
                              Text(
                                'Biometric authentication is available',
                                style: TextStyle(
                                  color: const Color(0xFF00f3ff).withValues(alpha: 0.7),
                                  fontSize: 14,
                                ),
                              ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _services.length,
                        itemBuilder: (context, index) {
                          final service = _services[index];
                          final hasBiometric = _biometricStatus[service] ?? false;
                          
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: const Color.fromRGBO(26, 26, 46, 0.6),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF00f3ff).withValues(alpha: 0.2),
                                width: 1,
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF00f3ff).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.key,
                                  color: Color(0xFF00f3ff),
                                  size: 24,
                                ),
                              ),
                              title: Text(
                                service,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: hasBiometric
                                  ? Row(
                                      children: [
                                        const Icon(
                                          Icons.fingerprint,
                                          color: Color(0xFFbc13fe),
                                          size: 14,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Biometric protected',
                                          style: TextStyle(
                                            color: const Color(0xFFbc13fe).withValues(alpha: 0.8),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    )
                                  : null,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.visibility,
                                      color: Color(0xFF00f3ff),
                                    ),
                                    onPressed: () => _viewPassword(service),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit,
                                      color: Color(0xFFbc13fe),
                                    ),
                                    onPressed: () => _editPassword(service),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Color(0xFFf44336),
                                    ),
                                    onPressed: () => _deletePassword(service),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ),
      ),
    );
  }
}

/// Vault Locked Screen - Shows when vault is locked and offers rewarded ad to unlock
class _VaultLockedScreen extends StatefulWidget {
  final AdManager adManager;
  final VoidCallback onWatchAd;
  final VoidCallback? onRetryAd;
  final bool isAdLoading;

  const _VaultLockedScreen({
    required this.adManager,
    required this.onWatchAd,
    this.onRetryAd,
    this.isAdLoading = false,
  });

  @override
  State<_VaultLockedScreen> createState() => _VaultLockedScreenState();
}

class _VaultLockedScreenState extends State<_VaultLockedScreen> {
  @override
  Widget build(BuildContext context) {
    final adStatus = widget.adManager.getRewardedAdStatus();
    final isAdReady = widget.adManager.isRewardedAdLoaded && widget.adManager.isRewardedAdReady;
    
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          margin: const EdgeInsets.symmetric(horizontal: 32),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color.fromRGBO(26, 10, 46, 0.95),
                const Color.fromRGBO(10, 10, 26, 0.98),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color.fromRGBO(188, 19, 254, 0.4),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color.fromRGBO(188, 19, 254, 0.3),
                blurRadius: 30,
                spreadRadius: 10,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Glowing Lock Icon
              TweenAnimationBuilder<double>(
                duration: const Duration(seconds: 2),
                tween: Tween(begin: 1.0, end: 1.15),
                builder: (context, scale, child) {
                  return Transform.scale(
                    scale: scale,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFbc13fe).withValues(alpha: 0.8),
                            blurRadius: 30,
                            spreadRadius: 10,
                          ),
                          BoxShadow(
                            color: const Color(0xFFbc13fe).withValues(alpha: 0.4),
                            blurRadius: 60,
                            spreadRadius: 20,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.lock,
                        size: 100,
                        color: Color(0xFFbc13fe),
                      ),
                    ),
                  );
                },
                onEnd: () {
                  // Reverse animation for pulsing effect
                  if (context.mounted) {
                    setState(() {});
                  }
                },
              ),
              const SizedBox(height: 40),
              const Text(
                'VAULT LOCKED',
                style: TextStyle(
                  color: Color(0xFFbc13fe),
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Your passwords are secure.\nWatch a short ad to decrypt for 2 hours.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 40),
              
              // Watch Ad Button or Loading State
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00f3ff), Color(0xFFbc13fe)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00f3ff).withValues(alpha: 0.4),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: (isAdReady && !widget.isAdLoading) ? widget.onWatchAd : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.isAdLoading)
                        const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      else if (isAdReady)
                        const Icon(
                          Icons.play_circle_filled,
                          color: Colors.white,
                          size: 28,
                        )
                      else
                        const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                      const SizedBox(width: 12),
                      Text(
                        widget.isAdLoading ? 'LOADING...' : (isAdReady ? 'WATCH AD TO UNLOCK' : 'LOADING AD...'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Ad status and retry
              if (widget.onRetryAd != null)
                Column(
                  children: [
                    // Ad status indicator
                    Text(
                      adStatus,
                      style: TextStyle(
                        color: adStatus.contains('Ready')
                            ? const Color(0xFF00ff88)
                            : adStatus.contains('Failed')
                                ? const Color(0xFFf44336)
                                : const Color(0xFF00f3ff),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Retry button (only shown when ad fails)
                    if (adStatus.contains('Failed'))
                      ElevatedButton(
                        onPressed: widget.onRetryAd,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00f3ff).withValues(alpha: 0.2),
                          foregroundColor: const Color(0xFF00f3ff),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: const BorderSide(color: Color(0xFF00f3ff)),
                          ),
                        ),
                        child: const Text(
                          'RETRY AD LOAD',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              
              const SizedBox(height: 16),
              
              // Info text
              const Text(
                'Decrypts your vault for 2 hours.\nNo data is shared with advertisers.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Biometric Unlock Screen with Glowing Red Fingerprint
class _BiometricUnlockScreen extends StatefulWidget {
  final bool biometricAvailable;
  final VoidCallback onUsePassword;
  final VoidCallback onAuthenticated;

  const _BiometricUnlockScreen({
    required this.biometricAvailable,
    required this.onUsePassword,
    required this.onAuthenticated,
  });

  @override
  State<_BiometricUnlockScreen> createState() => _BiometricUnlockScreenState();
}

class _BiometricUnlockScreenState extends State<_BiometricUnlockScreen> {
  @override
  void initState() {
    super.initState();
    // Start authentication immediately
    Future.microtask(() async {
      if (widget.biometricAvailable) {
        await _authenticate();
      }
    });
  }

  Future<void> _authenticate() async {
    final passwordService = PasswordManagerService();
    final success = await passwordService.authenticateWithBiometrics();
    if (mounted && success) {
      widget.onAuthenticated();
    } else if (mounted) {
      // Authentication failed - stay on screen
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Glowing Red Fingerprint Icon
            TweenAnimationBuilder<double>(
              duration: const Duration(seconds: 2),
              tween: Tween(begin: 1.0, end: 1.2),
              builder: (context, scale, child) {
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withValues(alpha: 0.8),
                          blurRadius: 30,
                          spreadRadius: 10,
                        ),
                        BoxShadow(
                          color: Colors.red.withValues(alpha: 0.4),
                          blurRadius: 60,
                          spreadRadius: 20,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.fingerprint,
                      size: 120,
                      color: Colors.red,
                    ),
                  ),
                );
              },
              onEnd: () {
                // Reverse animation for pulsing effect
                if (mounted) {
                  setState(() {});
                }
              },
            ),
            const SizedBox(height: 40),
            const Text(
              'Authenticate to Access',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.biometricAvailable 
                  ? 'Use your fingerprint or face ID'
                  : 'Biometric not available',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 40),
            // Use Password Button
            ElevatedButton(
              onPressed: widget.onUsePassword,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00f3ff),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: const Text(
                'Use Password',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Master PIN Setup Screen (Neon Cyan)
class _MasterPinSetupScreen extends StatefulWidget {
  @override
  State<_MasterPinSetupScreen> createState() => _MasterPinSetupScreenState();
}

class _MasterPinSetupScreenState extends State<_MasterPinSetupScreen> {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();
  String _message = '';
  bool _isError = false;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  void _submit() {
    final pin = _pinController.text.trim();
    final confirmPin = _confirmPinController.text.trim();

    if (pin.length != 4 || !RegExp(r'^\d{4}$').hasMatch(pin)) {
      setState(() {
        _message = 'PIN must be exactly 4 digits';
        _isError = true;
      });
      return;
    }

    if (pin != confirmPin) {
      setState(() {
        _message = 'PINs do not match';
        _isError = true;
      });
      return;
    }

    Navigator.pop(context, pin);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          margin: const EdgeInsets.symmetric(horizontal: 32),
          decoration: BoxDecoration(
            color: const Color(0xFF00f3ff).withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF00f3ff).withValues(alpha: 0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00f3ff).withValues(alpha: 0.2),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Neon Cyan Icon
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00f3ff).withValues(alpha: 0.8),
                      blurRadius: 30,
                      spreadRadius: 10,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.lock,
                  size: 80,
                  color: Color(0xFF00f3ff),
                ),
              ),
              const SizedBox(height: 30),
              const Text(
                'Set your Master PIN',
                style: TextStyle(
                  color: Color(0xFF00f3ff),
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'to secure your vault',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 30),
              // PIN Input
              _buildPinField(_pinController, 'Enter 4-digit PIN', false),
              const SizedBox(height: 16),
              _buildPinField(_confirmPinController, 'Confirm PIN', false),
              const SizedBox(height: 20),
              if (_message.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    _message,
                    style: TextStyle(
                      color: _isError ? const Color(0xFFf44336) : const Color(0xFF00ff88),
                      fontSize: 14,
                    ),
                  ),
                ),
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00f3ff),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  'Set PIN',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPinField(TextEditingController controller, String hint, bool obscure) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      maxLength: 4,
      obscureText: obscure,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 24,
        letterSpacing: 8,
      ),
      textAlign: TextAlign.center,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: Colors.white38,
          fontSize: 16,
        ),
        filled: true,
        fillColor: const Color(0xFF0a0a1a),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF00f3ff)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF00f3ff), width: 2),
        ),
        counterText: '',
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
      ),
      onChanged: (value) {
        if (value.length == 4) {
          FocusScope.of(context).nextFocus();
        }
      },
    );
  }
}

// Master PIN Entry Screen
class _MasterPinEntryScreen extends StatefulWidget {
  @override
  State<_MasterPinEntryScreen> createState() => _MasterPinEntryScreenState();
}

class _MasterPinEntryScreenState extends State<_MasterPinEntryScreen> {
  final TextEditingController _pinController = TextEditingController();
  String _message = 'Enter your master PIN';
  bool _isError = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  void _submit() {
    final pin = _pinController.text.trim();

    if (pin.length != 4 || !RegExp(r'^\d{4}$').hasMatch(pin)) {
      setState(() {
        _message = 'PIN must be exactly 4 digits';
        _isError = true;
      });
      return;
    }

    Navigator.pop(context, pin);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          margin: const EdgeInsets.symmetric(horizontal: 32),
          decoration: BoxDecoration(
            color: const Color(0xFF1a1a2e).withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.key,
                size: 80,
                color: Color(0xFF00f3ff),
              ),
              const SizedBox(height: 30),
              const Text(
                'Enter Master PIN',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _message,
                style: TextStyle(
                  color: _isError ? const Color(0xFFf44336) : Colors.white70,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 30),
              // PIN Input
              TextField(
                controller: _pinController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                obscureText: true,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  letterSpacing: 12,
                ),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFF0a0a1a),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF00f3ff)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF00f3ff), width: 2),
                  ),
                  counterText: '',
                  contentPadding: const EdgeInsets.symmetric(vertical: 20),
                ),
                onChanged: (value) {
                  if (value.length == 4) {
                    FocusScope.of(context).unfocus();
                    _submitDelayed();
                  }
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00f3ff),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  'Unlock',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submitDelayed() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        _submit();
      }
    });
  }
}

// Rest of the existing dialog classes remain unchanged
class _AddPasswordDialog extends StatefulWidget {
  final bool biometricAvailable;
  final String? serviceName;
  final String? username;
  final String? password;
  final bool requireBiometric;
  final bool isEdit;

  const _AddPasswordDialog({
    required this.biometricAvailable,
    this.serviceName,
    this.username,
    this.password,
    this.requireBiometric = false,
    this.isEdit = false,
  });

  @override
  State<_AddPasswordDialog> createState() => _AddPasswordDialogState();
}

class _AddPasswordDialogState extends State<_AddPasswordDialog> {
  late TextEditingController _serviceController;
  late TextEditingController _usernameController;
  late TextEditingController _passwordController;
  bool _requireBiometric = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _serviceController = TextEditingController(text: widget.serviceName ?? '');
    _usernameController = TextEditingController(text: widget.username ?? '');
    _passwordController = TextEditingController(text: widget.password ?? '');
    _requireBiometric = widget.requireBiometric;
  }

  @override
  void dispose() {
    _serviceController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1a1a2e),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isEdit ? 'Edit Password' : 'Add New Password',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            
            // Service Name
            Text(
              'Service / Website',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _serviceController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'e.g., Google, Facebook, Bank',
                hintStyle: TextStyle(color: Colors.white38),
                filled: true,
                fillColor: const Color(0xFF0a0a1a),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFF00f3ff)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFF00f3ff), width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              ),
            ),
            const SizedBox(height: 16),
            
            // Username / Email
            Text(
              'Username / Email',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _usernameController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Enter username or email',
                hintStyle: TextStyle(color: Colors.white38),
                filled: true,
                fillColor: const Color(0xFF0a0a1a),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFF00f3ff)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFF00f3ff), width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              ),
            ),
            const SizedBox(height: 16),
            
            // Password
            Text(
              'Password',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Enter password',
                hintStyle: TextStyle(color: Colors.white38),
                filled: true,
                fillColor: const Color(0xFF0a0a1a),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFF00f3ff)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFF00f3ff), width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                    color: const Color(0xFF00f3ff),
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Biometric Protection Toggle
            if (widget.biometricAvailable)
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.fingerprint,
                          color: const Color(0xFFbc13fe),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Require biometric to view',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Switch(
                          value: _requireBiometric,
                          onChanged: (value) {
                            setState(() {
                              _requireBiometric = value;
                            });
                          },
                          activeThumbColor: const Color(0xFFbc13fe),
                          activeTrackColor: const Color(0xFFbc13fe).withValues(alpha: 0.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            
            const SizedBox(height: 24),
            
            // Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: () {
                    if (_serviceController.text.trim().isEmpty ||
                        _usernameController.text.trim().isEmpty ||
                        _passwordController.text.isEmpty) {
                      _showError('All fields are required');
                      return;
                    }
                    
                    Navigator.pop(context, {
                      'serviceName': _serviceController.text.trim(),
                      'username': _usernameController.text.trim(),
                      'password': _passwordController.text,
                      'requireBiometric': _requireBiometric,
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00f3ff),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    widget.isEdit ? 'Update' : 'Save',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFf44336),
      ),
    );
  }
}

class _ViewPasswordDialog extends StatelessWidget {
  final String serviceName;
  final String username;
  final String password;

  const _ViewPasswordDialog({
    required this.serviceName,
    required this.username,
    required this.password,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1a1a2e),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00f3ff).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.key,
                    color: Color(0xFF00f3ff),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    serviceName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close,
                    color: Colors.white54,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Username
            Text(
              'Username / Email',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0a0a1a),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF00f3ff).withValues(alpha: 0.3)),
              ),
              child: Text(
                username,
                style: const TextStyle(
                  color: Color(0xFF00f3ff),
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Password
            Text(
              'Password',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0a0a1a),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF00f3ff).withValues(alpha: 0.3)),
              ),
              child: Text(
                password,
                style: const TextStyle(
                  color: Color(0xFF00f3ff),
                  fontSize: 16,
                  letterSpacing: 1,
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Close button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00f3ff),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Close',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}