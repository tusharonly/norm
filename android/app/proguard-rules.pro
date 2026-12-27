# Glance creates action callbacks by reflection. Without their constructor,
# tapping a habit on the home screen widget does nothing in release builds.
-keep class * implements androidx.glance.appwidget.action.ActionCallback {
    <init>();
}
