// Draws the level: sky, scenery, ground, pickups, ninja pups, foam stars, the
// hero, and the wiener dog boss with his silly poops.
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../art.dart';
import '../dogs.dart';
import '../game.dart';
import '../sim.dart';
import 'theme.dart';

class Cam {
  double scale = 50, x = 0, bottom = -1;
  bool ready = false;
  double lastGround = 2;
}

/// Pixels per tile for a screen size.
double stageScale(Size s) {
  final portrait = s.height > s.width;
  final a = portrait ? s.width / 8.2 : s.height / (s.height < 500 ? 8.5 : 10);
  return math.max(math.min(a, s.width / 8.2), s.width / 26);
}

void moveCamera(Cam cam, Sim sim, Size size, double padBottom, double dt) {
  if (size.isEmpty) return;
  final h = sim.hero;
  final b = sim.boss;
  final fight = b != null && b.state != BossState.waiting && !b.beaten && h.x >= b.arenaL;
  // In a boss fight on a narrow screen, zoom out a little so the wiener dog
  // stays in view.
  final base = stageScale(size);
  final want0 = fight ? (size.width / ((h.x - b.x).abs() + 5)).clamp(base * .75, base) : base;
  cam.scale = !cam.ready || (cam.scale - want0).abs() < .01 ? want0 : cam.scale + (want0 - cam.scale) * math.min(1, dt * 2.5);
  final s = cam.scale;
  final viewW = size.width / s, viewH = size.height / s, pad = padBottom / s;
  final lead = sim.phase == Phase.win ? 0.0 : h.facing * 1.2 + h.vx * .15;
  final maxX = math.max(0.0, sim.level.width - viewW);
  var want = h.x + lead - viewW * .42;
  // In a boss fight, frame the hero and the wiener dog together.
  if (fight) {
    want = ((h.x + b.x) / 2 - viewW / 2).clamp(h.x - viewW * .8, h.x - viewW * .2);
  }
  final tx = want.clamp(0.0, maxX);
  final room = viewH - pad;
  final k = (room * .16).clamp(1.3, 3.2);
  final groundY = h.ground ? h.y : math.min(h.y, cam.lastGround);
  if (h.ground) cam.lastGround = h.y;
  // Follow jumps only when the hero leaves the top third or lands higher.
  var ty = groundY - pad - k;
  if (h.y + 1.5 > ty + viewH * .85) ty = h.y + 1.5 - viewH * .85;
  ty = math.max(ty, -pad - .4);
  ty = math.min(ty, Level.height + 1 - viewH);
  if (!cam.ready) {
    cam.x = tx;
    cam.bottom = ty;
    cam.ready = true;
  } else {
    cam.x += (tx - cam.x) * math.min(1, dt * 6);
    cam.bottom += (ty - cam.bottom) * math.min(1, dt * 3.5);
  }
}

const _confetti = [Color(0xFFFF5FA2), Color(0xFFFFD23F), Color(0xFF22B8CF), Color(0xFF7B6CFF), Color(0xFF3DDC84)];

class StagePainter extends CustomPainter {
  final Game g;
  final Cam cam;
  final double Function() clock;
  StagePainter(this.g, this.cam, this.clock, Listenable repaint) : super(repaint: repaint);

  @override
  void paint(Canvas c, Size size) {
    final sim = g.sim;
    final th = themes[g.world];
    final time = clock();
    _sky(c, size, th, time);
    final s = cam.scale;
    c.save();
    // World transform: tile units, y up becomes y down.
    c.translate(-cam.x * s, size.height + cam.bottom * s);
    c.scale(s, s);
    final x0 = cam.x.floor() - 1, x1 = (cam.x + size.width / s).ceil() + 1;
    _decor(c, sim, th, time, x0, x1);
    _tiles(c, sim.level, th, x0, x1);
    // Party gate.
    c.save();
    c.translate(sim.gateX + 1.2, -sim.level.groundTop(sim.gateX.floor()).toDouble());
    paintGate(c, time, a: ninjaHoods[g.world], b: const Color(0xFFFFD23F));
    c.restore();
    for (final p in sim.posts) {
      c.save();
      c.translate(p.x, -p.y);
      paintPost(c, p.lit, time);
      c.restore();
    }
    for (final d in sim.drums) {
      c.save();
      c.translate(d.x, -d.y);
      paintDrum(c, d.squash);
      c.restore();
    }
    _pickups(c, sim, time);
    _splats(c, sim);
    _ninjas(c, sim, time);
    _boss(c, sim, time);
    _pals(c, sim, time);
    _hero(c, sim, time);
    _stars(c, sim);
    _poops(c, sim, time);
    _bits(c, sim);
    c.restore();
    _bossTag(c, sim, size);
  }

