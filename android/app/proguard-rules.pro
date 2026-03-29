# ProGuard rules for Super Calculator App
# Keep Flutter framework, UI components, navigation, and local storage classes

# ========== FLUTTER FRAMEWORK ==========
# Keep Flutter engine and core classes
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.platform.** { *; }
-keep class io.flutter.embedding.engine.** { *; }
-keep class io.flutter.embedding.android.** { *; }

# Keep Flutter plugin registrant
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }

# Keep Flutter views and renderers
-keep class io.flutter.view.FlutterView { *; }
-keep class io.flutter.embedding.android.FlutterView { *; }
-keep class io.flutter.embedding.android.FlutterTextureView { *; }
-keep class io.flutter.embedding.android.FlutterSurfaceView { *; }

# Keep Flutter activity and fragment
-keep class io.flutter.embedding.android.FlutterActivity { *; }
-keep class io.flutter.embedding.android.FlutterFragment { *; }
-keep class io.flutter.embedding.android.FlutterFragmentAndActivityCache { *; }

# ========== UI & NAVIGATION ==========
# Keep all Flutter widgets and render objects
-keep class androidx.compose.** { *; }
-keep class android.widget.** { *; }
-keep class android.view.** { *; }
-keep class android.graphics.** { *; }
-keep class android.app.** { *; }
-keep class android.content.** { *; }

# Keep Material Design components
-keep class com.google.android.material.** { *; }

# Keep navigation components
-keep class androidx.navigation.** { *; }
-keep class android.support.v4.app.** { *; }

# ========== LOCAL STORAGE & DATABASE ==========
# Keep SharedPreferences
-keep class android.content.SharedPreferences { *; }
-keep class android.app.SharedPreferencesImpl { *; }
-keep class android.preference.PreferenceManager { *; }

# Keep SQLite database classes
-keep class android.database.** { *; }
-keep class android.database.sqlite.** { *; }
-keep class net.sqlcipher.** { *; }
-keep class com.squareup.sqlite.** { *; }

# Keep Hive/SharedStorage if used
-keep class io.flutter.plugins.shared_preferences.** { *; }
-keep class com.hivedb.** { *; }
-keep class io.hive.** { *; }

# ========== FLUTTER SECURE STORAGE (AsyncStorage) ==========
# Keep Flutter Secure Storage plugin (encrypted shared preferences)
-keep class io.flutter.plugins.securestorage.** { *; }
-keep class io.flutter.plugins.securestorage.sharedpreferences.** { *; }
-keep class io.flutter.plugins.securestorage.encryptedsharedpreferences.** { *; }
-keep class io.flutter.plugins.securestorage.methods.** { *; }

# Keep Android Keystore classes used by secure storage
-keep class android.security.keystore.** { *; }
-keep class android.security.** { *; }

# ========== LOCAL AUTH (Biometric) ==========
# Keep local_auth plugin classes
-keep class io.flutter.plugins.localauth.** { *; }
-keep class io.flutter.plugins.local_auth.** { *; }
-keep class androidx.biometric.** { *; }
-keep class android.hardware.biometrics.** { *; }

# ========== HTTP & JSON ==========
# Keep HTTP client classes (http package)
-keep class io.flutter.plugins.http.** { *; }
-keep class io.flutter.plugins.httpclient.** { *; }
-keep class dart.http.** { *; }

# Keep OkHttp and related classes
-keep class okhttp3.** { *; }
-keep interface okhttp3.** { *; }
-keep class okio.** { *; }

# Keep all classes used for JSON parsing
-keep class com.google.gson.** { *; }
-keep class com.google.gson.stream.** { *; }
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer

# Keep classes with @SerializedName annotations
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Keep any class that is referenced from JSON
-keep public class * {
    public *;
}

# ========== UI GLOW EFFECTS & ANIMATIONS ==========
# Keep custom neon animation widgets
-keep class com.example.super_calculator_app.widgets.neonpulseanimation.** { *; }
-keep class com.example.super_calculator_app.widgets.neonrotatinganimation.** { *; }
-keep class com.example.super_calculator_app.widgets.** { *; }

# Keep Flutter animation classes
-keep class io.flutter.animation.** { *; }
-keep class io.flutter.rendering.** { *; }

# Keep all classes extending StatefulWidget or StatelessWidget
-keep class * extends io.flutter.widgets.** { *; }
-keep class * extends io.flutter.material.** { *; }

# ========== GOOGLE MOBILE ADS ==========
# Keep AdMob/Google Mobile Ads classes
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.android.gms.common.** { *; }
-keep class com.google.android.gms.internal.** { *; }
-keep class com.google.ads.** { *; }

# Keep AdMob mediation adapters if any
-keep class com.google.ads.mediation.** { *; }

# ========== OTHER FLUTTER PLUGINS ==========
# Keep common Flutter plugins
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.plugins.webviewflutter.** { *; }
-keep class io.flutter.plugins.pathprovider.** { *; }
-keep class io.flutter.plugins.share.** { *; }
-keep class io.flutter.plugins.imagepicker.** { *; }
-keep class io.flutter.plugins.video_player.** { *; }
-keep class io.flutter.plugins.urllauncher.** { *; }
-keep class io.flutter.plugins.connectivity.** { *; }
-keep class io.flutter.plugins.device_info.** { *; }
-keep class io.flutter.plugins.package_info.** { *; }
-keep class io.flutter.plugins.background.** { *; }
-keep class io.flutter.plugins.workmanager.** { *; }

# ========== KOTLIN & JAVA SUPPORT ==========
# Keep Kotlin metadata
-keep class kotlin.Metadata { *; }
-keep class kotlin.jvm.** { *; }
-keep class kotlin.collections.** { *; }
-keep class kotlin.coroutines.** { *; }

# Keep all native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep classes with JNI methods
-keep class * {
    native <methods>;
}

# ========== REFLECTION & ANNOTATIONS ==========
# Keep annotations
-keep @interface android.annotation.** { *; }
-keep @interface androidx.annotation.** { *; }
-keep @interface kotlin.annotation.** { *; }

# Keep classes with @Keep annotation
-keep @androidx.annotation.Keep class * { *; }
-keep @kotlin.annotation.Keep class * { *; }

# ========== GENERAL RULES ==========
# Keep all classes that extend Flutter's Widget class
-keep class * extends io.flutter.embedding.engine.renderer.FlutterRenderer
-keep class * extends io.flutter.embedding.engine.FlutterEngine
-keep class * extends io.flutter.embedding.engine.plugins.FlutterPlugin
-keep class * extends io.flutter.embedding.android.FlutterActivity
-keep class * extends io.flutter.embedding.android.FlutterFragment

# Keep all classes with main method
-keep class * {
    public static void main(java.lang.String[]);
}

# Keep serializable classes
-keep class * implements java.io.Serializable
-keep class * implements java.io.Externalizable
-keepnames class * implements java.io.Serializable

# Keep Parcelable classes
-keep class * implements android.os.Parcelable
-keep class * implements android.os.Parcelable$Creator

# Suppress warnings
-dontwarn io.flutter.**
-dontwarn androidx.**
-dontwarn com.google.android.gms.**
-dontwarn com.google.gson.**
-dontwarn okhttp3.**
-dontwarn kotlin.**
-dontwarn com.squareup.sqlite.**
-dontwarn net.sqlcipher.**