# ML Kit instantiates these manifest entries by reflection on startup.
-keep class com.google.mlkit.** implements com.google.firebase.components.ComponentRegistrar {
    public <init>();
}
