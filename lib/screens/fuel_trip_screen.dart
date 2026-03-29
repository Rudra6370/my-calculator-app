import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import '../services/ad_manager.dart';
import '../services/sharing_service.dart';
import '../services/vault_unlock_service.dart';

class FuelTripScreen extends StatefulWidget {
  const FuelTripScreen({super.key, this.onHistoryChanged});
  final Function(String)? onHistoryChanged;

  @override
  State<FuelTripScreen> createState() => _FuelTripScreenState();
}

class _FuelTripScreenState extends State<FuelTripScreen> {
  final List<TextEditingController> _controllers = [];
  
  // AdManager instance
  final AdManager _adManager = AdManager();
  
  // SharingService instance
  final SharingService _sharingService = SharingService();
  
  // VaultUnlockService for rewarded ad feature
  final VaultUnlockService _vaultService = VaultUnlockService();
  
  // Track if any calculation has been performed
  bool _hasCalculated = false;
  
  // Vault lock state for premium features
  bool _isVaultLocked = true;
  bool _isVaultLoading = true;
  bool _isAdLoading = false;
  
  @override
  void initState() {
    super.initState();
    
    // Initialize ads
    _adManager.initialize();
    
    // Initialize 6 controllers for the fuel & trip splitter
    _controllers.addAll(List.generate(6, (index) => TextEditingController()));
    
    // Add listeners to all controllers
    for (var controller in _controllers) {
      controller.addListener(() {
        if (mounted) {
          setState(() {});
          _calculateFuelTripSplitter();
        }
      });
    }
    
    // Check vault status
    _checkVaultStatus();
  }

