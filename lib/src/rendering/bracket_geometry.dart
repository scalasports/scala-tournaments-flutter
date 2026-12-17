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

  /// Each round's fully-gathered card rectangles, in canvas coordinates.
  ///
  /// This is where the cards sit when the round fills the viewport, so the
  /// rail stops and the vertical bounds must be computed from these rather
  /// than [cardRects] — otherwise they would aim at positions the cards have
  /// already gathered away from. Identical to [cardRects] when the bracket
  /// was built with compaction off, which is what lets the controller stay
  /// oblivious to the switch.
  List<List<Rect>> get compactCardRects;

  /// The bounding rectangle of each round's gathered form.
  List<Rect> get compactRoundBounds;

  /// Where every card is currently drawn, for a horizontal position of
  /// [roundProgress] rounds: gathered rounds at their compact form, the rounds
  /// after them re-anchored on the moved feeder midpoints.
  ///
  /// Served from the render object's own paint-time cache, so the focus
  /// logic, hit-testing and painting can never disagree about where a card
  /// is.
  List<List<Rect>> effectiveCardRects(double roundProgress);

  /// Height of the pinned header band.
  double get headerHeight;

  /// Breathing room left above and below a card when revealing it.
  double get revealPadding;
}
