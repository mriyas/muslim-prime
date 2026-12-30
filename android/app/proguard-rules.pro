# ONNX Runtime JNI resolves classes and constructors by name at inference time.
-keep class ai.onnxruntime.** { *; }

# ML Kit loads registrars from manifest metadata and the bundled OCR pipeline
# resolves Java callbacks via JNI. Preserve constructors and runtime names.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_**.** { *; }
-keep class com.google.android.gms.vision.** { *; }
-keep class com.google.android.gms.dynamite.descriptors.** { *; }

# Room creates WorkManager's generated database through its no-arg constructor.
-keep class androidx.work.impl.WorkDatabase { *; }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
