// A simple robot player used by the tests to prove every level can be finished.
// It runs right, jumps pits, walls, ninjas and low stars, and ducks high stars.
// In a boss arena it chases the wiener dog and hops onto his back, jumps
// rolling poops, ducks flying ones and keeps moving so lobbed ones miss.
import 'package:corgi_ninja_party/sim.dart';

class Bot {
  double _hold = 0;
  bool _lastJump = false;

  void drive(Sim sim, double dt) {
    final h = sim.hero, lv = sim.level, i = sim.input;
    i.right = true;
    i.left = false;
    i.duck = false;
    var jump = false;
    final b = sim.boss;
    final fight = b != null && b.active && h.x >= b.arenaL;
    if (fight) {
      final dx = b.x - h.x;
      if (b.state == BossState.dizzy || b.dashing) {
        // Give him room while he shakes it off and runs.
        i.right = dx < 0 ? h.x < b.arenaR - 1 : false;
        i.left = dx >= 0 && h.x > b.arenaL + 1.5;
      } else if (!h.ground && h.vy < 2) {
        // Steer onto his back on the way down.
        i.right = dx > .25;
        i.left = dx < -.25;
      } else {
        i.right = dx > 0;
        i.left = dx < 0;
      }
    }
    if (h.ground) {
      if (fight && b.state != BossState.dizzy && !b.dashing && (b.x - h.x).abs() < 2.5) jump = true;
      // Pit or wall ahead.
      for (final d in [.7, 1.1]) {
        if (lv.groundTop((h.x + d).floor()) < 0) jump = true;
      }
      if (lv.solidAt(h.x + .8, h.y + .3) || lv.solidAt(h.x + .8, h.y + 1.2)) jump = true;
      // A ninja in the way: hop on it.
      for (final n in sim.ninjas) {
        if (n.gone) continue;
        final dx = n.x - h.x;
        if (dx > 0 && dx < 2.0 && (n.y - h.y).abs() < .5) jump = true;
      }
      // Stars coming at us.
      for (final s in sim.stars) {
        final dx = s.x - h.x;
        if (dx * s.vx >= 0) continue; // flying away
        final rel = s.y - h.y;
        if (rel < -.3 || rel > 1.1) continue;
        final d = dx.abs();
        if (s.high) {
          if (d < 2.2) i.duck = true;
        } else if (d < 1.4) {
          jump = true;
        }
      }
      for (final p in sim.poops) {
        final dx = p.x - h.x;
        if (dx * p.vx >= 0) continue;
        final d = dx.abs();
        switch (p.kind) {
          case PoopKind.roll:
            if (d < 1.5) jump = true;
          case PoopKind.fly:
            if (d < 2.2) i.duck = true;
          case PoopKind.arc:
        }
      }
      if (i.duck) jump = false;
    }
    if (jump && !_lastJump) _hold = .32;
    _hold -= dt;
    i.jump = _hold > 0;
    _lastJump = jump;
  }
}

class RunResult {
  final bool won;
  final double time;
  final int hits, oopsies, hats, treats;
  RunResult(this.won, this.time, this.hits, this.oopsies, this.hats, this.treats);
  @override
  String toString() => 'won=$won t=${time.toStringAsFixed(1)} hits=$hits oops=$oopsies hats=$hats treats=$treats';
}

RunResult botRun(Level level, {Pace pace = Pace.puppy, double limit = 240}) {
  final sim = Sim(level, pace: pace);
  final bot = Bot();
  const dt = 1 / 120;
  while (sim.t < limit && !(sim.phase == Phase.win && sim.phaseT > .5)) {
    bot.drive(sim, dt);
    sim.step(dt);
    sim.takeEvents();
  }
  return RunResult(sim.phase == Phase.win, sim.t, sim.hits, sim.oopsies, sim.hats, sim.treats);
}
