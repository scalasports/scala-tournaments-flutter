import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scala_tournaments/scala_tournaments.dart';

import 'bracket_test_harness.dart';

void main() {
  group('pinned round headers', () {
    testWidgets('stay at the viewport top at any vertical offset', (
      tester,
    ) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);

      expect(tester.getTopLeft(find.text('H0')).dy, 0);

      controller.verticalScrollController.jumpTo(300);
      await tester.pump();

      // Painted position, not layout position: the header does not move with
      // the cards sliding underneath it.
      expect(tester.getTopLeft(find.text('H0')).dy, 0);
      expect(tester.getTopLeft(find.text('H0')).dx, 16);
    });

    testWidgets('ride the horizontal scroll with their column', (tester) async {
      final controller = await pumpBracket(tester, rounds: uniformDraw);
      final before = tester.getTopLeft(find.text('H0')).dx;

      controller.horizontalScrollController.jumpTo(100);
      await tester.pump();

      expect(tester.getTopLeft(find.text('H0')).dx, closeTo(before - 100, 0.01));
    });

    testWidgets('receive taps where they are painted, not laid out', (
      tester,
    ) async {
      // Guards the applyPaintTransform / hitTestChildren pairing: a header is
      // painted somewhere other than its layout offset, and if only one of the
      // two accounts for that, taps land in the wrong place.
      var tapped = -1;
      final controller = TournamentBracketController();
      addTearDown(controller.dispose);

      tester.view
        ..physicalSize = const Size(viewportWidth, viewportHeight)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: TournamentBracket<TestMatch>(
            controller: controller,
            rounds: uniformDraw,
            itemBuilder: (context, match) =>
                SizedBox(height: match.height, child: Text(match.label)),
            headerBuilder: (context, round) => GestureDetector(
              onTap: () => tapped = round,
              child: Container(color: const Color(0xFFEEEEEE), height: 28),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      controller.verticalScrollController.jumpTo(300);
      await tester.pump();

      // Tap where the header is now painted — the top of the viewport.
      await tester.tapAt(const Offset(60, 14));
      await tester.pump();

      expect(tapped, 0);
    });

    testWidgets('leave no header inset when headerBuilder is omitted', (
      tester,
    ) async {
      await pumpBracket(tester, rounds: uniformDraw, withHeaders: false);

      expect(bracketOf(tester).cardRects.first.first.top, 16);
      expect(find.text('H0'), findsNothing);
    });
  });
}
