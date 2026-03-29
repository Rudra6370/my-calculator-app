import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdManager {
  static final AdManager _instance = AdManager._internal();
  factory AdManager() => _instance;
  AdManager._internal();

  // Production Ad Unit IDs
  static const String _bannerAdUnitId = 'ca-app-pub-9271417929430040/4063467384';
  static const String _interstitialAdUnitId = 'ca-app-pub-9271417929430040/3871895696';
  static const String _rewardedAdUnitId = 'ca-app-pub-9271417929430040/6640561662';

  BannerAd? _bannerAd;
  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  bool _isBannerAdLoaded = false;
  bool _isInterstitialAdLoaded = false;
  bool _isRewardedAdLoaded = false;
  bool _isLoadingRewardedAd = false;

  // Counter for operations to trigger interstitial ads
  int _operationCount = 0;
  static const int _interstitialFrequency = 5;

  // Global cooldown for rewarded ads to prevent back-to-back showing
  DateTime? _lastRewardedAdTime;
  static const Duration _rewardedAdCooldown = Duration(minutes: 5);

  // Ad loading retry mechanism - OPTIMIZED FOR SPEED
  int _bannerAdFailedAttempts = 0;
  int _interstitialAdFailedAttempts = 0;
  int _rewardedAdFailedAttempts = 0;
  static const int _maxRetryAttempts = 2; // Reduced from 3 for faster fallback

  /// Initialize MobileAds SDK
  Future<void> initialize() async {
    // Skip initialization on web platform since google_mobile_ads doesn't support web
    if (kIsWeb) {
      debugPrint('Ad initialization skipped on web platform');
      return;
    }
    await MobileAds.instance.initialize();
    _loadBannerAd();
    _loadInterstitialAd();
    _loadRewardedAd();
  }

  /// Get Banner Ad widget for display
  Widget getBannerAdWidget() {
    // Return empty container on web
    if (kIsWeb) {
      return const SizedBox.shrink();
    }
    if (_bannerAd == null || !_isBannerAdLoaded) {
      return const SizedBox.shrink();
    }

    return Container(
      alignment: Alignment.center,
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      child: AdWidget(ad: _bannerAd!),
    );
  }

  /// Load Banner Ad with timeout and retry logic
  void _loadBannerAd() {
    // Skip on web
    if (kIsWeb) {
      return;
    }
    
    // Check if max retry attempts reached
    if (_bannerAdFailedAttempts >= _maxRetryAttempts) {
      debugPrint('[AD-MOBILE] Banner ad max retry attempts ($_maxRetryAttempts) reached. Giving up.');
      return;
    }
    
    _bannerAd?.dispose();
    
    _bannerAd = BannerAd(
      adUnitId: _bannerAdUnitId,
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          _isBannerAdLoaded = true;
          _bannerAdFailedAttempts = 0; // Reset failure count on success
          debugPrint('[AD-MOBILE] Banner ad loaded successfully');
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('[AD-MOBILE] Banner ad failed to load: ${error.message}');
          debugPrint('[AD-MOBILE] Banner ad error code: ${error.code}');
          _isBannerAdLoaded = false;
          _bannerAdFailedAttempts++;
          debugPrint('[AD-MOBILE] Banner ad failed attempts: $_bannerAdFailedAttempts/$_maxRetryAttempts');
          ad.dispose();
          
          if (_bannerAdFailedAttempts < _maxRetryAttempts) {
            // Retry loading after 3 seconds (reduced from 8s)
            Future.delayed(const Duration(seconds: 3), () {
              debugPrint('[AD-MOBILE] Retrying banner ad load... (Attempt ${_bannerAdFailedAttempts + 1})');
              _loadBannerAd();
            });
          } else {
            debugPrint('[AD-MOBILE] Banner ad loading failed after $_maxRetryAttempts attempts. Fallback activated.');
          }
        },
      ),
    );

    _bannerAd!.load();
  }

  /// Load Interstitial Ad with timeout and retry logic
  void _loadInterstitialAd() {
    // Skip on web
    if (kIsWeb) {
      return;
    }
    
    // Check if max retry attempts reached
    if (_interstitialAdFailedAttempts >= _maxRetryAttempts) {
      debugPrint('[AD-MOBILE] Interstitial ad max retry attempts ($_maxRetryAttempts) reached. Giving up.');
      return;
    }
    
    InterstitialAd.load(
      adUnitId: _interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialAdLoaded = true;
          _interstitialAdFailedAttempts = 0; // Reset failure count on success
          debugPrint('[AD-MOBILE] Interstitial ad loaded successfully');
          
          // Set full-screen content callback
          _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('[AD-MOBILE] Interstitial ad dismissed');
              ad.dispose();
              _isInterstitialAdLoaded = false;
              _loadInterstitialAd();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('[AD-MOBILE] Interstitial ad failed to show: ${error.message}');
              debugPrint('[AD-MOBILE] Interstitial ad error code: ${error.code}');
              ad.dispose();
              _isInterstitialAdLoaded = false;
              _loadInterstitialAd();
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('[AD-MOBILE] Interstitial ad failed to load: ${error.message}');
          debugPrint('[AD-MOBILE] Interstitial ad error code: ${error.code}');
          _isInterstitialAdLoaded = false;
          _interstitialAdFailedAttempts++;
          debugPrint('[AD-MOBILE] Interstitial ad failed attempts: $_interstitialAdFailedAttempts/$_maxRetryAttempts');
          
          if (_interstitialAdFailedAttempts < _maxRetryAttempts) {
            // Retry loading after 3 seconds (reduced from 8s)
            Future.delayed(const Duration(seconds: 3), () {
              debugPrint('[AD-MOBILE] Retrying interstitial ad load... (Attempt ${_interstitialAdFailedAttempts + 1})');
              _loadInterstitialAd();
            });
          } else {
            debugPrint('[AD-MOBILE] Interstitial ad loading failed after $_maxRetryAttempts attempts. Fallback activated.');
          }
        },
      ),
    );
  }

  /// Track an operation (calculation or conversion)
  /// Returns true if an interstitial ad was shown, false otherwise
  Future<bool> trackOperation(BuildContext context) async {
    // Skip on web
    if (kIsWeb) {
      return false;
    }
    _operationCount++;
    
    if (_operationCount >= _interstitialFrequency) {
      _operationCount = 0;
      return await _showInterstitialAd(context);
    }
    
    return false;
  }

  /// Show Interstitial Ad if loaded
  Future<bool> _showInterstitialAd(BuildContext context) async {
    if (_interstitialAd == null || !_isInterstitialAdLoaded) {
      debugPrint('[AD-MOBILE] Interstitial ad not ready');
      return false;
    }

    try {
      await _interstitialAd!.show();
      _isInterstitialAdLoaded = false;
      debugPrint('[AD-MOBILE] Interstitial ad shown successfully');
      return true;
    } catch (e) {
      debugPrint('[AD-MOBILE] Error showing interstitial ad: $e');
      return false;
    }
  }

  /// Check if banner ad is loaded
  bool get isBannerAdLoaded => _isBannerAdLoaded;

  /// Check if interstitial ad is loaded
  bool get isInterstitialAdLoaded => _isInterstitialAdLoaded;

  /// Show interstitial ad immediately (bypasses operation counter)
  Future<bool> showInterstitialAd(BuildContext context) async {
    // Skip on web
    if (kIsWeb) {
      return false;
    }
    return await _showInterstitialAd(context);
  }

  /// Check if rewarded ad is ready (loaded and not in cooldown)
  bool get isRewardedAdReady => _isRewardedAdLoaded && 
      (_lastRewardedAdTime == null || 
       DateTime.now().difference(_lastRewardedAdTime!) >= _rewardedAdCooldown);

  /// Load Rewarded Ad with timeout and retry logic
  void _loadRewardedAd() {
    // Skip on web
    if (kIsWeb) {
      return;
    }
    
    // Check if max retry attempts reached
    if (_rewardedAdFailedAttempts >= _maxRetryAttempts) {
      debugPrint('[AD-MOBILE] Rewarded ad max retry attempts ($_maxRetryAttempts) reached. Giving up.');
      return;
    }
    
    RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isRewardedAdLoaded = true;
          _isLoadingRewardedAd = false;
          _rewardedAdFailedAttempts = 0; // Reset failure count on success
          debugPrint('[AD-MOBILE] Rewarded ad loaded successfully');
          
          // Set full-screen content callback
          _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('[AD-MOBILE] Rewarded ad dismissed');
              ad.dispose();
              _isRewardedAdLoaded = false;
              _isLoadingRewardedAd = false;
              _lastRewardedAdTime = DateTime.now();
              debugPrint('[AD-MOBILE] Rewarded ad cooldown started until: ${_lastRewardedAdTime!.add(_rewardedAdCooldown)}');
              _loadRewardedAd();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('[AD-MOBILE] Rewarded ad failed to show: ${error.message}');
              debugPrint('[AD-MOBILE] Rewarded ad error code: ${error.code}');
              ad.dispose();
              _isRewardedAdLoaded = false;
              _isLoadingRewardedAd = false;
              _loadRewardedAd();
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('[AD-MOBILE] Rewarded ad failed to load: ${error.message}');
          debugPrint('[AD-MOBILE] Rewarded ad error code: ${error.code}');
          _isRewardedAdLoaded = false;
          _isLoadingRewardedAd = false;
          _rewardedAdFailedAttempts++;
          debugPrint('[AD-MOBILE] Rewarded ad failed attempts: $_rewardedAdFailedAttempts/$_maxRetryAttempts');
          
          if (_rewardedAdFailedAttempts < _maxRetryAttempts) {
            // Retry loading after 3 seconds (reduced from 8s)
            Future.delayed(const Duration(seconds: 3), () {
              debugPrint('[AD-MOBILE] Retrying rewarded ad load... (Attempt ${_rewardedAdFailedAttempts + 1})');
              _loadRewardedAd();
            });
          } else {
            debugPrint('[AD-MOBILE] Rewarded ad loading failed after $_maxRetryAttempts attempts. Fallback activated.');
          }
        },
      ),
    );
  }

  /// Check if rewarded ad is loaded
  bool get isRewardedAdLoaded => _isRewardedAdLoaded;

  /// Check if rewarded ad is currently loading
  bool get isLoadingRewardedAd => _isLoadingRewardedAd;

  /// Get rewarded ad load status for UI feedback
  String getRewardedAdStatus() {
    if (kIsWeb) return 'Not available on web';
    if (_isRewardedAdLoaded && isRewardedAdReady) return 'Ready';
    if (_isLoadingRewardedAd) return 'Loading...';
    if (_rewardedAdFailedAttempts >= _maxRetryAttempts) return 'Failed - Tap to retry';
    return 'Loading... (Attempt ${_rewardedAdFailedAttempts + 1}/$_maxRetryAttempts)';
  }
  
  /// Force reload rewarded ad (for manual retry)
  void reloadRewardedAd() {
    if (kIsWeb) return;
    debugPrint('[AD-MOBILE] Manual retry: Reloading rewarded ad...');
    _rewardedAdFailedAttempts = 0; // Reset counter for fresh attempt
    _isLoadingRewardedAd = true;
    _loadRewardedAd();
  }

  /// Show rewarded ad with double-check logic and 10-second timeout
  /// Returns true if ad was shown successfully, false otherwise
  Future<bool> showRewardedAdWithTimeout(
    BuildContext context, {
    required Function(bool) onRewardEarned,
    required Function(String) onTimeout,
  }) async {
    if (kIsWeb) {
      onRewardEarned(false);
      return false;
    }
    
    // Check cooldown
    if (_lastRewardedAdTime != null && 
        DateTime.now().difference(_lastRewardedAdTime!) < _rewardedAdCooldown) {
      final remaining = _rewardedAdCooldown - DateTime.now().difference(_lastRewardedAdTime!);
      debugPrint('[AD-MOBILE] Rewarded ad in cooldown. Remaining: ${remaining.inSeconds} seconds');
      onRewardEarned(false);
      return false;
    }
    
    // Double-check: Is ad ready?
    if (_rewardedAd != null && _isRewardedAdLoaded && isRewardedAdReady) {
      debugPrint('[AD-MOBILE] Ad ready - showing immediately');
      await _showRewardedAdInternal(onRewardEarned);
      return true;
    }
    
    // Ad not ready - start loading with timeout
    debugPrint('[AD-MOBILE] Ad not ready - starting load with 10s timeout');
    _isLoadingRewardedAd = true;
    
    // Start loading if not already loading
    if (!_isRewardedAdLoaded && !_isLoadingRewardedAd) {
      _loadRewardedAd();
    }
    
    // Set 10-second timeout
    bool timedOut = false;
    
    Future.delayed(const Duration(seconds: 10), () {
      if (_isLoadingRewardedAd && !_isRewardedAdLoaded) {
        timedOut = true;
        _isLoadingRewardedAd = false;
        debugPrint('[AD-MOBILE] Ad load timeout after 10 seconds');
        onTimeout('Cyber Signal Weak. Try again in a moment.');
      }
    });
    
    // Wait for ad to load (polling approach)
    while (_isLoadingRewardedAd && !_isRewardedAdLoaded && !timedOut) {
      await Future.delayed(const Duration(milliseconds: 200));
    }
    
    if (timedOut) {
      return false;
    }
    
    // Check if ad loaded successfully
    if (_rewardedAd != null && _isRewardedAdLoaded && isRewardedAdReady) {
      debugPrint('[AD-MOBILE] Ad loaded during wait period - showing now');
      await _showRewardedAdInternal(onRewardEarned);
      return true;
    } else {
      _isLoadingRewardedAd = false;
      debugPrint('[AD-MOBILE] Ad failed to load or not ready');
      onRewardEarned(false);
      return false;
    }
  }
  
  /// Internal method to show the rewarded ad
  Future<void> _showRewardedAdInternal(
    Function(bool) onRewardEarned
  ) async {
    try {
      await _rewardedAd!.show(
        onUserEarnedReward: (ad, reward) {
          debugPrint('[AD-MOBILE] User earned reward: ${reward.amount} ${reward.type}');
          onRewardEarned(true);
        },
      );
      
      _isRewardedAdLoaded = false;
      _isLoadingRewardedAd = false;
      _lastRewardedAdTime = DateTime.now();
      debugPrint('[AD-MOBILE] Rewarded ad cooldown started until: ${_lastRewardedAdTime!.add(_rewardedAdCooldown)}');
    } catch (e) {
      debugPrint('[AD-MOBILE] Error showing rewarded ad: $e');
      _isRewardedAdLoaded = false;
      _isLoadingRewardedAd = false;
      onRewardEarned(false);
    }
  }

  /// Show rewarded ad and return reward result via callback (backward compatibility)
  /// The callback will be invoked with true if user earned reward, false otherwise
  /// Implements global cooldown to prevent back-to-back rewarded ads
  Future<void> showRewardedAd(BuildContext context, {required Function(bool) onRewardEarned}) async {
    // Skip on web
    if (kIsWeb) {
      onRewardEarned(false);
      return;
    }
    
    // Check cooldown
    if (_lastRewardedAdTime != null && 
        DateTime.now().difference(_lastRewardedAdTime!) < _rewardedAdCooldown) {
      final remaining = _rewardedAdCooldown - DateTime.now().difference(_lastRewardedAdTime!);
      debugPrint('[AD-MOBILE] Rewarded ad in cooldown. Remaining: ${remaining.inSeconds} seconds');
      onRewardEarned(false);
      return;
    }
    
    if (_rewardedAd == null || !_isRewardedAdLoaded) {
      debugPrint('[AD-MOBILE] Rewarded ad not ready');
      onRewardEarned(false);
      return;
    }

    try {
      await _rewardedAd!.show(
        onUserEarnedReward: (ad, reward) {
          debugPrint('[AD-MOBILE] User earned reward: ${reward.amount} ${reward.type}');
          onRewardEarned(true);
        },
      );
      
      _isRewardedAdLoaded = false;
      _isLoadingRewardedAd = false;
      _lastRewardedAdTime = DateTime.now();
      debugPrint('[AD-MOBILE] Rewarded ad cooldown started until: ${_lastRewardedAdTime!.add(_rewardedAdCooldown)}');
    } catch (e) {
      debugPrint('[AD-MOBILE] Error showing rewarded ad: $e');
      onRewardEarned(false);
    }
  }

  /// Get retry status for banner ads
  bool get isBannerAdRetryAvailable => _bannerAdFailedAttempts < _maxRetryAttempts;
  
  /// Get retry status for interstitial ads
  bool get isInterstitialAdRetryAvailable => _interstitialAdFailedAttempts < _maxRetryAttempts;
  
  /// Get retry status for rewarded ads
  bool get isRewardedAdRetryAvailable => _rewardedAdFailedAttempts < _maxRetryAttempts;

  /// Reset retry counters (useful for testing or manual retry)
  void resetRetryCounters() {
    _bannerAdFailedAttempts = 0;
    _interstitialAdFailedAttempts = 0;
    _rewardedAdFailedAttempts = 0;
    debugPrint('[AD-MOBILE] Retry counters reset');
  }

  /// Dispose resources
  void dispose() {
    // Skip on web
    if (kIsWeb) {
      return;
    }
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
  }
}