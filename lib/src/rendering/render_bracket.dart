import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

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
    required bool hasHeaders,
  })  : _roundSizes = roundSizes,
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

  List<List<Rect>> _cardRects = const <List<Rect>>[];
  @override
  List<List<Rect>> get cardRects => _cardRects;

  List<Rect> _roundBounds = const <Rect>[];
  @override
  List<Rect> get roundBounds => _roundBounds;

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
  }

  @override
  void detach() {
    _verticalOffset.removeListener(markNeedsPaint);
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

  Rect _boundsOf(List<Rect> rects) => rects.reduce((a, b) => a.expandToInclude(b));

  /// Where a header is painted, as opposed to where it was laid out: pinned to
  /// the top of the viewport, riding the horizontal scroll for free because its
  /// x is part of the canvas.
  Offset _headerOffset(int round) =>
      Offset(_roundBounds[round].left, _verticalOffset.value);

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
        offset + (card.parentData! as BracketParentData).offset,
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

    final path = Path();
    for (var r = 0; r < _cardRects.length - 1; r++) {
      final segments = buildConnectorSegments(
        feeders: _cardRects[r],
        targets: _cardRects[r + 1],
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

    for (var i = cardCount - 1; i >= 0; i--) {
      final card = children[i];
      final parentData = card.parentData! as BracketParentData;
      final hit = result.addWithPaintOffset(
        offset: parentData.offset,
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
        : parentData.offset;
    transform.translateByDouble(offset.dx, offset.dy, 0, 1);
  }
}
