import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Confines the vertical axis to the round currently in view.
///
/// The canvas is one [Size], so the scroll view's own `maxScrollExtent` is
/// uniform and set by the tallest column. Left alone that lets the viewer drag
/// into blank space below a short round — and, mirrored, into blank space above
/// it, since the final's card sits hundreds of pixels down.
///
/// The fix clamps the *input* rather than the content dimensions. Changing
/// `maxScrollExtent` would leave the position out of range, and Flutter would
/// start a correction activity to settle it back — yanking the canvas
/// vertically while the rail is also writing to that axis. Two drivers, one
/// axis. [applyBoundaryConditions] only resists new input and never moves the
/// existing position, so it cannot fight the rail, and it gives correct edge
/// resistance for free.
class RoundBoundedScrollPhysics extends ScrollPhysics {
  const RoundBoundedScrollPhysics({required this.bounds, super.parent});

  /// Content top and bottom of the round in view, as scroll offsets.
  final ValueListenable<({double min, double max})> bounds;

  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 0.5,
    stiffness: 100,
    ratio: 1.1,
  );

  @override
  RoundBoundedScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      RoundBoundedScrollPhysics(bounds: bounds, parent: buildParent(ancestor));

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    final (:min, :max) = bounds.value;
    if (value < position.pixels && position.pixels <= min) {
      return value - position.pixels;
    }
    if (max <= position.pixels && position.pixels < value) {
      return value - position.pixels;
    }
    if (value < min && min < position.pixels) return value - min;
    if (position.pixels < max && max < value) return value - max;
    return 0;
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final (:min, :max) = bounds.value;
    final tolerance = toleranceFor(position);

    // The bounds move as the rail advances, so the position can find itself
    // outside them without any drag having happened. Settle back in.
    if (position.pixels < min || position.pixels > max) {
      final target = position.pixels < min ? min : max;
      if ((target - position.pixels).abs() < tolerance.distance) return null;
      return ScrollSpringSimulation(
        _spring,
        position.pixels,
        target,
        velocity,
        tolerance: tolerance,
      );
    }

    if (velocity.abs() < tolerance.velocity) return null;
    // A fling is stopped at our own edges rather than the canvas's:
    // `setPixels` runs [applyBoundaryConditions] on every ballistic tick, and
    // the activity goes idle as soon as one of them reports overscroll.
    return ClampingScrollSimulation(
      position: position.pixels,
      velocity: velocity,
      tolerance: tolerance,
    );
  }
}
