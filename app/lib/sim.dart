// Corgi Ninja Party rules and physics, with no Flutter dependencies so they can
// be tested on their own.
//
// World units are tiles; x grows right, y grows up, the bottom of the level is
// y = 0. The hero's (x, y) is the middle of their feet. Everything steps at a
// fixed 120 Hz so a run plays the same on every device.
import 'dart:math' as math;

import 'level.dart';

export 'level.dart';

/// How forgiving the game is. Puppy is the default (made for kids).
enum Pace { puppy, ninja }

class Rules {
  final int hearts;
  final double starSpeed, windup, cooldown;

  /// The wiener dog boss: boops to win, walking speed, poop speed, the bum
  /// wiggle before each shot and the quiet time between shots (seconds).
  final int bossHp;
  final double bossSpeed, poopSpeed, bossWindup, bossGap, arcTime;
  const Rules(
    this.hearts,
    this.starSpeed,
    this.windup,
    this.cooldown, {
    required this.bossHp,
    required this.bossSpeed,
    required this.poopSpeed,
    required this.bossWindup,
    required this.bossGap,
    required this.arcTime,
  });
  static const puppy = Rules(5, 3.2, .8, 2.6, bossHp: 3, bossSpeed: 1.4, poopSpeed: 2.8, bossWindup: .8, bossGap: 3.4, arcTime: 1.5);
  static const ninja = Rules(3, 4.6, .6, 1.9, bossHp: 5, bossSpeed: 2.2, poopSpeed: 4.2, bossWindup: .65, bossGap: 2.3, arcTime: 1.15);
  static Rules of(Pace p) => p == Pace.puppy ? puppy : ninja;
}

// Hero movement (tiles, seconds).
const gravity = 38.0;
const jumpSpeed = 14.6; // about 2.8 tiles high
const runSpeed = 6.2;
const crawlSpeed = 2.4;
const maxFall = 17.0;
const drumSpeed = 20.5;

/// heroW is the body for walls and floors and matches the art (nose to tail),
/// so the corgi never looks like it is inside a wall. hurtW is the smaller,
/// forgiving box that stars and poops have to hit.
const heroW = 1.0, hurtW = .7, heroH = .9, duckH = .5;
const coyoteTime = .11, bufferTime = .14;

/// High stars fly over a ducking corgi; low stars need a jump.
const highStarY = .74, lowStarY = .28, starR = .2;

class Input {
  bool left = false, right = false, jump = false, duck = false;
  void clear() => left = right = jump = duck = false;
}

class Hero {
  double x, y, vx = 0, vy = 0;
  bool ground = false, ducking = false;
  int facing = 1;
  double hurt = 0; // seconds of blinking safety left
  double coyote = 0, buffer = 0;
  double runT = 0; // drives the leg animation
  double airT = 0;
  Hero(this.x, this.y);
  double get h => ducking ? duckH : heroH;
}

enum NinjaState { idle, windup, cooldown, poof }

class Ninja {
  final Thing kind;
  double x, y, vx;
  int facing = -1;
  NinjaState state = NinjaState.idle;
  double timer = 0, t = 0;
  bool nextHigh;
  bool active = false;
  final double homeX;
  Ninja(this.kind, this.x, this.y) : homeX = x, vx = kind == Thing.ninjaPatrol ? -1.3 : 0, nextHigh = kind != Thing.ninjaLow;
  bool get gone => state == NinjaState.poof;
  bool get throws => kind != Thing.ninjaPatrol;
  bool get windingHigh => nextHigh;
}

class Star {
  double x, y;
  final double vx, startX;
  final bool high;
  double spin = 0;
  bool alive = true;
  Star(this.x, this.y, this.vx, this.high) : startX = x;
}

enum BossState { waiting, entering, pacing, windup, dizzy, happy }

/// How long the boss is, nose to tail, and how tall his back is (tiles).
const bossLen = 2.2, bossBack = .62;
const bossDizzy = 1.0, bossHopIn = 1.0;

/// The wiener dog at the end of each world. (x, y) is the middle of his feet.
class Boss {
  final int breed; // index into breeds (dogs.dart)
  final double homeX, arenaL, arenaR;
  double x, y;
  int facing = -1;
  BossState state = BossState.waiting;
  double timer = 0, t = 0;
  int hp;
  final int maxHp;
  bool dashing = false;
  double dashTo = 0;
  int shots = 0; // picks the next poop kind
  Boss(this.breed, this.x, this.y, this.maxHp, this.arenaL, this.arenaR) : homeX = x, hp = maxHp;

