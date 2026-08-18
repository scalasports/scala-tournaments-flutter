import 'package:flutter/material.dart';

/// The example's own throwaway match type.
///
/// The package is given a `List<List<DemoMatch>>` and a builder, and knows
/// nothing else — no entity, no repository, no translations. If the demo runs
/// on this, the widget is provably standalone.
class DemoMatch {
  const DemoMatch({
    required this.home,
    required this.away,
    this.homeScore,
    this.awayScore,
  });

  /// One name for singles, two for doubles — which is what makes the cards
  /// different heights.
  final List<String> home;
  final List<String> away;

  /// Null on both sides means the match has not been played yet, and the card
  /// is shorter for it.
  final List<int>? homeScore;
  final List<int>? awayScore;

  bool get isUpcoming => homeScore == null;

  bool get homeWon {
    final home = homeScore;
    final away = awayScore;
    if (home == null || away == null) return false;
    var sets = 0;
    for (var i = 0; i < home.length && i < away.length; i++) {
      if (home[i] > away[i]) sets++;
    }
    return sets * 2 > home.length;
  }
}

class DemoMatchCard extends StatelessWidget {
  const DemoMatchCard({required this.match, this.onPressed, super.key});

  final DemoMatch match;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              DemoMatchSide(
                names: match.home,
                scores: match.homeScore,
                isWinner: !match.isUpcoming && match.homeWon,
              ),
              const SizedBox(height: 8),
              Divider(height: 1, color: theme.colorScheme.outlineVariant),
              const SizedBox(height: 8),
              DemoMatchSide(
                names: match.away,
                scores: match.awayScore,
                isWinner: !match.isUpcoming && !match.homeWon,
              ),
              if (match.isUpcoming) ...[
                const SizedBox(height: 8),
                Text(
                  'Upcoming',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class DemoMatchSide extends StatelessWidget {
  const DemoMatchSide({
    required this.names,
    required this.scores,
    required this.isWinner,
    super.key,
  });

  final List<String> names;
  final List<int>? scores;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: isWinner ? FontWeight.w700 : FontWeight.w400,
      color: isWinner
          ? theme.colorScheme.onSurface
          : theme.colorScheme.onSurfaceVariant,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final name in names)
                Text(name, style: style, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        if (scores != null)
          Row(
            children: [
              for (final score in scores!)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    '$score',
                    style: style?.copyWith(fontFeatures: const [
                      FontFeature.tabularFigures(),
                    ]),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
