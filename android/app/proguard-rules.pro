# Kineto Release ProGuard / R8 Rules
# Keep WebRTC native JNI bindings (flutter_webrtc)
-keep class org.webrtc.** { *; }
-dontwarn org.webrtc.**
-keep class com.cloudwebrtc.webrtc.** { *; }

# Keep Google ML Kit Pose Detection (google_mlkit_pose_detection)
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }
-dontwarn com.google.mlkit.**

# Keep Google Play Billing (in_app_purchase_android)
-keep class com.android.vending.billing.** { *; }
-keep class com.android.billingclient.** { *; }

# Keep Flutter plugin registration & CameraX
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class androidx.camera.** { *; }
