import 'package:example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the playground renders a bracket and moves through it', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(393, 852)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();

    expect(find.text('R. Federer'), findsWidgets);
    expect(find.text('R16'), findsWidgets);

    await tester.tap(find.text('SF').first);
    await tester.pumpAndSettle();

    // Tapping a chip carries the viewer to that round, semi-finalists and all.
    expect(find.text('T. Fritz'), findsWidgets);
  });
}
