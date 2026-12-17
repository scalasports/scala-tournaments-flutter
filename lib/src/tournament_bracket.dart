import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'rendering/bracket_canvas.dart';
import 'scrolling/round_bounded_scroll_physics.dart';
import 'scrolling/round_snap_physics.dart';
import 'tournament_bracket_controller.dart';

/// Builds the card for one entry in the draw.
typedef TournamentItemBuilder<T> =
    Widget Function(BuildContext context, T item);

/// Builds the pinned header for round [round], counting from zero.
typedef TournamentHeaderBuilder =
    Widget Function(BuildContext context, int round);

/// A scrollable single-elimination tournament bracket.
///
/// Rounds are horizontally-snapping columns sized to a fraction of the
/// viewport, so the next round always peeks in at the edge. Each pair of
/// matches is joined to the match it feeds by an elbow connector, every column
/// carries a header pinned to the top of the viewport, and the vertical axis is
/// coupled to the horizontal one so that moving forward through the draw
/// carries the viewer down its natural drift.
///
/// Position *is* the topology. Match `i` in round `r` is fed by matches `2i`
/// and `2i + 1` in round `r - 1`, so `List<List<T>>` carries the whole
/// structure and there is no edge list to describe.
///
/// ```dart
/// TournamentBracket<Match>(
///   controller: controller,
///   rounds: [
///     [qf1, qf2, qf3, qf4],
///     [sf1, sf2],
///     [finalMatch],
///   ],
///   itemBuilder: (context, match) => MatchCard(match),
///   headerBuilder: (context, round) => Text(labels[round]),
/// )
/// ```
///
/// Only power-of-two draws are supported. Byes are the caller's
/// responsibility: pad the first round out to a power of two before passing it
/// in, rather than expecting the widget to half-render a ragged draw.
class TournamentBracket<T> extends StatefulWidget {
  TournamentBracket({
    required this.controller,
    required this.rounds,
    required this.itemBuilder,
    this.headerBuilder,
    this.cardGap = 29,
    this.pairGap = 29,
    this.groupGap = 52,
    this.headerHeight = 28,
    this.revealPadding = 16,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 40),
    this.connectorColor = const Color(0xFFD6D6D7),
    this.connectorStrokeWidth = 1,
    this.connectorSpineFraction = 0.58,
    this.headerBackgroundColor,
    this.compactRounds = true,
    super.key,
  }) : assert(
         () {
           if (rounds.isEmpty) return false;
           final first = rounds.first.length;
           if (first < 1 || (first & (first - 1)) != 0) return false;
           for (var r = 0; r < rounds.length; r++) {
             if (rounds[r].length != first >> r) return false;
           }
           return rounds.last.length == 1;
         }(),
         'rounds must be a power-of-two draw halving to a single final '
         '(e.g. [8, 4, 2, 1]). Pad byes into the first round before passing it in.',
       );

  final TournamentBracketController controller;

  /// The draw, outermost round first. Every round is half the length of the one
  /// before it, and the last holds the single final.
  final List<List<T>> rounds;

  final TournamentItemBuilder<T> itemBuilder;

  /// Optional pinned column header. Round labels come from here rather than
  /// from the package, which has no notion of what a round is called.
  final TournamentHeaderBuilder? headerBuilder;

  /// Minimum gap between two cards in rounds after the first.
  final double cardGap;

  /// Gap between the two matches of a feeding pair in the first round.
  final double pairGap;

  /// Gap between feeding pairs in the first round. Wider than [pairGap] — that
  /// difference is what makes the bracket read as pairs.
  final double groupGap;

  /// Height of the pinned header band. Ignored when [headerBuilder] is null.
  final double headerHeight;

  /// Breathing room left above and below a card when the rail reveals it.
  final double revealPadding;

  final EdgeInsets padding;

  final Color connectorColor;

  final double connectorStrokeWidth;

  /// Where the connector's vertical spine sits across the gutter, as a fraction
  /// of [TournamentBracketController.roundGap].
  final double connectorSpineFraction;

  /// Painted behind the pinned headers, spanning the full width. Null leaves
  /// the band transparent, so cards show through as they pass under it.
  final Color? headerBackgroundColor;

  /// Whether the round filling the viewport gathers into the first round's own
  /// spacing — [pairGap] within a feeding pair, [groupGap] between pairs — and
  /// centres itself when it fits.
  ///
  /// The bracket's layout is span-preserving: each round's cards cover the
  /// same vertical span as the first round's, so the gaps roughly double every
  /// round and a late round can spread its two cards further apart than the
  /// viewport is tall. Gathering undoes that for whichever round is in view,
  /// and the rounds after it re-anchor on the moved feeder midpoints — so the
  /// peeking next round sits beside the pair that feeds it and the connectors
  /// always point at cards. A round stays gathered once the viewer moves past
  /// it, so advancing through the draw never springs the round just left
  /// behind back apart.
  /// How far a round has gathered is a pure function of the horizontal offset,
  /// so a drag gathers it progressively under the finger, a reversed drag
  /// retraces exactly, and a chip tap animates through
  /// [TournamentBracketController.animateToRound] with no second animation to
  /// cancel. The first round is a fixed point of its own rule and never moves.
  ///
  /// On by default; off restores the plain span-preserving layout.
  final bool compactRounds;

  @override
  State<TournamentBracket<T>> createState() => _TournamentBracketState<T>();
}

