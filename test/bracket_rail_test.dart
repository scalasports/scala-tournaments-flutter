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
      final rects = bracketOf(tester).cardRects;

      unawaited(controller.animateToRound(1));
      await tester.pumpAndSettle();

      // The rail itself asks for no movement here — the first quarter-final is
      // already on screen. What moves the axis is the round bound: at offset 0
      // there would be 85px of blank space above the round, and clearing that
      // is the bracket's natural drift.
      final offset = controller.verticalScrollController.offset;
      expect(controller.round.value, 1);
      expect(rects[1].first.top - offset, firstCardTop);
    });

    testWidgets('follows the focused match forward, not the round top', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final rects = bracketOf(tester).cardRects;

      // Put match 6 of the first round at the top of the viewport, then move
      // one round on. Match 6 feeds match 3, so that is what should be in view.
      controller.verticalScrollController.jumpTo(rects[0][6].top - 28);
      await tester.pump();

      unawaited(controller.animateToRound(1));
      await tester.pumpAndSettle();

      final offset = controller.verticalScrollController.offset;
      bool isVisible(int index) =>
          rects[1][index].bottom - offset > 0 &&
          rects[1][index].top - offset < viewportHeight;

      expect(isVisible(3), isTrue, reason: 'the match match 6 feeds');
      expect(isVisible(0), isFalse, reason: 'the round top should be far away');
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

    testWidgets('interpolates the round bounds rather than stepping', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final horizontal = controller.horizontalScrollController;
      final rects = bracketOf(tester).cardRects;

      double boundsMinAt(double x) {
        horizontal.jumpTo(x);
        return controller.bounds.value.min;
      }

      final atRound0 = boundsMinAt(0);
      final halfway = boundsMinAt(roundExtent / 2);
      final atRound1 = boundsMinAt(roundExtent);
      await tester.pump();

      // Each round's floor is its own first card, clear of the header.
      expect(atRound0, rects[0].first.top - firstCardTop);
      expect(atRound1, rects[1].first.top - firstCardTop);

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
