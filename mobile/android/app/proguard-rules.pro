# Flutter
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Hive
-keep class com.hivedb.** { *; }

# Keep native methods
-keepclassmembers class * {
    native <methods>;
}

# Play Core (referenced by Flutter engine, not used in this app)
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }
