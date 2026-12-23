# ONNX Runtime (نموذج تصحيح التجويد): الكود الأصلي ينادي هالكلاسات بأسمائها، فلازم تبقى بدون تغيير اسم
-keep class ai.onnxruntime.** { *; }
-keepclasseswithmembernames class * { native <methods>; }
-dontwarn ai.onnxruntime.**