class _TournamentBracketState<T> extends State<TournamentBracket<T>> {
  double? _viewportWidth;
  bool _refreshScheduled = false;

  @override
  void initState() {
    super.initState();
    _scheduleRefresh();
  }

  @override
  void didUpdateWidget(covariant TournamentBracket<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.attachGeometry(null);
      _scheduleRefresh();
    } else if (oldWidget.rounds.length != widget.rounds.length ||
        oldWidget.compactRounds != widget.compactRounds) {
      // Toggling compaction swaps the geometry the bounds were computed from,
      // so they have to be re-derived even though nothing scrolled.
      _scheduleRefresh();
    }
  }

  /// The bounds start out empty, which would lock the vertical axis until the
  /// first horizontal scroll, so they have to be primed once geometry exists.
  void _scheduleRefresh() {
    if (_refreshScheduled) return;
    _refreshScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshScheduled = false;
      if (mounted) widget.controller.refresh();
    });
  }

  bool _onScrollStart(ScrollStartNotification notification) {
    // Only a real drag re-anchors the rail. The ballistic phase that follows a
    // fling does not start a new scroll, and a chip tap re-anchors itself
    // through animateToRound, so this cannot fire mid-flight and move the
    // stops under a gesture in progress.
    if (notification.metrics.axis == Axis.horizontal &&
        notification.dragDetails != null) {
      widget.controller.beginGesture();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final headerBuilder = widget.headerBuilder;
    final headerHeight = headerBuilder == null ? 0.0 : widget.headerHeight;

    return LayoutBuilder(
      builder: (context, constraints) {
        // The canvas sits inside two nested scroll views, so it is laid out
        // against infinite constraints and cannot work the column width out for
        // itself. It has to come from up here.
        final viewportWidth = constraints.maxWidth;
        if (_viewportWidth != viewportWidth) {
          _viewportWidth = viewportWidth;
          _scheduleRefresh();
        }

        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            // Without the mouse in here, dragging the bracket sideways on web
            // does nothing at all.
            dragDevices: PointerDeviceKind.values.toSet(),
            scrollbars: false,
          ),
          child: NotificationListener<ScrollStartNotification>(
            onNotification: _onScrollStart,
            child: SingleChildScrollView(
              controller: controller.horizontalScrollController,
              scrollDirection: Axis.horizontal,
              physics: RoundSnapPhysics(
                roundFraction: controller.roundFraction,
                roundGap: controller.roundGap,
                maxRoundWidth: controller.maxRoundWidth,
              ),
              child: SingleChildScrollView(
                controller: controller.verticalScrollController,
                physics: RoundBoundedScrollPhysics(bounds: controller.bounds),
                child: BracketCanvas(
                  roundSizes: <int>[
                    for (final round in widget.rounds) round.length,
                  ],
                  roundWidth: controller.roundWidthFor(viewportWidth),
                  roundGap: controller.roundGap,
                  cardGap: widget.cardGap,
                  pairGap: widget.pairGap,
                  groupGap: widget.groupGap,
                  headerHeight: headerHeight,
                  revealPadding: widget.revealPadding,
                  padding: widget.padding,
                  connectorColor: widget.connectorColor,
                  connectorStrokeWidth: widget.connectorStrokeWidth,
                  connectorSpineFraction: widget.connectorSpineFraction,
                  headerBackgroundColor: widget.headerBackgroundColor,
                  verticalOffset: controller.verticalOffset,
                  roundProgress: controller.roundProgress,
                  compactRounds: widget.compactRounds,
                  hasHeaders: headerBuilder != null,
                  onGeometryChanged: controller.attachGeometry,
                  children: <Widget>[
                    for (final round in widget.rounds)
                      for (final item in round)
                        widget.itemBuilder(context, item),
                    if (headerBuilder != null)
                      for (var r = 0; r < widget.rounds.length; r++)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: headerBuilder(context, r),
                        ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