  void _sky(Canvas c, Size size, Theme3 th, double time) {
    final rect = Offset.zero & size;
    c.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [th.skyTop, th.skyBot],
        ).createShader(rect),
    );
    final s = cam.scale;
    final w = size.width, h = size.height;
    // Sun or moon, barely moving.
    final sun = Offset(w * .8 - cam.x * s * .02, h * .2);
    if (th.night) {
      final rnd = math.Random(5);
      for (var k = 0; k < 40; k++) {
        final p = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * .5);
        final tw = .5 + .5 * math.sin(time * 2 + k);
        c.drawCircle(p, 1.2 + tw * 1.2, fill(Color.fromRGBO(255, 245, 210, .4 + tw * .5)));
      }
      c.drawCircle(sun, s * .9, fill(th.sun));
      c.drawCircle(sun + Offset(s * .3, -s * .15), s * .8, fill(th.skyTop.withValues(alpha: .0)));
      c.drawCircle(sun + Offset(-s * .25, s * .1), s * .15, fill(const Color(0x22000000)));
      c.drawCircle(sun + Offset(s * .2, s * .3), s * .1, fill(const Color(0x22000000)));
    } else {
      c.drawCircle(sun, s * 1.4, fill(th.sun.withValues(alpha: .35)));
      c.drawCircle(sun, s * 1.0, fill(th.sun));
    }
    // Clouds drift slowly with a little parallax.
    if (!th.night) {
      for (var k = 0; k < 5; k++) {
        final span = w + s * 8;
        final x = ((k * 397 + time * s * .15 - cam.x * s * .1) % span + span) % span - s * 4;
        final y = h * (.1 + (k * .13) % .35);
        _cloud(c, Offset(x, y), s * (1 + (k % 3) * .3));
      }
    }
    // Far hills (or a little town at night), very slow.
    final baseY = size.height + cam.bottom * s - 2 * s;
    if (th.night) {
      final bw = s * 2.2;
      final shift = cam.x * s * .25;
      final i0 = (shift / bw).floor() - 1;
      for (var i = i0; i < i0 + w / bw + 3; i++) {
        final hsh = (i * 2654435761) & 0xFFFF;
        final bx = i * bw - shift;
        final bh = s * (3 + (hsh % 5) * .7);
        final r = Rect.fromLTRB(bx + s * .1, baseY - bh, bx + bw - s * .1, h);
        c.drawRect(r, fill(th.far));
        // A pointy roof on some.
        if (hsh % 3 == 0) {
          c.drawPath(
            Path()
              ..moveTo(r.left - s * .2, r.top)
              ..lineTo(r.center.dx, r.top - s * .7)
              ..lineTo(r.right + s * .2, r.top)
              ..close(),
            fill(th.far),
          );
        }
        for (var row = 0; row < 4; row++) {
          for (var col = 0; col < 2; col++) {
            if ((hsh >> (row * 2 + col)) & 1 == 0) continue;
            c.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(r.left + s * (.35 + col * .9), r.top + s * (.45 + row * .75), s * .45, s * .4),
                Radius.circular(s * .08),
              ),
              fill(const Color(0xCCFFD98A)),
            );
          }
        }
      }
    } else {
      final far = Path()..moveTo(0, h);
      for (var px = 0.0; px <= w + 8; px += 8) {
        final wx = px / s + cam.x * .25;
        far.lineTo(px, baseY - s * (2.4 + math.sin(wx * .35) * .9 + math.sin(wx * .13 + 1) * .7));
      }
      far
        ..lineTo(w + 8, h)
        ..close();
      c.drawPath(far, fill(th.far));
    }
    // Near hills.
    final near = Path()..moveTo(0, h);
    for (var px = 0.0; px <= w + 8; px += 8) {
      final wx = px / s + cam.x * .5;
      near.lineTo(px, baseY - s * (1.3 + math.sin(wx * .5 + 2) * .6 + math.sin(wx * .21) * .5));
    }
    near
      ..lineTo(w + 8, h)
      ..close();
    c.drawPath(near, fill(th.near));
  }

  void _cloud(Canvas c, Offset o, double s) {
    final p = fill(const Color(0xDDFFFFFF));
    c.drawCircle(o, s * .5, p);
    c.drawCircle(o + Offset(s * .55, s * .1), s * .4, p);
    c.drawCircle(o + Offset(-s * .55, s * .12), s * .35, p);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(o.dx - s * .9, o.dy, o.dx + s * .95, o.dy + s * .45), Radius.circular(s * .22)), p);
  }

  /// Scenery in the world layer, behind the ground: flowers, bamboo, lanterns.
  void _decor(Canvas c, Sim sim, Theme3 th, double time, int x0, int x1) {
    final lv = sim.level;
    for (var x = math.max(0, x0); x < math.min(lv.width, x1); x++) {
      final gt = lv.groundTop(x);
      if (gt < 0 || lv.at(x, gt - 1) != tGround) continue;
      final hsh = (x * 2654435761) & 0xFFFF;
      switch (g.world) {
        case 0:
          if (hsh % 5 == 0) {
            // A flower.
            final fx = x + .3 + (hsh % 7) / 14;
            c.drawLine(Offset(fx, -gt.toDouble()), Offset(fx, -gt - .45), stroke(const Color(0xFF2E9C48), .05));
            final col = _confetti[hsh % 5];
            for (var k = 0; k < 5; k++) {
              final a = k * math.pi * 2 / 5 + time * .3;
              c.drawCircle(Offset(fx + math.cos(a) * .09, -gt - .5 + math.sin(a) * .09), .07, fill(col));
            }
            c.drawCircle(Offset(fx, -gt - .5), .055, fill(const Color(0xFFFFF3B0)));
          } else if (hsh % 11 == 1) {
            // A round bush.
            c.drawCircle(Offset(x + .5, -gt - .25), .45, fill(const Color(0xFF3FB35A)));
            c.drawCircle(Offset(x + .1, -gt - .15), .32, fill(const Color(0xFF3FB35A)));
            c.drawCircle(Offset(x + .35, -gt - .45), .08, fill(const Color(0xFFFF5FA2)));
          }
        case 1:
          if (hsh % 4 == 0) {
            // Bamboo stalk.
            final bx = x + .5;
            final tall = 3.5 + (hsh % 5) * .6;
            final sway = math.sin(time * 1.2 + x) * .08;
            final col = hsh.isEven ? const Color(0xFF5DBB63) : const Color(0xFF7BCB6B);
            c.drawLine(Offset(bx, -gt.toDouble()), Offset(bx + sway, -gt - tall), stroke(col, .2));
            for (var k = 1; k < tall; k++) {
              c.drawLine(
                Offset(bx - .1 + sway * k / tall, -gt - k.toDouble()),
                Offset(bx + .1 + sway * k / tall, -gt - k.toDouble()),
                stroke(const Color(0xFF3E8E46), .05),
              );
            }
            final leaf = Path()
              ..moveTo(bx + sway, -gt - tall + .4)
              ..quadraticBezierTo(bx + .5, -gt - tall + .1, bx + .8, -gt - tall + .5)
              ..quadraticBezierTo(bx + .4, -gt - tall + .55, bx + sway, -gt - tall + .4);
            c.drawPath(leaf, fill(const Color(0xFF4CAF50)));
          } else if (hsh % 9 == 2) {
            // Stone lantern.
            c.drawRect(Rect.fromLTRB(x + .35, -gt - .7, x + .65, -gt.toDouble()), fill(const Color(0xFFB9B4A8)));
            c.drawRect(Rect.fromLTRB(x + .2, -gt - 1.0, x + .8, -gt - .7), fill(const Color(0xFFCFCABD)));
            c.drawRect(Rect.fromLTRB(x + .38, -gt - .95, x + .62, -gt - .75), fill(const Color(0xFFFFE08A)));
          }
        case 2:
          if (hsh % 6 == 0) {
            // Paper lantern on a little pole.
            final lx = x + .5;
            c.drawLine(Offset(lx, -gt.toDouble()), Offset(lx, -gt - 1.6), stroke(const Color(0xFF6B4A2E), .06));
            final bob = math.sin(time * 2 + x) * .04;
            final r = Rect.fromCenter(center: Offset(lx + .25, -gt - 1.35 + bob), width: .42, height: .52);
            c.drawLine(Offset(lx, -gt - 1.6), Offset(lx + .25, -gt - 1.6), stroke(const Color(0xFF6B4A2E), .05));
            c.drawCircle(r.center, .45, fill(const Color(0x33FFD27A)));
            c.drawOval(r, fill(const Color(0xFFFF5A5F)));
            c.drawLine(Offset(r.center.dx, r.top), Offset(r.center.dx, r.bottom), stroke(const Color(0x55FFFFFF), .03));
            c.drawRect(Rect.fromCenter(center: Offset(r.center.dx, r.top), width: .2, height: .06), fill(const Color(0xFF3B2A1E)));
          }
      }
    }
  }

  void _tiles(Canvas c, Level lv, Theme3 th, int x0, int x1) {
    final dirt = fill(th.dirt);
    final dot = fill(th.dot);
    final grass = fill(th.grass);
    final grassDark = fill(Color.lerp(th.grass, const Color(0xFF000000), .18)!);
    for (var x = math.max(0, x0); x < math.min(lv.width, x1); x++) {
      for (var y = 0; y < Level.height; y++) {
        final t = lv.at(x, y);
        if (y == 0) {
          // The ground goes on down past the bottom of the level; pits get a shadowy drop.
          final r = Rect.fromLTWH(x - .002, 0, 1.004, 40);
          c.drawRect(r, t == tGround ? dirt : fill(const Color(0x33000000)));
          if (t == tGround) {
            for (var k = 1; k < 6; k++) {
              c.drawCircle(Offset(x + .2 + ((x * 7 + k * 3) % 6) * .12, k * 1.0 - .4), .06, dot);
            }
          }
        }
        if (t == tEmpty) continue;
        final top = -(y + 1.0);
        if (t == tGround) {
          c.drawRect(Rect.fromLTWH(x - .002, top - .002, 1.004, 1.004), dirt);
          final hsh = (x * 73 + y * 151) % 7;
          c.drawCircle(Offset(x + .25 + hsh * .07, top + .6), .07, dot);
          c.drawCircle(Offset(x + .75 - hsh * .05, top + .3), .05, dot);
          if (lv.at(x, y + 1) == tEmpty) {
            final left = lv.at(x - 1, y) == tEmpty || lv.at(x - 1, y + 1) != tEmpty;
            final right = lv.at(x + 1, y) == tEmpty || lv.at(x + 1, y + 1) != tEmpty;
            final r = Rect.fromLTRB(x - (left ? .06 : 0), top - .06, x + 1 + (right ? .06 : 0), top + .3);
            if (g.world == 2) {
              // Roof tiles: a pink ridge with scallops.
              c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(.08)), grassDark);
              c.drawRRect(RRect.fromRectAndRadius(r.deflate(.02).translate(0, -.04), const Radius.circular(.08)), grass);
              for (var k = 0; k < 3; k++) {
                c.drawCircle(Offset(x + .17 + k * .33, top + .3), .16, grassDark);
              }
            } else {
              c.drawRRect(
                RRect.fromRectAndCorners(
                  r,
                  topLeft: Radius.circular(left ? .14 : 0),
                  topRight: Radius.circular(right ? .14 : 0),
                  bottomLeft: Radius.circular(left ? .12 : 0),
                  bottomRight: Radius.circular(right ? .12 : 0),
                ),
                grass,
              );
              // Little scallops hanging down.
              for (var k = 0; k < 3; k++) {
                c.drawCircle(Offset(x + .17 + k * .33, top + .28), .12, grass);
              }
              c.drawLine(Offset(x + .2, top - .02), Offset(x + .8, top - .02), stroke(const Color(0x40FFFFFF), .05));
            }
          } else if (g.world == 2) {
            // Walls of the rooftop houses get little windows.
            if ((x + y) % 3 == 0) {
              c.drawRRect(
                RRect.fromRectAndRadius(Rect.fromLTWH(x + .28, top + .28, .44, .44), const Radius.circular(.06)),
                fill(const Color(0xFF3A2C70)),
              );
              c.drawRRect(
                RRect.fromRectAndRadius(Rect.fromLTWH(x + .32, top + .32, .36, .36), const Radius.circular(.05)),
                fill(const Color(0xDDFFD98A)),
              );
            }
          }
        } else {
          // Ledge.
          final r = Rect.fromLTRB(x - .02, top, x + 1.02, top + .32);
          final l = fill(th.ledge), d = fill(th.ledgeDark);
          if (g.world == 1) {
            c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(.16)), l);
            c.drawLine(Offset(x + .5, top + .02), Offset(x + .5, top + .3), stroke(th.ledgeDark, .05));
            c.drawLine(Offset(x + .1, top + .1), Offset(x + .9, top + .1), stroke(const Color(0x55FFFFFF), .05));
          } else {
            c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(.06)), d);
            c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(r.left, r.top, r.right, r.bottom - .08), const Radius.circular(.06)), l);
            c.drawCircle(Offset(x + .5, top + .12), .035, d);
            if (lv.at(x - 1, y) != tLedge) _postUnder(c, x + .2, top + .32, d);
            if (lv.at(x + 1, y) != tLedge) _postUnder(c, x + .8, top + .32, d);
          }
        }
      }
    }
  }

  void _postUnder(Canvas c, double x, double y, Paint p) {
    c.drawRect(Rect.fromLTRB(x - .05, y, x + .05, y + .25), p);
  }

  void _pickups(Canvas c, Sim sim, double time) {
    for (final p in sim.pickups) {
      final age = p.taken ? sim.t - p.takenAt : 0.0;
      if (p.taken && age > .35) continue;
      final bob = math.sin(time * 3 + p.x) * .08;
      final o = Offset(p.x, -p.y + bob - age * 2.5);
      c.save();
      if (p.taken) {
        c.translate(o.dx, o.dy);
        c.scale(1 + age * 2);
        c.translate(-o.dx, -o.dy);
      }
      switch (p.kind) {
        case Thing.treat:
          paintTreat(c, o, .55, tilt: math.sin(time * 2 + p.x) * .3);
        case Thing.hat:
          c.drawCircle(o, .5, fill(const Color(0x40FFFFFF)));
          for (var k = 0; k < 4; k++) {
            final a = time * 1.5 + k * math.pi / 2;
            paintStarShape(c, o + Offset(math.cos(a), math.sin(a)) * .45, .07, a, const Color(0xFFFFE066), outline: false);
          }
          paintHat(c, o + const Offset(0, .3), .62, tilt: math.sin(time * 2.4) * .15);
        case Thing.heart:
          paintHeart(c, o, .6 + math.sin(time * 5) * .04, const Color(0xFFFF4F7B));
        default:
      }
      c.restore();
    }
  }

  void _ninjas(Canvas c, Sim sim, double time) {
    final hood = ninjaHoods[g.world];
    for (final n in sim.ninjas) {
      if (n.gone) {
        // Spinning puff, then the pup runs off to the party.
        final a = n.timer;
        if (a < .5) {
          c.save();
          c.translate(n.x, -n.y - a * 3);
          c.scale(1 - a);
          c.rotate(a * 12);
          paintCorgi(c, pose: Pose.cheer, t: time, facing: n.facing, hood: hood);
          c.restore();
        }
        continue;
      }
      c.save();
      c.translate(n.x, -n.y);
      final pose = n.kind == Thing.ninjaPatrol
          ? Pose.run
          : n.state == NinjaState.windup
          ? Pose.windup
          : Pose.idle;
      // Ninja pups crouch a little before a low throw.
      if (n.state == NinjaState.windup && !n.nextHigh) c.scale(1, .9);
      paintCorgi(c, pose: pose, t: time + n.x, run: n.t * 2, facing: n.facing, hood: hood);
      if (n.state == NinjaState.windup) {
        // The star they're about to throw, held up, with a glint.
        final k = 1 - n.timer / sim.rules.windup;
        final y = n.nextHigh ? -1.35 : -.35;
        final o = Offset(n.facing * (n.nextHigh ? .15 : .62), y - k * .1);
        c.drawCircle(o, .3 + math.sin(time * 20) * .03, fill(const Color(0x55FFFFFF)));
        paintStarShape(c, o, .2, time * 6, starColors[(n.x * 3).floor() % starColors.length]);
        // A friendly warning above their head: an up or down arrow says duck or jump.
        final w = Offset(0, -1.9);
        final bubble = RRect.fromRectAndRadius(Rect.fromCenter(center: w, width: .5, height: .5), const Radius.circular(.25));
        c.drawRRect(bubble, fill(const Color(0xFFFFFFFF)));
        final arrow = Path();
        if (n.nextHigh) {
          arrow
            ..moveTo(w.dx - .14, w.dy - .07)
            ..lineTo(w.dx + .14, w.dy - .07)
            ..lineTo(w.dx, w.dy + .13)
            ..close();
        } else {
          arrow
            ..moveTo(w.dx - .14, w.dy + .07)
            ..lineTo(w.dx + .14, w.dy + .07)
            ..lineTo(w.dx, w.dy - .13)
            ..close();
        }
        c.drawPath(arrow, fill(n.nextHigh ? const Color(0xFF7B6CFF) : const Color(0xFFFF6B2C)));
      }
      c.restore();
    }
  }

  /// Booped ninja pups wait at the party gate and cheer when you arrive.
  void _pals(Canvas c, Sim sim, double time) {
    final n = sim.pals;
    if (n == 0) return;
    final gy = -sim.level.groundTop(sim.gateX.floor()).toDouble();
    final win = sim.phase == Phase.win;
    for (var k = 0; k < math.min(n, 8); k++) {
      final x = sim.gateX + 2.6 + k * .9;
      final hop = win ? math.max(0, math.sin(time * 9 + k * 1.3)) * .35 : 0.0;
      c.save();
      c.translate(x, gy - hop);
      c.scale(.8);
      paintCorgi(c, pose: win ? Pose.cheer : Pose.idle, t: time + k, facing: -1, hood: ninjaHoods[(g.world + k) % 3]);
      c.restore();
    }
  }

  void _hero(Canvas c, Sim sim, double time) {
    final h = sim.hero;
    if (sim.phase == Phase.oops) return; // a puff of smoke instead (see bits)
    final blink = h.hurt > 0 && (h.hurt * 12).floor().isEven;
    final pose = sim.phase == Phase.win && h.vx.abs() < .5
        ? Pose.cheer
        : h.hurt > 1.4
        ? Pose.hurt
        : h.ducking
        ? Pose.duck
        : !h.ground
        ? (h.vy > 0 ? Pose.jump : Pose.fall)
        : h.vx.abs() > .5
        ? Pose.run
        : Pose.idle;
    c.save();
    // The art reaches a bit further at the nose than the tail; center it on the body.
    c.translate(h.x - h.facing * .07, -h.y);
    // Soft shadow on the ground.
    final gt = sim.level.groundTop(h.x.floor());
    if (gt >= 0 && gt <= h.y + .01) {
      final up = h.y - gt;
      c.drawOval(
        Rect.fromCenter(center: Offset(0, up), width: .8 / (1 + up * .3), height: .14 / (1 + up * .3)),
        fill(const Color(0x30000000)),
      );
    }
    if (pose == Pose.jump) c.rotate(-.12 * h.facing);
    if (pose == Pose.fall) c.rotate(.08 * h.facing);
    paintCorgi(c, pose: pose, t: time, run: h.runT, facing: h.facing, look: g.look, alpha: blink ? .35 : 1);
    c.restore();
  }

  void _stars(Canvas c, Sim sim) {
    for (final s in sim.stars) {
      final col = starColors[(s.startX * 3).floor() % starColors.length];
      // Little speed lines behind.
      for (var k = 1; k <= 3; k++) {
        c.drawLine(
          Offset(s.x - s.vx.sign * (.25 + k * .15), -s.y + (k - 2) * .08),
          Offset(s.x - s.vx.sign * (.45 + k * .2), -s.y + (k - 2) * .08),
          stroke(col.withValues(alpha: .4 - k * .1), .05),
        );
      }
      paintStarShape(c, Offset(s.x, -s.y), starR * 1.25, s.spin, col);
    }
  }

  // ------------------------------------------------------------------ boss

  /// Where the boss is drawn (his feet), including the hop into the arena.
  Offset? _bossAt(Sim sim) {
    final b = sim.boss;
    if (b == null || b.state == BossState.waiting) return null;
    var lift = 0.0;
    if (b.state == BossState.entering) {
      final k = (b.timer / bossHopIn).clamp(0.0, 1.0);
      lift = math.sin(k * math.pi) * 2.6;
    } else if (b.state == BossState.happy) {
      lift = math.max(0, math.sin(b.timer * 7)) * .18;
    }
    return Offset(b.x, -b.y - lift);
  }

  void _boss(Canvas c, Sim sim, double time) {
    final b = sim.boss;
    final at = _bossAt(sim);
    if (b == null || at == null) return;
    final br = breeds[b.breed];
    final pose = switch (b.state) {
      BossState.windup => DogPose.wiggle,
      BossState.dizzy => DogPose.dizzy,
      BossState.happy => DogPose.happy,
      BossState.entering => DogPose.hop,
      _ => DogPose.walk,
    };
    c.save();
    c.translate(at.dx, at.dy);
    // Soft shadow.
    final up = -at.dy - b.y;
    c.drawOval(
      Rect.fromCenter(center: Offset(0, up), width: bossLen * .9 / (1 + up * .3), height: .18 / (1 + up * .3)),
      fill(const Color(0x30000000)),
    );
    if (b.state == BossState.windup) {
      // Bum wiggle: a little side to side shimmy.
      c.translate(math.sin(time * 28) * .05, 0);
    }
    paintDog(c, br, pose: pose, t: time + b.x * .1, facing: b.facing);
    final headY = -(br.legLen + br.bodyH + br.headR * 1.6);
    final headX = b.facing * bossLen / 2;
    if (b.state == BossState.dizzy) {
      // Little stars going round his head.
      for (var k = 0; k < 3; k++) {
        final a = time * 6 + k * math.pi * 2 / 3;
        paintStarShape(
          c,
          Offset(headX + math.cos(a) * .32, headY - .12 + math.sin(a) * .1),
          .09,
          a,
          const Color(0xFFFFE066),
          outline: false,
        );
      }
    }
    if (b.state == BossState.happy) {
      // Hearts float up while he wags.
      for (var k = 0; k < 2; k++) {
        final age = (b.timer * .8 + k * .5) % 1;
        if (b.timer > 4) break;
        paintHeart(c, Offset(headX + (k - .5) * .5, headY - .3 - age * 1.2), .3, const Color(0xFFFF4F7B).withValues(alpha: 1 - age));
      }
    }
    if (b.state == BossState.windup) {
      // A friendly warning bubble: up arrow says jump, down arrow says duck,
      // a dotted arc says step aside.
      final w = Offset(-headX * .5, -1.75);
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: w, width: .5, height: .5), const Radius.circular(.25)),
        fill(const Color(0xFFFFFFFF)),
      );
      final kind = b.nextKind;
      if (kind == PoopKind.arc) {
        for (var k = 0; k < 4; k++) {
          final a = math.pi * (1 - k / 3);
          c.drawCircle(w + Offset(math.cos(a) * .15, -math.sin(a) * .12 + .05), .035, fill(const Color(0xFF22B8CF)));
        }
      } else {
        final down = kind == PoopKind.fly;
        final arrow = Path();
        if (down) {
          arrow
            ..moveTo(w.dx - .14, w.dy - .07)
            ..lineTo(w.dx + .14, w.dy - .07)
            ..lineTo(w.dx, w.dy + .13)
            ..close();
        } else {
          arrow
            ..moveTo(w.dx - .14, w.dy + .07)
            ..lineTo(w.dx + .14, w.dy + .07)
            ..lineTo(w.dx, w.dy - .13)
            ..close();
        }
        c.drawPath(arrow, fill(down ? const Color(0xFF7B6CFF) : const Color(0xFFFF6B2C)));
      }
    }
    c.restore();
  }

  /// His name and boops-left hearts, drawn in pixels so the text stays crisp.
  void _bossTag(Canvas c, Sim sim, Size size) {
    final b = sim.boss;
    final at = _bossAt(sim);
    if (b == null || at == null || (b.state == BossState.happy && b.timer > 2.5)) return;
    final s = cam.scale;
    var px = Offset((at.dx - cam.x) * s, size.height + cam.bottom * s + (at.dy - 2.05) * s);
    final tp = TextPainter(
      text: TextSpan(text: breeds[b.breed].name, style: fredoka(math.max(11, s * .32), const Color(0xFFFFFFFF))),
      textDirection: TextDirection.ltr,
    )..layout();
    final pad = s * .12;
    // Off screen? Pin the tag to the edge so you always know where he is.
    final w = tp.width + pad * 3;
    final edge = w / 2 + 8;
    if (size.width > edge * 2) px = Offset(px.dx.clamp(edge, size.width - edge), px.dy);
    final box = Rect.fromCenter(center: px, width: w, height: tp.height + pad);
    c.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(box.height / 2)), fill(const Color(0xCC2A1846)));
    tp.paint(c, Offset(px.dx - tp.width / 2, px.dy - tp.height / 2));
    // Hearts for the boops he has left (grey ones are used up).
    final hs = math.max(12.0, s * .3);
    final gap = hs * 1.05;
    final left = px.dx - gap * (b.maxHp - 1) / 2;
    for (var k = 0; k < b.maxHp; k++) {
      final full = k < b.hp;
      paintHeart(c, Offset(left + k * gap, box.top - hs * .55), hs, full ? const Color(0xFFFF4F7B) : const Color(0x88FFFFFF));
    }
  }

  void _poops(Canvas c, Sim sim, double time) {
    for (final p in sim.poops) {
      final o = Offset(p.x, -p.y);
      final dir = p.vx.sign;
      // Motion lines behind.
      for (var k = 1; k <= 3; k++) {
        c.drawLine(
          Offset(p.x - dir * (.25 + k * .12), -p.y + (k - 2) * .09),
          Offset(p.x - dir * (.45 + k * .17), -p.y + (k - 2) * .09),
          stroke(Color.fromRGBO(255, 255, 255, .55 - k * .12), .045),
        );
      }
      // Wavy stink lines, drifting up.
      for (var k = 0; k < 2; k++) {
        final sx = p.x + (k - .5) * .16;
        final rise = (time * 1.4 + k * .5) % 1;
        final path = Path()..moveTo(sx, -p.y - .28 - rise * .1);
        for (var j = 1; j <= 4; j++) {
          path.lineTo(sx + math.sin(time * 8 + j * 1.7 + k) * .05, -p.y - .28 - rise * .1 - j * .07);
        }
        c.drawPath(path, stroke(Color.fromRGBO(140, 200, 90, .7 * (1 - rise)), .035));
      }
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(p.kind == PoopKind.roll ? p.spin : math.sin(p.spin) * .25);
      _poopShape(c, poopR * 1.45);
      c.restore();
    }
  }

  /// A cute cartoon poop swirl centered on the origin: three stacked blobs,
  /// a curl on top, a shine and two happy eyes.
  void _poopShape(Canvas c, double r) {
    const base = Color(0xFF8A5A3B), dark = Color(0xFF6E4429), light = Color(0xFFA8714B);
    final y0 = r * .55;
    c.drawOval(Rect.fromCenter(center: Offset(0, y0), width: r * 2.1, height: r * .9), fill(dark));
    c.drawOval(Rect.fromCenter(center: Offset(0, y0 - r * .06), width: r * 2.0, height: r * .8), fill(base));
    c.drawOval(Rect.fromCenter(center: Offset(0, y0 - r * .6), width: r * 1.55, height: r * .7), fill(dark));
    c.drawOval(Rect.fromCenter(center: Offset(0, y0 - r * .65), width: r * 1.45, height: r * .62), fill(base));
    c.drawOval(Rect.fromCenter(center: Offset(0, y0 - r * 1.1), width: r * .95, height: r * .55), fill(light));
    final curl = Path()
      ..moveTo(-r * .2, y0 - r * 1.3)
      ..quadraticBezierTo(r * .1, y0 - r * 1.75, r * .3, y0 - r * 1.55)
      ..quadraticBezierTo(r * .38, y0 - r * 1.4, r * .2, y0 - r * 1.38);
    c.drawPath(curl, stroke(light, r * .22));
    // Shine.
    c.drawOval(Rect.fromCenter(center: Offset(-r * .45, y0 - r * .75), width: r * .35, height: r * .16), fill(const Color(0x88FFFFFF)));
    // Little eyes and a smile.
    c.drawCircle(Offset(-r * .28, y0 - r * .12), r * .1, fill(const Color(0xFF2A1846)));
    c.drawCircle(Offset(r * .28, y0 - r * .12), r * .1, fill(const Color(0xFF2A1846)));
    c.drawArc(
      Rect.fromCenter(center: Offset(0, y0 + r * .02), width: r * .3, height: r * .2),
      .2,
      math.pi - .4,
      false,
      stroke(const Color(0xFF2A1846), r * .06),
    );
  }

  void _splats(Canvas c, Sim sim) {
    for (final sp in sim.splats) {
      final a = (1 - (sim.t - sp.born) / splatLife).clamp(0.0, 1.0);
      final col = Color.fromRGBO(120, 78, 50, .85 * a);
      final o = Offset(sp.x, -sp.y);
      c.drawOval(Rect.fromCenter(center: o + const Offset(0, -.04), width: .62, height: .14), fill(col));
      for (var k = 0; k < 4; k++) {
        final dx = (k - 1.5) * .22;
        c.drawCircle(o + Offset(dx, -.1 - (k.isEven ? .08 : .16)), .045, fill(col));
      }
    }
  }

  void _bits(Canvas c, Sim sim) {
    for (final b in sim == g.sim ? g.bits : const <Bit>[]) {
      final age = sim.t - b.born;
      final a = (1 - age / b.life).clamp(0.0, 1.0);
      final o = Offset(b.x, -b.y);
      switch (b.kind) {
        case 0:
          c.save();
          c.translate(o.dx, o.dy);
          c.rotate(age * 8 + b.color);
          c.drawRect(
            Rect.fromCenter(center: Offset.zero, width: b.size * 1.4, height: b.size * .7),
            fill(_confetti[b.color].withValues(alpha: a)),
          );
          c.restore();
        case 1:
          paintStarShape(c, o, b.size * 1.2, age * 4, const Color(0xFFFFE066).withValues(alpha: a), outline: false);
        case 2:
          c.drawCircle(o, b.size * (1 + age * 2), fill(Color.fromRGBO(255, 255, 255, a * .7)));
        case 3:
          c.drawCircle(o, b.size * (1 + age), fill(Color.fromRGBO(255, 255, 255, a * .9)));
      }
    }
  }

  @override
  bool shouldRepaint(StagePainter old) => true;
}
