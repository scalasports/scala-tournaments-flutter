import 'package:flutter_test/flutter_test.dart';
import 'package:scala_tournaments/src/rendering/connector_geometry.dart';

import 'bracket_test_harness.dart';

void main() {
  group('elbow connectors', () {
    testWidgets('land on the next card left edge at its measured centre', (
      tester,
    ) async {
      // Short feeders and tall targets, so the second target has to be pushed
      // down and its centre is no longer its feeders' midpoint.
      await pumpBracket(
        tester,
        rounds: [
          ...drawOf([4], height: 40),
          ...drawOf([2, 1], height: 200),
        ],
      );
      final bracket = bracketOf(tester);

      for (var r = 0; r < bracket.cardRects.length - 1; r++) {
        final targets = bracket.cardRects[r + 1];
        final segments = buildConnectorSegments(
          feeders: bracket.cardRects[r],
          targets: targets,
          gutterLeft: bracket.roundBounds[r].right,
          gutterRight: bracket.roundBounds[r + 1].left,
          spineFraction: 0.58,
        );

        for (var i = 0; i < targets.length; i++) {
          final stub = segments[i * 4 + 3];
          expect(stub.to.dx, targets[i].left);
          expect(stub.to.dy, targets[i].center.dy);
          expect(stub.from.dy, targets[i].center.dy);
        }
      }

      // The case this is really about: a target that was pushed clear of the
      // card above it, so the midpoint would have missed.
      final pushed = bracket.cardRects[1][1];
      final feederMidpoint =
          (bracket.cardRects[0][2].center.dy +
              bracket.cardRects[0][3].center.dy) /
          2;
      expect(pushed.center.dy, isNot(closeTo(feederMidpoint, 1)));
    });

    testWidgets('stay inside the gutter between two columns', (tester) async {
      await pumpBracket(tester, rounds: uniformDraw);
      final bracket = bracketOf(tester);

      for (var r = 0; r < bracket.cardRects.length - 1; r++) {
        final gutterLeft = bracket.roundBounds[r].right;
        final gutterRight = bracket.roundBounds[r + 1].left;
        expect(gutterRight - gutterLeft, 49);

        final segments = buildConnectorSegments(
          feeders: bracket.cardRects[r],
          targets: bracket.cardRects[r + 1],
          gutterLeft: gutterLeft,
          gutterRight: gutterRight,
          spineFraction: 0.58,
        );

        for (final segment in segments) {
          // Never over a card, so paint order against the cards is moot.
          expect(segment.from.dx, inInclusiveRange(gutterLeft, gutterRight));
          expect(segment.to.dx, inInclusiveRange(gutterLeft, gutterRight));
        }
      }
    });

    testWidgets('span the target as well as the two feeders', (tester) async {
      await pumpBracket(
        tester,
        rounds: [
          ...drawOf([4], height: 40),
          ...drawOf([2, 1], height: 200),
        ],
      );
      final bracket = bracketOf(tester);

      final segments = buildConnectorSegments(
        feeders: bracket.cardRects[0],
        targets: bracket.cardRects[1],
        gutterLeft: bracket.roundBounds[0].right,
        gutterRight: bracket.roundBounds[1].left,
        spineFraction: 0.58,
      );

      // Connector 1 feeds the pushed-down target, so its spine has to reach
      // further down than either feeder.
      final spine = segments[4 + 2];
      final target = bracket.cardRects[1][1];
      expect(spine.to.dy, greaterThanOrEqualTo(target.center.dy));
      expect(spine.from.dy, lessThanOrEqualTo(bracket.cardRects[0][2].center.dy));
    });

    testWidgets('place the spine at the given fraction across the gutter', (
      tester,
    ) async {
      await pumpBracket(tester, rounds: uniformDraw);
      final bracket = bracketOf(tester);
      final gutterLeft = bracket.roundBounds[0].right;

      final segments = buildConnectorSegments(
        feeders: bracket.cardRects[0],
        targets: bracket.cardRects[1],
        gutterLeft: gutterLeft,
        gutterRight: bracket.roundBounds[1].left,
        spineFraction: 0.58,
      );

      expect(segments.first.to.dx, closeTo(gutterLeft + 49 * 0.58, 0.01));
    });
  });
}
