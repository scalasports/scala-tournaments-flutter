import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scala_tournaments/scala_tournaments.dart';

import 'bracket_test_harness.dart';

void main() {
  Future<TournamentBracketController> pumpGolden(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(viewportWidth, viewportHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final controller = TournamentBracketController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ColoredBox(
          color: const Color(0xFFF7F7F7),
          child: TournamentBracket<TestMatch>(
            controller: controller,
            rounds: uniformDraw,
            headerBackgroundColor: const Color(0xEBF7F7F7),
            itemBuilder: (context, match) => Container(
              height: match.height,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFE3E3E3)),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            headerBuilder: (context, round) => const SizedBox(
              height: 28,
              width: 40,
              child: ColoredBox(color: Color(0xFF2F75EB)),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  group('goldens', () {
    testWidgets('first round', (tester) async {
      await pumpGolden(tester);
      await expectLater(
        find.byType(TournamentBracket<TestMatch>),
        matchesGoldenFile('goldens/bracket_first_round.png'),
      );
    });

    testWidgets('mid draw', (tester) async {
      final controller = await pumpGolden(tester);
      unawaited(controller.animateToRound(1));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(TournamentBracket<TestMatch>),
        matchesGoldenFile('goldens/bracket_mid_draw.png'),
      );
    });

    testWidgets('semi finals gathered', (tester) async {
      final controller = await pumpGolden(tester);
      unawaited(controller.animateToRound(2));
      await tester.pumpAndSettle();

      // The motivating case: laid out, the two semi-finals sit further apart
      // than the viewport is tall and only one can ever be on screen. Gathered
      // they read as a pair, centred below the header band.
      await expectLater(
        find.byType(TournamentBracket<TestMatch>),
        matchesGoldenFile('goldens/bracket_semi_finals.png'),
      );
    });

    testWidgets('final', (tester) async {
      final controller = await pumpGolden(tester);
      unawaited(controller.animateToRound(3));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(TournamentBracket<TestMatch>),
        matchesGoldenFile('goldens/bracket_final.png'),
      );
    });
  });
}
