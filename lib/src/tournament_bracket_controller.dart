import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'bracket_metrics.dart';
import 'rendering/bracket_geometry.dart';

/// Drives a `TournamentBracket`'s two axes.
///
/// Holds both [ScrollController]s rather than extending [ScrollController],
/// because both axes are live at once: the horizontal one is driven by the
/// finger and the vertical one follows it.
///
/// It also owns the geometry constants the scrolling needs — following
/// [PageController]'s precedent, which owns `viewportFraction` and lets
/// `PageView` read it back off the controller. Keeping them here means layout,
/// the snap physics and the rail all read one definition of "a round" instead
/// of three that can drift apart.
class TournamentBracketController extends ChangeNotifier {
  TournamentBracketController({
    this.roundFraction = 0.695,
    this.roundGap = 49,
    this.maxRoundWidth = 360,
    this.initialRound = 0,
  }) {
    _horizontalScrollController = _RoundScrollController(this);
    _horizontalScrollController.addListener(_onHorizontalChanged);
    _verticalScrollController.addListener(_onVerticalChanged);
  }

  /// Fraction of the viewport a single round column occupies, so the next round
  /// peeks in at the edge.
  final double roundFraction;

  /// Gutter between two round columns. Connectors are drawn entirely inside it.
  final double roundGap;

  /// Upper bound on a column's width, for viewports wide enough that
  /// [roundFraction] would produce an unreadably wide card. Null removes it.
  final double? maxRoundWidth;

  /// Round shown when the bracket first lays out.
  final int initialRound;

  late final _RoundScrollController _horizontalScrollController;
  final ScrollController _verticalScrollController = ScrollController();

  ScrollController get horizontalScrollController =>
      _horizontalScrollController;

  ScrollController get verticalScrollController => _verticalScrollController;

  /// The round currently filling the viewport.
  ///
  /// Fires only when the rounded value changes, not on every scroll frame, so a
  /// chip row listening to it rebuilds once per crossing rather than ~60 times
  /// a second during a drag.
  final ValueNotifier<int> round = ValueNotifier<int>(0);

  /// The vertical scroll offset, for pinning the headers.
  final ValueNotifier<double> verticalOffset = ValueNotifier<double>(0);

  /// The horizontal position measured in rounds, continuous where [round] is
  /// rounded.
  ///
  /// How far each round has gathered toward its compact form is a pure
  /// function of this value, so the canvas repaints off it directly — the same
  /// contract [verticalOffset] has with the pinned headers.
  final ValueNotifier<double> roundProgress = ValueNotifier<double>(0);

  /// Vertical limits of the round in view, fed to the vertical physics.
  final ValueNotifier<({double min, double max})> bounds =
      ValueNotifier<({double min, double max})>((min: 0, max: 0));

  BracketGeometry? _geometry;

  /// Vertical resting offsets, one per round, frozen for the duration of a
  /// gesture. Empty until the first gesture starts.
  List<double> _railStops = const <double>[];

  /// Called by `TournamentBracket` once the render object exists, and again
  /// with null when it goes away.
  // ignore: use_setters_to_change_properties — passed as a tear-off callback.
  void attachGeometry(BracketGeometry? geometry) => _geometry = geometry;

  /// Recomputes the vertical bounds and the leading round from where the axes
  /// currently sit. Called after layout, when nothing has scrolled but the
  /// geometry the bounds depend on has only just come into existence.
  void refresh() => _onHorizontalChanged();

  bool get _isReady =>
      _geometry != null &&
      _geometry!.cardRects.isNotEmpty &&
      _horizontalScrollController.hasClients &&
      _verticalScrollController.hasClients &&
      _verticalScrollController.position.haveDimensions;

  /// Width of one round column, given the current viewport.
  double roundWidthFor(double viewportWidth) => resolveRoundWidth(
    viewportWidth: viewportWidth,
    roundFraction: roundFraction,
    maxRoundWidth: maxRoundWidth,
  );

  /// How far the horizontal axis travels for one round.
  double get roundExtent {
    if (!_horizontalScrollController.hasClients) return 1;
    final viewport = _horizontalScrollController.position.viewportDimension;
    final extent = resolveRoundExtent(
      viewportWidth: viewport,
      roundFraction: roundFraction,
      roundGap: roundGap,
      maxRoundWidth: maxRoundWidth,
    );
    return extent <= 0 ? 1 : extent;
  }

  int get _roundCount => _geometry?.cardRects.length ?? 0;

  /// The round filling the viewport right now, straight off the offset.
  int get leadingRound {
    if (!_horizontalScrollController.hasClients || _roundCount == 0) return 0;
    final index = (_horizontalScrollController.offset / roundExtent).round();
    return index.clamp(0, _roundCount - 1);
  }

  /// Re-anchors the rail on the match currently in view.
  ///
  /// Within one gesture the vertical offset is a pure function of the
  /// horizontal one, `y = f(x)`. Rebuilding `f` at the start of every gesture —
  /// and freezing it for the duration — is what makes a drag and a chip tap
  /// behave identically: there is one rule, so they cannot drift apart, and a
  /// drag that reverses direction retraces its own path exactly.
  void beginGesture() {
    if (!_isReady) return;
    final fromRound = leadingRound;
    _railStops = _buildRailStops(
      fromRound: fromRound,
      fromIndex: _focusedIndexIn(fromRound),
    );
  }

  /// Animates the viewport to show [target] as the leading round.
  ///
  /// Only the horizontal axis is animated. The vertical one falls out of the
  /// rail listener, which is also what a drag goes through — so there is no
  /// second animation to cancel if the viewer interrupts this one.
  Future<void> animateToRound(int target, {Curve curve = Curves.easeOutCubic}) {
    if (!_horizontalScrollController.hasClients) return Future<void>.value();
    beginGesture();

    final position = _horizontalScrollController.position;
    final destination = clampDouble(
      target * roundExtent,
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    final rounds = ((destination - position.pixels) / roundExtent).abs();

    // Sub-linear in distance: a fixed duration feels sluggish for one round and
    // violent across four.
    final milliseconds = (220 + 110 * math.sqrt(rounds)).round().clamp(
      220,
      620,
    );

    return _horizontalScrollController.animateTo(
      destination,
      duration: Duration(milliseconds: milliseconds),
      curve: curve,
    );
  }

  void _onVerticalChanged() {
    verticalOffset.value = _verticalScrollController.offset;
  }

  void _onHorizontalChanged() {
    // Published before the readiness gate: painting needs the progress as soon
    // as the horizontal axis exists, which is a frame or two before the
    // vertical one has dimensions.
    if (_horizontalScrollController.hasClients) {
      roundProgress.value = _horizontalScrollController.offset / roundExtent;
    }
    if (!_isReady) return;

    final x = _horizontalScrollController.offset;
    bounds.value = _boundsFor(x);

    final target = clampDouble(
      _railOffsetFor(x),
      bounds.value.min,
      bounds.value.max,
    );
    if ((target - _verticalScrollController.offset).abs() >
        precisionErrorTolerance) {
      _verticalScrollController.jumpTo(target);
    }

    final leading = leadingRound;
    if (round.value != leading) round.value = leading;
  }

  /// The match a gesture should follow: the card in [roundIndex] nearest the
  /// top of the viewport, below the pinned header. At rest that is the
  /// top-left card.
  ///
  /// Measured against the *effective* rects — where the cards are drawn right
  /// now, part-way gathered — not the laid-out ones. Otherwise focus would
  /// flip to a different match the moment a round compacted under it.
  int _focusedIndexIn(int roundIndex) {
    final geometry = _geometry!;
    final rects = geometry.effectiveCardRects(
      _horizontalScrollController.offset / roundExtent,
    )[roundIndex];
    final line = _verticalScrollController.offset + geometry.headerHeight;

    var best = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < rects.length; i++) {
      final distance = (rects[i].top - line).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        best = i;
      }
    }
    return best;
  }

  /// One vertical resting offset per round, walking the focus chain in both
  /// directions from the focused match.
  ///
  /// The stop of [fromRound] itself is the current offset: the viewer put that
  /// round where it is, and revealing its focused match would make it jump at
  /// the first pixel of a swipe.
  ///
  /// Forward, match `i` leads into match `i ~/ 2`. Backward, it is fed by
  /// matches `i * 2` and `i * 2 + 1`, so the stop reveals both where they fit.
  ///
  /// Built from the *compact* rects: a round is fully gathered by the time the
  /// rail rests on its stop, so aiming at the laid-out positions would reveal
  /// the space a card had already vacated. This also shrinks the backward
  /// feeder union — two gathered feeders sit a pair gap apart, not half a
  /// round — which is what lets a step back show both of them at once.
  List<double> _buildRailStops({
    required int fromRound,
    required int fromIndex,
  }) {
    final rects = _geometry!.compactCardRects;
    final offset = _verticalScrollController.offset;
    final stops = List<double>.filled(rects.length, offset);

    var index = fromIndex;
    var previous = offset;
    for (var r = fromRound + 1; r < rects.length; r++) {
      index = index ~/ 2;
      previous = _revealOffsetFor(previous, rects[r][index]);
      stops[r] = previous;
    }

    index = fromIndex;
    previous = offset;
    for (var r = fromRound - 1; r >= 0; r--) {
      final feeders = rects[r][index * 2].expandToInclude(
        rects[r][index * 2 + 1],
      );
      previous = _revealOffsetFor(previous, feeders);
      stops[r] = previous;
      index *= 2;
    }

    return stops;
  }

  /// The nearest offset to [current] that reveals [rect].
  ///
  /// If the rect is already on screen this returns [current] unchanged — the
  /// "only scroll if necessary" rule, and the reason most single-round moves
  /// involve no vertical motion at all.
  double _revealOffsetFor(double current, Rect rect) {
    final geometry = _geometry!;
    final position = _verticalScrollController.position;
    final viewport = position.viewportDimension;

    // Extended upward only: the pinned header obstructs just the top edge.
    final leading = rect.top - geometry.headerHeight - geometry.revealPadding;
    final trailing = rect.bottom + geometry.revealPadding - viewport;

    // Taller than the viewport — there is no offset showing all of it, so show
    // the top.
    if (trailing >= leading) {
      return clampDouble(leading, 0, position.maxScrollExtent);
    }
    return clampDouble(
      clampDouble(current, trailing, leading),
      0,
      position.maxScrollExtent,
    );
  }

  double _railOffsetFor(double x) {
    if (_railStops.isEmpty) return _verticalScrollController.offset;
    final progress = x / roundExtent;
    final r = progress.floor().clamp(0, _railStops.length - 1);
    final next = math.min(r + 1, _railStops.length - 1);
    final t = clampDouble(progress - r, 0, 1);
    return lerpDouble(_railStops[r], _railStops[next], t)!;
  }

  /// Vertical limits for the round in view.
  ///
  /// Interpolated exactly the way the rail interpolates its stops. Stepping
  /// them at the round midpoint would make the floor jump under the viewer
  /// mid-swipe.
  ///
  /// The limits are the *gathered* round's, matching the rail: both aim at the
  /// form the round has once it fills the viewport. Bounds that tracked the
  /// partially-gathered in-between forms instead would disagree with the stops
  /// mid-drag and fight them for the axis.
  ({double min, double max}) _boundsFor(double x) {
    final geometry = _geometry!;
    final roundBounds = geometry.compactRoundBounds;
    final position = _verticalScrollController.position;

    final progress = x / roundExtent;
    final r = progress.floor().clamp(0, roundBounds.length - 1);
    final next = math.min(r + 1, roundBounds.length - 1);
    final t = clampDouble(progress - r, 0, 1);
    final top = lerpDouble(roundBounds[r].top, roundBounds[next].top, t)!;
    final bottom = lerpDouble(
      roundBounds[r].bottom,
      roundBounds[next].bottom,
      t,
    )!;

    final viewMax = position.maxScrollExtent;
    final atTop = clampDouble(
      top - geometry.headerHeight - geometry.revealPadding,
      0,
      viewMax,
    );
    final atBottom = clampDouble(
      bottom + geometry.revealPadding - position.viewportDimension,
      0,
      viewMax,
    );

    // A round shorter than the viewport has no scrollable range at all, and the
    // naive range comes out inverted — which breaks applyBoundaryConditions and
    // makes `clamp` throw, since it asserts min <= max. Lock the axis at the
    // offset that centres the round; the midpoint of the two offsets *is* that
    // offset once the header is accounted for. With compaction on, this is the
    // branch that centres every round short enough to gather into view — the
    // rail's lerped target gets squeezed into the locked offset as the bounds
    // narrow, so arrival at the stop and arrival at centre coincide.
    if (atBottom <= atTop) {
      final locked = clampDouble((atTop + atBottom) / 2, 0, viewMax);
      return (min: locked, max: locked);
    }
    return (min: atTop, max: atBottom);
  }

  @override
  void dispose() {
    _horizontalScrollController
      ..removeListener(_onHorizontalChanged)
      ..dispose();
    _verticalScrollController
      ..removeListener(_onVerticalChanged)
      ..dispose();
    round.dispose();
    verticalOffset.dispose();
    roundProgress.dispose();
    bounds.dispose();
    super.dispose();
  }
}

