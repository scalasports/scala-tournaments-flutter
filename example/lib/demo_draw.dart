import 'demo_match.dart';

/// A full 32-draw: 16 first-round matches halving to a single final.
///
/// Card heights are deliberately mixed — singles against doubles, played
/// against upcoming — because fixed-height cards would silently hide every bug
/// in the layout pass. Winners alternate between the home and the away slot so
/// the layout is never quietly relying on one side always advancing.
const List<List<DemoMatch>> demoDraw = [
  [
    DemoMatch(
      home: ['R. Federer'],
      away: ['R. Nadal'],
      homeScore: [6, 7],
      awayScore: [3, 6],
    ),
    DemoMatch(
      home: ['A. Murray'],
      away: ['A. Zverev'],
      homeScore: [6, 3, 4],
      awayScore: [4, 6, 6],
    ),
    DemoMatch(
      home: ['J. Sinner', 'L. Sonego'],
      away: ['M. Pavic', 'N. Mektic'],
      homeScore: [6, 6],
      awayScore: [2, 4],
    ),
    DemoMatch(
      home: ['C. Alcaraz', 'M. Granollers'],
      away: ['R. Ram', 'J. Salisbury'],
      homeScore: [7, 6],
      awayScore: [6, 4],
    ),
    DemoMatch(
      home: ['N. Djokovic'],
      away: ['D. Thiem'],
      homeScore: [6, 6],
      awayScore: [1, 3],
    ),
    DemoMatch(
      home: ['M. Berrettini'],
      away: ['S. Tsitsipas'],
      homeScore: [6, 6, 2],
      awayScore: [3, 7, 6],
    ),
    DemoMatch(
      home: ['D. Medvedev', 'A. Rublev'],
      away: ['K. Krawietz', 'T. Puetz'],
      homeScore: [6, 7],
      awayScore: [4, 5],
    ),
    DemoMatch(
      home: ['M. Ebden', 'R. Bopanna'],
      away: ['H. Hurkacz', 'J. Draper'],
      homeScore: [6, 4, 3],
      awayScore: [4, 6, 6],
    ),
    DemoMatch(
      home: ['T. Fritz'],
      away: ['N. Kyrgios'],
      homeScore: [7, 6],
      awayScore: [5, 4],
    ),
    DemoMatch(
      home: ['D. Shapovalov'],
      away: ['B. Shelton'],
      homeScore: [3, 6, 6],
      awayScore: [6, 4, 7],
    ),
    DemoMatch(
      home: ['C. Ruud'],
      away: ['A. Fils'],
      homeScore: [6, 6],
      awayScore: [3, 2],
    ),
    DemoMatch(
      home: ['J. Lehecka'],
      away: ['A. de Minaur'],
      homeScore: [2, 6],
      awayScore: [6, 7],
    ),
    DemoMatch(
      home: ['G. Dimitrov', 'F. Cobolli'],
      away: ['W. Koolhof', 'N. Skupski'],
      homeScore: [6, 6],
      awayScore: [4, 3],
    ),
    DemoMatch(
      home: ['M. Gonzalez', 'A. Molteni'],
      away: ['K. Khachanov', 'A. Bublik'],
      homeScore: [6, 4, 2],
      awayScore: [3, 6, 6],
    ),
    DemoMatch(
      home: ['L. Musetti'],
      away: ['T. Paul'],
      homeScore: [6, 6],
      awayScore: [4, 4],
    ),
    DemoMatch(
      home: ['F. Auger-Aliassime'],
      away: ['F. Tiafoe'],
      homeScore: [6, 3],
      awayScore: [7, 6],
    ),
  ],
  [
    DemoMatch(
      home: ['R. Federer'],
      away: ['A. Zverev'],
      homeScore: [6, 6],
      awayScore: [4, 3],
    ),
    DemoMatch(
      home: ['J. Sinner', 'L. Sonego'],
      away: ['C. Alcaraz', 'M. Granollers'],
      homeScore: [7, 4, 6],
      awayScore: [6, 6, 3],
    ),
    DemoMatch(
      home: ['N. Djokovic'],
      away: ['S. Tsitsipas'],
      homeScore: [6, 7],
      awayScore: [2, 5],
    ),
    DemoMatch(
      home: ['D. Medvedev', 'A. Rublev'],
      away: ['H. Hurkacz', 'J. Draper'],
      homeScore: [3, 6, 7],
      awayScore: [6, 4, 6],
    ),
    DemoMatch(
      home: ['T. Fritz'],
      away: ['B. Shelton'],
      homeScore: [6, 6],
      awayScore: [3, 4],
    ),
    DemoMatch(
      home: ['C. Ruud'],
      away: ['A. de Minaur'],
      homeScore: [4, 6, 6],
      awayScore: [6, 3, 2],
    ),
    DemoMatch(
      home: ['G. Dimitrov', 'F. Cobolli'],
      away: ['K. Khachanov', 'A. Bublik'],
      homeScore: [6, 6],
      awayScore: [7, 7],
    ),
    DemoMatch(
      home: ['L. Musetti'],
      away: ['F. Tiafoe'],
      homeScore: [7, 6],
      awayScore: [6, 4],
    ),
  ],
  [
    DemoMatch(
      home: ['R. Federer'],
      away: ['J. Sinner', 'L. Sonego'],
      homeScore: [6, 4, 6],
      awayScore: [4, 6, 2],
    ),
    DemoMatch(
      home: ['N. Djokovic'],
      away: ['H. Hurkacz', 'J. Draper'],
      homeScore: [6, 6],
      awayScore: [4, 2],
    ),
    DemoMatch(
      home: ['T. Fritz'],
      away: ['C. Ruud'],
      homeScore: [4, 6, 7],
      awayScore: [6, 3, 6],
    ),
    DemoMatch(
      home: ['K. Khachanov', 'A. Bublik'],
      away: ['L. Musetti'],
    ),
  ],
  [
    DemoMatch(
      home: ['R. Federer'],
      away: ['N. Djokovic'],
      homeScore: [7, 6],
      awayScore: [6, 4],
    ),
    DemoMatch(home: ['T. Fritz'], away: ['TBD']),
  ],
  [
    DemoMatch(home: ['R. Federer'], away: ['TBD']),
  ],
];