  /// Pacing range for his middle, leaving room at both ends to stand.
  double get minX => arenaL + 4;
  double get maxX => arenaR - 2.6;
  bool get beaten => state == BossState.happy;
  bool get active => state != BossState.waiting && state != BossState.happy;
  PoopKind get nextKind => PoopKind.values[shots % PoopKind.values.length];
}

/// Rolling poops need a jump, flying ones a duck, arcing ones a step aside.
enum PoopKind { roll, fly, arc }

/// A cartoon poop. Hits like a foam star.
class Poop {
  final PoopKind kind;
  double x, y, vx, vy;
  final double startX;
  double spin = 0;
  bool alive = true;
  Poop(this.kind, this.x, this.y, this.vx, this.vy) : startX = x;
}

/// Where a poop went splat; fades away by itself.
class Splat {
  final double x, y, born;
  Splat(this.x, this.y, this.born);
}

const poopR = .2, poopGravity = 12.0, splatLife = 2.0;

class Pickup {
  final Thing kind;
  final double x, y;
  bool taken = false;
  double takenAt = 0;
  Pickup(this.kind, this.x, this.y);
}

class Post {
  final double x, y;
  bool lit = false;
  Post(this.x, this.y);
}

class Drum {
  final double x, y;
  double squash = 0;
  Drum(this.x, this.y);
}

/// Something that happened this step, for sounds, haptics and banners.
class Ev {
  final String type;
  final double x, y;
  final int n;
  Ev(this.type, {this.x = 0, this.y = 0, this.n = 0});
}

enum Phase { play, oops, win }

class Sim {
  final Level level;
  final Rules rules;
  late Hero hero;
  final ninjas = <Ninja>[];
  final stars = <Star>[];
  final pickups = <Pickup>[];
  final posts = <Post>[];
  final drums = <Drum>[];
  final poops = <Poop>[];
  final splats = <Splat>[];
  Boss? boss;
  late double gateX;
  final input = Input();
  final _events = <Ev>[];
  final Rng rng;

  Phase phase = Phase.play;
  double t = 0, phaseT = 0;
  late int hearts;
  int treats = 0, hats = 0, pals = 0, bonks = 0, oopsies = 0, hits = 0;
  double checkX, checkY;
  double safeX, safeY;
  bool _jumpWas = false;
  double _acc = 0;

  Sim(this.level, {Pace pace = Pace.puppy, int seed = 1})
    : rules = Rules.of(pace),
      rng = Rng(seed),
      checkX = 2.5,
      checkY = 2,
      safeX = 2.5,
      safeY = 2 {
    hearts = rules.hearts;
    final g = level.groundTop(2);
    checkY = safeY = g.toDouble();
    hero = Hero(checkX, checkY);
    gateX = level.width - 6.0;
    for (final s in level.spots) {
      final cx = s.x + .5;
      switch (s.thing) {
        case Thing.treat || Thing.hat || Thing.heart:
          pickups.add(Pickup(s.thing, cx, s.y + .5));
        case Thing.drum:
          drums.add(Drum(cx, s.y.toDouble()));
        case Thing.ninjaHigh || Thing.ninjaLow || Thing.ninjaBoth || Thing.ninjaPatrol:
          ninjas.add(Ninja(s.thing, cx, s.y.toDouble()));
        case Thing.checkpoint:
          posts.add(Post(cx, s.y.toDouble()));
        case Thing.gate:
          gateX = cx;
        case Thing.boss:
          final l = level.arenaL >= 0 ? level.arenaL.toDouble() : s.x - 16.0;
          final r = level.arenaR >= 0 ? level.arenaR.toDouble() : s.x + 8.0;
          boss = Boss(level.bossBreed, cx, s.y.toDouble(), rules.bossHp, l, r);
      }
    }
  }

  int get hatsInLevel => pickups.where((p) => p.kind == Thing.hat).length;
  int get treatsInLevel => pickups.where((p) => p.kind == Thing.treat).length;
  double get progress => (hero.x / gateX).clamp(0, 1);

  List<Ev> takeEvents() {
    final e = List<Ev>.of(_events);
    _events.clear();
    return e;
  }

  void _ev(String type, {double x = 0, double y = 0, int n = 0}) => _events.add(Ev(type, x: x, y: y, n: n));

