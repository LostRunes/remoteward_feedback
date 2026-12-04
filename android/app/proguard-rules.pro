# media_store_plus serialises results with Gson.
-keep class com.snnafi.media_store_plus.** { *; }
-keepattributes Signature, *Annotation*
-keep class com.google.gson.** { *; }
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
# Play Core classes referenced by the Flutter engine but not shipped.
-dontwarn com.google.android.play.core.**
