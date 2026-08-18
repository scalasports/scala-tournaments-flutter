# Tournament Bracket Widget

A Flutter widget that displays a scrollable single-elimination tournament bracket. Rounds are horizontally-snapping columns sized to a fraction of the viewport, so the next round always peeks in at the edge; every pair of matches is joined to the match it feeds by an elbow connector; and the vertical axis is coupled to the horizontal one, so moving forward through the draw carries the viewer down the bracket's natural drift instead of leaving them on an empty screen.

## Features

- **Content-driven card heights**: A match sits on the measured midpoint of its two feeders, so doubles cards, score chips and status tags can all change a card's height without breaking the bracket.
- **Snapping round columns**: The horizontal axis settles on whole rounds, with a flick carrying to the next round and a slow drag springing back.
- **Coupled vertical scroll**: Swiping or tapping forward follows the match in view through the draw. Drag and programmatic moves share one code path, so they cannot drift apart.
- **Pinned round headers**: Headers ride the horizontal scroll with their column while staying fixed at the top of the viewport.
- **Bounded per round**: The vertical axis is confined to the round in view, top and bottom, so a short round never scrolls into blank space.
- **No dependencies**: `flutter` and nothing else. The widget knows how many rounds there are and how to build a widget for one item — nothing about matches, players, scores or translations.

## Example

Check out the `example` directory in this project and run `main.dart`. It renders a full 16-draw with deliberately mixed card heights, a round chip row, and sliders for every geometry parameter.

Position *is* the topology: match `i` in round `r` is fed by matches `2i` and `2i + 1` in round `r - 1`, so `List<List<T>>` carries the whole structure and there is no edge list to describe.

```dart
final controller = TournamentBracketController();

TournamentBracket<Match>(
  controller: controller,
  rounds: [
    [qf1, qf2, qf3, qf4],   // quarter-finals
    [sf1, sf2],             // semi-finals
    [finalMatch],           // final
  ],
  itemBuilder: (context, match) => MatchCard(match, onPressed: () => _open(match)),
  headerBuilder: (context, round) => Text(roundLabels[round]),
)
```

Only power-of-two draws are supported: the first round must hold a power of two, every round must be exactly half the one before it, and the last must hold a single final. Byes are the caller's responsibility — pad the first round out before passing it in, rather than expecting the widget to half-render a ragged draw.

A round chip row is not part of the package, since apps have their own design-system components for it. Drive one off the controller:

```dart
ValueListenableBuilder<int>(
  valueListenable: controller.round,
  builder: (context, activeRound, _) => Row(
    spacing: 8,
    children: [
      for (var r = 0; r < rounds.length; r++)
        RoundChip(
          label: roundLabels[r],
          isSelected: r == activeRound,
          onPressed: () => controller.animateToRound(r),
        ),
    ],
  ),
)
```

`controller.round` fires only when the leading round changes, not on every scroll frame, so the chips rebuild once per crossing rather than sixty times a second during a drag.

## Theming

Colours are plain constructor parameters rather than a `ThemeExtension`, so the package stays independent of any app's theme. Wrap the widget and pass your own colours in:

```dart
TournamentBracket<Match>(
  // ...
  connectorColor: colorScheme.outlineVariant,
  headerBackgroundColor: colorScheme.surface,
)
```

## Geometry

| Parameter | Default | |
|---|---|---|
| `roundFraction` | `0.695` | Column width as a fraction of the viewport |
| `maxRoundWidth` | `360` | Cap on that width, for tablet and web |
| `roundGap` | `49` | Gutter between columns; connectors live entirely inside it |
| `pairGap` | `29` | Gap between the two matches of a feeding pair |
| `groupGap` | `52` | Gap between feeding pairs — wider, which is what makes the bracket read as pairs |
| `cardGap` | `29` | Minimum gap between cards in later rounds |
| `headerHeight` | `28` | Pinned header band; cards start clear of it |
| `revealPadding` | `16` | Breathing room when the rail reveals a card |

`roundFraction`, `maxRoundWidth` and `roundGap` live on the controller, because the snap physics derive the round extent from them. The rest are parameters on the widget.

## Installation

```yaml
scala_tournaments:
  git:
    url: https://github.com/scalasports/scala-tournaments-flutter.git
    ref: main
```
