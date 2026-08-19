import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scala_tournaments/scala_tournaments.dart';
import 'package:scala_tournaments/src/rendering/bracket_canvas.dart';
import 'package:scala_tournaments/src/rendering/render_bracket.dart';

/// The tests define their own match type, exactly as the example app does. If
/// the package needed anything richer than this, it would not be standalone.
class TestMatch {
  const TestMatch(this.label, {this.height = 142});

  final String label;
  final double height;
}

const double viewportWidth = 393;
const double viewportHeight = 614;

/// Reference geometry for a 16-draw of uniform 142px cards in a 393 x 614
/// viewport, with cards clearing the 28px pinned header.
const double roundWidth = viewportWidth * 0.695;
const double firstCardTop = 16 + 28;

List<List<TestMatch>> drawOf(List<int> sizes, {double height = 142}) => [
  for (var r = 0; r < sizes.length; r++)
    [
      for (var i = 0; i < sizes[r]; i++) TestMatch('r${r}m$i', height: height),
    ],
];

/// A 16-draw: eight first-round matches halving to a single final.
List<List<TestMatch>> get uniformDraw => drawOf([8, 4, 2, 1]);

Future<TournamentBracketController> pumpBracket(
  WidgetTester tester, {
  required List<List<TestMatch>> rounds,
  TournamentBracketController? controller,
  bool withHeaders = true,
  bool compactRounds = true,
  Size viewport = const Size(viewportWidth, viewportHeight),
}) async {
  tester.view
    ..physicalSize = viewport
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final bracketController = controller ?? TournamentBracketController();
  addTearDown(bracketController.dispose);

  await tester.pumpWidget(
    MaterialApp(
      home: TournamentBracket<TestMatch>(
        controller: bracketController,
        rounds: rounds,
        compactRounds: compactRounds,
        itemBuilder: (context, match) => SizedBox(
          height: match.height,
          child: Text(match.label),
        ),
        headerBuilder: withHeaders ? (context, round) => Text('H$round') : null,
      ),
    ),
  );
  await tester.pumpAndSettle();

  return bracketController;
}

RenderBracket bracketOf(WidgetTester tester) =>
    tester.renderObject<RenderBracket>(find.byType(BracketCanvas));
