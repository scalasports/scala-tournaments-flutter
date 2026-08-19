import 'package:flutter/material.dart';
import 'package:scala_tournaments/scala_tournaments.dart';

import 'demo_draw.dart';
import 'demo_match.dart';
import 'round_chip.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Scala Tournaments',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2F75EB)),
      scaffoldBackgroundColor: const Color(0xFFF7F7F7),
    ),
    home: const BracketPlaygroundScreen(),
  );
}

class BracketPlaygroundScreen extends StatefulWidget {
  const BracketPlaygroundScreen({super.key});

  @override
  State<BracketPlaygroundScreen> createState() =>
      _BracketPlaygroundScreenState();
}

class _BracketPlaygroundScreenState extends State<BracketPlaygroundScreen> {
  static const _labels = ['R32', 'R16', 'QF', 'SF', 'F'];

  double _roundFraction = 0.695;
  double _roundGap = 49;
  double _pairGap = 29;
  double _groupGap = 52;
  bool _showHeaders = true;
  bool _compactRounds = true;
  bool _showControls = false;

  late TournamentBracketController _controller = _createController();

  TournamentBracketController _createController() =>
      TournamentBracketController(
        roundFraction: _roundFraction,
        roundGap: _roundGap,
      );

  /// [TournamentBracketController.roundFraction] and friends are final, so the
  /// playground swaps the whole controller when they change. The old one is
  /// disposed a frame later, once its scroll controllers have detached.
  void _rebuildController() {
    final previous = _controller;
    setState(() => _controller = _createController());
    WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tournament bracket'),
        backgroundColor: theme.colorScheme.surface,
        actions: [
          IconButton(
            icon: Icon(_showControls ? Icons.tune : Icons.tune_outlined),
            onPressed: () => setState(() => _showControls = !_showControls),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: ValueListenableBuilder<int>(
              valueListenable: _controller.round,
              builder: (context, activeRound, _) => Row(
                spacing: 8,
                children: [
                  for (var r = 0; r < demoDraw.length; r++)
                    RoundChip(
                      label: _labels[r],
                      isSelected: r == activeRound,
                      onPressed: () => _controller.animateToRound(r),
                    ),
                ],
              ),
            ),
          ),
          if (_showControls)
            PlaygroundControls(
              roundFraction: _roundFraction,
              roundGap: _roundGap,
              pairGap: _pairGap,
              groupGap: _groupGap,
              showHeaders: _showHeaders,
              compactRounds: _compactRounds,
              onRoundFractionChanged: (value) {
                _roundFraction = value;
                _rebuildController();
              },
              onRoundGapChanged: (value) {
                _roundGap = value;
                _rebuildController();
              },
              onPairGapChanged: (value) => setState(() => _pairGap = value),
              onGroupGapChanged: (value) => setState(() => _groupGap = value),
              onShowHeadersChanged: (value) =>
                  setState(() => _showHeaders = value),
              onCompactRoundsChanged: (value) =>
                  setState(() => _compactRounds = value),
            ),
          Expanded(
            child: TournamentBracket<DemoMatch>(
              controller: _controller,
              rounds: demoDraw,
              pairGap: _pairGap,
              groupGap: _groupGap,
              compactRounds: _compactRounds,
              headerBackgroundColor: const Color(0xEBF7F7F7),
              itemBuilder: (context, match) => DemoMatchCard(
                match: match,
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${match.home.join(' / ')} v ${match.away.join(' / ')}',
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                ),
              ),
              headerBuilder: _showHeaders
                  ? (context, round) => Text(
                      _labels[round].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.66,
                        color: Color(0xFFAAAAAA),
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class PlaygroundControls extends StatelessWidget {
  const PlaygroundControls({
    required this.roundFraction,
    required this.roundGap,
    required this.pairGap,
    required this.groupGap,
    required this.showHeaders,
    required this.compactRounds,
    required this.onRoundFractionChanged,
    required this.onRoundGapChanged,
    required this.onPairGapChanged,
    required this.onGroupGapChanged,
    required this.onShowHeadersChanged,
    required this.onCompactRoundsChanged,
    super.key,
  });

  final double roundFraction;
  final double roundGap;
  final double pairGap;
  final double groupGap;
  final bool showHeaders;
  final bool compactRounds;
  final ValueChanged<double> onRoundFractionChanged;
  final ValueChanged<double> onRoundGapChanged;
  final ValueChanged<double> onPairGapChanged;
  final ValueChanged<double> onGroupGapChanged;
  final ValueChanged<bool> onShowHeadersChanged;
  final ValueChanged<bool> onCompactRoundsChanged;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(horizontal: 16),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PlaygroundSlider(
            label: 'roundFraction',
            value: roundFraction,
            min: 0.4,
            max: 1,
            onChanged: onRoundFractionChanged,
          ),
          PlaygroundSlider(
            label: 'roundGap',
            value: roundGap,
            min: 16,
            max: 96,
            onChanged: onRoundGapChanged,
          ),
          PlaygroundSlider(
            label: 'pairGap',
            value: pairGap,
            min: 0,
            max: 80,
            onChanged: onPairGapChanged,
          ),
          PlaygroundSlider(
            label: 'groupGap',
            value: groupGap,
            min: 0,
            max: 120,
            onChanged: onGroupGapChanged,
          ),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('headerBuilder'),
            value: showHeaders,
            onChanged: onShowHeadersChanged,
          ),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('compactRounds'),
            value: compactRounds,
            onChanged: onCompactRoundsChanged,
          ),
        ],
      ),
    ),
  );
}

class PlaygroundSlider extends StatelessWidget {
  const PlaygroundSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    super.key,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 104,
        child: Text(label, style: Theme.of(context).textTheme.labelSmall),
      ),
      Expanded(
        child: Slider(value: value, min: min, max: max, onChanged: onChanged),
      ),
      SizedBox(
        width: 44,
        child: Text(
          value.toStringAsFixed(value < 2 ? 3 : 0),
          textAlign: TextAlign.end,
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ),
    ],
  );
}