/// Resolves [TournamentBracketController.initialRound] once the viewport
/// dimension is known, and holds the round across a resize.
///
/// `PageController`/`_PagePosition` do exactly this and are the reference.
class _RoundScrollController extends ScrollController {
  _RoundScrollController(this.bracket);

  final TournamentBracketController bracket;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _RoundScrollPosition(
    physics: physics,
    context: context,
    bracket: bracket,
    oldPosition: oldPosition,
  );
}

class _RoundScrollPosition extends ScrollPositionWithSingleContext {
  _RoundScrollPosition({
    required super.physics,
    required super.context,
    required this.bracket,
    super.oldPosition,
  }) : super(initialPixels: null);

  final TournamentBracketController bracket;

  double _extentFor(double viewportDimension) {
    final extent = resolveRoundExtent(
      viewportWidth: viewportDimension,
      roundFraction: bracket.roundFraction,
      roundGap: bracket.roundGap,
      maxRoundWidth: bracket.maxRoundWidth,
    );
    return extent <= 0 ? 1 : extent;
  }

  @override
  bool applyViewportDimension(double viewportDimension) {
    final oldDimension = hasViewportDimension ? this.viewportDimension : null;
    if (viewportDimension == oldDimension) return true;

    final result = super.applyViewportDimension(viewportDimension);
    final oldPixels = hasPixels ? pixels : null;
    final round =
        (oldPixels == null || oldDimension == null || oldDimension == 0)
        ? bracket.initialRound.toDouble()
        : oldPixels / _extentFor(oldDimension);
    final newPixels = round * _extentFor(viewportDimension);

    if (newPixels != oldPixels) {
      correctPixels(newPixels);
      return false;
    }
    return result;
  }
}
