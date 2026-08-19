import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../bracket_compaction.dart';
import 'bracket_geometry.dart';
import 'bracket_parent_data.dart';
import 'connector_geometry.dart';

/// Lays out and paints a single-elimination bracket.
///
/// Layout and paint live in the same object on purpose. A match's vertical
/// position is the midpoint of its two feeders' *measured* centres, so round
/// `n + 1` cannot be placed until round `n` has been laid out — a dependency
/// chain running left to right. The connectors then have to be drawn from those
/// same offsets, and any arrangement that put the painter in a sibling widget
/// would have to smuggle the geometry across through a mutable side channel.
///
/// Children arrive flattened in round-major order, optionally followed by one
/// header per round; [roundSizes] says where each round starts.
class RenderBracket extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, BracketParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, BracketParentData>
    implements BracketGeometry {
  RenderBracket({
    required List<int> roundSizes,
    required double roundWidth,
    required double roundGap,
    required double cardGap,
    required double pairGap,
    required double groupGap,
    required double headerHeight,
    required double revealPadding,
    required EdgeInsets padding,
    required Color connectorColor,
    required double connectorStrokeWidth,
    required double connectorSpineFraction,
    required Color? headerBackgroundColor,
    required ValueListenable<double> verticalOffset,
    required ValueListenable<double> roundProgress,
    required bool compactRounds,
    required bool hasHeaders,
  }) : _roundSizes = roundSizes,
       _roundWidth = roundWidth,
       _roundGap = roundGap,
       _cardGap = cardGap,
       _pairGap = pairGap,
       _groupGap = groupGap,
       _headerHeight = headerHeight,
       _revealPadding = revealPadding,
       _padding = padding,
       _connectorColor = connectorColor,
       _connectorStrokeWidth = connectorStrokeWidth,
       _connectorSpineFraction = connectorSpineFraction,
       _headerBackgroundColor = headerBackgroundColor,
       _verticalOffset = verticalOffset,
       _roundProgress = roundProgress,
       _compactRounds = compactRounds,
       _hasHeaders = hasHeaders;

  List<int> _roundSizes;
  List<int> get roundSizes => _roundSizes;
  set roundSizes(List<int> value) {
    if (listEquals(_roundSizes, value)) return;
    _roundSizes = value;
    markNeedsLayout();
  }

  double _roundWidth;
  double get roundWidth => _roundWidth;
  set roundWidth(double value) {
    if (_roundWidth == value) return;
    _roundWidth = value;
    markNeedsLayout();
  }

  double _roundGap;
  double get roundGap => _roundGap;
  set roundGap(double value) {
    if (_roundGap == value) return;
    _roundGap = value;
    markNeedsLayout();
  }

  double _cardGap;
  double get cardGap => _cardGap;
  set cardGap(double value) {
    if (_cardGap == value) return;
    _cardGap = value;
    markNeedsLayout();
  }

  double _pairGap;
  double get pairGap => _pairGap;
  set pairGap(double value) {
    if (_pairGap == value) return;
    _pairGap = value;
    markNeedsLayout();
  }

  double _groupGap;
  double get groupGap => _groupGap;
  set groupGap(double value) {
    if (_groupGap == value) return;
    _groupGap = value;
    markNeedsLayout();
  }

  double _headerHeight;
  @override
  double get headerHeight => _headerHeight;
  set headerHeight(double value) {
    if (_headerHeight == value) return;
    _headerHeight = value;
    markNeedsLayout();
  }

  double _revealPadding;
  @override
  double get revealPadding => _revealPadding;
  set revealPadding(double value) {
    if (_revealPadding == value) return;
    _revealPadding = value;
    markNeedsLayout();
  }

  EdgeInsets _padding;
  EdgeInsets get padding => _padding;
  set padding(EdgeInsets value) {
    if (_padding == value) return;
    _padding = value;
    markNeedsLayout();
  }

  Color _connectorColor;
  Color get connectorColor => _connectorColor;
  set connectorColor(Color value) {
    if (_connectorColor == value) return;
    _connectorColor = value;
    markNeedsPaint();
  }

  double _connectorStrokeWidth;
  double get connectorStrokeWidth => _connectorStrokeWidth;
  set connectorStrokeWidth(double value) {
    if (_connectorStrokeWidth == value) return;
    _connectorStrokeWidth = value;
    markNeedsPaint();
  }

  double _connectorSpineFraction;
  double get connectorSpineFraction => _connectorSpineFraction;
  set connectorSpineFraction(double value) {
    if (_connectorSpineFraction == value) return;
    _connectorSpineFraction = value;
    markNeedsPaint();
  }

  Color? _headerBackgroundColor;
  Color? get headerBackgroundColor => _headerBackgroundColor;
  set headerBackgroundColor(Color? value) {
    if (_headerBackgroundColor == value) return;
    _headerBackgroundColor = value;
    markNeedsPaint();
  }

  bool _hasHeaders;
  bool get hasHeaders => _hasHeaders;
  set hasHeaders(bool value) {
    if (_hasHeaders == value) return;
    _hasHeaders = value;
    markNeedsLayout();
  }

  /// The vertical scroll offset the headers are pinned to.
  ///
  /// Pinning moves no card, so a change here repaints and never relayouts.
  ValueListenable<double> _verticalOffset;
  ValueListenable<double> get verticalOffset => _verticalOffset;
  set verticalOffset(ValueListenable<double> value) {
    if (identical(_verticalOffset, value)) return;
    if (attached) _verticalOffset.removeListener(markNeedsPaint);
    _verticalOffset = value;
    if (attached) _verticalOffset.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  /// The horizontal position measured in rounds, driving how far each round
  /// has gathered.
  ///
  /// Compaction moves no card during layout — cards are laid out once and
  /// painted somewhere else, the same trick the pinned headers use — so a
  /// change here repaints and never relayouts. That is the whole point: the
  /// canvas size and both scroll extents stay stable at 60fps.
  ValueListenable<double> _roundProgress;
  ValueListenable<double> get roundProgress => _roundProgress;
  set roundProgress(ValueListenable<double> value) {
    if (identical(_roundProgress, value)) return;
    if (attached) _roundProgress.removeListener(_onRoundProgressChanged);
    _roundProgress = value;
    if (attached) _roundProgress.addListener(_onRoundProgressChanged);
    markNeedsPaint();
  }

  /// Whether rounds gather into the first round's spacing as they come into
  /// view.
  ///
  /// Off, the compact rects degenerate to the laid-out ones, so everything
  /// downstream — painting, hit-testing, the controller's stops and bounds —
  /// reduces to the ungathered behaviour without a single branch of its own.
  bool _compactRounds;
  bool get compactRounds => _compactRounds;
  set compactRounds(bool value) {
    if (_compactRounds == value) return;
    _compactRounds = value;
    // Relayout, not just repaint: the compact rects are derived alongside
    // layout so gesture-time readers never catch them half-updated.
    markNeedsLayout();
  }

  /// Progress repaints only while compaction is on. Off, cards never move, and
  /// repainting the canvas on every horizontal frame would be pure waste.
  void _onRoundProgressChanged() {
    if (_compactRounds) markNeedsPaint();
  }

  List<List<Rect>> _cardRects = const <List<Rect>>[];
  @override
  List<List<Rect>> get cardRects => _cardRects;

  List<Rect> _roundBounds = const <Rect>[];
  @override
  List<Rect> get roundBounds => _roundBounds;

  List<List<Rect>> _compactCardRects = const <List<Rect>>[];
  @override
  List<List<Rect>> get compactCardRects => _compactCardRects;

  List<Rect> _compactRoundBounds = const <Rect>[];
  @override
  List<Rect> get compactRoundBounds => _compactRoundBounds;

  /// Effective rects are a chain — every round follows the one before it — so
  /// they are computed whole and memoised per progress value, invalidated by
  /// layout. One cache is what guarantees paint, hit-testing and the
  /// controller's focus logic read the very same rects within a frame.
  List<List<Rect>>? _effectiveCache;
  double _effectiveCacheProgress = double.nan;

  @override
  List<List<Rect>> effectiveCardRects(double roundProgress) {
    if (!_compactRounds) return _cardRects;
    if (_effectiveCache != null && _effectiveCacheProgress == roundProgress) {
      return _effectiveCache!;
    }
    _effectiveCacheProgress = roundProgress;
    return _effectiveCache = effectiveBracketRects(
      rects: _cardRects,
      compact: _compactCardRects,
      roundProgress: roundProgress,
      cardGap: _cardGap,
      flowTop: _padding.top + _headerHeight,
    );
  }

  int get _cardCount => _roundSizes.fold<int>(0, (sum, size) => sum + size);

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! BracketParentData) {
      child.parentData = BracketParentData();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _verticalOffset.addListener(markNeedsPaint);
    _roundProgress.addListener(_onRoundProgressChanged);
  }

  @override
  void detach() {
    _verticalOffset.removeListener(markNeedsPaint);
    _roundProgress.removeListener(_onRoundProgressChanged);
    super.detach();
  }

  @override
  void performLayout() {
    final children = getChildrenAsList();
    final cardCount = _cardCount;
    final placed = <List<Rect>>[];

    var x = _padding.left;
    var canvasBottom = 0.0;
    var cursor = 0;

    final cardConstraints = BoxConstraints.tightFor(width: _roundWidth);

    for (var r = 0; r < _roundSizes.length; r++) {
      final rects = <Rect>[];
      // Cards start clear of the pinned header rather than sliding under it at
      // rest; the header only covers what scrolls beneath it.
      var flowTop = _padding.top + _headerHeight;

      for (var i = 0; i < _roundSizes[r]; i++) {
        final child = children[cursor++]
          ..layout(cardConstraints, parentUsesSize: true);

        final double top;
        if (r == 0) {
          // Tight gap within a feeding pair, wider gap between pairs — this is
          // what makes the bracket read as pairs rather than a flat list.
          if (i > 0) flowTop += i.isEven ? _groupGap : _pairGap;
          top = flowTop;
        } else {
          final previous = placed.last;
          final anchor =
              (previous[i * 2].center.dy + previous[i * 2 + 1].center.dy) / 2;
          if (i > 0) flowTop += _cardGap;
          // Anchor on the feeder midpoint, but never overlap the card above.
          top = math.max(flowTop, anchor - child.size.height / 2);
        }

        (child.parentData! as BracketParentData)
          ..offset = Offset(x, top)
          ..round = r
          ..index = i
          ..isHeader = false;
        rects.add(Offset(x, top) & child.size);
        flowTop = top + child.size.height;
      }

      placed.add(rects);
      canvasBottom = math.max(canvasBottom, flowTop);
      x += _roundWidth + _roundGap;
    }

    _cardRects = List<List<Rect>>.unmodifiable(
      placed.map(List<Rect>.unmodifiable),
    );
    _roundBounds = List<Rect>.unmodifiable(placed.map<Rect>(_boundsOf));

    // Off, the compact geometry *is* the laid-out geometry — one degenerate
    // assignment here spares every reader downstream a mode check.
    if (_compactRounds) {
      _compactCardRects = List<List<Rect>>.unmodifiable(
        placed.map(
          (rects) => List<Rect>.unmodifiable(
            compactRoundRects(
              rects: rects,
              pairGap: _pairGap,
              groupGap: _groupGap,
            ),
          ),
        ),
      );
      _compactRoundBounds = List<Rect>.unmodifiable(
        _compactCardRects.map<Rect>(_boundsOf),
      );
    } else {
      _compactCardRects = _cardRects;
      _compactRoundBounds = _roundBounds;
    }
    _effectiveCache = null;

    if (_hasHeaders) {
      final headerConstraints = BoxConstraints.tightFor(
        width: _roundWidth,
        height: _headerHeight,
      );
      for (var r = 0; r < _roundSizes.length; r++) {
        final header = children[cardCount + r]..layout(headerConstraints);
        (header.parentData! as BracketParentData)
          ..offset = Offset(_roundBounds[r].left, _padding.top)
          ..round = r
          ..isHeader = true;
      }
    }

    size = constraints.constrain(
      Size(x - _roundGap + _padding.right, canvasBottom + _padding.bottom),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final children = getChildrenAsList();
    var x = _padding.left;
    var canvasBottom = 0.0;
    var cursor = 0;
    final cardConstraints = BoxConstraints.tightFor(width: _roundWidth);
    var previousCentres = const <double>[];

    for (var r = 0; r < _roundSizes.length; r++) {
      final centres = <double>[];
      var flowTop = _padding.top + _headerHeight;

      for (var i = 0; i < _roundSizes[r]; i++) {
        final height = children[cursor++].getDryLayout(cardConstraints).height;

        final double top;
        if (r == 0) {
          if (i > 0) flowTop += i.isEven ? _groupGap : _pairGap;
          top = flowTop;
        } else {
          final anchor =
              (previousCentres[i * 2] + previousCentres[i * 2 + 1]) / 2;
          if (i > 0) flowTop += _cardGap;
          top = math.max(flowTop, anchor - height / 2);
        }

        centres.add(top + height / 2);
        flowTop = top + height;
      }

      previousCentres = centres;
      canvasBottom = math.max(canvasBottom, flowTop);
      x += _roundWidth + _roundGap;
    }

    return constraints.constrain(
      Size(x - _roundGap + _padding.right, canvasBottom + _padding.bottom),
    );
  }

  Rect _boundsOf(List<Rect> rects) =>
      rects.reduce((a, b) => a.expandToInclude(b));

  /// Where a header is painted, as opposed to where it was laid out: pinned to
  /// the top of the viewport, riding the horizontal scroll for free because its
  /// x is part of the canvas.
  Offset _headerOffset(int round) =>
      Offset(_roundBounds[round].left, _verticalOffset.value);

  /// Where a card is painted, as opposed to where it was laid out: its rect
  /// in the effective chain for the current horizontal position.
  Offset _cardOffset(BracketParentData parentData) {
    if (!_compactRounds) return parentData.offset;
    final rect = effectiveCardRects(
      _roundProgress.value,
    )[parentData.round][parentData.index];
    return Offset(rect.left, rect.top);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_roundBounds.isEmpty) return;

    final children = getChildrenAsList();
    final cardCount = _cardCount;

    _paintConnectors(context.canvas, offset);

    for (var i = 0; i < cardCount; i++) {
      final card = children[i];
      context.paintChild(
        card,
        offset + _cardOffset(card.parentData! as BracketParentData),
      );
    }

    // Headers last, so they overlay the cards scrolling beneath them. The band
    // spans the whole canvas rather than each column, so cards and connectors
    // passing through the gutters are covered too.
    if (_hasHeaders) {
      final background = _headerBackgroundColor;
      if (background != null) {
        context.canvas.drawRect(
          Rect.fromLTWH(
            offset.dx,
            offset.dy + _verticalOffset.value,
            size.width,
            _headerHeight,
          ),
          Paint()..color = background,
        );
      }
      for (var r = 0; r < _roundSizes.length; r++) {
        context.paintChild(children[cardCount + r], offset + _headerOffset(r));
      }
    }
  }

  void _paintConnectors(Canvas canvas, Offset offset) {
    if (_cardRects.length < 2) return;

    // Effective rects, not laid-out ones: the connectors have to follow the
    // cards as a round gathers, or the elbows would point at positions the
    // cards left several frames ago. The gutters are horizontal and compaction
    // is vertical, so those still come from the laid-out bounds.
    final rounds = effectiveCardRects(_roundProgress.value);

    final path = Path();
    for (var r = 0; r < rounds.length - 1; r++) {
      final segments = buildConnectorSegments(
        feeders: rounds[r],
        targets: rounds[r + 1],
        gutterLeft: _roundBounds[r].right,
        gutterRight: _roundBounds[r + 1].left,
        spineFraction: _connectorSpineFraction,
      );
      for (final segment in segments) {
        path
          ..moveTo(offset.dx + segment.from.dx, offset.dy + segment.from.dy)
          ..lineTo(offset.dx + segment.to.dx, offset.dy + segment.to.dy);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = _connectorColor
        ..strokeWidth = _connectorStrokeWidth
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final children = getChildrenAsList();
    final cardCount = _cardCount;

    // Reverse paint order: headers sit on top, so they are tested first. They
    // must be tested at their *painted* offset, or taps land where the header
    // was laid out rather than where it is.
    if (_hasHeaders) {
      for (var r = _roundSizes.length - 1; r >= 0; r--) {
        final header = children[cardCount + r];
        final hit = result.addWithPaintOffset(
          offset: _headerOffset(r),
          position: position,
          hitTest: (result, transformed) =>
              header.hitTest(result, position: transformed),
        );
        if (hit) return true;
      }
    }

    // Cards, like headers, are tested at their *painted* offset — a gathered
    // card must receive taps where it is drawn, not where layout put it.
    for (var i = cardCount - 1; i >= 0; i--) {
      final card = children[i];
      final parentData = card.parentData! as BracketParentData;
      final hit = result.addWithPaintOffset(
        offset: _cardOffset(parentData),
        position: position,
        hitTest: (result, transformed) =>
            card.hitTest(result, position: transformed),
      );
      if (hit) return true;
    }

    return false;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final parentData = child.parentData! as BracketParentData;
    final offset = parentData.isHeader
        ? _headerOffset(parentData.round)
        : _cardOffset(parentData);
    transform.translateByDouble(offset.dx, offset.dy, 0, 1);
  }
}
