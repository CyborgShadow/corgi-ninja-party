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
