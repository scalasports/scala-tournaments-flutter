## 0.2.0

* The round in view now gathers into the first round's spacing (`pairGap`
  within a feeding pair, `groupGap` between pairs) and centres itself in the
  viewport when it fits, instead of staying stretched across the first round's
  full span. Later rounds re-anchor on the gathered feeder midpoints, so the
  peeking next round stays beside the pair that feeds it, and a passed round
  stays gathered rather than springing back apart. Gathering is a pure
  function of the horizontal scroll offset, so it tracks a drag progressively
  and reverses exactly.
* New `TournamentBracket.compactRounds` switch for the behaviour, on by
  default.
* New `TournamentBracketController.roundProgress`, the continuous counterpart
  of `round`.
* Fixed the round in view jumping vertically at the start of a horizontal swipe
  when its topmost match was partly hidden under the header.

## 0.1.0

* Initial release: `TournamentBracket`, a scrollable single-elimination bracket
  with snapping round columns, pinned round headers, elbow connectors and a
  vertical axis coupled to the horizontal one.
