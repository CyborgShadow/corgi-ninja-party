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
    final th = themeOf(g.world);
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
    paintGate(c, time, a: hoodOf(g.world), b: const Color(0xFFFFD23F));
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
    final world = g.world;
    if (world == 9) _planets(c, size, time);
    // Clouds drift slowly with a little parallax (none in the dusky woods).
    if (!th.night && world != 7) {
      final col = world == 8 ? const Color(0xEEFFE6F4) : const Color(0xDDFFFFFF);
      for (var k = 0; k < (world == 6 ? 3 : 5); k++) {
        final span = w + s * 8;
        final x = ((k * 397 + time * s * .15 - cam.x * s * .1) % span + span) % span - s * 4;
        final y = h * (.1 + (k * .13) % .35);
        _cloud(c, Offset(x, y), s * (1 + (k % 3) * .3), col);
      }
    }
    // Far scenery, very slow: hills, a little town, the sea, mesas or cotton candy.
    final baseY = size.height + cam.bottom * s - 2 * s;
    switch (world) {
      case 2:
        _town(c, size, th, baseY);
      case 3:
        _sea(c, size, th, baseY, time);
      case 6:
        _mesas(c, size, th, baseY);
      case 8:
        _cottonCandy(c, size, th, baseY);
      default:
        _hills(c, size, th.far, baseY, .25, 2.4, .9, .7);
        if (world == 7) _bigMushrooms(c, size, th, baseY);
        if (world == 5) _farPines(c, size, baseY);
    }
    // Near hills (the surf at the seaside, low dunes in the canyon).
    if (world == 3) {
      _surf(c, size, th, baseY, time);
    } else if (world == 6) {
      _hills(c, size, th.near, baseY, .5, 1.0, .35, .3);
    } else {
      _hills(c, size, th.near, baseY, .5, 1.3, .6, .5);
    }
    // Things in the air: falling leaves, snowflakes, fireflies.
    switch (world) {
      case 4:
        _leaves(c, size, time);
      case 5:
        _snow(c, size, time);
      case 7:
        _fireflies(c, size, time);
    }
  }

  /// A rolling hill line at [par] parallax, [lift] tiles above the base.
  void _hills(Canvas c, Size size, Color col, double baseY, double par, double lift, double a1, double a2) {
    final s = cam.scale, w = size.width, h = size.height;
    final p = Path()..moveTo(0, h);
    final phase = par < .4 ? 0.0 : 2.0;
    final f1 = par < .4 ? .35 : .5, f2 = par < .4 ? .13 : .21;
    for (var px = 0.0; px <= w + 8; px += 8) {
      final wx = px / s + cam.x * par;
      p.lineTo(px, baseY - s * (lift + math.sin(wx * f1 + phase) * a1 + math.sin(wx * f2 + (par < .4 ? 1 : 0)) * a2));
    }
    p
      ..lineTo(w + 8, h)
      ..close();
    c.drawPath(p, fill(col));
  }

  /// Hill height (pixels from the top) of the far hills at screen x.
  double _farHillY(double px, double baseY) {
    final s = cam.scale;
    final wx = px / s + cam.x * .25;
    return baseY - s * (2.4 + math.sin(wx * .35) * .9 + math.sin(wx * .13 + 1) * .7);
  }

  void _town(Canvas c, Size size, Theme3 th, double baseY) {
    final s = cam.scale, w = size.width, h = size.height;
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
  }

  /// The far sea with a flat horizon, sparkles and a little sailboat.
  void _sea(Canvas c, Size size, Theme3 th, double baseY, double time) {
    final s = cam.scale, w = size.width, h = size.height;
    final top = baseY - s * 2.6;
    c.drawRect(Rect.fromLTRB(0, top, w, h), fill(th.far));
    c.drawRect(Rect.fromLTRB(0, top, w, top + s * .12), fill(const Color(0x66FFFFFF)));
    // Sparkles on the water.
    final shine = stroke(const Color(0x88FFFFFF), s * .06);
    for (var k = 0; k < 14; k++) {
      final span = w + s * 2;
      final x = ((k * 233.0 - cam.x * s * .2) % span + span) % span - s;
      final y = top + s * (.4 + (k * .37) % 1.4);
      final len = s * (.25 + .15 * math.sin(time * 2 + k));
      c.drawLine(Offset(x - len, y), Offset(x + len, y), shine);
    }
    // A sailboat bobbing far away.
    final span = w + s * 6;
    final bx = ((w * .3 + time * s * .08 - cam.x * s * .15) % span + span) % span - s * 3;
    final by = top + s * .55 + math.sin(time * 1.5) * s * .05;
    c.drawPath(
      Path()
        ..moveTo(bx - s * .55, by)
        ..lineTo(bx + s * .55, by)
        ..lineTo(bx + s * .35, by + s * .25)
        ..lineTo(bx - s * .35, by + s * .25)
        ..close(),
      fill(const Color(0xFFFF6B6B)),
    );
    c.drawPath(
      Path()
        ..moveTo(bx - s * .04, by - s * .08)
        ..lineTo(bx - s * .04, by - s * .95)
        ..lineTo(bx - s * .5, by - s * .08)
        ..close(),
      fill(const Color(0xFFFFFFFF)),
    );
    c.drawPath(
      Path()
        ..moveTo(bx + s * .04, by - s * .08)
        ..lineTo(bx + s * .04, by - s * .75)
        ..lineTo(bx + s * .38, by - s * .08)
        ..close(),
      fill(const Color(0xFFFFE066)),
    );
  }

  /// Turquoise surf with rolling foam just behind the beach.
  void _surf(Canvas c, Size size, Theme3 th, double baseY, double time) {
    final s = cam.scale, w = size.width, h = size.height;
    final p = Path()..moveTo(0, h);
    final top = Path();
    for (var px = 0.0; px <= w + 8; px += 8) {
      final wx = px / s + cam.x * .5;
      final y = baseY - s * (1.1 + math.sin(wx * 1.4 + time * 1.6) * .12 + math.sin(wx * .3) * .15);
      p.lineTo(px, y);
      if (px == 0) {
        top.moveTo(px, y);
      } else {
        top.lineTo(px, y);
      }
    }
    p
      ..lineTo(w + 8, h)
      ..close();
    c.drawPath(p, fill(th.near));
    c.drawPath(top, stroke(const Color(0xDDFFFFFF), s * .1));
  }

  /// Flat-topped red rock mesas in the far distance.
  void _mesas(Canvas c, Size size, Theme3 th, double baseY) {
    final s = cam.scale, w = size.width, h = size.height;
    final lightTop = fill(Color.lerp(th.far, const Color(0xFFFFFFFF), .22)!);
    final band = fill(Color.lerp(th.far, const Color(0xFF000000), .08)!);
    final body = fill(th.far);
    final bw = s * 3.2;
    final shift = cam.x * s * .25;
    final i0 = (shift / bw).floor() - 1;
    c.drawRect(Rect.fromLTRB(0, baseY - s * 1.4, w, h), body);
    for (var i = i0; i < i0 + w / bw + 3; i++) {
      final hsh = (i * 2654435761) & 0xFFFF;
      if (hsh % 3 == 1) continue;
      final cx = i * bw - shift;
      final mw = s * (1.6 + (hsh % 4) * .6);
      final mh = s * (2.4 + (hsh % 5) * .45);
      final top = baseY - mh;
      final r = Path()
        ..moveTo(cx - mw / 2 - s * .5, baseY - s * 1.3)
        ..lineTo(cx - mw / 2, top)
        ..lineTo(cx + mw / 2, top)
        ..lineTo(cx + mw / 2 + s * .5, baseY - s * 1.3)
        ..close();
      c.drawPath(r, body);
      c.drawRect(Rect.fromLTRB(cx - mw / 2, top, cx + mw / 2, top + s * .22), lightTop);
      c.drawRect(Rect.fromLTRB(cx - mw / 2 - s * .2, top + mh * .45, cx + mw / 2 + s * .2, top + mh * .45 + s * .14), band);
    }
  }

  /// Big puffy cotton candy clouds instead of hills.
  void _cottonCandy(Canvas c, Size size, Theme3 th, double baseY) {
    final s = cam.scale, w = size.width, h = size.height;
    final body = fill(th.far);
    final hi = fill(const Color(0x66FFFFFF));
    final bw = s * 1.6;
    final shift = cam.x * s * .25;
    final i0 = (shift / bw).floor() - 2;
    c.drawRect(Rect.fromLTRB(0, baseY - s * 2.2, w, h), body);
    for (var i = i0; i < i0 + w / bw + 4; i++) {
      final hsh = (i * 2654435761) & 0xFFFF;
      final o = Offset(i * bw - shift, baseY - s * (2.3 + (hsh % 4) * .35));
      final r = s * (1.0 + (hsh % 3) * .25);
      c.drawCircle(o, r, body);
      c.drawCircle(o + Offset(-r * .3, -r * .35), r * .35, hi);
    }
    // A second, sunnier row in front.
    final row2 = fill(const Color(0xFFFFF0F8));
    final shift2 = cam.x * s * .35;
    final j0 = (shift2 / bw).floor() - 2;
    c.drawRect(Rect.fromLTRB(0, baseY - s * 1.2, w, h), row2);
    for (var i = j0; i < j0 + w / bw + 4; i++) {
      final hsh = (i * 40503) & 0xFFFF;
      c.drawCircle(Offset(i * bw - shift2, baseY - s * (1.3 + (hsh % 3) * .2)), s * (.7 + (hsh % 2) * .2), row2);
    }
  }

  /// Giant spotty mushrooms standing on the far hills.
  void _bigMushrooms(Canvas c, Size size, Theme3 th, double baseY) {
    final s = cam.scale, w = size.width;
    final stem = fill(Color.lerp(const Color(0xFFE9DCC8), th.far, .35)!);
    final caps = [const Color(0xFFE76F8A), const Color(0xFFF2A65A), const Color(0xFFB98CE0)];
    final spot = fill(const Color(0x99FFFFFF));
    final bw = s * 4.5;
    final shift = cam.x * s * .25;
    final i0 = (shift / bw).floor() - 1;
    for (var i = i0; i < i0 + w / bw + 3; i++) {
      final hsh = (i * 2654435761) & 0xFFFF;
      final x = i * bw - shift + (hsh % 7) * s * .3;
      final gy = _farHillY(x, baseY) + s * .3;
      final tall = s * (1.6 + (hsh % 3) * .5);
      final cw = s * (1.6 + (hsh % 2) * .5);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x - s * .2, gy - tall, x + s * .2, gy), Radius.circular(s * .1)), stem);
      final cap = Rect.fromCenter(center: Offset(x, gy - tall), width: cw, height: cw * .9);
      c.drawArc(cap, math.pi, math.pi, true, fill(Color.lerp(caps[hsh % 3], th.far, .3)!));
      c.drawCircle(Offset(x - cw * .2, gy - tall - cw * .2), s * .12, spot);
      c.drawCircle(Offset(x + cw * .18, gy - tall - cw * .12), s * .09, spot);
    }
  }

  /// Snowy pine trees on the far hills.
  void _farPines(Canvas c, Size size, double baseY) {
    final s = cam.scale, w = size.width;
    final pine = fill(const Color(0xFF9CC9C0));
    final snow = fill(const Color(0xFFFFFFFF));
    final bw = s * 1.6;
    final shift = cam.x * s * .25;
    final i0 = (shift / bw).floor() - 1;
    for (var i = i0; i < i0 + w / bw + 3; i++) {
      final hsh = (i * 2654435761) & 0xFFFF;
      if (hsh % 5 < 2) continue;
      final x = i * bw - shift + (hsh % 5) * s * .15;
      final gy = _farHillY(x, baseY) + s * .15;
      final t = s * (.55 + (hsh % 3) * .15);
      c.drawPath(
        Path()
          ..moveTo(x - t * .38, gy)
          ..lineTo(x, gy - t)
          ..lineTo(x + t * .38, gy)
          ..close(),
        pine,
      );
      c.drawPath(
        Path()
          ..moveTo(x - t * .13, gy - t * .66)
          ..lineTo(x, gy - t)
          ..lineTo(x + t * .13, gy - t * .66)
          ..close(),
        snow,
      );
    }
  }

  /// A ringed planet, a little moon and a shooting star now and then.
  void _planets(Canvas c, Size size, double time) {
    final s = cam.scale, w = size.width, h = size.height;
    final p = Offset(w * .25 - cam.x * s * .03, h * .22);
    final ring = Rect.fromCenter(center: p, width: s * 2.4, height: s * .6);
    final ringPaint = stroke(const Color(0xFFFFD27A), s * .14);
    c.drawArc(ring, math.pi, math.pi, false, ringPaint);
    c.drawCircle(p, s * .75, fill(const Color(0xFFFF8FC0)));
    c.drawCircle(p + Offset(-s * .1, s * .25), s * .5, fill(const Color(0x33FFFFFF)));
    c.drawCircle(p + Offset(-s * .3, -s * .3), s * .16, fill(const Color(0x66FFFFFF)));
    c.drawArc(ring, 0, math.pi, false, ringPaint);
    c.drawCircle(Offset(w * .55 - cam.x * s * .04, h * .1), s * .3, fill(const Color(0xFF7FE3FF)));
    c.drawCircle(Offset(w * .55 - cam.x * s * .04 - s * .08, h * .1 - s * .08), s * .08, fill(const Color(0x88FFFFFF)));
    // Shooting star.
    final k = time % 6;
    if (k < 1) {
      final a = Offset(w * (.9 - k * .5), h * (.05 + k * .25));
      c.drawLine(a, a + Offset(s * 1.6, -s * .8), stroke(Color.fromRGBO(255, 250, 220, .5 * (1 - k)), s * .07));
      c.drawCircle(a, s * .09, fill(Color.fromRGBO(255, 250, 220, 1 - k)));
    }
  }

  void _leaves(Canvas c, Size size, double time) {
    final s = cam.scale, w = size.width, h = size.height;
    const cols = [Color(0xFFE8642C), Color(0xFFF2A33A), Color(0xFFD9452B), Color(0xFFF5C84C)];
    for (var k = 0; k < 12; k++) {
      final span = w + s * 2;
      final x = ((k * 211.0 + math.sin(time * .8 + k) * s * .6 - cam.x * s * .3 - time * s * .3) % span + span) % span - s;
      final y = ((k * 97.0 + time * s * (.5 + (k % 3) * .15)) % (h * .8));
      c.save();
      c.translate(x, y);
      c.rotate(time * (1 + k % 2) + k);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: s * .3, height: s * .16), fill(cols[k % 4]));
      c.restore();
    }
  }

  void _snow(Canvas c, Size size, double time) {
    final s = cam.scale, w = size.width, h = size.height;
    final p = fill(const Color(0xEEFFFFFF));
    for (var k = 0; k < 36; k++) {
      final span = w + s;
      final x = ((k * 157.0 + math.sin(time + k) * s * .3 - cam.x * s * .3) % span + span) % span - s * .5;
      final y = (k * 61.0 + time * s * (.6 + (k % 3) * .2)) % h;
      c.drawCircle(Offset(x, y), s * (.05 + (k % 3) * .025), p);
    }
  }

  void _fireflies(Canvas c, Size size, double time) {
    final s = cam.scale, w = size.width, h = size.height;
    for (var k = 0; k < 18; k++) {
      final span = w + s * 2;
      final x = ((k * 173.0 + math.sin(time * .7 + k * 2) * s * .8 - cam.x * s * .35) % span + span) % span - s;
      final y = h * (.15 + (k * .29) % .65) + math.cos(time * .9 + k) * s * .4;
      final glow = .5 + .5 * math.sin(time * 3 + k * 1.7);
      c.drawCircle(Offset(x, y), s * .22, fill(Color.fromRGBO(255, 240, 140, .18 * glow)));
      c.drawCircle(Offset(x, y), s * .06, fill(Color.fromRGBO(255, 248, 190, .5 + .5 * glow)));
    }
  }

  void _cloud(Canvas c, Offset o, double s, [Color col = const Color(0xDDFFFFFF)]) {
    final p = fill(col);
    c.drawCircle(o, s * .5, p);
    c.drawCircle(o + Offset(s * .55, s * .1), s * .4, p);
    c.drawCircle(o + Offset(-s * .55, s * .12), s * .35, p);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(o.dx - s * .9, o.dy, o.dx + s * .95, o.dy + s * .45), Radius.circular(s * .22)), p);
  }

  /// Scenery in the world layer, behind the ground: flowers, bamboo, lanterns,
  /// beach umbrellas, pumpkins, snowmen, cacti, mushrooms, candy and crystals.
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
        case 3:
          _beachDecor(c, x, gt.toDouble(), hsh, time);
        case 4:
          _orchardDecor(c, x, gt.toDouble(), hsh, time);
        case 5:
          _snowDecor(c, x, gt.toDouble(), hsh, time);
        case 6:
          _canyonDecor(c, x, gt.toDouble(), hsh, time);
        case 7:
          _woodsDecor(c, x, gt.toDouble(), hsh, time);
        case 8:
          _candyDecor(c, x, gt.toDouble(), hsh, time);
        case 9:
          _skyDecor(c, x, gt.toDouble(), hsh, time);
      }
    }
  }

  // World decor. Each draws at column x on ground top gt (tile units, y up is
  // negative). Everything stays low or round so it never looks like a ledge.

  void _beachDecor(Canvas c, int x, double gt, int hsh, double time) {
    if (hsh % 9 == 0) {
      // Striped beach umbrella, tilted.
      final bx = x + .5;
      c.save();
      c.translate(bx, -gt);
      c.rotate(hsh.isEven ? .18 : -.18);
      c.scale(.85);
      c.drawLine(Offset.zero, const Offset(0, -1.7), stroke(const Color(0xFFFFFFFF), .07));
      const cols = [Color(0xFFFF5F7E), Color(0xFFFFFFFF), Color(0xFF22B8CF), Color(0xFFFFFFFF), Color(0xFFFFD23F), Color(0xFFFFFFFF)];
      final dome = Rect.fromCenter(center: const Offset(0, -1.55), width: 1.7, height: 1.0);
      for (var k = 0; k < 6; k++) {
        c.drawArc(dome, math.pi + k * math.pi / 6, math.pi / 6 + .01, true, fill(cols[(k + hsh) % 6]));
      }
      c.drawCircle(const Offset(0, -2.07), .07, fill(const Color(0xFFFF5F7E)));
      c.restore();
    } else if (hsh % 9 == 4) {
      // A little sandcastle with a flag.
      final p = fill(const Color(0xFFF2CF8A));
      final d = fill(const Color(0xFFD9AE66));
      c.drawRect(Rect.fromLTRB(x + .2, -gt - .35, x + .8, -gt), p);
      c.drawRect(Rect.fromLTRB(x + .38, -gt - .6, x + .62, -gt - .3), p);
      for (var k = 0; k < 3; k++) {
        c.drawRect(Rect.fromLTWH(x + .2 + k * .24, -gt - .43, .12, .1), p);
      }
      c.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(x + .44, -gt - .2, x + .56, -gt),
          topLeft: const Radius.circular(.06),
          topRight: const Radius.circular(.06),
        ),
        d,
      );
      c.drawLine(Offset(x + .5, -gt - .6), Offset(x + .5, -gt - .9), stroke(const Color(0xFF6B4A2E), .03));
      c.drawPath(
        Path()
          ..moveTo(x + .5, -gt - .9)
          ..lineTo(x + .5 + .22 + math.sin(time * 4 + x) * .03, -gt - .83)
          ..lineTo(x + .5, -gt - .76)
          ..close(),
        fill(const Color(0xFFFF5F7E)),
      );
    } else if ((hsh >> 5) % 5 == 1) {
      // A pink seashell.
      final o = Offset(x + .3 + (hsh % 5) * .1, -gt - .1);
      c.drawArc(Rect.fromCenter(center: o, width: .32, height: .3), math.pi, math.pi, true, fill(const Color(0xFFFFB3C7)));
      for (var k = 1; k < 4; k++) {
        final a = math.pi + k * math.pi / 4;
        c.drawLine(o, o + Offset(math.cos(a), math.sin(a)) * .14, stroke(const Color(0xFFE9849E), .02));
      }
    }
  }

  void _orchardDecor(Canvas c, int x, double gt, int hsh, double time) {
    if (hsh % 8 == 0) {
      // A round autumn tree.
      final tx = x + .5;
      final cols = [const Color(0xFFE8642C), const Color(0xFFF2A33A), const Color(0xFFD9452B)];
      final col = cols[hsh % 3];
      c.drawLine(Offset(tx, -gt), Offset(tx, -gt - 1.5), stroke(const Color(0xFF7A4A2A), .2));
      c.drawLine(Offset(tx, -gt - 1.0), Offset(tx + .35, -gt - 1.45), stroke(const Color(0xFF7A4A2A), .1));
      final sway = math.sin(time * 1.1 + x) * .03;
      c.drawCircle(Offset(tx + sway, -gt - 2.1), .75, fill(col));
      c.drawCircle(Offset(tx - .5 + sway, -gt - 1.7), .5, fill(col));
      c.drawCircle(Offset(tx + .55 + sway, -gt - 1.75), .5, fill(col));
      c.drawCircle(Offset(tx - .2 + sway, -gt - 2.35), .25, fill(const Color(0x33FFFFFF)));
    } else if (hsh % 5 == 1) {
      // A pumpkin.
      final o = Offset(x + .5, -gt - .27);
      final r = .25 + (hsh % 3) * .05;
      final p = fill(const Color(0xFFF28A1E));
      c.drawOval(Rect.fromCenter(center: o + Offset(-r * .45, 0), width: r * 1.3, height: r * 1.9), p);
      c.drawOval(Rect.fromCenter(center: o + Offset(r * .45, 0), width: r * 1.3, height: r * 1.9), p);
      c.drawOval(Rect.fromCenter(center: o, width: r * 1.3, height: r * 2), fill(const Color(0xFFFF9F2E)));
      c.drawLine(o - Offset(0, r * .9), o - Offset(-.05, r * 1.3), stroke(const Color(0xFF4E8A2E), .07));
      c.drawOval(Rect.fromCenter(center: o - Offset(-r * .45, r * 1.1), width: .2, height: .1), fill(const Color(0xFF6DB33F)));
    } else if (hsh % 6 == 2) {
      // A crunchy leaf pile.
      const cols = [Color(0xFFE8642C), Color(0xFFF2A33A), Color(0xFFD9452B), Color(0xFFF5C84C)];
      for (var k = 0; k < 7; k++) {
        final o = Offset(x + .15 + (k * .37) % .75, -gt - .05 - (k % 3) * .07 - (k == 3 ? .1 : 0));
        c.drawOval(Rect.fromCenter(center: o, width: .26, height: .15), fill(cols[(k + hsh) % 4]));
      }
    }
  }

  void _snowDecor(Canvas c, int x, double gt, int hsh, double time) {
    if (hsh % 9 == 0) {
      // A snowman with a scarf.
      final sx = x + .5;
      final snow = fill(const Color(0xFFFFFFFF));
      final shade = fill(const Color(0xFFDCEBFA));
      c.drawCircle(Offset(sx, -gt - .35), .38, shade);
      c.drawCircle(Offset(sx - .03, -gt - .38), .34, snow);
      c.drawCircle(Offset(sx, -gt - .95), .27, shade);
      c.drawCircle(Offset(sx - .02, -gt - .97), .24, snow);
      c.drawCircle(Offset(sx - .07, -gt - 1.02), .03, fill(ink));
      c.drawCircle(Offset(sx + .08, -gt - 1.02), .03, fill(ink));
      c.drawPath(
        Path()
          ..moveTo(sx, -gt - .97)
          ..lineTo(sx + .22, -gt - .93)
          ..lineTo(sx, -gt - .91)
          ..close(),
        fill(const Color(0xFFFF8A2C)),
      );
      final scarf = const Color(0xFF3FA7FF);
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(sx - .24, -gt - .78, sx + .24, -gt - .68), const Radius.circular(.05)),
        fill(scarf),
      );
      c.drawLine(Offset(sx + .14, -gt - .72), Offset(sx + .2, -gt - .52 + math.sin(time * 3 + x) * .02), stroke(scarf, .08));
      c.drawLine(Offset(sx - .3, -gt - .5), Offset(sx - .55, -gt - .72), stroke(const Color(0xFF7A4A2A), .04));
      c.drawLine(Offset(sx + .3, -gt - .5), Offset(sx + .55, -gt - .7), stroke(const Color(0xFF7A4A2A), .04));
    } else if (hsh % 7 == 1) {
      // A snowy pine.
      final px = x + .5;
      c.drawRect(Rect.fromLTRB(px - .07, -gt - .3, px + .07, -gt), fill(const Color(0xFF7A4A2A)));
      for (var k = 0; k < 3; k++) {
        final by = -gt - .25 - k * .45, wd = .6 - k * .15;
        c.drawPath(
          Path()
            ..moveTo(px - wd, by)
            ..lineTo(px, by - .7)
            ..lineTo(px + wd, by)
            ..close(),
          fill(const Color(0xFF2F9E7A)),
        );
        c.drawPath(
          Path()
            ..moveTo(px - wd * .45, by - .38)
            ..lineTo(px, by - .7)
            ..lineTo(px + wd * .45, by - .38)
            ..close(),
          fill(const Color(0xFFFFFFFF)),
        );
      }
    } else if (hsh % 6 == 2) {
      // A little pile of snowballs.
      final p = fill(const Color(0xFFFFFFFF));
      final o = Offset(x + .5, -gt - .1);
      c.drawCircle(o + const Offset(-.13, 0), .11, p);
      c.drawCircle(o + const Offset(.13, 0), .11, p);
      c.drawCircle(o + const Offset(0, -.16), .11, p);
    }
  }

  void _canyonDecor(Canvas c, int x, double gt, int hsh, double time) {
    final green = fill(const Color(0xFF4DB36A));
    final dark = stroke(const Color(0xFF3A9555), .03);
    if (hsh % 6 == 0) {
      // A friendly saguaro with a pink flower.
      final cx = x + .5;
      final tall = 1.5 + (hsh % 3) * .3;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(cx - .17, -gt - tall, cx + .17, -gt), const Radius.circular(.17)), green);
      // Arms.
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(cx - .55, -gt - tall * .62, cx - .3, -gt - tall * .3), const Radius.circular(.12)),
        green,
      );
      c.drawRect(Rect.fromLTRB(cx - .5, -gt - tall * .42, cx, -gt - tall * .3), green);
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(cx + .3, -gt - tall * .78, cx + .55, -gt - tall * .45), const Radius.circular(.12)),
        green,
      );
      c.drawRect(Rect.fromLTRB(cx, -gt - tall * .57, cx + .5, -gt - tall * .45), green);
      c.drawLine(Offset(cx, -gt - tall + .15), Offset(cx, -gt - .1), dark);
      final f = Offset(cx, -gt - tall - .02);
      for (var k = 0; k < 5; k++) {
        final a = k * math.pi * 2 / 5;
        c.drawCircle(f + Offset(math.cos(a), math.sin(a)) * .08, .06, fill(const Color(0xFFFF7EB6)));
      }
      c.drawCircle(f, .05, fill(const Color(0xFFFFE066)));
    } else if (hsh % 5 == 2) {
      // A round barrel cactus with a flower on top.
      final o = Offset(x + .5, -gt - .25);
      c.drawOval(Rect.fromCenter(center: o, width: .5, height: .5), green);
      c.drawLine(o + const Offset(0, -.22), o + const Offset(0, .22), dark);
      c.drawCircle(o + const Offset(0, -.26), .07, fill(const Color(0xFFFFB13B)));
    } else if (hsh % 7 == 3) {
      // A smooth red rock.
      c.drawOval(Rect.fromLTRB(x + .15, -gt - .3, x + .85, -gt + .05), fill(const Color(0xFFB8573A)));
      c.drawOval(Rect.fromLTRB(x + .3, -gt - .25, x + .55, -gt - .15), fill(const Color(0x33FFFFFF)));
    }
  }

  void _woodsDecor(Canvas c, int x, double gt, int hsh, double time) {
    if (hsh % 4 == 0) {
      // A spotty mushroom, a pair when lucky.
      final caps = [const Color(0xFFE94F4F), const Color(0xFFFF9F43), const Color(0xFFB27CE0)];
      void shroom(double mx, double tall, double cw, Color cap) {
        c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTRB(mx - cw * .14, -gt - tall, mx + cw * .14, -gt), Radius.circular(cw * .1)),
          fill(const Color(0xFFF6EAD7)),
        );
        final r = Rect.fromCenter(center: Offset(mx, -gt - tall), width: cw, height: cw * .95);
        c.drawArc(r, math.pi, math.pi, true, fill(cap));
        c.drawCircle(Offset(mx - cw * .22, -gt - tall - cw * .18), cw * .09, fill(const Color(0xFFFFFFFF)));
        c.drawCircle(Offset(mx + cw * .15, -gt - tall - cw * .28), cw * .07, fill(const Color(0xFFFFFFFF)));
        c.drawCircle(Offset(mx + cw * .3, -gt - tall - cw * .08), cw * .055, fill(const Color(0xFFFFFFFF)));
      }

      shroom(x + .45, .55 + (hsh % 3) * .12, .75, caps[hsh % 3]);
      if (hsh % 8 == 0) shroom(x + .9, .3, .42, caps[(hsh + 1) % 3]);
    } else if (hsh % 5 == 1) {
      // A fern.
      final fx = x + .5;
      for (var k = -2; k <= 2; k++) {
        final tip = Offset(fx + k * .2 + math.sin(time + x) * .02, -gt - .55 + k.abs() * .12);
        c.drawLine(Offset(fx, -gt), tip, stroke(const Color(0xFF2E8B57), .08));
      }
    }
  }

  void _candyDecor(Canvas c, int x, double gt, int hsh, double time) {
    if (hsh % 6 == 0) {
      // A swirly lollipop.
      final lx = x + .5;
      c.drawLine(Offset(lx, -gt), Offset(lx, -gt - 1.3), stroke(const Color(0xFFFFFFFF), .08));
      final o = Offset(lx, -gt - 1.55);
      const cols = [Color(0xFFFF5FA2), Color(0xFF22B8CF), Color(0xFF7B6CFF), Color(0xFF3DDC84)];
      c.drawCircle(o, .36, fill(cols[hsh % 4]));
      c.drawArc(Rect.fromCircle(center: o, radius: .24), time * 1.5, 4, false, stroke(const Color(0xFFFFFFFF), .07));
      c.drawArc(Rect.fromCircle(center: o, radius: .11), time * 1.5 + 2, 3.5, false, stroke(const Color(0xFFFFFFFF), .06));
    } else if (hsh % 7 == 1) {
      // A candy cane.
      final cx = x + .45;
      final white = stroke(const Color(0xFFFFFFFF), .13);
      c.drawLine(Offset(cx, -gt), Offset(cx, -gt - .85), white);
      c.drawArc(Rect.fromCircle(center: Offset(cx + .17, -gt - .85), radius: .17), math.pi, math.pi, false, white);
      final red = stroke(const Color(0xFFFF4F6D), .05);
      for (var k = 0; k < 4; k++) {
        c.drawLine(Offset(cx - .06, -gt - .1 - k * .2), Offset(cx + .06, -gt - .2 - k * .2), red);
      }
    } else if (hsh % 5 == 2) {
      // Gumdrops.
      const cols = [Color(0xFFFF7EB6), Color(0xFFFFD23F), Color(0xFF3DDC84), Color(0xFF9F94FF)];
      for (var k = 0; k < 2; k++) {
        final o = Offset(x + .3 + k * .38, -gt);
        final r = Rect.fromCenter(center: o, width: .32, height: .56 - k * .08);
        c.drawArc(r, math.pi, math.pi, true, fill(cols[(hsh + k) % 4]));
        c.drawCircle(o + const Offset(-.05, -.15), .03, fill(const Color(0xAAFFFFFF)));
      }
    }
  }

  void _skyDecor(Canvas c, int x, double gt, int hsh, double time) {
    if (hsh % 5 == 0) {
      // Glowing crystals.
      const cols = [Color(0xFF7FE3FF), Color(0xFFB48CFF), Color(0xFFFF8FC0)];
      final col = cols[hsh % 3];
      final glow = .5 + .5 * math.sin(time * 2 + x);
      c.drawCircle(Offset(x + .5, -gt - .3), .5, fill(col.withValues(alpha: .12 + .1 * glow)));
      for (var k = 0; k < 3; k++) {
        final bx = x + .3 + k * .2, tall = k == 1 ? .75 : .45;
        c.drawPath(
          Path()
            ..moveTo(bx - .09, -gt)
            ..lineTo(bx - .09, -gt - tall + .12)
            ..lineTo(bx, -gt - tall)
            ..lineTo(bx + .09, -gt - tall + .12)
            ..lineTo(bx + .09, -gt)
            ..close(),
          fill(col),
        );
        c.drawLine(Offset(bx - .03, -gt - .08), Offset(bx - .03, -gt - tall + .15), stroke(const Color(0x88FFFFFF), .03));
      }
    } else if (hsh % 7 == 2) {
      // A little lamp post with a round glowing bulb.
      final lx = x + .5;
      c.drawLine(Offset(lx, -gt), Offset(lx, -gt - 1.4), stroke(const Color(0xFF8C82D9), .07));
      final glow = .6 + .4 * math.sin(time * 1.6 + x);
      final o = Offset(lx, -gt - 1.55);
      c.drawCircle(o, .45, fill(Color.fromRGBO(255, 230, 150, .18 * glow)));
      c.drawCircle(o, .17, fill(const Color(0xFFFFF0B3)));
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
          if (g.world == 8) {
            // Sprinkles on the chocolate.
            final a = Offset(x + .25 + hsh * .07, top + .6), b = Offset(x + .75 - hsh * .05, top + .35);
            c.drawLine(a, a + const Offset(.12, -.05), stroke(_confetti[hsh % 5], .06));
            c.drawLine(b, b + const Offset(.1, .06), stroke(_confetti[(hsh + 2) % 5], .06));
          } else {
            c.drawCircle(Offset(x + .25 + hsh * .07, top + .6), .07, dot);
            c.drawCircle(Offset(x + .75 - hsh * .05, top + .3), .05, dot);
          }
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
            if (g.world == 5) {
              // A cap of snow on the planks.
              c.drawRRect(
                RRect.fromRectAndRadius(Rect.fromLTRB(r.left, top - .06, r.right, top + .07), const Radius.circular(.06)),
                fill(const Color(0xFFFFFFFF)),
              );
            }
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
    final hood = hoodOf(g.world);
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
      paintCorgi(c, pose: win ? Pose.cheer : Pose.idle, t: time + k, facing: -1, hood: hoodOf(g.world + k));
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
    final br = breedAt(b.breed);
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
      text: TextSpan(text: breedAt(b.breed).name, style: fredoka(math.max(11, s * .32), const Color(0xFFFFFFFF))),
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