  /// Advances by real time [dt] in fixed steps.
  void advance(double dt) {
    _acc += math.min(dt, .1);
    const h = 1 / 120;
    while (_acc >= h) {
      _acc -= h;
      step(h);
    }
  }

  void step(double dt) {
    t += dt;
    phaseT += dt;
    switch (phase) {
      case Phase.play:
        _hero(dt);
      case Phase.oops:
        if (phaseT > 1.1) _respawn(atCheckpoint: true);
      case Phase.win:
        // Trot into the party.
        hero.vx = math.min(runSpeed * .5, hero.vx + 20 * dt);
        hero.x = math.min(gateX + 2.5, hero.x + hero.vx * dt);
        hero.ducking = false;
        hero.runT += dt * hero.vx.abs();
        hero.facing = 1;
        _gravity(dt);
    }
    _ninjas(dt);
    _stars(dt);
    _boss(dt);
    _poops(dt);
    for (final d in drums) {
      d.squash = math.max(0, d.squash - dt * 4);
    }
    if (hero.hurt > 0) hero.hurt = math.max(0, hero.hurt - dt);
  }

  // ------------------------------------------------------------------ hero

  void _hero(double dt) {
    final hr = hero;
    final inp = input;
    final dir = (inp.right ? 1 : 0) - (inp.left ? 1 : 0);
    if (dir != 0) hr.facing = dir;

    // Ducking only on the ground; stand back up only if there is head room.
    final wantDuck = inp.duck && hr.ground;
    if (wantDuck) {
      hr.ducking = true;
    } else if (hr.ducking && _roomToStand()) {
      hr.ducking = false;
    }

    final top = hr.ducking ? crawlSpeed : runSpeed;
    final target = dir * top;
    final accel = hr.ground ? (dir == 0 ? 55.0 : 48.0) : 30.0;
    if (hr.vx < target) {
      hr.vx = math.min(target, hr.vx + accel * dt);
    } else if (hr.vx > target) {
      hr.vx = math.max(target, hr.vx - accel * dt);
    }

    // Jump: buffered presses and a little "coyote time" after running off an edge.
    final pressed = inp.jump && !_jumpWas;
    _jumpWas = inp.jump;
    if (pressed) hr.buffer = bufferTime;
    hr.buffer = math.max(0, hr.buffer - dt);
    hr.coyote = hr.ground ? coyoteTime : math.max(0, hr.coyote - dt);
    if (hr.buffer > 0 && hr.coyote > 0 && (!hr.ducking || _roomToStand())) {
      hr.vy = jumpSpeed;
      hr.ground = false;
      hr.ducking = false;
      hr.coyote = 0;
      hr.buffer = 0;
      _ev('jump', x: hr.x, y: hr.y);
    }
    // Let go early for a small hop.
    if (!inp.jump && hr.vy > 5 && hr.airT < .5 && !_drumBoost) hr.vy = math.max(5, hr.vy - 70 * dt);

    _gravity(dt);
    if (hr.ground) {
      hr.runT += dt * hr.vx.abs();
      hr.airT = 0;
    } else {
      hr.airT += dt;
    }

    // Remember solid footing for pit rescues.
    if (hr.ground && level.solidUnder(hr.x - .3, hr.y) && level.solidUnder(hr.x + .3, hr.y)) {
      safeX = hr.x;
      safeY = hr.y;
    }

    _touchThings();

    if (hr.y < -1.5) {
      hits++;
      _ev('fall', x: hr.x, y: 0);
      _loseHeart(pit: true);
    }
    if (hr.x >= gateX - .2 && phase == Phase.play) {
      phase = Phase.win;
      phaseT = 0;
      _ev('win', x: gateX, y: hr.y);
    }
  }

  bool _drumBoost = false;
  double _bonkAt = -1;

  bool _roomToStand() {
    final hr = hero;
    final y = hr.y + heroH;
    return !level.solidAt(hr.x - heroW / 2 + .02, y - .01) && !level.solidAt(hr.x + heroW / 2 - .02, y - .01);
  }

