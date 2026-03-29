import 'dart:io';
import 'package:in_app_review/in_app_review.dart';
import 'package:flutter/foundation.dart';

/// Service for handling app store reviews
/// Encapsulates all review-related logic and platform-specific handling
class ReviewService {
  final InAppReview _inAppReview = InAppReview.instance;
  static const String _logPrefix = '[CYBER-LOG]: ReviewService';
  
  /// Check if the device supports in-app reviews
  Future<bool> isAvailable() async {
    try {
      final isAvailable = await _inAppReview.isAvailable();
      debugPrint('$_logPrefix - isAvailable: $isAvailable');
      return isAvailable;
    } catch (e) {
      debugPrint('$_logPrefix - Error checking availability: $e');
      return false;
    }
  }
  
  /// Request an in-app review
  /// This shows the native review dialog on supported platforms
  Future<void> requestReview() async {
    try {
      debugPrint('$_logPrefix - Requesting in-app review...');
      
      if (await _inAppReview.isAvailable()) {
        await _inAppReview.requestReview();
        debugPrint('$_logPrefix - Review request successful');
      } else {
        debugPrint('$_logPrefix - In-app review not available on this device');
        // Fallback: Open store listing
        await _openStoreListing();
      }
    } catch (e) {
      debugPrint('$_logPrefix - Error requesting review: $e');
      // Fallback: Open store listing
      await _openStoreListing();
    }
  }
  
  /// Open the app store listing in a browser or app store app
  /// This is a fallback when in-app review is not available
  Future<void> _openStoreListing() async {
    try {
      debugPrint('$_logPrefix - Opening store listing...');
      
      // For Android: Google Play Store
      // For iOS: App Store
      // Note: In production, replace with actual app store URLs
      const String playStoreUrl = 'https://play.google.com/store/apps/details?id=com.example.super_calculator_app';
      const String appStoreUrl = 'https://apps.apple.com/app/idYOUR_APP_ID';
      
      String url = Platform.isAndroid ? playStoreUrl : appStoreUrl;
      
      // Use url_launcher to open the store page
      // This requires the url_launcher package which is already in dependencies via share_plus
      debugPrint('$_logPrefix - Opening URL: $url');
      // TODO: Implement url_launcher when needed
    } catch (e) {
      debugPrint('$_logPrefix - Error opening store listing: $e');
    }
  }
  
  /// Check if we should show the review prompt based on usage
  /// This is a simple implementation - can be enhanced with more sophisticated logic
  Future<bool> shouldShowReviewPrompt() async {
    try {
      // Example: Show review after 5 app launches or after 10 calculations
      // This should be integrated with SharedPreferences to track usage
      debugPrint('$_logPrefix - Checking if review prompt should be shown');
      
      // For now, return false - implement actual logic based on your requirements
      return false;
    } catch (e) {
      debugPrint('$_logPrefix - Error checking review prompt: $e');
      return false;
    }
  }
}