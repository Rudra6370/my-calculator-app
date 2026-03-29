import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeService {
  static final ThemeService _instance = ThemeService._internal();
  factory ThemeService() => _instance;
  ThemeService._internal();
  
  static const String _accentColorIndexKey = 'accent_color_index';
  
  // Default accent colors
  static const List<Color> accentColors = [
    Color(0xFF00f3ff), // Cyan
    Color(0xFFbc13fe), // Purple
    Color(0xFF00ff88), // Green
    Color(0xFFff00ff), // Pink
  ];
  
  // ValueNotifier to notify listeners when accent color changes
  final ValueNotifier<Color> accentColorNotifier = ValueNotifier<Color>(accentColors[0]);
  
  /// Initialize the theme service and load saved accent color
  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedIndex = prefs.getInt(_accentColorIndexKey) ?? 0;
      accentColorNotifier.value = accentColors[savedIndex];
    } catch (e) {
      debugPrint('Error initializing ThemeService: $e');
    }
  }
  
  /// Get the current accent color
  Color getAccentColor() {
    return accentColorNotifier.value;
  }
  
  /// Set the accent color by index and save to preferences
  Future<void> setAccentColorIndex(int index) async {
    if (index < 0 || index >= accentColors.length) {
      debugPrint('Invalid accent color index: $index');
      return;
    }
    
    try {
      accentColorNotifier.value = accentColors[index];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_accentColorIndexKey, index);
    } catch (e) {
      debugPrint('Error setting accent color: $e');
    }
  }
  
  /// Get the current accent color index
  int getCurrentAccentColorIndex() {
    final currentColor = accentColorNotifier.value;
    return accentColors.indexOf(currentColor);
  }
}