  void _gravity(double dt) {
    final hr = hero;
    hr.vy = math.max(-maxFall, hr.vy - gravity * dt);
    // Horizontal move, then vertical, each resolved against the tiles.
    final nx = hr.x + hr.vx * dt;
    if (nx != hr.x && _hitsWall(nx, hr.y, hr.h, nx > hr.x ? 1 : -1)) {
      hr.vx = 0;
    } else {
      hr.x = nx;
    }
    hr.x = hr.x.clamp(heroW / 2, level.width - heroW / 2);
    // The way out of the boss arena stays shut until he's happy.
    final b = boss;
    if (b != null && !b.beaten && hr.x > b.arenaR - heroW / 2 && hr.x - hr.vx * dt <= b.arenaR) {
      hr.x = b.arenaR - heroW / 2;
      if (hr.vx > 0) hr.vx = 0;
    }
    final ny = hr.y + hr.vy * dt;
    final wasGround = hr.ground;
    hr.ground = false;
    if (hr.vy <= 0) {
      final floor = _floorBetween(hr.x, hr.y, ny);
      if (floor != null) {
        hr.y = floor;
        if (!wasGround && hr.vy < -4) _ev('land', x: hr.x, y: hr.y, n: (-hr.vy).round());
        hr.vy = 0;
        hr.ground = true;
        _drumBoost = false;
        return;
      }
      hr.y = ny;
    } else {
      // Bump heads on ground tiles (ledges let you through from below).
      final head = ny + hr.h;
      final ty = head.floor();
      if (level.solidAt(hr.x - heroW / 2 + .04, head) || level.solidAt(hr.x + heroW / 2 - .04, head)) {
        hr.y = ty - hr.h - .001;
        hr.vy = 0;
      } else {
        hr.y = ny;
      }
    }
  }

  /// Whether the body at [x] runs into a wall on the side it is moving toward
  /// ([dir] 1 = right, -1 = left). Only the leading side counts, so a corgi that
  /// landed with a sliver of its tail over a step can always walk away from it.
  bool _hitsWall(double x, double y, double h, int dir) {
    final e = dir > 0 ? x + heroW / 2 : x - heroW / 2;
    for (var yy = y + .05; yy < y + h; yy += .4) {
      if (level.solidAt(e, yy)) return true;
    }
    return level.solidAt(e, y + h - .02);
  }

  /// The highest floor the feet cross going from y0 down to y1 (or null).
  double? _floorBetween(double x, double y0, double y1) {
    final l = x - heroW / 2 + .06, r = x + heroW / 2 - .06;
    for (var ty = y0.floor(); ty >= y1.floor() - 1; ty--) {
      final top = ty + 1.0;
      if (top > y0 + 1e-6 || top < y1 - 1e-6) continue;
      final a = level.at(l.floor(), ty), b = level.at(r.floor(), ty);
      if (a != tEmpty || b != tEmpty) return top;
    }
    return null;
  }

  void _loseHeart({bool pit = false}) {
    hearts--;
    if (hearts <= 0) {
      hearts = 0;
      oopsies++;
      phase = Phase.oops;
      phaseT = 0;
      hero.vx = 0;
      hero.vy = 0;
      _ev('oops', x: hero.x, y: hero.y);
      return;
    }
    hero.hurt = 1.8;
    _ev('hurt', x: hero.x, y: hero.y, n: hearts);
    if (pit) _respawn(atCheckpoint: false);
  }

  void _respawn({required bool atCheckpoint}) {
    final hr = hero;
    if (atCheckpoint) {
      hr.x = checkX;
      hr.y = checkY;
      hearts = rules.hearts;
      phase = Phase.play;
      phaseT = 0;
      hr.hurt = 1.2;
      _ev('respawn', x: hr.x, y: hr.y);
    } else {
      hr.x = safeX;
      hr.y = safeY;
    }
    hr.vx = 0;
    hr.vy = 0;
    hr.ducking = false;
    hr.ground = true;
    // Clear stars near the spot so nobody gets hit right away.
    for (final s in stars) {
      if ((s.x - hr.x).abs() < 8) s.alive = false;
    }
    for (final n in ninjas) {
      if (n.state == NinjaState.windup && (n.x - hr.x).abs() < 10) {
        n.state = NinjaState.cooldown;
        n.timer = rules.cooldown;
      }
    }
    for (final p in poops) {
      p.alive = false;
    }
    final b = boss;
    if (b != null && b.state == BossState.windup) {
      b.state = BossState.pacing;
      b.timer = rules.bossGap;
    }
  }

