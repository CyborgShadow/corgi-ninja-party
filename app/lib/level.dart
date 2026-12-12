// Levels are stitched together from small hand-drawn chunks, picked by a seeded
// random generator, so every level is fresh but always fair. The same seed gives
// the same level on every platform.
//
// Chunk legend (rows are drawn top to bottom; the bottom row is y = 0):
//   #  ground            =  wooden ledge (jump up through it, stand on top)
//   o  treat             *  possible party hat spot (3 per level become hats)
//   H  heart             S  bouncy drum
//   U  ninja: high stars (duck!)       L  ninja: low stars (jump!)
//   N  ninja: takes turns, high then low
//   R  ninja on patrol (walks back and forth, no stars)
//   C  checkpoint        G  party gate (the goal)
//   B  wiener dog boss (only in the boss arena of each world's last level)
import 'dart:math' as math;

/// Mulberry32: tiny seeded random generator (exact on native and web).
class Rng {
  int s;
  Rng(int seed) : s = seed & 0xFFFFFFFF;
  double call() {
    s = (s + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = s;
    t = _imul(t ^ (t >> 15), t | 1);
    t ^= (t + _imul(t ^ (t >> 7), t | 61)) & 0xFFFFFFFF;
    return ((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296;
  }

  int below(int n) => (call() * n).floor();

  /// 32-bit multiply in 16-bit halves: web ints are doubles and lose low bits.
  static int _imul(int a, int b) {
    final al = a & 0xFFFF, ah = (a >> 16) & 0xFFFF, bl = b & 0xFFFF, bh = (b >> 16) & 0xFFFF;
    return (al * bl + ((((ah * bl + al * bh) & 0xFFFF) << 16) & 0xFFFFFFFF)) & 0xFFFFFFFF;
  }
}

double Function() mulberry(int seed) => Rng(seed).call;

class Chunk {
  final String name;
  final int diff; // 1 (gentle) .. 5
  final List<String> rows;
  const Chunk(this.name, this.diff, this.rows);
  int get width => rows.first.length;
}

const chunkRows = 9;

const startChunk = Chunk('start', 0, [
  '........', '........', '........', '........', '........', '........', '........', //
  '########', '########',
]);
const checkChunk = Chunk('check', 0, [
  '......', '......', '......', '......', '......', '......', '..C...', //
  '######', '######',
]);
const goalChunk = Chunk('goal', 0, [
  '................', '................', '................', '................', '................',
  '................', '..o.o.o..G......', //
  '################', '################',
]);

/// The boss arena at the end of levels 5, 10 and 15: flat ground to run on, a
/// checkpoint at the door and two low ledges to hop onto. The wiener dog hops in
/// when you arrive and the way on stays shut until he's had enough boops.
const arenaChunk = Chunk('arena', 0, [
  '........................',
  '........................',
  '........................',
  '........................',
  '........................',
  '......===.........===...',
  '.C..............B.......', //
  '########################', '########################',
]);

const chunks = [
  Chunk('meadow', 1, [
    '..........', '..........', '..........', '..........', '.....*....', '....===...', '.o.o....o.', //
    '##########', '##########',
  ]),
  Chunk('hop', 1, [
    '........', '........', '........', '........', '...ooo..', '........', '........', //
    '###..###', '###..###',
  ]),
  Chunk('step', 1, [
    '............', '............', '............', '............', '.....*......', '....#####...', '..o.#####.o.', //
    '############', '############',
  ]),
  Chunk('duck', 1, [
    '............', '............', '............', '............', '............', '.......*....', '.o.o.o....U.', //
    '############', '############',
  ]),
  Chunk('jump', 1, [
    '............', '............', '............', '............', '............', '............', '..o..o....L.', //
    '############', '############',
  ]),
  Chunk('rest', 1, [
    '.........', '.........', '.........', '.........', '....H....', '...===...', '.........', //
    '#########', '#########',
  ]),
  Chunk('patrol', 2, [
    '.............', '.............', '.............', '.............', '.............', '.....ooo.....', '.........R...', //
    '#############', '#############',
  ]),
  Chunk('hilltop', 2, [
    '..............', '..............', '..............', '..............', '.........N....', '........#####.', '..o.o...#####.', //
    '##############', '##############',
  ]),
  Chunk('bigpit', 2, [
    '..........', '..........', '..........', '....oo....', '...o..o...', '..........', '..........', //
    '###...####', '###...####',
  ]),
  Chunk('drum', 2, [
    '............', '............', '....*.......', '...=====....', '............', '............', '.o.S....o...', //
    '############', '############',
  ]),
  Chunk('hatpit', 2, [
    '..........', '..........', '..........', '..........', '....*.....', '..........', '..........', //
    '###...####', '###...####',
  ]),
  Chunk('ledges', 3, [
    '..........', '..........', '.....*....', '....==....', '..........', '.==....==.', '..........', //
    '##########', '##########',
  ]),
  Chunk('perch', 3, [
    '.............', '.............', '.........U...', '........###..', '.....*.......', '....===......', '.............', //
    '#############', '#############',
  ]),
  Chunk('twogaps', 3, [
    '.............', '.............', '.............', '.............', '.............', '...o.....o...', '.............', //
    '###..###...##', '###..###...##',
  ]),
  Chunk('starjump', 3, [
    '.............', '.............', '.............', '.............', '.............', '.............', '.o.o......N..', //
    '#####..######', '#####..######',
  ]),
  Chunk('shelf', 3, [
    '..............', '..............', '..............', '..............', '.....R..*.....', '....======....', '.o..........o.', //
    '##############', '##############',
  ]),
  Chunk('pair', 3, [
    '..............', '..............', '..............', '..............', '..............', '..............', '.....U......N.', //
    '##############', '##############',
  ]),
  Chunk('crossfire', 4, [
    '................',
    '................',
    '................',
    '.........*......',
    '........===.....',
    '................',
    '..U..........L..', //
    '################', '################',
  ]),
  Chunk('tower', 4, [
    '............', '......N.....', '.....===....', '............', '..===....*..', '............', '.......===..', //
    '############', '############',
  ]),
  Chunk('drumgap', 4, [
    '..............', '..............', '..............', '.....ooo......', '..............', '..............', '...S..........', //
    '####.....#####', '####.....#####',
  ]),
  Chunk('upstairs', 5, [
    '................',
    '................',
    '................',
    '................',
    '...........U....',
    '.......=====....',
    '.o.o.........L..', //
    '################', '################',
  ]),
  Chunk('dojo', 5, [
    '................',
    '................',
    '................',
    '................',
    '................',
    '.....===........',
    '...........N....', //
    '################', '################',
  ]),
  // ---- More chunks for the bigger world map (appended so older picks keep their index).
  Chunk('picnic', 1, [
    '..........', '..........', '..........', '..........', '....*.....', '...o.o....', '.o......o.', //
    '##########', '##########',
  ]),
  Chunk('bumps', 1, [
    '................',
    '................',
    '................',
    '................',
    '........*.......',
    '....o...........',
    '.o..##..##o...L.', //
    '################', '################',
  ]),
  Chunk('puddles', 1, [
    '..........', '..........', '..........', '.....*....', '..........', '..o...o...', '..........', //
    '##.###.###', '##.###.###',
  ]),
  Chunk('benches', 1, [
    '................',
    '................',
    '................',
    '..........*.....',
    '................',
    '...oo....oo.....',
    '..===....===..U.', //
    '################', '################',
  ]),
  Chunk('stairs', 1, [
    '..............', '......*.......', '..............', '....o.........', '......##......', '....######....', '.o##########..', //
    '##############', '##############',
  ]),
  Chunk('pillars', 2, [
    '..............', '..............', '......*.......', '..............', '...oo...oo....', '..............', '.....###......', //
    '###..###..####', '###..###..####',
  ]),
  Chunk('lookout', 2, [
    '................',
    '................',
    '................',
    '.........*......',
    '.......R........',
    '.....=======....',
    '.o.o.........o..', //
    '################', '################',
  ]),
  Chunk('drumhop', 2, [
    '..................',
    '........*.........',
    '.......ooo........',
    '......=====.......',
    '............oo....',
    '............===...',
    '.o.S..............', //
    '##################', '##################',
  ]),
  Chunk('canopy', 2, [
    '...............', '...............', '.......*.......', '......o..o.....', '......####.....', '...............', '.o###..o..o..U.', //
    '###############', '###############',
  ]),
  Chunk('climb', 2, [
    '................',
    '..........*.....',
    '..........oo....',
    '.........===....',
    '.....oo.........',
    '.....===........',
    '.o.o........L...', //
    '################', '################',
  ]),
  Chunk('boing', 2, [
    '....................',
    '......o......*......',
    '.....o.o....o.o.....',
    '....................',
    '....................',
    '....................',
    '.o.S......S.......o.', //
    '####################', '####################',
  ]),
  Chunk('ridge', 3, [
    '...............', '...............', '.......*.......', '......o.o......', '...............', '...###...###...', '...###...###...', //
    '######...######', '######...######',
  ]),
  Chunk('treetops', 3, [
    '..................',
    '............*.....',
    '...........ooo....',
    '...........===....',
    '.......oo.........',
    '....oo.===........',
    '.o..............R.', //
    '####..############', '####..############',
  ]),
  Chunk('castle', 3, [
    '......*.......', '..............', '........L.....', '.....####.....', '...o.####.....', '..#########...', '..#########...', //
    '##############', '##############',
  ]),
  Chunk('islands', 3, [
    '...............', '...............', '...............', '.......*.......', '...o.o...o.o...', '...............', '...............', //
    '###...###...###', '###...###...###',
  ]),
  Chunk('stepdance', 3, [
    '......................',
    '......................',
    '......................',
    '.........*............',
    '......................',
    '........ooo......U....',
    '.....L......#######...', //
    '######################', '######################',
  ]),
  Chunk('oasis', 3, [
    '..............', '.........*....', '..............', '........===...', '....H.........', '...===........', '.o..o....o..o.', //
    '##############', '##############',
  ]),
  Chunk('hillpup', 3, [
    '....................',
    '............*.......',
    '....................',
    '....................',
    '....oo......R.......',
    '........########....',
    '.o......########..o.', //
    '####..##############', '####..##############',
  ]),
  Chunk('fort', 4, [
    '....................',
    '....................',
    '..........*.........',
    '....................',
    '...........o........',
    '..........##........',
    '.o....L...##....U...', //
    '####################', '####################',
  ]),
  Chunk('doublebounce', 4, [
    '.....................',
    '......o.......*......',
    '.....o.o.....o.o.....',
    '.....................',
    '.....................',
    '.....................',
    '...S.......S.........', //
    '####....####.....####', '####....####.....####',
  ]),
  Chunk('ledgeway', 4, [
    '......................',
    '......................',
    '...........*..........',
    '..........ooo.....*...',
    '....oo...=====........',
    '...====.........====..',
    '.o.....R.........R....', //
    '######################', '######################',
  ]),
  Chunk('clifftop', 4, [
    '..........*.........',
    '........oo..........',
    '....o.o.............',
    '....####..####......',
    '....####..####......',
    '..######..####......',
    '..######..####...o..', //
    '########..##########', '########..##########',
  ]),
  Chunk('lanterns', 4, [
    '....................',
    '....................',
    '.........*..........',
    '....................',
    '...oo..oo...oo......',
    '..====.====.====....',
    '.o..............N...', //
    '####################', '####################',
  ]),
  Chunk('summit', 5, [
    '.........................',
    '...................*.....',
    '...............oo........',
    '.........oo..............',
    '...oo............####....',
    '...........####..####....',
    '.....####..####..####.o..', //
    '###..####..####..########', '###..####..####..########',
  ]),
  Chunk('starwall', 5, [
    '........................',
    '........................',
    '...........*............',
    '........................',
    '...........o.......L....',
    '..........##...######...',
    '.o....N...##...######...', //
    '########################', '########################',
  ]),
  Chunk('drumdojo', 5, [
    '......................',
    '.......*..............',
    '......oo..R...........',
    '.....=======..........',
    '......................',
    '......................',
    '..S.............N.....', //
    '######################', '######################',
  ]),
];

/// What kind of thing sits on a tile in a built level.
enum Thing { treat, hat, heart, drum, ninjaHigh, ninjaLow, ninjaBoth, ninjaPatrol, checkpoint, gate, boss }

class Spot {
  final Thing thing;
  final int x, y;
  const Spot(this.thing, this.x, this.y);
}

/// Tile codes in [Level.tiles].
const tEmpty = 0, tGround = 1, tLedge = 2;

class Level {
  final int width;
  static const height = 13; // chunks are 9 rows; the rest is sky
  final List<int> tiles; // width * height, index y * width + x
  final List<Spot> spots;
  final List<String> pieces; // chunk names, for tests and debugging

  /// The boss arena's left and right edges in tiles (-1 when there is none).
  final int arenaL, arenaR;

  /// Which dog in the breed list is the boss here (stage n brings breeds[n]).
  final int bossBreed;
  Level(this.width, this.tiles, this.spots, this.pieces, {this.arenaL = -1, this.arenaR = -1, this.bossBreed = 4});

  int at(int x, int y) {
    if (x < 0 || x >= width) return tGround; // side walls
    if (y < 0 || y >= height) return tEmpty;
    return tiles[y * width + x];
  }

  bool solid(int x, int y) => at(x, y) == tGround;

  /// Height of the ground top in column x (or -1 over a pit).
  int groundTop(int x) {
    for (var y = height - 1; y >= 0; y--) {
      if (at(x, y) != tEmpty) return y + 1;
    }
    return -1;
  }

  /// Turns chunk names into a level (used by tests to try one chunk alone).
  static Level build(List<Chunk> parts, {int seed = 1, int bossBreed = 4}) {
    final width = parts.fold<int>(0, (a, c) => a + c.width);
    final tiles = List<int>.filled(width * height, tEmpty);
    final spots = <Spot>[];
    final hatSpots = <Spot>[];
    var x0 = 0;
    var arenaL = -1, arenaR = -1;
    for (final c in parts) {
      if (c.name == arenaChunk.name) {
        arenaL = x0;
        arenaR = x0 + c.width;
      }
      for (var r = 0; r < chunkRows; r++) {
        final y = chunkRows - 1 - r;
        final row = c.rows[r];
        for (var i = 0; i < c.width; i++) {
          final x = x0 + i;
          final ch = row[i];
          switch (ch) {
            case '#':
              tiles[y * width + x] = tGround;
            case '=':
              tiles[y * width + x] = tLedge;
            case 'o':
              spots.add(Spot(Thing.treat, x, y));
            case '*':
              hatSpots.add(Spot(Thing.hat, x, y));
            case 'H':
              spots.add(Spot(Thing.heart, x, y));
            case 'S':
              spots.add(Spot(Thing.drum, x, y));
            case 'U':
              spots.add(Spot(Thing.ninjaHigh, x, y));
            case 'L':
              spots.add(Spot(Thing.ninjaLow, x, y));
            case 'N':
              spots.add(Spot(Thing.ninjaBoth, x, y));
            case 'R':
              spots.add(Spot(Thing.ninjaPatrol, x, y));
            case 'C':
              spots.add(Spot(Thing.checkpoint, x, y));
            case 'G':
              spots.add(Spot(Thing.gate, x, y));
            case 'B':
              spots.add(Spot(Thing.boss, x, y));
          }
        }
      }
      x0 += c.width;
    }
    // Exactly three party hats: spread the picks along the level. Unused spots
    // become treats. If the chunks offered too few, float extra hats over ground.
    final rng = Rng(seed * 31 + 7);
    final hats = <Spot>[];
    if (hatSpots.length >= 3) {
      final third = hatSpots.length / 3;
      for (var k = 0; k < 3; k++) {
        final lo = (k * third).floor(), hi = math.max(lo + 1, ((k + 1) * third).floor());
        hats.add(hatSpots[lo + rng.below(hi - lo)]);
      }
    } else {
      hats.addAll(hatSpots);
      var tries = 0;
      while (hats.length < 3 && tries++ < 200) {
        final x = 10 + rng.below(math.max(1, width - 26));
        final g = _groundTopRaw(tiles, width, x);
        if (g < 0 || hats.any((h) => (h.x - x).abs() < 6)) continue;
        if (spots.any((s) => s.x == x)) continue;
        hats.add(Spot(Thing.hat, x, g + 1));
      }
    }
    for (final s in hatSpots) {
      if (!hats.contains(s)) spots.add(Spot(Thing.treat, s.x, s.y));
    }
    spots.addAll(hats);
    return Level(width, tiles, spots, [for (final c in parts) c.name], arenaL: arenaL, arenaR: arenaR, bossBreed: bossBreed);
  }

  static int _groundTopRaw(List<int> tiles, int width, int x) {
    for (var y = height - 1; y >= 0; y--) {
      if (tiles[y * width + x] != tEmpty) return y + 1;
    }
    return -1;
  }
}

/// Ten worlds, ten stages each. A wiener dog boss waits at stage 5 and 10.
class World {
  final String name, blurb;
  const World(this.name, this.blurb);
}

const worlds = [
  World('Sunny Park', 'Ninja pups are hiding in the flower beds.'),
  World('Bamboo Grove', 'Ninja pups leap between the bamboo.'),
  World('Lantern Rooftops', 'The party is up on the rooftops tonight!'),
  World('Seaside Boardwalk', 'Sandcastles, seagulls and sneaky beach ninjas.'),
  World('Pumpkin Orchard', 'Crunchy leaves and pumpkins everywhere.'),
  World('Snowball Hills', 'Ninja pups in cozy scarves, out in the snow.'),
  World('Cactus Canyon', 'Warm red rocks and friendly cactus flowers.'),
  World('Mushroom Woods', 'Giant spotty mushrooms and glowing fireflies.'),
  World('Candy Clouds', 'Bounce across cotton candy clouds.'),
  World('Starlight Skyway', 'The biggest party of all, up among the stars!'),
];
const levelsPerWorld = 10;
const levelCount = 100;

/// How hard a level is (1..5), from its number (0..99).
int levelDiff(int n) => math.min(5, 1 + (n ~/ levelsPerWorld) + (n % levelsPerWorld) ~/ 4);

/// How many chunks long level n is (6..13).
int levelLength(int n) => 6 + (n % levelsPerWorld) ~/ 3 + math.min(n ~/ levelsPerWorld, 4);

/// Whether level n ends with a wiener dog boss: stage 5 and stage 10 of each world.
bool isBossLevel(int n) => n % 5 == 4;

/// Builds level n (0..99), or a daily dash when [daily] is a yyyymmdd seed.
/// The last level of each world ends in a boss arena (the daily dash never does).
Level makeLevel(int n, {int? daily}) {
  final seed = daily ?? (n * 7919 + 101);
  final rng = Rng(seed);
  final diff = daily != null ? 4 : levelDiff(n);
  final count = daily != null ? 12 : levelLength(n);
  final pool = [
    for (final c in chunks)
      if (c.diff <= diff) c,
  ];
  final parts = <Chunk>[startChunk];
  String? last;
  for (var k = 0; k < count; k++) {
    if (k > 0 && k % 3 == 0) parts.add(checkChunk);
    // Favor chunks near the level's difficulty, never the same one twice in a row.
    Chunk pick;
    var guard = 0;
    do {
      final near = rng() < .55
          ? [
              for (final c in pool)
                if (c.diff >= diff - 1) c,
            ]
          : pool;
      pick = near[rng.below(near.length)];
    } while (pick.name == last && guard++ < 20);
    // The first chunk of the first level is always a gentle one.
    if (n == 0 && daily == null && k == 0) pick = chunks.first;
    parts.add(pick);
    last = pick.name;
  }
  final boss = daily == null && isBossLevel(n);
  if (boss) parts.add(arenaChunk);
  parts.add(goalChunk);
  // Stage n brings breeds[n] home; the boss stages (n % 5 == 4) are wiener dogs.
  return Level.build(parts, seed: seed, bossBreed: boss ? n : 4);
}
