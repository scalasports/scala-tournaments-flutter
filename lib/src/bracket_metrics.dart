import 'dart:math' as math;

/// Width of a single round column for a viewport of [viewportWidth].
///
/// The column is a fraction of the viewport so the next round always peeks in
/// at the same relative size on a phone, but that stops being sensible once the
/// viewport is wide — 69.5% of a 1400px browser window is a 973px match card.
/// [maxRoundWidth] caps it; above the cap the peek simply grows, which is the
/// right trade on tablet and web.
double resolveRoundWidth({
  required double viewportWidth,
  required double roundFraction,
  required double? maxRoundWidth,
}) {
  final width = viewportWidth * roundFraction;
  return maxRoundWidth == null ? width : math.min(width, maxRoundWidth);
}

/// Distance between the leading edges of two consecutive rounds — the amount
/// the horizontal axis travels for one round.
///
/// Layout, the snap physics and the rail all derive their sense of "one round"
/// from here, so they cannot disagree about where a round boundary is.
double resolveRoundExtent({
  required double viewportWidth,
  required double roundFraction,
  required double roundGap,
  required double? maxRoundWidth,
}) =>
    resolveRoundWidth(
      viewportWidth: viewportWidth,
      roundFraction: roundFraction,
      maxRoundWidth: maxRoundWidth,
    ) +
    roundGap;
