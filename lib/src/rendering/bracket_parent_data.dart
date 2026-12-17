import 'package:flutter/rendering.dart';

class BracketParentData extends ContainerBoxParentData<RenderBox> {
  int round = 0;

  /// Position within the round. Compaction moves a card by round and index, so
  /// paint and hit-testing need both to find its effective rect.
  int index = 0;

  bool isHeader = false;
}
