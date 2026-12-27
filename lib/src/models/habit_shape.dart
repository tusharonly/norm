import 'package:material_ui/material_ui.dart';

/// Marks the completed days of a habit. Saved by name, so don't rename these.
enum HabitShape {
  cookie,
  clover,
  flower,
  sunny,
  diamond,
  gem,
  heart,
  circle;

  RoundedPolygon get polygon => switch (this) {
    cookie => MaterialShapes.cookie9Sided,
    clover => MaterialShapes.clover4Leaf,
    flower => MaterialShapes.flower,
    sunny => MaterialShapes.sunny,
    diamond => MaterialShapes.puffyDiamond,
    gem => MaterialShapes.gem,
    heart => MaterialShapes.heart,
    circle => MaterialShapes.circle,
  };
}
