# Flutter & Dart
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# SQLite / Drift Native bindings
-keep class com.simonbinder.sqlite3_flutter_libs.** { *; }
-keep class org.sqlite.** { *; }

# Keep generic signatures & annotations for JSON/reflection safety
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses

# OkHttp / Supabase networking warnings
-dontwarn okhttp3.**
-dontwarn okio.**
-dontwarn javax.annotation.**
