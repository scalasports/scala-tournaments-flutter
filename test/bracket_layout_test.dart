import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scala_tournaments/scala_tournaments.dart';

import 'bracket_test_harness.dart';

void main() {
  group('RenderBracket layout', () {
    testWidgets('starts the first card clear of the pinned header', (
      tester,
    ) async {
      await pumpBracket(tester, rounds: uniformDraw);
      final rects = bracketOf(tester).cardRects;

      expect(rects.first.first.top, firstCardTop);
      expect(rects.first.first.left, 16);
      expect(rects.first.first.width, roundWidth);
    });

    testWidgets('honours pairGap within a pair and groupGap between pairs', (
      tester,
    ) async {
      await pumpBracket(tester, rounds: uniformDraw);
      final round = bracketOf(tester).cardRects.first;

      // Tight inside a feeding pair...
      expect(round[1].top - round[0].bottom, 29);
      expect(round[3].top - round[2].bottom, 29);
      // ...wider between pairs. That difference is what makes the bracket read.
      expect(round[2].top - round[1].bottom, 52);
      expect(round[4].top - round[3].bottom, 52);
    });

    testWidgets('centres a card on its two feeders midpoint', (tester) async {
      await pumpBracket(tester, rounds: uniformDraw);
      final rects = bracketOf(tester).cardRects;

      for (var r = 1; r < rects.length; r++) {
        for (var i = 0; i < rects[r].length; i++) {
          final feeders =
              (rects[r - 1][i * 2].center.dy +
                  rects[r - 1][i * 2 + 1].center.dy) /
              2;
          expect(
            rects[r][i].center.dy,
            closeTo(feeders, 0.01),
            reason: 'round $r match $i should sit on its feeders midpoint',
          );
        }
      }
    });

    testWidgets('reproduces the reference drift, offset by the header', (
      tester,
    ) async {
      await pumpBracket(tester, rounds: uniformDraw);
      final rects = bracketOf(tester).cardRects;

      // The prototype measured 16 / 101.5 / 284 / 649 with the first card
      // tucked under the header. Clearing it moves every round down by the
      // header's 28px; the doubling drift itself is unchanged.
      expect(rects[0].first.top, 44);
      expect(rects[1].first.top, 129.5);
      expect(rects[2].first.top, 312);
      expect(rects[3].first.top, 677);

      // Which is why the rail has to exist: R16 to Final is most of a screen.
      expect(rects[3].first.top - rects[0].first.top, 633);
    });

    testWidgets('lays rounds out one column pitch apart', (tester) async {
      await pumpBracket(tester, rounds: uniformDraw);
      final rects = bracketOf(tester).cardRects;

      for (var r = 1; r < rects.length; r++) {
        expect(rects[r].first.left - rects[r - 1].first.left, roundWidth + 49);
      }
    });

    testWidgets('sizes the canvas to the content plus padding', (tester) async {
      await pumpBracket(tester, rounds: uniformDraw);
      final bracket = bracketOf(tester);

      expect(bracket.size.width, closeTo(16 + 4 * roundWidth + 3 * 49 + 16, 0.01));
      expect(bracket.size.height, bracket.cardRects.first.last.bottom + 40);
    });

    testWidgets('pushes a card down rather than overlapping the one above', (
      tester,
    ) async {
      // Short feeders put the midpoints close together; tall targets would
      // overlap if they were placed on those midpoints unconditionally.
      final rounds = [
        ...drawOf([8], height: 40),
        ...drawOf([4, 2, 1], height: 200),
      ];
      await pumpBracket(tester, rounds: rounds);
      final rects = bracketOf(tester).cardRects;

      for (var r = 1; r < rects.length; r++) {
        for (var i = 1; i < rects[r].length; i++) {
          expect(
            rects[r][i].top,
            greaterThanOrEqualTo(rects[r][i - 1].bottom + 29),
            reason: 'round $r match $i overlaps the card above it',
          );
        }
      }

      // The second quarter-final is one that had to be pushed, so its centre is
      // no longer its feeders' midpoint — which is exactly why the connectors
      // have to target measured centres rather than assume the midpoint.
      final midpoint =
          (rects[0][2].center.dy + rects[0][3].center.dy) / 2;
      expect(rects[1][1].center.dy, greaterThan(midpoint));
    });

    testWidgets('grows the canvas for taller cards', (tester) async {
      await pumpBracket(tester, rounds: drawOf([8, 4, 2, 1]));
      final short = bracketOf(tester).size.height;

      await pumpBracket(tester, rounds: drawOf([8, 4, 2, 1], height: 220));
      expect(bracketOf(tester).size.height, greaterThan(short));
    });
  });

  group('draw validation', () {
    Widget bracketWith(List<List<TestMatch>> rounds) => TournamentBracket<TestMatch>(
      controller: TournamentBracketController(),
      rounds: rounds,
      itemBuilder: (context, match) => Text(match.label),
    );

    test('accepts a power-of-two draw halving to a single final', () {
      expect(() => bracketWith(drawOf([8, 4, 2, 1])), returnsNormally);
      expect(() => bracketWith(drawOf([1])), returnsNormally);
    });

    test('rejects a first round that is not a power of two', () {
      expect(() => bracketWith(drawOf([6, 3, 2, 1])), throwsAssertionError);
    });

    test('rejects a round that does not halve the one before it', () {
      expect(() => bracketWith(drawOf([8, 4, 3, 1])), throwsAssertionError);
    });

    test('rejects a draw that does not end in a single final', () {
      expect(() => bracketWith(drawOf([8, 4, 2])), throwsAssertionError);
      expect(() => bracketWith(<List<TestMatch>>[]), throwsAssertionError);
    });
  });
}
