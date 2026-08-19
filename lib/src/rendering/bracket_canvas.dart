import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'render_bracket.dart';

/// Widget-layer wrapper around [RenderBracket].
///
/// Children are the match cards flattened in round-major order, followed by one
/// header per round when [hasHeaders] is set.
class BracketCanvas extends MultiChildRenderObjectWidget {
  const BracketCanvas({
    required super.children,
    required this.roundSizes,
    required this.roundWidth,
    required this.roundGap,
    required this.cardGap,
    required this.pairGap,
    required this.groupGap,
    required this.headerHeight,
    required this.revealPadding,
    required this.padding,
    required this.connectorColor,
    required this.connectorStrokeWidth,
    required this.connectorSpineFraction,
    required this.headerBackgroundColor,
    required this.verticalOffset,
    required this.roundProgress,
    required this.compactRounds,
    required this.hasHeaders,
    required this.onGeometryChanged,
    super.key,
  });

  final List<int> roundSizes;
  final double roundWidth;
  final double roundGap;
  final double cardGap;
  final double pairGap;
  final double groupGap;
  final double headerHeight;
  final double revealPadding;
  final EdgeInsets padding;
  final Color connectorColor;
  final double connectorStrokeWidth;
  final double connectorSpineFraction;
  final Color? headerBackgroundColor;
  final ValueListenable<double> verticalOffset;
  final ValueListenable<double> roundProgress;
  final bool compactRounds;
  final bool hasHeaders;
  final ValueChanged<RenderBracket?> onGeometryChanged;

  @override
  RenderBracket createRenderObject(BuildContext context) {
    final renderObject = RenderBracket(
      roundSizes: roundSizes,
      roundWidth: roundWidth,
      roundGap: roundGap,
      cardGap: cardGap,
      pairGap: pairGap,
      groupGap: groupGap,
      headerHeight: headerHeight,
      revealPadding: revealPadding,
      padding: padding,
      connectorColor: connectorColor,
      connectorStrokeWidth: connectorStrokeWidth,
      connectorSpineFraction: connectorSpineFraction,
      headerBackgroundColor: headerBackgroundColor,
      verticalOffset: verticalOffset,
      roundProgress: roundProgress,
      compactRounds: compactRounds,
      hasHeaders: hasHeaders,
    );
    onGeometryChanged(renderObject);
    return renderObject;
  }

  @override
  void updateRenderObject(BuildContext context, RenderBracket renderObject) {
    renderObject
      ..roundSizes = roundSizes
      ..roundWidth = roundWidth
      ..roundGap = roundGap
      ..cardGap = cardGap
      ..pairGap = pairGap
      ..groupGap = groupGap
      ..headerHeight = headerHeight
      ..revealPadding = revealPadding
      ..padding = padding
      ..connectorColor = connectorColor
      ..connectorStrokeWidth = connectorStrokeWidth
      ..connectorSpineFraction = connectorSpineFraction
      ..headerBackgroundColor = headerBackgroundColor
      ..verticalOffset = verticalOffset
      ..roundProgress = roundProgress
      ..compactRounds = compactRounds
      ..hasHeaders = hasHeaders;
    onGeometryChanged(renderObject);
  }

  @override
  void didUnmountRenderObject(RenderBracket renderObject) {
    onGeometryChanged(null);
  }
}
