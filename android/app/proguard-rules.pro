# ONNX Runtime (نموذج تصحيح التجويد): الكود الأصلي ينادي هالكلاسات بأسمائها، فلازم تبقى بدون تغيير اسم
-keep class ai.onnxruntime.** { *; }
-keepclasseswithmembernames class * { native <methods>; }
-dontwarn ai.onnxruntime.**

# صفحات المصحف المطبوع (Play Asset Delivery): نخلي كلاسات مكتبة Google Play كاملة
# حتى تقليص الكود (R8) ما يشيل شي تحتاجه وقت التشغيل.
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**
