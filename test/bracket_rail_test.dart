import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'bracket_test_harness.dart';

void main() {
  const roundExtent = roundWidth + 49;

  group('the rail', () {
    testWidgets('reveals the final instead of an empty viewport', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final finalCard = bracketOf(tester).cardRects[3].first;

      // The failure this exists to prevent: the final sits below the fold, so
      // moving to it without touching the vertical axis shows nothing at all.
      expect(finalCard.top, greaterThan(viewportHeight));
      expect(controller.verticalScrollController.offset, 0);

      unawaited(controller.animateToRound(3));
      await tester.pumpAndSettle();

      final offset = controller.verticalScrollController.offset;
      expect(offset, closeTo(427, 1));
      expect(finalCard.top - offset, greaterThanOrEqualTo(0));
      expect(finalCard.bottom - offset, lessThanOrEqualTo(viewportHeight));
    });

    testWidgets('lands the leading round clear of the pinned header', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final compact = bracketOf(tester).compactCardRects;

      unawaited(controller.animateToRound(1));
      await tester.pumpAndSettle();

      // The rail itself asks for no movement here — the round's gathered first
      // card is already on screen. What moves the axis is the round bound:
      // the gathered stack starts hundreds of pixels below the header line,
      // and clearing that blank space is the bracket's natural drift. The
      // bound is the *gathered* card's top, because that is where the card is
      // painted once the round fills the viewport.
      final offset = controller.verticalScrollController.offset;
      expect(controller.round.value, 1);
      expect(compact[1].first.top - offset, firstCardTop);
    });

    testWidgets('follows the focused match forward, not the round top', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final bracket = bracketOf(tester);
      final rects = bracket.cardRects;
      final compact = bracket.compactCardRects;

      // Put match 6 of the first round at the top of the viewport, then move
      // one round on. Match 6 feeds match 3, so that is what should be in
      // view — at its gathered position, which is where round 1 paints it once
      // it fills the viewport.
      controller.verticalScrollController.jumpTo(rects[0][6].top - 28);
      await tester.pump();

      unawaited(controller.animateToRound(1));
      await tester.pumpAndSettle();

      final offset = controller.verticalScrollController.offset;
      final followed = compact[1][3];
      expect(
        followed.bottom - offset,
        greaterThan(0),
        reason: 'the match match 6 feeds',
      );
      expect(
        followed.top - offset,
        lessThan(viewportHeight),
        reason: 'the match match 6 feeds',
      );
      // The rail anchored on the followed match, not the round top: the first
      // card hangs clipped off the top edge rather than starting the round.
      expect(compact[1].first.top - offset, lessThan(0));
    });

    testWidgets('gathers and centres a round that fits the viewport', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final bracket = bracketOf(tester);

      unawaited(controller.animateToRound(2));
      await tester.pumpAndSettle();

      // Laid out, the two semi-finals sit 588px apart — seeing both in a 614px
      // viewport is geometrically impossible. Gathered they span 313px, which
      // fits, so the bounds lock and the pair is centred in the space below
      // the pinned header with both cards fully visible.
      final offset = controller.verticalScrollController.offset;
      expect(controller.bounds.value.min, controller.bounds.value.max);
      for (final rect in bracket.compactCardRects[2]) {
        expect(rect.top - offset, greaterThanOrEqualTo(28));
        expect(rect.bottom - offset, lessThanOrEqualTo(viewportHeight));
      }
      expect(
        bracket.compactRoundBounds[2].center.dy - offset,
        closeTo(28 + (viewportHeight - 28) / 2, 0.01),
      );
    });

    testWidgets('gathering is a pure function of the horizontal offset', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final horizontal = controller.horizontalScrollController;

      controller.beginGesture();
      horizontal.jumpTo(roundExtent / 2);
      await tester.pump();
      final halfway = tester.getTopLeft(find.text('r1m1'));

      // Pressing on gathers the round further...
      horizontal.jumpTo(roundExtent);
      await tester.pump();
      expect(tester.getTopLeft(find.text('r1m1')), isNot(halfway));

      // ...and retreating retraces exactly, because how far a round has
      // gathered is derived from x rather than accumulated by an animation
      // that could lag or overshoot a reversal.
      horizontal.jumpTo(roundExtent / 2);
      await tester.pump();
      expect(tester.getTopLeft(find.text('r1m1')), halfway);
    });

    testWidgets('is a pure function of the horizontal offset', (tester) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final horizontal = controller.horizontalScrollController;
      final vertical = controller.verticalScrollController;

      controller.beginGesture();
      final origin = vertical.offset;

      // Within one gesture the stops are frozen, so reversing the horizontal
      // axis retraces the vertical one exactly — which is why a mid-drag
      // reversal cannot jitter or drift.
      horizontal.jumpTo(roundExtent * 2);
      await tester.pump();
      expect(vertical.offset, isNot(closeTo(origin, 1)));

      horizontal.jumpTo(0);
      await tester.pump();
      expect(vertical.offset, closeTo(origin, 0.01));
    });

    testWidgets('does not move the round in view when a swipe starts', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final vertical = controller.verticalScrollController;

      // Scroll until match 2 is the one nearest the header, partly under it.
      vertical.jumpTo(bracketOf(tester).cardRects[0][2].top - 28 + 30);
      await tester.pump();
      final origin = vertical.offset;

      // The first pixels of a sideways swipe barely leave the round, so the
      // vertical axis must barely move too, instead of first scrolling the
      // partly hidden match into view.
      final horizontal = controller.horizontalScrollController;
      controller.beginGesture();
      horizontal.jumpTo(1);
      await tester.pump();
      expect(vertical.offset, closeTo(origin, 1));

      // And giving the swipe up leaves the round exactly where it was.
      horizontal.jumpTo(0);
      await tester.pump();
      expect(vertical.offset, closeTo(origin, 0.01));
    });

    testWidgets('interpolates the round bounds rather than stepping', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final horizontal = controller.horizontalScrollController;
      final bracket = bracketOf(tester);

      double boundsMinAt(double x) {
        horizontal.jumpTo(x);
        return controller.bounds.value.min;
      }

      final atRound0 = boundsMinAt(0);
      final halfway = boundsMinAt(roundExtent / 2);
      final atRound1 = boundsMinAt(roundExtent);
      await tester.pump();

      // Each round's floor is its own gathered first card, clear of the
      // header. For round 0 gathered and laid-out are the same thing.
      expect(atRound0, bracket.cardRects[0].first.top - firstCardTop);
      expect(atRound1, bracket.compactCardRects[1].first.top - firstCardTop);

      // Stepping at the round midpoint would make that floor jump under the
      // viewer mid-swipe, so it has to move continuously across the gap.
      expect(halfway, closeTo((atRound0 + atRound1) / 2, 0.01));
      expect(halfway, greaterThan(atRound0));
      expect(halfway, lessThan(atRound1));
    });

    testWidgets('tracks the leading round without firing every frame', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      var notifications = 0;
      controller.round.addListener(() => notifications++);

      final horizontal = controller.horizontalScrollController;
      controller.beginGesture();
      for (var i = 1; i <= 20; i++) {
        horizontal.jumpTo(roundExtent * i / 20);
        await tester.pump();
      }

      expect(controller.round.value, 1);
      // Twenty scroll frames, one crossing.
      expect(notifications, 1);
    });

    testWidgets('a horizontal drag carries the vertical axis with it', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);

      // Same listener, no separate drag path: the finger drives the horizontal
      // axis and the vertical one follows.
      await tester.fling(
        find.text('r0m0'),
        const Offset(-viewportWidth, 0),
        1200,
      );
      await tester.pumpAndSettle();

      expect(controller.round.value, greaterThanOrEqualTo(1));
      expect(controller.verticalScrollController.offset, greaterThan(0));
    });
  });
}