  void _touchThings() {
    final hr = hero;
    final cx = hr.x, cy = hr.y + hr.h / 2;
    for (final p in pickups) {
      if (p.taken) continue;
      if ((p.x - cx).abs() < .75 && (p.y - cy).abs() < .5 + hr.h / 2) {
        p.taken = true;
        p.takenAt = t;
        switch (p.kind) {
          case Thing.treat:
            treats++;
            _ev('treat', x: p.x, y: p.y, n: treats);
          case Thing.hat:
            hats++;
            _ev('hat', x: p.x, y: p.y, n: hats);
          case Thing.heart:
            if (hearts < rules.hearts) hearts++;
            _ev('heart', x: p.x, y: p.y);
          default:
        }
      }
    }
    for (final c in posts) {
      if (!c.lit && hr.x >= c.x - .4) {
        c.lit = true;
        checkX = c.x;
        checkY = c.y;
        hearts = rules.hearts; // a checkpoint fills your hearts back up
        _ev('checkpoint', x: c.x, y: c.y);
      }
    }
    for (final d in drums) {
      if (hr.vy <= 0 && (hr.x - d.x).abs() < .65 && hr.y <= d.y + .45 && hr.y >= d.y - .05) {
        hr.vy = drumSpeed;
        hr.ground = false;
        hr.coyote = 0;
        _drumBoost = true;
        d.squash = 1;
        _ev('drum', x: d.x, y: d.y);
      }
    }
    for (final n in ninjas) {
      if (n.gone) continue;
      final dx = hr.x - n.x;
      final overlapX = dx.abs() < hurtW / 2 + .36;
      final overlapY = hr.y < n.y + .82 && hr.y + hr.h > n.y + .05;
      if (!overlapX || !overlapY) continue;
      if (hr.vy < 1 && hr.y > n.y + .3 && !hr.ground) {
        // Boop! The ninja pup gives up and joins the party.
        n.state = NinjaState.poof;
        n.timer = 0;
        pals++;
        hr.vy = input.jump ? 15 : 11;
        _ev('boop', x: n.x, y: n.y + .5, n: pals);
      } else {
        // Bumping into a ninja doesn't hurt; you just bounce off.
        hr.vx = (dx == 0 ? -hr.facing : dx.sign) * 7;
        if (hr.ground) hr.vy = 5;
        hr.ground = false;
        if (t - _bonkAt > .4) {
          bonks++;
          _ev('bonk', x: (hr.x + n.x) / 2, y: hr.y + .5);
        }
        _bonkAt = t;
      }
    }
    _touchBoss();
  }

  void _touchBoss() {
    final hr = hero, b = boss;
    if (b == null || b.state == BossState.dizzy || b.state == BossState.waiting || b.state == BossState.happy) return;
    if (b.state == BossState.entering) return;
    final dx = hr.x - b.x;
    // A wide, forgiving back to land on: the whole body plus a bit.
    final overlapX = dx.abs() < bossLen / 2 + heroW / 2;
    final overlapY = hr.y < b.y + bossBack + .15 && hr.y + hr.h > b.y + .05;
    if (!overlapX || !overlapY) return;
    if (hr.vy < 1 && hr.y > b.y + .3 && !hr.ground) {
      b.hp--;
      hr.vy = input.jump ? 15 : 11;
      hr.ground = false;
      if (b.hp <= 0) {
        b.hp = 0;
        b.state = BossState.happy;
        b.timer = 0;
        b.dashing = false;
        pals++;
        for (final p in poops) {
          p.alive = false;
        }
        _ev('bossHit', x: b.x, y: b.y + bossBack, n: 0);
        _ev('bossDown', x: b.x, y: b.y + bossBack, n: pals);
      } else {
        b.state = BossState.dizzy;
        b.timer = bossDizzy;
        b.dashing = false;
        _ev('bossHit', x: b.x, y: b.y + bossBack, n: b.hp);
      }
    } else {
      // Bumping his side never hurts; you just bounce off.
      hr.vx = (dx == 0 ? -hr.facing : dx.sign) * 7;
      if (hr.ground) hr.vy = 5;
      hr.ground = false;
      if (t - _bonkAt > .4) {
        bonks++;
        _ev('bonk', x: hr.x - dx.sign * heroW / 2, y: hr.y + .5);
      }
      _bonkAt = t;
    }
  }

  // ---------------------------------------------------------------- ninjas

