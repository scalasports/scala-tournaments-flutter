import 'dart:async';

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

      expect(
        bracket.size.width,
        closeTo(16 + 4 * roundWidth + 3 * 49 + 16, 0.01),
      );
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
      final midpoint = (rects[0][2].center.dy + rects[0][3].center.dy) / 2;
      expect(rects[1][1].center.dy, greaterThan(midpoint));
    });

    testWidgets('grows the canvas for taller cards', (tester) async {
      await pumpBracket(tester, rounds: drawOf([8, 4, 2, 1]));
      final short = bracketOf(tester).size.height;

      await pumpBracket(tester, rounds: drawOf([8, 4, 2, 1], height: 220));
      expect(bracketOf(tester).size.height, greaterThan(short));
    });
  });

  group('round compaction', () {
    testWidgets('applies the first round flow rule to every round', (
      tester,
    ) async {
      await pumpBracket(tester, rounds: uniformDraw);
      final compact = bracketOf(tester).compactCardRects;

      // Cards 2i and 2i + 1 feed the same match in every round, not just the
      // first, so the pair/group rhythm carries: gathered, each round reads
      // exactly like the first round does.
      for (var r = 0; r < compact.length; r++) {
        for (var i = 1; i < compact[r].length; i++) {
          expect(
            compact[r][i].top - compact[r][i - 1].bottom,
            i.isEven ? 52 : 29,
            reason: 'round $r gap into match $i',
          );
        }
      }
    });

    testWidgets('leaves the first round exactly where layout put it', (
      tester,
    ) async {
      await pumpBracket(tester, rounds: uniformDraw);
      final bracket = bracketOf(tester);

      // The first round already obeys the rule compaction applies, so it is a
      // fixed point: gathering must not move it, or the round the viewer
      // starts on would shift under them for no reason at all.
      for (var i = 0; i < bracket.cardRects[0].length; i++) {
        expect(
          bracket.compactCardRects[0][i].top,
          closeTo(bracket.cardRects[0][i].top, 1e-9),
        );
      }
    });

    testWidgets('centres the gathered stack on the span layout reserved', (
      tester,
    ) async {
      await pumpBracket(tester, rounds: uniformDraw);
      final bracket = bracketOf(tester);

      // Centring on the existing span keeps every gathered round inside the
      // space layout gave it, which is why gathering can be a paint-time
      // offset: the canvas size and the scroll extents never change.
      for (var r = 0; r < bracket.roundBounds.length; r++) {
        expect(
          bracket.compactRoundBounds[r].center.dy,
          closeTo(bracket.roundBounds[r].center.dy, 1e-6),
          reason: 'round $r should gather about its own centre',
        );
        expect(
          bracket.compactRoundBounds[r].height,
          lessThanOrEqualTo(bracket.roundBounds[r].height + 1e-6),
          reason: 'round $r should never grow past its span',
        );
      }
    });

    testWidgets('keeps every later round on its feeders effective midpoints', (
      tester,
    ) async {
      await pumpBracket(tester, rounds: uniformDraw);
      final bracket = bracketOf(tester);

      // The invariant the widget's own doc promises — position *is* the
      // topology — has to survive gathering. When a round gathers, its pair
      // midpoints move; every round after it must re-anchor on the *moved*
      // midpoints, or the peeking next round sits beside the wrong pair and
      // the connector elbows point at empty canvas. This is the assertion
      // that regression shipped without.
      for (var rest = 0; rest < 4; rest++) {
        final effective = bracket.effectiveCardRects(rest.toDouble());

        for (var r = rest + 1; r < effective.length; r++) {
          for (var i = 0; i < effective[r].length; i++) {
            final feeders =
                (effective[r - 1][i * 2].center.dy +
                    effective[r - 1][i * 2 + 1].center.dy) /
                2;
            expect(
              effective[r][i].center.dy,
              closeTo(feeders, 0.01),
              reason:
                  'at rest on round $rest, round $r match $i should sit '
                  'on its feeders effective midpoint',
            );
          }
        }

        // The gathered round — and, with the one-sided ramp, every round
        // already passed — is at its compact form: behind the viewer history
        // stays folded. Round 0 is the exception: its compact form *is* its
        // layout, and the fixed point is served as the laid-out list itself,
        // exact to the bit.
        for (var r = 1; r <= rest; r++) {
          expect(identical(effective[r], bracket.compactCardRects[r]), isTrue);
        }
        expect(identical(effective[0], bracket.cardRects[0]), isTrue);
      }
    });

    testWidgets('holds a passed round gathered instead of springing it apart', (
      tester,
    ) async {
      await pumpBracket(tester, rounds: uniformDraw);
      final bracket = bracketOf(tester);

      // The bug this pins down: a symmetric ramp released a round at the rate
      // it had gathered, so advancing made the round just left behind spread
      // back across its laid-out span while still on screen — semi-finals
      // 211px apart sprang to 910px — and the connector spine in the gutter
      // stretched into a stray line running off the viewport. Once passed, a
      // round must hold its gathered form at every later position, including
      // the clamped resting position short of the last round boundary.
      for (var r = 1; r < 4; r++) {
        for (final progress in <double>[r + 0.3, r + 1, 3]) {
          if (progress > 3) continue;
          expect(
            identical(
              bracket.effectiveCardRects(progress)[r],
              bracket.compactCardRects[r],
            ),
            isTrue,
            reason: 'round $r should still be gathered at progress $progress',
          );
        }
      }

      // Backward, the same hold means a round is re-approached already
      // gathered — and the round being left relaxes toward its *followed*
      // form beside the still-gathered feeders, never back to the laid-out
      // sprawl. Half a round back from round 2, round 1 is still compact and
      // round 2 has spread no further than its followed form allows.
      final effective = bracket.effectiveCardRects(1.5);
      expect(identical(effective[1], bracket.compactCardRects[1]), isTrue);
      final laidOutSpan =
          bracket.roundBounds[2].bottom - bracket.roundBounds[2].top;
      final span = effective[2].last.bottom - effective[2].first.top;
      expect(span, lessThan(laidOutSpan / 2));
    });

    testWidgets('is inert when compactRounds is off', (tester) async {
      final controller = await pumpBracket(
        tester,
        rounds: uniformDraw,
        compactRounds: false,
      );
      final bracket = bracketOf(tester);

      // Off, the compact geometry *is* the laid-out geometry, so the painter
      // and the controller degenerate to the span-preserving behaviour
      // without a mode check anywhere downstream.
      expect(identical(bracket.compactCardRects, bracket.cardRects), isTrue);
      expect(
        identical(bracket.effectiveCardRects(1), bracket.cardRects),
        isTrue,
      );

      unawaited(controller.animateToRound(1));
      await tester.pumpAndSettle();

      // The pre-compaction resting offset: the round's laid-out first card
      // clears the header, and nothing has gathered.
      final offset = controller.verticalScrollController.offset;
      expect(bracket.cardRects[1].first.top - offset, firstCardTop);
    });
  });

  group('draw validation', () {
    Widget bracketWith(List<List<TestMatch>> rounds) =>
        TournamentBracket<TestMatch>(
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
