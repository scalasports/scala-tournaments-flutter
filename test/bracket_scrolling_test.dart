import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'bracket_test_harness.dart';

void main() {
  const roundExtent = roundWidth + 49;

  group('round bounds', () {
    testWidgets('stop a drag at the round bottom, not the canvas bottom', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final vertical = controller.verticalScrollController;
      final rects = bracketOf(tester).cardRects;

      await tester.fling(find.text('r0m0'), const Offset(0, -2000), 4000);
      await tester.pumpAndSettle();

      // The last card's bottom lands on the viewport edge...
      expect(
        rects[0].last.bottom - vertical.offset,
        closeTo(viewportHeight - 16, 0.5),
      );
      // ...which is short of where the canvas itself would allow.
      expect(vertical.offset, lessThan(vertical.position.maxScrollExtent));
    });

    testWidgets('stop a drag at the round top, clear of the header', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final vertical = controller.verticalScrollController;
      final compact = bracketOf(tester).compactCardRects;

      unawaited(controller.animateToRound(1));
      await tester.pumpAndSettle();

      await tester.fling(find.text('r1m0'), const Offset(0, 2000), 4000);
      await tester.pumpAndSettle();

      // Round 1 is too tall to fit even gathered, so it keeps a scrollable
      // range; the ceiling is its gathered first card, clear of the header.
      expect(compact[1].first.top - vertical.offset, firstCardTop);
      expect(vertical.offset, greaterThan(0));
    });

    testWidgets('lock the axis on a round shorter than the viewport', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final vertical = controller.verticalScrollController;

      unawaited(controller.animateToRound(3));
      await tester.pumpAndSettle();

      // The final spans 142px in a 614px viewport, so the naive range comes out
      // inverted. It collapses to a single offset instead — and vertical
      // scrolling on a lone final card does nothing, which is what you want.
      expect(controller.bounds.value.min, controller.bounds.value.max);

      final resting = vertical.offset;
      await tester.fling(find.text('r3m0'), const Offset(0, -600), 3000);
      await tester.pumpAndSettle();
      expect(vertical.offset, resting);

      await tester.fling(find.text('r3m0'), const Offset(0, 600), 3000);
      await tester.pumpAndSettle();
      expect(vertical.offset, resting);
    });

    testWidgets('never invert while a drag crosses into a locked round', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final horizontal = controller.horizontalScrollController;

      // Round 1 keeps a real scrollable range even gathered; round 2 locks to
      // a single offset. Crossing from one to the other mid-gesture must pass
      // through *touching* bounds, never inverted ones — the vertical physics
      // runs applyBoundaryConditions on every tick and asserts min <= max.
      controller.beginGesture();
      var locked = false;
      for (var i = 0; i <= 40; i++) {
        horizontal.jumpTo(roundExtent * (1 + i / 40));
        await tester.pump();
        final (:min, :max) = controller.bounds.value;
        expect(min, lessThanOrEqualTo(max), reason: 'inverted at step $i');
        locked = locked || min == max;
      }
      expect(locked, isTrue, reason: 'the sweep should end locked on round 2');
    });

    testWidgets('hold a hard fling inside the bounds', (tester) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final vertical = controller.verticalScrollController;

      await tester.fling(find.text('r0m0'), const Offset(0, -3000), 12000);
      await tester.pumpAndSettle();

      expect(vertical.offset, lessThanOrEqualTo(controller.bounds.value.max));
      expect(
        vertical.offset,
        greaterThanOrEqualTo(controller.bounds.value.min),
      );
    });
  });

  group('snap physics', () {
    testWidgets('settle on a round boundary after a fling', (tester) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final horizontal = controller.horizontalScrollController;

      await tester.fling(find.text('r0m0'), const Offset(-100, 0), 1500);
      await tester.pumpAndSettle();

      expect(horizontal.offset, closeTo(roundExtent, 0.5));
      expect(controller.round.value, 1);
    });

    testWidgets('carry a short flick to the next round', (tester) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final horizontal = controller.horizontalScrollController;

      // Barely a quarter of a round of travel, but thrown — it should still
      // land on the next round rather than springing back.
      await tester.fling(find.text('r0m0'), const Offset(-60, 0), 1200);
      await tester.pumpAndSettle();

      expect(horizontal.offset, closeTo(roundExtent, 0.5));
    });

    testWidgets('return a slow short drag to where it started', (tester) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final horizontal = controller.horizontalScrollController;

      await tester.drag(find.text('r0m0'), const Offset(-80, 0));
      await tester.pumpAndSettle();

      expect(horizontal.offset, closeTo(0, 0.5));
      expect(controller.round.value, 0);
    });

    for (final velocity in <double>[300, 900, 2500, 6000]) {
      testWidgets('settle on a boundary after a release at $velocity', (
        tester,
      ) async {
        final controller = await pumpBracket(tester, rounds: uniformDraw);
        await tester.fling(find.text('r0m0'), const Offset(-200, 0), velocity);
        await tester.pumpAndSettle();

        final rounds =
            controller.horizontalScrollController.offset / roundExtent;
        expect(rounds - rounds.roundToDouble(), closeTo(0, 0.01));
      });
    }
  });
}
