package com.example.super_calculator_app

import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugins.GeneratedPluginRegistrant

/**
 * MainActivity - Entry point for the Flutter application
 * 
 * This activity extends FlutterFragmentActivity to support AndroidX
 * and proper Flutter embedding v2.
 * 
 * Notification channels are created in Dart (main.dart) before runApp()
 * to ensure they are registered globally in the Android system.
 */
class MainActivity : FlutterFragmentActivity() {
    /**
     * Configure Flutter engine and register plugins
     * This is called when the Flutter engine is attached to the activity
     */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Register all Flutter plugins
        GeneratedPluginRegistrant.registerWith(flutterEngine)
    }
    
    /**
     * Called when the activity is starting
     * We don't need special notification handling here - all notification
     * channel registration happens in Dart (main.dart) before runApp()
     */
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // No additional setup needed - notification channels are managed by FlutterLocalNotificationsPlugin
    }
}