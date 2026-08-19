import 'dart:math' as math;
import 'dart:ui';

/// How gathered [round] is when the horizontal axis sits [roundProgress]
/// rounds in: rising linearly from 0 one round before the round fills the
/// viewport to 1 as it does — and *staying* there once the viewer moves on.
///
/// The ramp is deliberately one-sided. A symmetric ramp released a round at
/// the rate it had gathered, so advancing made the round just left behind
/// spring back apart while still on screen, its connector spine stretching
/// into a stray line. A passed round holds its gathered form instead: behind
/// the viewer history stays folded, and the only round that ever spreads out
/// is the one ahead, relaxing into its place beside the pairs that feed it.
///
/// Compaction is a pure function of the horizontal offset, exactly like the
/// rail — not a second animation. That is what makes a reversed drag retrace
/// its own path, a chip tap gather because `animateToRound` animates the
/// horizontal axis, and an interrupted fling leave nothing to cancel.
double compactionFor({required double roundProgress, required int round}) =>
    clampDouble(roundProgress - (round - 1), 0, 1);

/// The fully-gathered form of one round: the first round's own flow rule —
/// [pairGap] within a feeding pair, [groupGap] between pairs — applied to
/// [rects], centred on the vertical span the round already occupies.
///
/// The layout is span-preserving, so the gap between neighbours roughly
/// doubles each round and the round with the fewest cards is the one you can
/// see the least of. Cards `2i` and `2i + 1` feed the same match in every
/// round, not just the first, so the first round's rule carries unchanged —
/// and because that round already obeys it, it is a fixed point and provably
/// never moves.
///
/// The stack is centred on the round's existing span rather than anchored on
/// any particular card, so it depends on nothing but the laid-out rects: no
/// per-gesture state, and re-focusing between gestures can never move a card
/// that is already gathered.
List<Rect> compactRoundRects({
  required List<Rect> rects,
  required double pairGap,
  required double groupGap,
}) {
  if (rects.length < 2) return List<Rect>.of(rects);

  var span = 0.0;
  for (var i = 0; i < rects.length; i++) {
    if (i > 0) span += i.isEven ? groupGap : pairGap;
    span += rects[i].height;
  }

  final bounds = rects.reduce((a, b) => a.expandToInclude(b));
  var top = bounds.center.dy - span / 2;

  final compact = <Rect>[];
  for (var i = 0; i < rects.length; i++) {
    if (i > 0) top += i.isEven ? groupGap : pairGap;
    compact.add(
      Rect.fromLTWH(rects[i].left, top, rects[i].width, rects[i].height),
    );
    top += rects[i].height;
  }
  return compact;
}

/// Where every card is drawn when the horizontal axis sits [roundProgress]
/// rounds in.
///
/// Position *is* the topology — match `i` sits on the midpoint of feeders
/// `2i` and `2i + 1` — and that must stay true of the positions cards are
/// *drawn* at, not just the ones layout produced. So this is computed the way
/// layout computes it, left to right: each round after the first is first
/// re-anchored on its feeders' effective midpoints ([cardGap] guarding against
/// overlap, exactly as in layout), and then moved toward its own gathered form
/// by its compaction. When a round gathers, the round peeking in beside it —
/// the one the viewer is looking straight at — follows the moved midpoints
/// instead of pointing its connectors at positions that no longer exist.
///
/// At rest on round `r` its compaction is 1, so the lerp lands exactly on the
/// gathered form and owes nothing to the feeders — which is why the
/// controller's stops and bounds can keep reading the per-round compact forms
/// without knowing this chain exists. Rounds already passed hold their
/// gathered forms too; what the chain re-anchors is always the tail ahead of
/// the viewer.
List<List<Rect>> effectiveBracketRects({
  required List<List<Rect>> rects,
  required List<List<Rect>> compact,
  required double roundProgress,
  required double cardGap,
  required double flowTop,
}) {
  if (rects.isEmpty) return rects;

  final effective = List<List<Rect>>.filled(rects.length, const <Rect>[]);
  // The first round has no feeders to follow, and its gathered form is its
  // own layout — the fixed point, kept exact rather than round-tripped
  // through a lerp that could smear it by an ulp.
  effective[0] = rects[0];

  for (var r = 1; r < rects.length; r++) {
    final compaction = compactionFor(roundProgress: roundProgress, round: r);
    final previous = effective[r - 1];

    // Fully gathered: the compact form is centred on the round's own span and
    // owes nothing to the feeders.
    if (compaction >= 1) {
      effective[r] = compact[r];
      continue;
    }
    // Nothing upstream has moved and this round is not gathering: layout
    // already is the followed form. Passing the original list on keeps the
    // shortcut alive for the next round.
    if (compaction <= 0 && identical(previous, rects[r - 1])) {
      effective[r] = rects[r];
      continue;
    }

    final followed = <Rect>[];
    var flow = flowTop;
    for (var i = 0; i < rects[r].length; i++) {
      final rect = rects[r][i];
      final anchor =
          (previous[i * 2].center.dy + previous[i * 2 + 1].center.dy) / 2;
      if (i > 0) flow += cardGap;
      final top = math.max(flow, anchor - rect.height / 2);
      followed.add(Rect.fromLTWH(rect.left, top, rect.width, rect.height));
      flow = top + rect.height;
    }

    effective[r] = compaction <= 0
        ? followed
        : <Rect>[
            for (var i = 0; i < followed.length; i++)
              Rect.lerp(followed[i], compact[r][i], compaction)!,
          ];
  }
  return effective;
}
