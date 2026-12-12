import 'dart:math' as math;

import 'package:corgi_ninja_party/dogs.dart';
import 'package:corgi_ninja_party/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bot.dart';

Level flat([String row = '..............................']) => Level.build([
  Chunk('t', 0, [
    '.' * row.length,
    '.' * row.length,
    '.' * row.length,
    '.' * row.length,
    '.' * row.length,
    '.' * row.length,
    row,
    '#' * row.length,
    '#' * row.length,
  ]),
]);

void run(Sim s, double secs) {
  for (var k = 0; k < (secs * 120).round(); k++) {
    s.step(1 / 120);
  }
}

void main() {
  test('rng matches known values (same on web and native)', () {
    final r = Rng(12345);
    final v = [for (var k = 0; k < 4; k++) (r() * 1e6).floor()];
    expect(v, [979728, 306752, 484205, 817934]);
  });

  test('hero stands on the ground and jumps about 2.8 tiles', () {
    final s = Sim(flat());
    run(s, .5);
    expect(s.hero.ground, true);
    expect(s.hero.y, 2);
    s.input.jump = true;
    var top = 0.0;
    for (var k = 0; k < 120; k++) {
      s.step(1 / 120);
      if (s.hero.y > top) top = s.hero.y;
    }
    expect(top - 2, inInclusiveRange(2.6, 3.0));
    run(s, 1);
    expect(s.hero.y, 2);
  });

  test('ducking dodges a high star, standing does not', () {
    for (final duck in [true, false]) {
      final s = Sim(flat('..........U...................'));
      s.input.duck = duck;
      run(s, 8);
      expect(s.hits, duck ? 0 : greaterThan(0), reason: 'duck=$duck');
    }
  });

  test('a low star needs a jump', () {
    final s = Sim(flat('..........L...................'));
    s.input.duck = true;
    run(s, 6);
    expect(s.hits, greaterThan(0));
  });

  test('jumping on a ninja boops it into a party pal', () {
    final s = Sim(flat('......R.......................'));
    s.hero.x = 6.5;
    s.hero.y = 5;
    s.hero.ground = false;
    run(s, 1);
    expect(s.pals, 1);
    expect(s.ninjas.single.gone, true);
    expect(s.hits, 0);
  });

  test('walking into a ninja bounces you off without hurting', () {
    final s = Sim(flat('......R.......................'));
    s.input.right = true;
    run(s, 3);
    expect(s.bonks, greaterThan(0));
    expect(s.hearts, s.rules.hearts);
  });

  test('falling in a pit costs a heart and puts you back on solid ground', () {
    final lv = Level.build([startChunk, chunks.firstWhere((c) => c.name == 'bigpit'), startChunk]);
    final s = Sim(lv);
    s.input.right = true;
    var fell = false;
    for (var k = 0; k < 600 && !fell; k++) {
      s.step(1 / 120);
      fell = s.takeEvents().any((e) => e.type == 'fall');
    }
    expect(fell, true);
    expect(s.hearts, s.rules.hearts - 1);
    expect(s.hero.y, 2);
    expect(s.hero.x, lessThan(11));
  });

  test('running out of hearts goes back to the checkpoint with full hearts', () {
    final s = Sim(flat('..C.......U...................'));
    s.input.right = true;
    run(s, 1);
    expect(s.posts.single.lit, true);
    s.input.right = false;
    run(s, 40);
    expect(s.oopsies, greaterThan(0));
    expect(s.hearts, greaterThan(0));
    expect(s.phase, Phase.play);
  });

  test('running into a wall stops the whole corgi (nose included) at the wall, and it can still hop up', () {
    final lv = Level.build([startChunk, chunks.firstWhere((c) => c.name == 'step'), startChunk]);
    final s = Sim(lv);
    s.input.right = true;
    run(s, 2);
    // The 2-high block starts at column 12; the body box (nose to tail) must end at it.
    expect(s.hero.x + heroW / 2, closeTo(12, .02));
    expect(s.hero.y, 2);
    s.input.jump = true;
    var onTop = false;
    for (var k = 0; k < 180 && !onTop; k++) {
      s.step(1 / 120);
      onTop = s.hero.ground && s.hero.y == 4;
    }
    expect(onTop, true);
  });

  test('a corgi that lands with its tail a hair inside a step can still walk both ways', () {
    final lv = Level.build([startChunk, chunks.firstWhere((c) => c.name == 'step'), startChunk]);
    final s = Sim(lv);
    // Stand on the low ground with the nose .04 inside the 2-high block at column 12.
    s.hero
      ..x = 12 - heroW / 2 + .04
      ..y = 2
      ..vx = 0
      ..vy = 0
      ..ground = true;
    final x0 = s.hero.x;
    s.input.left = true;
    run(s, .3);
    expect(s.hero.x, lessThan(x0 - .5), reason: 'walks away from the step');
    s.input.left = false;
    s.input.right = true;
    run(s, 1);
    expect(s.hero.x + heroW / 2, lessThanOrEqualTo(12.001), reason: 'still stopped by the step');
  });

  test('every chunk starts and ends on standard ground', () {
    for (final c in [...chunks, startChunk, checkChunk, goalChunk, arenaChunk]) {
      expect(c.rows.length, chunkRows, reason: c.name);
      for (final r in c.rows) {
        expect(r.length, c.width, reason: c.name);
      }
      for (final col in [0, c.width - 1]) {
        expect(c.rows[7][col] + c.rows[8][col], '##', reason: '${c.name} col $col');
        for (var r = 0; r < 7; r++) {
          expect('#='.contains(c.rows[r][col]), false, reason: '${c.name} edge blocked');
        }
      }
    }
  });

  test('every chunk is fair for a small kid: short gaps, small steps, reachable goodies', () {
    for (final c in chunks) {
      final w = c.width;
      // Row r of a chunk is tile y = 8 - r; the ground top of a column is how
      // many '#' stack up from the bottom without a hole (0 over a pit).
      String at(int x, int y) => c.rows[chunkRows - 1 - y][x];
      final top = [
        for (var x = 0; x < w; x++)
          () {
            var y = 0;
            while (y < chunkRows && at(x, y) == '#') {
              y++;
            }
            return y;
          }(),
      ];
      for (var x = 0; x < w; x++) {
        expect(top[x] == 0 || top[x] >= 2, true, reason: '${c.name} col $x: ground is 2 rows deep');
      }
      expect(top.first, 2, reason: '${c.name} starts on standard ground');
      expect(top.last, 2, reason: '${c.name} ends on standard ground');

      // Gaps: at most 3 wide, or 5 with a bouncy drum right before. Steps: at
      // most 2 up, and at most 1 up across a gap.
      for (var x = 1; x < w; x++) {
        if (top[x] > 0 && top[x - 1] > 0) {
          expect(top[x] - top[x - 1], lessThanOrEqualTo(2), reason: '${c.name} col $x: step too tall');
        }
        if (top[x] == 0 && top[x - 1] > 0) {
          var e = x;
          while (top[e] == 0) {
            e++;
          }
          final gap = e - x;
          final drum = [x - 1, x - 2].any((d) => d >= 0 && top[d] > 0 && at(d, top[d]) == 'S');
          expect(gap, lessThanOrEqualTo(drum ? 5 : 3), reason: '${c.name} col $x: gap of $gap');
          expect(top[e] - top[x - 1], lessThanOrEqualTo(1), reason: '${c.name} col $x: climb after a gap');
        }
      }

      // Everything you can stand on (ground tops, ledges, floating blocks), as
      // runs of tiles, then which of them a corgi can get to from the left edge.
      final standable = <(int, int, int)>[]; // (left, right, top)
      for (var y = 1; y < chunkRows; y++) {
        var x = 0;
        while (x < w) {
          bool ok(int x) => '#='.contains(at(x, y - 1)) && (y >= chunkRows || !'#='.contains(at(x, y)));
          if (!ok(x)) {
            x++;
            continue;
          }
          final l = x;
          while (x < w && ok(x)) {
            x++;
          }
          standable.add((l, x - 1, y));
        }
      }
      bool hasDrum((int, int, int) s) => [for (var x = s.$1; x <= s.$2; x++) at(x, s.$3)].contains('S');
      final reach = <(int, int, int)>{standable.firstWhere((s) => s.$1 == 0)};
      for (var grew = true; grew;) {
        grew = false;
        for (final b in standable) {
          if (reach.contains(b)) continue;
          for (final a in reach.toList()) {
            final apart = math.max(b.$1 - a.$2, a.$1 - b.$2) - 1; // tiles between them
            final ok = (b.$3 - a.$3 <= 2 && apart <= 3) || (hasDrum(a) && b.$3 - a.$3 <= 5 && apart <= 6);
            if (ok) {
              reach.add(b);
              grew = true;
              break;
            }
          }
        }
      }
      expect(reach.any((s) => s.$2 == w - 1 && s.$3 == 2), true, reason: '${c.name}: the far side can be reached');

      // Treats, hats, hearts and ninjas: within a jump of somewhere you can stand.
      var ninjas = 0;
      for (var y = 0; y < chunkRows; y++) {
        for (var x = 0; x < w; x++) {
          final ch = at(x, y);
          if ('ULNR'.contains(ch)) {
            ninjas++;
            expect(y > 0 && '#='.contains(at(x, y - 1)), true, reason: '${c.name} ninja at $x,$y stands on something');
          }
          if (!'o*H'.contains(ch)) continue;
          final ok =
              reach.any((s) {
                if (x < s.$1 - 2 || x > s.$2 + 2) return false;
                final up = y - s.$3;
                return up >= 0 && up <= 3;
              }) ||
              reach.any((s) => hasDrum(s) && x >= s.$1 && x <= s.$2 + 8 && y - s.$3 <= 6);
          expect(ok, true, reason: '${c.name}: $ch at $x,$y is out of reach');
        }
      }
      if (c.diff <= 3) expect(ninjas, lessThanOrEqualTo(2), reason: '${c.name}: too many ninja pups for diff ${c.diff}');
    }
    // The newer chunks (after the first 22) all offer a party hat spot.
    for (final c in chunks.skip(22)) {
      expect(c.rows.join().contains('*'), true, reason: '${c.name} has a hat spot');
    }
    final names = chunks.map((c) => c.name).toSet();
    expect(names.length, chunks.length, reason: 'chunk names are unique');
  });

  test('the robot gets through every chunk on its own', () {
    for (final c in chunks) {
      for (final pace in Pace.values) {
        final r = botRun(Level.build([startChunk, c, goalChunk]), pace: pace, limit: 60);
        expect(r.won, true, reason: '${c.name} ${pace.name}: $r');
      }
    }
  });

  test('every level has three hats and a gate, and is the same each time', () {
    for (var n = 0; n < levelCount; n++) {
      final a = makeLevel(n), b = makeLevel(n);
      expect(a.pieces, b.pieces);
      expect(a.spots.where((s) => s.thing == Thing.hat).length, 3, reason: 'level $n');
      expect(a.spots.where((s) => s.thing == Thing.gate).length, 1);
    }
  });

  Sim arena({Pace pace = Pace.puppy}) {
    final s = Sim(Level.build([startChunk, arenaChunk, goalChunk]), pace: pace);
    return s;
  }

  test('boss levels have exactly one wiener dog boss, other levels and dailies none', () {
    for (var n = 0; n < levelCount; n++) {
      final lv = makeLevel(n);
      final bosses = lv.spots.where((s) => s.thing == Thing.boss).length;
      expect(bosses, n % 5 == 4 ? 1 : 0, reason: 'level ${n + 1}');
      if (n % 5 == 4) {
        expect(lv.pieces[lv.pieces.length - 2], 'arena');
        final s = Sim(lv);
        expect(s.boss!.breed, bossBreed[n ~/ 5]);
        expect(breedAt(s.boss!.breed).breed, 'Wiener dog');
      }
    }
    for (final day in [20261211, 20261212, 20270101]) {
      expect(makeLevel(0, daily: day).spots.any((s) => s.thing == Thing.boss), false);
    }
  });

  test('the boss hops in when you enter the arena', () {
    final s = arena();
    expect(s.boss!.state, BossState.waiting);
    s.input.right = true;
    var came = false;
    for (var k = 0; k < 240 && !came; k++) {
      s.step(1 / 120);
      came = s.takeEvents().any((e) => e.type == 'bossIn');
    }
    expect(came, true);
    expect(s.posts.single.lit, true);
    run(s, 1.2);
    expect(s.boss!.state, isNot(BossState.entering));
  });

  test('the hero cannot leave the arena before the boss is happy', () {
    final s = arena();
    final b = s.boss!;
    s.hero.x = b.arenaR - 3;
    s.input.right = true;
    for (var k = 0; k < 8 * 120; k++) {
      s.step(1 / 120);
      expect(s.hero.x, lessThanOrEqualTo(b.arenaR), reason: 'step $k');
    }
    expect(s.phase, Phase.play);
    expect(b.beaten, false);
  });

  test('ducking dodges a flying poop, standing does not', () {
    for (final duck in [true, false]) {
      final s = arena();
      final b = s.boss!;
      b.state = BossState.windup;
      b.timer = .01;
      b.shots = PoopKind.fly.index;
      s.hero.x = b.x - 5;
      b.facing = 1; // back to the hero
      s.input.duck = duck;
      final evs = <Ev>[];
      for (var k = 0; k < 4 * 120; k++) {
        s.step(1 / 120);
        evs.addAll(s.takeEvents());
      }
      expect(evs.where((e) => e.type == 'poop').first.n, PoopKind.fly.index);
      expect(s.hits, duck ? 0 : greaterThan(0), reason: 'duck=$duck');
    }
  });

  test('a rolling poop needs a jump and a hit costs one heart', () {
    final s = arena();
    final b = s.boss!;
    b.state = BossState.windup;
    b.timer = .01;
    b.shots = PoopKind.roll.index;
    b.facing = 1;
    s.hero.x = b.x - 5;
    s.input.duck = true;
    run(s, 4);
    expect(s.hits, 1);
    expect(s.hearts, s.rules.hearts - 1);
  });

  test('an arcing poop lands and goes splat', () {
    final s = arena();
    final b = s.boss!;
    b.state = BossState.windup;
    b.timer = .01;
    b.shots = PoopKind.arc.index;
    b.facing = 1;
    final aim = s.hero.x = b.x - 6;
    s.hero.hurt = 99; // let it land
    final evs = <Ev>[];
    for (var k = 0; k < 3 * 120; k++) {
      s.step(1 / 120);
      evs.addAll(s.takeEvents());
    }
    final splat = evs.firstWhere((e) => e.type == 'splat');
    expect(splat.y, 2);
    expect((splat.x - aim).abs(), lessThan(.5));
  });

  test('touching the boss side bonks without hurting', () {
    final s = arena();
    final b = s.boss!;
    b.state = BossState.pacing;
    b.timer = 99;
    s.hero.x = b.x - 3;
    s.input.right = true;
    run(s, 1.5);
    expect(s.bonks, greaterThan(0));
    expect(s.hits, 0);
    expect(b.hp, b.maxHp);
  });

  test('three boops on his back beat a Puppy boss and open the arena', () {
    final s = arena();
    final b = s.boss!;
    expect(b.maxHp, 3);
    b.state = BossState.pacing;
    b.timer = 99;
    final evs = <Ev>[];
    for (var k = 0; k < 3; k++) {
      expect(b.beaten, false);
      b.x = b.arenaL + 12.5; // clear of the ledges
      b.dashing = false;
      s.hero.x = b.x + .8; // anywhere along his long back
      s.hero.y = b.y + 2;
      s.hero.vx = 0;
      s.hero.vy = 0;
      s.hero.ground = false;
      var hit = false;
      for (var i = 0; i < 120 && !hit; i++) {
        s.step(1 / 120);
        final e = s.takeEvents();
        evs.addAll(e);
        hit = e.any((e) => e.type == 'bossHit');
      }
      expect(hit, true, reason: 'boop $k');
      if (k < 2) {
        expect(b.state, BossState.dizzy);
        // Dizzy: more boops right away don't count.
        s.hero.x = b.x;
        s.hero.y = b.y + 1;
        s.hero.vy = 0;
        s.hero.ground = false;
        run(s, .3);
        expect(b.hp, 2 - k);
        s.hero.x = b.arenaL + 1;
        run(s, 3);
        b.timer = 99;
      }
    }
    expect(b.hp, 0);
    expect(b.beaten, true);
    expect(evs.where((e) => e.type == 'bossDown').length, 1);
    expect(s.pals, 1);
    expect(s.hits, 0);
    s.input.right = true;
    run(s, 6);
    expect(s.phase, Phase.win);
  });

  test('Ninja bosses need five boops', () {
    expect(arena(pace: Pace.ninja).boss!.maxHp, 5);
    expect(Rules.puppy.poopSpeed, lessThan(Rules.ninja.poopSpeed));
    expect(Rules.puppy.bossGap, greaterThan(Rules.ninja.bossGap));
  });

  test('the robot finishes every level, both paces, and the daily dash', () {
    final rows = <String>[];
    for (final pace in Pace.values) {
      for (var n = 0; n < levelCount; n++) {
        final r = botRun(makeLevel(n), pace: pace);
        rows.add('${pace.name} L${n + 1} $r');
        expect(r.won, true, reason: '${pace.name} level ${n + 1}: ${makeLevel(n).pieces}');
      }
    }
    for (final day in [20261211, 20261212, 20270101]) {
      final r = botRun(makeLevel(0, daily: day));
      rows.add('daily $day $r');
      expect(r.won, true);
    }
    // ignore: avoid_print
    print(rows.join('\n'));
  });
}