  Future<void> _checkVaultStatus() async {
    final isUnlocked = await _vaultService.isVaultUnlocked();
    if (mounted) {
      setState(() {
        _isVaultLocked = !isUnlocked;
        _isVaultLoading = false;
      });
    }
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Show vault locked screen if vault is locked
    if (_isVaultLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFF000000),
        body: const Center(
          child: CircularProgressIndicator(
            color: Color(0xFF00f3ff),
          ),
        ),
      );
    }

    if (_isVaultLocked) {
      return _VaultLockedScreen(
        adManager: _adManager,
        onWatchAd: _watchAdToUnlock,
        onRetry: _retryAdLoad,
        onUsePin: () async {
          // For Fuel & Trip, we don't have PIN fallback, just show message
          if (mounted) {
            _showSnackBar('Please watch an ad to unlock premium features', const Color(0xFFf44336));
          }
        },
        isAdLoading: _isAdLoading,
      );
    }

    // Main fuel & trip screen (only visible after unlock)
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF000000),
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.05),
          child: Column(
            children: [
              // Banner Ad at TOP (with 20px padding above and below)
              _buildTopBannerAd(),
              const SizedBox(height: 20),
              _buildTitle(),
              SizedBox(height: MediaQuery.of(context).size.height * 0.03),
              _buildResultDisplayTop(),
              SizedBox(height: MediaQuery.of(context).size.height * 0.03),
              _buildCalculatorContent(),
              const SizedBox(height: 20),
              // Banner Ad at bottom
              _buildBottomBannerAd(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBannerAd() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20.0),
      child: SizedBox(
        height: _adManager.isBannerAdLoaded ? 50 : 0,
        child: _adManager.getBannerAdWidget(),
      ),
    );
  }

  Widget _buildBottomBannerAd() {
    return SizedBox(
      height: _adManager.isBannerAdLoaded ? 50 : 0,
      child: _adManager.getBannerAdWidget(),
    );
  }

  Widget _buildTitle() {
    return Container(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.04),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(26, 26, 46, 0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF00f3ff).withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00f3ff).withValues(alpha: 0.2),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Fuel & Trip Splitter',
              style: TextStyle(
                color: const Color(0xFFbc13fe),
                fontSize: MediaQuery.of(context).size.width * 0.045,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultDisplayTop() {
    String rawResult = _getRawResult();
    bool isEmpty = rawResult.isEmpty || rawResult == '0.00' || rawResult == '0';
    String displayResult = isEmpty ? '0.00' : rawResult;
    
    return Container(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.05),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(0, 243, 255, 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF00f3ff).withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00f3ff).withValues(alpha: 0.2),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Total Trip Cost',
            style: TextStyle(
              color: Colors.white54,
              fontSize: MediaQuery.of(context).size.width * 0.035,
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.012),
          Text(
            displayResult,
            style: TextStyle(
              color: const Color(0xFF00f3ff),
              fontSize: MediaQuery.of(context).size.width * 0.1,
              fontWeight: FontWeight.w300,
              shadows: [
                Shadow(
                  color: const Color(0xFF00f3ff).withValues(alpha: 1.0),
                  blurRadius: 15,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalculatorContent() {
    return Container(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.04),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(26, 26, 46, 0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF00f3ff).withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00f3ff).withValues(alpha: 0.2),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Fuel & Trip Splitter',
            style: TextStyle(
              color: const Color(0xFFbc13fe),
              fontSize: MediaQuery.of(context).size.width * 0.045,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.02),
          _buildInputField(
            controller: _controllers[0],
            label: 'Total Distance (km)',
            hint: 'Enter distance in km',
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.02),
          _buildInputField(
            controller: _controllers[1],
            label: 'Fuel Price (per liter)',
            hint: 'Enter fuel price',
            isSecond: true,
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.02),
          _buildInputField(
            controller: _controllers[2],
            label: 'Vehicle Mileage (km/l)',
            hint: 'Enter mileage',
            isThird: true,
          ),
          // Banner Ad in between (with 20px padding above and below)
          const SizedBox(height: 20),
          _buildInBetweenBannerAd(),
          const SizedBox(height: 20),
          _buildInputField(
            controller: _controllers[3],
            label: 'Number of People',
            hint: 'Enter number of people',
            isFourth: true,
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.03),
          _buildInputField(
            controller: _controllers[4],
            label: 'Total Trip Cost',
            hint: 'Total cost',
            isResult: true,
            isReadOnly: true,
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.015),
          _buildInputField(
            controller: _controllers[5],
            label: 'Cost Per Person',
            hint: 'Cost per person',
            isResult: true,
            isReadOnly: true,
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.03),
          _buildShareButton(),
        ],
      ),
    );
  }

  Widget _buildInBetweenBannerAd() {
    return SizedBox(
      height: _adManager.isBannerAdLoaded ? 50 : 0,
      child: _adManager.getBannerAdWidget(),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    bool isSecond = false,
    bool isThird = false,
    bool isFourth = false,
    bool isResult = false,
    bool isReadOnly = false,
  }) {
    final bool hasValue = controller.text.isNotEmpty;
    final Color textColor = isResult
        ? (hasValue ? const Color(0xFF00f3ff) : Colors.white38)
        : const Color(0xFF00f3ff);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: MediaQuery.of(context).size.width * 0.035,
            fontWeight: FontWeight.w400,
          ),
        ),
        SizedBox(height: MediaQuery.of(context).size.height * 0.008),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: const Color.fromRGBO(255, 255, 255, 0.03),
            border: Border.all(
              color: const Color(0xFFbc13fe),
              width: 1,
            ),
          ),
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            readOnly: isReadOnly,
            style: TextStyle(
              color: textColor,
              fontSize: MediaQuery.of(context).size.width * 0.06,
              fontWeight: isResult ? FontWeight.w400 : FontWeight.w300,
              shadows: isResult && hasValue
                  ? [
                      Shadow(
                        color: const Color(0xFF00f3ff),
                        blurRadius: 15,
                      ),
                    ]
                  : null,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: hint,
              hintStyle: TextStyle(
                color: Colors.white30,
                fontSize: MediaQuery.of(context).size.width * 0.045,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 16,
              ),
            ),
            textAlign: TextAlign.center,
          ),
        ),
        if (isSecond || isThird)
          Container(
            height: 1,
            margin: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color.fromRGBO(188, 19, 254, 0.3),
                  const Color.fromRGBO(188, 19, 254, 0.0),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _getRawResult() {
    if (_controllers.length < 5) return '';
    return _controllers[4].text;
  }

  void _calculateFuelTripSplitter() {
    final controllers = _controllers;
    
    Decimal distance = _parseDecimal(controllers[0].text);
    Decimal fuelPrice = _parseDecimal(controllers[1].text);
    Decimal mileage = _parseDecimal(controllers[2].text);
    Decimal numPeople = _parseDecimal(controllers[3].text);
    
    if (distance <= Decimal.zero || fuelPrice <= Decimal.zero || mileage <= Decimal.zero || numPeople <= Decimal.zero) {
      controllers[4].text = '0.00';
      controllers[5].text = '0.00';
      return;
    }
    
    // Calculate total fuel needed: distance / mileage
    Decimal fuelNeeded = Decimal.parse((distance.toDouble() / mileage.toDouble()).toStringAsFixed(2));
    // Calculate total trip cost: fuel needed * fuel price
    Decimal totalCost = fuelNeeded * fuelPrice;
    // Calculate cost per person: total cost / number of people
    Decimal costPerPerson = Decimal.parse((totalCost.toDouble() / numPeople.toDouble()).toStringAsFixed(2));
    
    controllers[4].text = totalCost.toStringAsFixed(2);
    controllers[5].text = costPerPerson.toStringAsFixed(2);
    
    setState(() {});
    widget.onHistoryChanged?.call('Trip Cost: ${totalCost.toStringAsFixed(2)}');
    
    if (!_hasCalculated) {
      _hasCalculated = true;
      _trackAdOperation();
    }
  }

  Decimal _parseDecimal(String s) {
    if (s.isEmpty) return Decimal.zero;
    try {
      return Decimal.parse(s);
    } catch (_) {
      return Decimal.zero;
    }
  }
  
  Future<void> _trackAdOperation() async {
    if (!mounted) return;
    await _adManager.trackOperation(context);
  }
  
  Future<void> _shareResults() async {
    // Build a map of all field values
    final Map<String, String> results = {};
    bool hasResults = false;

    if (_controllers[0].text.isNotEmpty) results['Distance'] = '${_controllers[0].text} km';
    if (_controllers[1].text.isNotEmpty) results['Fuel Price'] = '${_controllers[1].text}/liter';
    if (_controllers[2].text.isNotEmpty) results['Mileage'] = '${_controllers[2].text} km/l';
    if (_controllers[3].text.isNotEmpty) results['People'] = _controllers[3].text;
    if (_controllers[4].text.isNotEmpty) results['Total Trip Cost'] = _controllers[4].text;
    if (_controllers[5].text.isNotEmpty) results['Cost Per Person'] = _controllers[5].text;
    hasResults = _controllers[4].text.isNotEmpty;

    if (!hasResults) {
      _showSnackBar('No results to share', const Color(0xFFf44336));
      return;
    }

    await _sharingService.shareResult(
      context: context,
      title: 'Fuel & Trip Splitter',
      content: _sharingService.formatFinanceResult(
        calculatorName: 'Fuel & Trip Splitter',
        results: results,
      ),
      subject: 'Fuel & Trip Splitter Result',
    );
  }

  /// Watch ad to unlock premium features with timeout and loading state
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
          // User watched the ad, unlock vault for session
          await _vaultService.unlockVault();
          if (mounted) {
            _showSnackBar('Premium features unlocked!', const Color(0xFF00ff88));
            setState(() {
              _isVaultLocked = false;
            });
          }
        } else {
          if (mounted) {
            _showSnackBar('Ad not completed. Features remain locked.', const Color(0xFFf44336));
          }
        }
      },
      onTimeout: (message) {
        if (mounted) {
          setState(() {
            _isAdLoading = false;
          });
          _showSnackBar(message, const Color(0xFFf44336));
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

  void _showSnackBar(String message, Color color) {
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

  Widget _buildShareButton() {
    return Container(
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
        onPressed: _shareResults,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.share,
              color: Colors.white,
              size: 24,
            ),
            SizedBox(width: 12),
            Text(
              'SHARE RESULTS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Vault Locked Screen for Fuel & Trip - Shows when vault is locked and offers rewarded ad to unlock
class _VaultLockedScreen extends StatefulWidget {
  final AdManager adManager;
  final VoidCallback onWatchAd;
  final VoidCallback? onRetry;
  final VoidCallback onUsePin;
  final bool isAdLoading;

  const _VaultLockedScreen({
    required this.adManager,
    required this.onWatchAd,
    this.onRetry,
    required this.onUsePin,
    this.isAdLoading = false,
  });

  @override
  State<_VaultLockedScreen> createState() => _VaultLockedScreenState();
}

class _VaultLockedScreenState extends State<_VaultLockedScreen> {
  @override
  Widget build(BuildContext context) {
    final adStatus = widget.adManager.getRewardedAdStatus();
    final bool adReady = widget.adManager.isRewardedAdLoaded && widget.adManager.isRewardedAdReady;
    final bool canRetry = widget.adManager.isRewardedAdRetryAvailable;
    final bool adFailed = !adReady && canRetry;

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
                'PREMIUM FEATURES LOCKED',
                style: TextStyle(
                  color: Color(0xFFbc13fe),
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Fuel & Trip Splitter premium features.\nWatch a short ad to access.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 40),
              
              // Watch Ad Button or Loading/Retry State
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
                  onPressed: (adReady && !widget.isAdLoading) ? widget.onWatchAd : null,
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
                      else if (adReady)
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
                        widget.isAdLoading ? 'LOADING...' : (adReady ? 'WATCH AD TO UNLOCK' : 'LOADING AD...'),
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
              if (widget.onRetry != null)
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
                    if (adFailed)
                      ElevatedButton(
                        onPressed: widget.onRetry,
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
                'Watch an ad to access premium features.\nNo data is shared with advertisers.',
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