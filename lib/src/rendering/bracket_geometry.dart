import 'dart:ui';

/// Read-only view of the geometry the bracket resolved during layout.
///
/// Deciding where the vertical axis should rest needs measured card positions,
/// and those only exist once layout has run. The scrolling logic therefore
/// reads them from here on demand — at the start of a gesture — rather than the
/// render object pushing them out through a notifier, which would mean
/// notifying listeners during layout.
abstract class BracketGeometry {
  /// Laid-out card rectangles, in canvas coordinates, indexed by round and then
  /// by position within the round.
  List<List<Rect>> get cardRects;

  /// The bounding rectangle of each round's cards, in canvas coordinates.
  List<Rect> get roundBounds;

  /// Height of the pinned header band.
  double get headerHeight;

  /// Breathing room left above and below a card when revealing it.
  double get revealPadding;
}
