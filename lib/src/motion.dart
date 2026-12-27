import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

/// The Material 3 Expressive spring, for use with implicit animations.
abstract final class Motion {
  static const _duration = Duration(milliseconds: 450);

  static final Curve spring = _SpringCurve(
    Springs.expressiveFastSpatial,
    _duration,
  );

  /// How long [spring] takes, or zero if the user turned animations off.
  static Duration duration(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : _duration;
}

class _SpringCurve extends Curve {
  _SpringCurve(SpringDescription spring, this.duration)
    : _simulation = SpringSimulation(spring, 0, 1, 0);

  final Duration duration;
  final SpringSimulation _simulation;

  @override
  double transformInternal(double t) => _simulation.x(
    t * duration.inMicroseconds / Duration.microsecondsPerSecond,
  );
}
