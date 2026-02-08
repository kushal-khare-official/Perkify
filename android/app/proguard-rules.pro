# --- MediaPipe LLM Inference (Gemma 2B) ---
# MediaPipe's protobuf-lite classes are referenced at runtime via reflection.
-keep class com.google.protobuf.** { *; }
-dontwarn com.google.protobuf.**

# Keep all MediaPipe generated proto classes
-keep class com.google.mediapipe.** { *; }
-dontwarn com.google.mediapipe.**

# --- ML Kit (Gemini Nano) ---
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# --- General Android / Flutter ---
-keep class io.flutter.** { *; }
-dontwarn io.flutter.**