  void _ninjas(double dt) {
    final hr = hero;
    for (final n in ninjas) {
      n.t += dt;
      if (n.gone) {
        n.timer += dt;
        continue;
      }
      if (n.kind == Thing.ninjaPatrol) {
        _patrol(n, dt);
        continue;
      }
      final dx = hr.x - n.x;
      final dy = (hr.y - n.y).abs();
      final near = dx.abs() < 9.5 && dy < 2.6 && phase == Phase.play;
      if (dx.abs() > .3) n.facing = dx < 0 ? -1 : 1;
      switch (n.state) {
        case NinjaState.idle:
          if (near) {
            n.state = NinjaState.cooldown;
            n.timer = .35 + rng() * .6;
          }
        case NinjaState.cooldown:
          n.timer -= dt;
          if (n.timer <= 0) {
            if (near && dx.abs() > 1.4) {
              n.state = NinjaState.windup;
              n.timer = rules.windup;
              _ev('windup', x: n.x, y: n.y);
            } else if (!near) {
              n.state = NinjaState.idle;
            }
          }
        case NinjaState.windup:
          n.timer -= dt;
          if (n.timer <= 0) {
            final high = n.nextHigh;
            stars.add(Star(n.x + n.facing * .45, n.y + (high ? highStarY : lowStarY), n.facing * rules.starSpeed, high));
            _ev('throw', x: n.x, y: n.y, n: high ? 1 : 0);
            if (n.kind == Thing.ninjaBoth) n.nextHigh = !n.nextHigh;
            n.state = NinjaState.cooldown;
            n.timer = rules.cooldown + rng() * .6;
          }
        case NinjaState.poof:
      }
    }
  }

  void _patrol(Ninja n, double dt) {
    final nx = n.x + n.vx * dt;
    final ahead = nx + n.vx.sign * .45;
    final blocked = level.solidAt(ahead, n.y + .4) || level.at(ahead.floor(), (n.y - .5).floor()) == tEmpty;
    if (blocked || (nx - n.homeX).abs() > 4) {
      n.vx = -n.vx;
    } else {
      n.x = nx;
    }
    n.facing = n.vx < 0 ? -1 : 1;
  }

  void _stars(double dt) {
    for (final s in stars) {
      if (!s.alive) continue;
      s.x += s.vx * dt;
      s.spin += dt * 9 * s.vx.sign;
      if (level.solidAt(s.x + s.vx.sign * starR * .6, s.y) || (s.x - s.startX).abs() > 13) {
        s.alive = false;
        _ev('thunk', x: s.x, y: s.y);
        continue;
      }
      if (_hitsHero(s.x, s.y, starR)) {
        s.alive = false;
        _ouch(s.vx);
      }
    }
    stars.removeWhere((s) => !s.alive);
  }

  /// A forgiving hurtbox: a bit smaller than the corgi you see.
  bool _hitsHero(double x, double y, double rad) {
    final hr = hero;
    if (phase != Phase.play || hr.hurt > 0) return false;
    final l = hr.x - hurtW / 2 + .12, r = hr.x + hurtW / 2 - .12;
    final b = hr.y + .06, tp = hr.y + hr.h - .14;
    final px = x.clamp(l, r), py = y.clamp(b, tp);
    final ddx = x - px, ddy = y - py;
    return ddx * ddx + ddy * ddy < rad * rad;
  }

  void _ouch(double vx) {
    final hr = hero;
    hits++;
    hr.vx = vx.sign * 4;
    if (hr.ground) hr.vy = 4;
    _loseHeart();
  }

  // ------------------------------------------------------------------ boss

