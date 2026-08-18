import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../bracket_metrics.dart';

/// Snaps the horizontal axis to whole rounds.
///
/// The round extent is derived from [ScrollMetrics.viewportDimension] rather
/// than plumbed in, so the physics cannot disagree with layout about where a
/// round boundary sits.
class RoundSnapPhysics extends ScrollPhysics {
  const RoundSnapPhysics({
    required this.roundFraction,
    required this.roundGap,
    required this.maxRoundWidth,
    super.parent,
  });

  final double roundFraction;
  final double roundGap;
  final double? maxRoundWidth;

  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 0.5,
    stiffness: 100,
    ratio: 1.1,
  );

  @override
  RoundSnapPhysics applyTo(ScrollPhysics? ancestor) => RoundSnapPhysics(
    roundFraction: roundFraction,
    roundGap: roundGap,
    maxRoundWidth: maxRoundWidth,
    parent: buildParent(ancestor),
  );

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    // Already past an edge: let the parent physics settle back in before
    // anything tries to snap.
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }

    final extent = resolveRoundExtent(
      viewportWidth: position.viewportDimension,
      roundFraction: roundFraction,
      roundGap: roundGap,
      maxRoundWidth: maxRoundWidth,
    );
    if (extent <= 0) return super.createBallisticSimulation(position, velocity);

    final tolerance = toleranceFor(position);
    final current = position.pixels / extent;
    // A slow release settles on the nearest round; a flick carries to the next
    // one in the direction of travel, however short the throw.
    final index = velocity.abs() < tolerance.velocity
        ? current.roundToDouble()
        : (velocity > 0 ? current.ceilToDouble() : current.floorToDouble());
    final target = clampDouble(
      index * extent,
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      _spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}
