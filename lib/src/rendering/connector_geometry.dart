import 'dart:math' as math;
import 'dart:ui';

/// One straight run of a connector, in canvas coordinates.
typedef ConnectorSegment = ({Offset from, Offset to});

/// Elbow connectors joining every pair of [feeders] to the target it feeds.
///
/// Routing is orthogonal and lives entirely inside the gutter between the two
/// columns, so a connector can never overlap a card and paint order against the
/// cards stops mattering. Each connector is two horizontal arms out of the
/// feeders, a vertical spine, and an output stub into the target.
///
/// The stub lands on the target's left edge at the target's *measured* centre.
/// That is not always the feeders' midpoint: with content-driven card heights a
/// target may have been pushed down to avoid overlapping the card above it, and
/// assuming the midpoint would leave the line hanging off the card.
List<ConnectorSegment> buildConnectorSegments({
  required List<Rect> feeders,
  required List<Rect> targets,
  required double gutterLeft,
  required double gutterRight,
  required double spineFraction,
}) {
  final segments = <ConnectorSegment>[];
  final spineX = gutterLeft + (gutterRight - gutterLeft) * spineFraction;

  for (var i = 0; i < targets.length; i++) {
    final topY = feeders[i * 2].center.dy;
    final botY = feeders[i * 2 + 1].center.dy;
    final targetY = targets[i].center.dy;

    segments
      ..add((from: Offset(gutterLeft, topY), to: Offset(spineX, topY)))
      ..add((from: Offset(gutterLeft, botY), to: Offset(spineX, botY)))
      // The spine has to span the target too, not just the two feeders, or a
      // pushed-down target is left disconnected from its own stub.
      ..add((
        from: Offset(spineX, math.min(math.min(topY, botY), targetY)),
        to: Offset(spineX, math.max(math.max(topY, botY), targetY)),
      ))
      ..add((
        from: Offset(spineX, targetY),
        to: Offset(gutterRight, targetY),
      ));
  }

  return segments;
}