  void _boss(double dt) {
    final b = boss;
    if (b == null) return;
    final hr = hero;
    b.t += dt;
    switch (b.state) {
      case BossState.waiting:
        if (phase == Phase.play && hr.x >= b.arenaL + 3) {
          b.state = BossState.entering;
          b.timer = 0;
          b.facing = -1;
          _ev('bossIn', x: b.homeX, y: b.y, n: b.breed);
        }
      case BossState.entering:
        // A big hop in from the right side of the arena.
        b.timer += dt;
        final k = math.min(1.0, b.timer / bossHopIn);
        final fromX = b.arenaR + 1.5;
        b.x = fromX + (b.homeX - fromX) * k;
        if (k >= 1) {
          b.state = BossState.pacing;
          b.timer = rules.bossGap * .6;
        }
      case BossState.pacing:
        final speed = b.dashing ? rules.bossSpeed * 3 : rules.bossSpeed;
        if (b.dashing) {
          b.facing = b.dashTo > b.x ? 1 : -1;
          b.x += b.facing * speed * dt;
          if ((b.dashTo - b.x) * b.facing <= 0) {
            b.x = b.dashTo;
            b.dashing = false;
          }
        } else {
          b.x += b.facing * speed * dt;
          if (b.x <= b.minX) {
            b.x = b.minX;
            b.facing = 1;
          } else if (b.x >= b.maxX) {
            b.x = b.maxX;
            b.facing = -1;
          }
        }
        b.timer -= dt;
        if (b.timer <= 0 && !b.dashing) {
          final dx = hr.x - b.x;
          if (phase == Phase.play && dx.abs() > bossLen / 2 + 1 && hr.x >= b.arenaL) {
            // Turn around and wiggle that bum at the hero.
            b.state = BossState.windup;
            b.timer = rules.bossWindup;
            b.facing = dx < 0 ? 1 : -1;
            _ev('bossWiggle', x: b.x, y: b.y, n: b.nextKind.index);
          } else {
            b.timer = .5;
          }
        }
      case BossState.windup:
        b.timer -= dt;
        if (b.timer <= 0) {
          _shoot(b);
          b.state = BossState.pacing;
          b.timer = rules.bossGap + rng() * .6;
        }
      case BossState.dizzy:
        b.timer -= dt;
        if (b.timer <= 0) {
          // Shake it off and scamper to the other end.
          b.state = BossState.pacing;
          b.dashing = true;
          b.dashTo = b.x - b.minX > b.maxX - b.x ? b.minX : b.maxX;
          b.timer = rules.bossGap * .7;
        }
      case BossState.happy:
        b.timer += dt;
    }
  }

  void _shoot(Boss b) {
    final hr = hero;
    final kind = b.nextKind;
    b.shots++;
    final dir = -b.facing; // out of his rear, toward the hero
    final x = b.x + dir * (bossLen / 2 + .1);
    final g = b.y;
    late Poop p;
    switch (kind) {
      case PoopKind.roll:
        p = Poop(kind, x, g + poopR + .02, dir * rules.poopSpeed, 0);
      case PoopKind.fly:
        p = Poop(kind, x, g + highStarY, dir * rules.poopSpeed, 0);
      case PoopKind.arc:
        // Lob it to where the hero is standing right now.
        final y0 = g + .5;
        final tx = hr.x.clamp(b.arenaL + .5, b.arenaR - .5);
        final time = rules.arcTime;
        p = Poop(kind, x, y0, (tx - x) / time, poopGravity * time / 2 + (g - y0) / time);
    }
    poops.add(p);
    _ev('poop', x: x, y: p.y, n: kind.index);
  }

  void _poops(double dt) {
    for (final p in poops) {
      if (!p.alive) continue;
      p.x += p.vx * dt;
      if (p.kind == PoopKind.arc) {
        p.vy -= poopGravity * dt;
        p.y += p.vy * dt;
        p.spin += dt * 5 * p.vx.sign;
      } else {
        p.spin += dt * (p.kind == PoopKind.roll ? p.vx / poopR : 2 * p.vx.sign);
      }
      final b = boss;
      final gone = (b != null && (p.x < b.arenaL + .2 || p.x > b.arenaR - .2)) || (p.x - p.startX).abs() > 16;
      final g = level.groundTop(p.x.floor());
      final landed = p.kind == PoopKind.arc && p.vy < 0 && p.y <= (g < 0 ? 0 : g);
      if (gone || landed || level.solidAt(p.x + p.vx.sign * poopR * .6, p.y)) {
        p.alive = false;
        final sy = landed ? g.toDouble() : p.y;
        splats.add(Splat(p.x, sy, t));
        _ev('splat', x: p.x, y: sy, n: p.kind.index);
        continue;
      }
      if (_hitsHero(p.x, p.y, poopR)) {
        p.alive = false;
        _ouch(p.vx);
      }
    }
    poops.removeWhere((p) => !p.alive);
    splats.removeWhere((s) => t - s.born > splatLife);
  }
}

extension LevelHits on Level {
  bool solidAt(double x, double y) => solid(x.floor(), y.floor());

  /// Ground or ledge directly under a point at height y.
  bool solidUnder(double x, double y) => at(x.floor(), (y - .5).floor()) != tEmpty;
}
