# Preserve line numbers and source filenames for readable Google Play crash reports
-keepattributes SourceFile,LineNumberTable

# Keep Android entry points referenced from AndroidManifest.xml
-keep public class com.cwm.starfieldtv.MainActivity
-keep public class com.cwm.starfieldtv.StarfieldDreamService
