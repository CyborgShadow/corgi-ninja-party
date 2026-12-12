// The dogs that move into your house, one per cleared stage, and the wiener dog
// bosses. All drawn in code by [paintDog].
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'art.dart';

enum Ears { pointy, floppy, round, long, bat, huge }

enum Tail { curl, up, fluffy, nub, long }

class Breed {
  final String name; // the dog's name, shown in the house
  final String breed;
  final double bodyLen, bodyH, legLen, headR, snout; // tile units
  final Ears ears;
  final Tail tail;
  final Color main, belly, accent; // accent: ears/saddle/spots/mask, per breed
  final bool spots, mask, fluffy, saddle;
  final Color? head, ear; // head and ear colors when they differ from main / the usual
  final bool blaze, brows, pompoms; // white face stripe, eyebrow dots, poodle pompoms
  const Breed(
    this.name,
    this.breed, {
    this.bodyLen = .9,
    this.bodyH = .42,
    this.legLen = .22,
    this.headR = .24,
    this.snout = .16,
    this.ears = Ears.floppy,
    this.tail = Tail.up,
    required this.main,
    required this.belly,
    required this.accent,
    this.spots = false,
    this.mask = false,
    this.fluffy = false,
    this.saddle = false,
    this.head,
    this.ear,
    this.blaze = false,
    this.brows = false,
    this.pompoms = false,
  });

  /// "Waffles the Beagle".
  String get title => '$name the $breed';
}

/// Stage n brings breeds[n] to your house. Every 5th stage (n % 5 == 4) is a
/// wiener dog boss, who moves in after you beat them.
const breeds = <Breed>[
  Breed(
    'Mochi',
    'Shiba Inu',
    ears: Ears.pointy,
    tail: Tail.curl,
    main: Color(0xFFE8873A),
    belly: Color(0xFFFFF3E0),
    accent: Color(0xFFE8873A),
  ),
  Breed(
    'Waffles',
    'Beagle',
    snout: .17,
    ears: Ears.long,
    saddle: true,
    blaze: true,
    main: Color(0xFFD9A066),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF3B2A22),
    ear: Color(0xFFB8743C),
  ),
  Breed(
    'Pudding',
    'Pug',
    snout: .06,
    ears: Ears.round,
    tail: Tail.curl,
    mask: true,
    main: Color(0xFFE9CFA0),
    belly: Color(0xFFF3E2C2),
    accent: Color(0xFF2E2622),
  ),
  Breed(
    'Coco',
    'Poodle',
    legLen: .27,
    ears: Ears.long,
    tail: Tail.fluffy,
    fluffy: true,
    pompoms: true,
    main: Color(0xFFFFC9DE),
    belly: Color(0xFFFFE3EE),
    accent: Color(0xFFFFB3D1),
  ),
  Breed(
    'Pickles',
    'Wiener dog',
    bodyLen: 2.2,
    bodyH: .44,
    legLen: .14,
    headR: .28,
    snout: .2,
    ears: Ears.long,
    tail: Tail.long,
    main: Color(0xFFB5562B),
    belly: Color(0xFFD9824E),
    accent: Color(0xFF8A3A18),
  ),
  Breed(
    'Blizzard',
    'Husky',
    ears: Ears.pointy,
    tail: Tail.curl,
    mask: true,
    blaze: true,
    main: Color(0xFF7E8AA3),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFFFFFFF),
  ),
  Breed('Dottie', 'Dalmatian', legLen: .3, spots: true, main: Color(0xFFFFFFFF), belly: Color(0xFFFFFFFF), accent: Color(0xFF2B2B2B)),
  Breed(
    'Sunny',
    'Golden Retriever',
    bodyLen: 1.05,
    legLen: .3,
    tail: Tail.fluffy,
    fluffy: true,
    main: Color(0xFFF2B450),
    belly: Color(0xFFF9D48A),
    accent: Color(0xFFE09A35),
  ),
  Breed(
    'Taco',
    'Chihuahua',
    bodyLen: .6,
    bodyH: .32,
    legLen: .18,
    headR: .2,
    snout: .08,
    ears: Ears.huge,
    main: Color(0xFFE2B47A),
    belly: Color(0xFFF7DDB8),
    accent: Color(0xFFFFB3A0),
  ),
  Breed(
    'Pretzel',
    'Wiener dog',
    bodyLen: 2.2,
    bodyH: .44,
    legLen: .14,
    headR: .28,
    snout: .2,
    ears: Ears.long,
    tail: Tail.long,
    brows: true,
    main: Color(0xFF2E2420),
    belly: Color(0xFFC9813F),
    accent: Color(0xFF1C1512),
  ),
  Breed(
    'Pepper',
    'Border Collie',
    snout: .19,
    ears: Ears.floppy,
    tail: Tail.fluffy,
    saddle: true,
    blaze: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF26222E),
    head: Color(0xFF26222E),
  ),
  Breed(
    'Bean',
    'French Bulldog',
    bodyLen: .75,
    bodyH: .44,
    snout: .05,
    ears: Ears.bat,
    tail: Tail.nub,
    main: Color(0xFF9AA0B0),
    belly: Color(0xFFE6E2EC),
    accent: Color(0xFFFFC0C8),
  ),
  Breed(
    'Cloud',
    'Samoyed',
    bodyLen: 1.0,
    ears: Ears.pointy,
    tail: Tail.curl,
    fluffy: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFEDEBF5),
  ),
  Breed(
    'Bear',
    'Bernese Mountain Dog',
    bodyLen: 1.1,
    bodyH: .5,
    legLen: .3,
    headR: .26,
    tail: Tail.fluffy,
    fluffy: true,
    saddle: true,
    blaze: true,
    brows: true,
    main: Color(0xFFB8642E),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF1E1A1A),
    head: Color(0xFF1E1A1A),
  ),
  Breed(
    'Pepperoni',
    'Wiener dog',
    bodyLen: 2.2,
    bodyH: .44,
    legLen: .14,
    headR: .28,
    snout: .2,
    ears: Ears.long,
    tail: Tail.long,
    main: Color(0xFFD9A066),
    belly: Color(0xFFF2CC94),
    accent: Color(0xFFA8642C),
  ),
];

/// The dog stage n brings home (any n; wraps around the list).
Breed breedAt(int i) => breeds[i % breeds.length];

/// The wiener dog bosses: stage 5 and stage 10 of every world (index into [breeds]).
final bossBreed = [for (var n = 4; n < 100; n += 5) n];

enum DogPose { idle, walk, sit, hop, sleep, wiggle, dizzy, happy, wet }

/// Roughly the box a standing dog fills, in tile units around its feet (facing
/// right; mirror it for facing -1). Good for layout and hit tests.
Rect dogBounds(Breed b) {
  final r = b.headR;
  final up = switch (b.ears) {
    Ears.pointy => r * .75,
    Ears.huge => r * 1.15,
    Ears.bat => r * .85,
    Ears.round => r * .05,
    _ => b.pompoms ? r * .55 : 0.0,
  };
  final top = -(b.legLen + b.bodyH + r * .5 + r * .95 + up);
  final back = switch (b.tail) {
    Tail.curl => .08,
    Tail.up => .2,
    Tail.fluffy => .36,
    Tail.nub => .06,
    Tail.long => .44,
  };
  return Rect.fromLTRB(-b.bodyLen / 2 - back, top, b.bodyLen / 2 + r * .85 + b.snout + .02, 0);
}

double _frac(double x) => x - x.floorToDouble();

Color _shade(Color c, double k) => Color.lerp(c, const Color(0xFF2A1846), k)!;

bool _dark(Color c) => c.computeLuminance() < .2;

/// Draws a dog standing at the origin (feet center; canvas y grows downward, so
/// up is negative), facing right unless [facing] is -1. Sizes in tile units.
/// [dirt] 0..1 draws cartoon mud/poop splotches (for the bath scene).
void paintDog(Canvas c, Breed b, {DogPose pose = DogPose.idle, double t = 0, int facing = 1, double dirt = 0}) {
  c.save();
  if (facing < 0) c.scale(-1, 1);
  _Dog(b, pose, t, dirt.clamp(0.0, 1.0)).paint(c);
  c.restore();
}

class _Dog {
  final Breed b;
  final DogPose pose;
  final double t, dirt;
  _Dog(this.b, this.pose, this.t, this.dirt);

  bool get wet => pose == DogPose.wet;
  bool get sleep => pose == DogPose.sleep;
  bool get sit => pose == DogPose.sit;
  bool get fluffy => b.fluffy && !wet;
  bool get long => b.bodyLen > 1.6;
  Color get headC => b.head ?? b.main;
  bool get droopy => b.ears == Ears.floppy || b.ears == Ears.long || b.ears == Ears.round;
  Color get earC => b.ear ?? (droopy ? b.accent : headC);
  double get legW => (b.bodyH * .27).clamp(.075, .12);
  double get bodyH => b.fluffy && wet ? b.bodyH * .86 : b.bodyH;
  bool get blink => (pose == DogPose.idle || pose == DogPose.walk || pose == DogPose.sit) && _frac(t / 3.3) > .955;

  double get wag => switch (pose) {
    DogPose.idle => math.sin(t * 6) * .22,
    DogPose.walk => math.sin(t * 8) * .25,
    DogPose.sit => math.sin(t * 5) * .2,
    DogPose.hop => math.sin(t * 14) * .35,
    DogPose.sleep => math.sin(t * 1.2) * .04,
    DogPose.wiggle => math.sin(t * 22) * .7,
    DogPose.dizzy => math.sin(t * 3) * .2,
    DogPose.happy => math.sin(t * 18) * .6,
    DogPose.wet => .7 + math.sin(t * 2) * .05,
  };

  void paint(Canvas c) {
    final leg = b.legLen, l = b.bodyLen, h = bodyH;
    // Hop height, bounces and tilts of the body.
    var lift = 0.0, tilt = 0.0;
    if (pose == DogPose.hop) {
      final k = math.sin(_frac(t * 1.5) * math.pi);
      lift = k * .34;
      tilt = -math.cos(_frac(t * 1.5) * math.pi) * .14;
    } else if (pose == DogPose.happy) {
      lift = math.sin(t * 9).abs() * .05;
    } else if (pose == DogPose.walk) {
      lift = math.sin(t * 20).abs() * .015;
    } else if (pose == DogPose.idle) {
      lift = math.sin(t * 3) * .008;
    }

    // Shadow on the ground.
    final sw = (l + b.headR) * (1 - lift * 1.2);
    c.drawOval(Rect.fromCenter(center: Offset(sleep ? l * .08 : 0, 0), width: sw, height: .1 * (1 - lift)), fill(const Color(0x22000000)));

    if (sit) {
      _paintSitting(c);
      return;
    }

    final bot = sleep ? 0.0 : -leg + .03;
    final top = bot - h * (sleep ? 1.04 : 1) * (sleep ? 1 + math.sin(t * 2) * .03 : 1);
    c.save();
    c.translate(0, -lift);
    if (tilt != 0) _rotateAbout(c, Offset(0, (top + bot) / 2), tilt);
    if (pose == DogPose.wiggle) {
      _rotateAbout(c, Offset(l / 2, bot), math.sin(t * 22) * .06);
      c.translate(math.sin(t * 22) * .015, 0);
    }
    if (pose == DogPose.dizzy) _rotateAbout(c, Offset(0, bot), math.sin(t * 4) * .04);

    // Legs (far side first, a little darker).
    if (!sleep) {
      final xs = [-l / 2 + legW * .9 + .03, l / 2 - legW * .9 - .03];
      for (final far in [true, false]) {
        for (var i = 0; i < 2; i++) {
          var swing = 0.0;
          if (pose == DogPose.walk) {
            swing = math.sin(t * 10 + (i == 0 ? math.pi : 0) + (far ? math.pi : 0)) * (long ? .55 : .42);
          } else if (pose == DogPose.hop) {
            swing = (i == 0 ? .5 : -.55) * math.sin(_frac(t * 1.5) * math.pi);
          } else if (pose == DogPose.happy) {
            swing = i == 1 && !far ? -.25 - math.sin(t * 9).abs() * .2 : 0;
          }
          _leg(c, Offset(xs[i] + (far ? .05 : 0), bot - .06), .06 - bot, swing, far, i == 0);
        }
      }
    }
    final tailFirst = b.tail != Tail.curl || wet || sleep;
    if (tailFirst) _tail(c, top, bot);
    _body(c, top, bot);
    if (!tailFirst) _tail(c, top, bot);
    if (sleep) {
      // Front paws tucked under the chin.
      for (final dx in [.0, .1]) {
        c.drawOval(
          Rect.fromCenter(center: Offset(l / 2 + dx - .02, -.035), width: legW * 1.6, height: .075),
          fill(_shade(b.belly, dx * .4)),
        );
      }
    }

    // Head.
    final r = b.headR;
    var hx = l / 2 - r * .15, hy = top - r * .45;
    var hRot = 0.0;
    if (long && !sleep) {
      hx = l / 2 + r * .05;
      hy = top - r * .55;
    }
    if (sleep) {
      hx = l / 2 + r * .25;
      hy = -r * .85;
      hRot = .12;
    }
    if (pose == DogPose.walk) hy += math.sin(t * 20).abs() * .015;
    if (pose == DogPose.dizzy) hRot = math.sin(t * 5) * .16;
    if (pose == DogPose.happy) hRot = -.08 + math.sin(t * 9) * .05;
    if (pose == DogPose.hop) hRot = -.1;
    if (pose == DogPose.wet) hRot = .1;
    if (pose == DogPose.idle) hRot = math.sin(t * 1.3) * .03;
    if (long && !sleep) {
      // A proud little neck lifts the wiener dog's head.
      c.drawLine(
        Offset(l / 2 - h * .45, top + h * .45),
        Offset(hx - r * .25, hy + r * .2),
        stroke(b.main, h * .75)..strokeCap = StrokeCap.round,
      );
      c.drawLine(Offset(l / 2 - h * .1, top + h * .7), Offset(hx + r * .05, hy + r * .55), stroke(b.belly, h * .3));
    }
    c.save();
    c.translate(hx, hy);
    c.rotate(hRot);
    _head(c);
    c.restore();
    c.restore();
    _effects(c, Offset(hx, hy - lift), top - lift, bot - lift);
  }

  void _rotateAbout(Canvas c, Offset p, double a) {
    c.translate(p.dx, p.dy);
    c.rotate(a);
    c.translate(-p.dx, -p.dy);
  }

  void _leg(Canvas c, Offset hip, double len, double swing, bool far, bool back) {
    c.save();
    c.translate(hip.dx, hip.dy);
    c.rotate(swing);
    final col = far ? _shade(b.main, .14) : b.main;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-legW / 2, 0, legW, len), Radius.circular(legW / 2)), fill(col));
    if (b.pompoms) {
      final pc = far ? _shade(b.main, .14) : b.main;
      c.drawOval(Rect.fromCenter(center: Offset(legW * .25, len - legW * .3), width: legW * 1.4, height: legW * .75), fill(pc));
      c.drawCircle(Offset(0, len * .62), legW * .95, fill(pc));
      c.drawCircle(Offset(legW * .3, len * .62 - legW * .35), legW * .3, fill(const Color(0x55FFFFFF)));
    } else {
      final paw = b.belly == b.main ? _shade(b.main, .05) : b.belly;
      c.drawOval(
        Rect.fromCenter(center: Offset(legW * .25, len - legW * .3), width: legW * 1.5, height: legW * .8),
        fill(far ? _shade(paw, .14) : paw),
      );
    }
    if (b.spots && !far) c.drawCircle(Offset(0, len * .35), legW * .3, fill(b.accent));
    _mud(c, [Offset(0, len * .55)], legW * .55, Rect.fromLTWH(-legW, 0, legW * 2, len));
    c.restore();
  }

  void _body(Canvas c, double top, double bot, [double? len]) {
    final l = len ?? b.bodyLen, h = bot - top;
    final rect = Rect.fromLTRB(-l / 2, top, l / 2, bot);
    final body = RRect.fromRectAndRadius(rect, Radius.circular(h / 2));
    final main = fill(b.main);
    if (fluffy) {
      // A puffy cloud outline: soft bumps along the back, fluffy pants,
      // belly feathers and a chest ruff.
      final n = math.max(2, (l / (h * .6)).round());
      for (var k = 0; k <= n; k++) {
        c.drawCircle(Offset(-l / 2 + h * .35 + (l - h * .75) * k / n, top + h * .2), h * .26, main);
      }
      c.drawCircle(Offset(-l / 2 + h * .22, top + h * .5), h * .36, main);
      c.drawCircle(Offset(-l / 2 + h * .3, bot - h * .1), h * .24, main);
      for (var k = 0; k < 3; k++) {
        c.drawCircle(Offset(-l * .05 + k * l * .13, bot - h * .08), h * .17, fill(b.belly));
      }
      for (var k = 0; k < 3; k++) {
        c.drawCircle(Offset(l / 2 - h * .02 + k * h * .03, top + h * (.32 + k * .2)), h * .2, fill(b.belly));
      }
    }
    if (wet) {
      // Wet fur hangs in drippy points.
      final n = math.max(3, (l / .14).round());
      for (var k = 0; k < n; k++) {
        final x = -l / 2 + h * .35 + (l - h * .7) * (k + .5) / n;
        final p = Path()
          ..moveTo(x - .045, bot - .04)
          ..lineTo(x + .045, bot - .04)
          ..lineTo(x + .005, bot + .06 + (k % 2) * .025)
          ..close();
        c.drawPath(p, fill(x > 0 ? b.belly : b.main));
      }
    }
    c.drawRRect(body, main);
    c.save();
    c.clipRRect(body);
    // Belly and chest.
    c.drawOval(Rect.fromLTRB(-l * .4, bot - h * .3, l * .46, bot + h * .35), fill(b.belly));
    c.drawOval(Rect.fromLTRB(l / 2 - h * .7, top + h * .28, l / 2 + h * .25, bot + h * .1), fill(b.belly));
    if (b.saddle) {
      c.drawOval(Rect.fromLTRB(-l * .62, top - h * .35, l * .28, top + h * .72), fill(b.accent));
    }
    if (b.spots) {
      for (final s in const [
        (-.32, .3, .07),
        (-.12, .16, .055),
        (.12, .32, .06),
        (.3, .18, .045),
        (-.4, .62, .05),
        (-.02, .55, .045),
        (.22, .66, .05),
        (.02, .04, .04),
      ]) {
        c.drawCircle(Offset(l * s.$1, top + h * s.$2), s.$3, fill(b.accent));
      }
    }
    if (wet) {
      // Damp, flat fur: a few darker streaks.
      for (var k = 0; k < 4; k++) {
        final x = -l * .3 + k * l * .2;
        c.drawLine(Offset(x, top + h * .2), Offset(x - .03, top + h * .55), stroke(const Color(0x22304060), .025));
      }
    }
    // A soft shine on the back.
    c.drawOval(Rect.fromLTRB(-l * .2, top + h * .08, l * .2, top + h * .2), fill(const Color(0x22FFFFFF)));
    _mud(
      c,
      [
        Offset(-l * .2, top + h * .42),
        Offset(l * .16, top + h * .22),
        Offset(l * .3, bot - h * .25),
        if (long) Offset(-l * .38, top + h * .3),
      ],
      h * .2,
      rect.inflate(.05),
    );
    c.restore();
  }

  void _tail(Canvas c, double top, double bot, [double? len, double tip = 0]) {
    final l = len ?? b.bodyLen, h = bot - top;
    final base = Offset(-l / 2 + h * .18, top + h * .22);
    c.save();
    c.translate(base.dx, base.dy);
    var a = -wag + tip;
    if (sleep && b.tail != Tail.curl) a = 1.0;
    c.rotate(a);
    final main = fill(b.main);
    switch (b.tail) {
      case Tail.curl:
        if (wet) {
          // A soggy tail hangs down.
          c.drawPath(
            Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(-.16, .06, -.14, .26),
            stroke(b.main, .07),
          );
          break;
        }
        final rr = b.snout < .1 ? .065 : (b.fluffy ? .12 : .1);
        final ctr = Offset(.02, -rr * .95);
        if (fluffy) {
          for (var k = 0; k < 7; k++) {
            final an = math.pi * .5 + k * math.pi * 1.6 / 6;
            c.drawCircle(ctr + Offset(math.cos(an), math.sin(an)) * rr * 1.05, rr * .55, main);
          }
          c.drawCircle(ctr, rr * .95, main);
          c.drawCircle(ctr + Offset(-rr * .2, -rr * .1), rr * .35, fill(_shade(b.accent, .04)));
        } else {
          c.drawCircle(ctr, rr, stroke(b.main, rr * .85));
          c.drawArc(Rect.fromCircle(center: ctr, radius: rr * .82), math.pi * .7, math.pi * 1.1, false, stroke(b.belly, rr * .3));
        }
      case Tail.up:
        final p = Path()
          ..moveTo(-.04, .03)
          ..quadraticBezierTo(-.2, -.06, -.18, -.27)
          ..quadraticBezierTo(-.13, -.12, .04, -.03)
          ..close();
        c.drawPath(p, main);
        c.drawCircle(const Offset(-.175, -.25), .035, fill(b.belly == b.main ? b.main : b.belly));
      case Tail.fluffy:
        if (b.pompoms && !wet) {
          c.drawLine(Offset.zero, const Offset(-.16, -.2), stroke(b.main, .05));
          c.drawCircle(const Offset(-.19, -.25), .11, main);
          c.drawCircle(const Offset(-.16, -.29), .04, fill(const Color(0x55FFFFFF)));
          break;
        }
        c.save();
        c.rotate(-.55);
        final len = wet ? .3 : .4, wid = wet ? .07 : .13;
        final plume = Path()
          ..moveTo(0, -wid * .35)
          ..quadraticBezierTo(-len * .55, -wid * 1.1, -len, -wid * .1)
          ..quadraticBezierTo(-len * .6, wid * 1.0, 0, wid * .5)
          ..close();
        c.drawPath(plume, main);
        if (fluffy) {
          for (var k = 1; k < 4; k++) {
            c.drawCircle(Offset(-len * k / 4, wid * .45), wid * .4, main);
          }
        }
        c.drawCircle(Offset(-len * .93, -wid * .1), wid * .42, fill(b.belly == b.main ? b.accent : b.belly));
        c.restore();
      case Tail.nub:
        c.drawCircle(const Offset(-.02, 0), .06, main);
      case Tail.long:
        final p = Path()
          ..moveTo(.02, -.035)
          ..quadraticBezierTo(-.25, -.08, -.44, -.2)
          ..quadraticBezierTo(-.26, -.02, .02, .035)
          ..close();
        c.drawPath(p, main);
    }
    c.restore();
  }

  void _paintSitting(Canvas c) {
    final h = bodyH, leg = b.legLen, r = b.headR;
    final l = long ? b.bodyLen : math.min(b.bodyLen, h * 1.9);
    final a = long ? math.asin(((leg + h * .45) / (l - h * .4)).clamp(0.0, .62)) : .78;
    final pivot = Offset(-l / 2 + h * .45, 0);
    // Body frame: the bottom sits on the floor, tipped up around the bum.
    Offset map(Offset p) {
      final d = p - pivot;
      final ca = math.cos(-a), sa = math.sin(-a);
      return pivot + Offset(d.dx * ca - d.dy * sa, d.dx * sa + d.dy * ca);
    }

    final shoulder = map(Offset(l / 2 - legW * .9 - .03, -.06));
    // Front legs, straight down to the floor.
    for (final far in [true, false]) {
      _leg(c, shoulder + Offset(far ? .05 : 0, 0), -shoulder.dy, 0, far, false);
    }
    c.save();
    _rotateAbout(c, pivot, -a);
    final top = -h;
    if (b.tail == Tail.curl && !wet) {
      _body(c, top, 0, l);
      _tail(c, top, 0, l, long ? 0 : a * .9);
    } else {
      _tail(c, top, 0, l, long ? 0 : a * .9);
      _body(c, top, 0, l);
    }
    c.restore();
    // Back haunch and paw.
    final haunch = Offset(-l / 2 + h * .55 + (long ? .2 : 0), -h * .36);
    c.drawOval(
      Rect.fromCenter(center: haunch + Offset(h * .35, h * .33), width: h * .55, height: legW * 1.1),
      fill(b.belly == b.main ? _shade(b.main, .05) : b.belly),
    );
    c.drawCircle(haunch, h * .36, fill(b.main));
    if (b.saddle) {
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCircle(center: haunch, radius: h * .36)));
      c.drawCircle(haunch + Offset(-h * .2, -h * .3), h * .3, fill(b.accent));
      c.restore();
    }
    if (b.spots) c.drawCircle(haunch + Offset(h * .08, -h * .05), .045, fill(b.accent));
    final head = map(Offset(l / 2 - r * .1, -h - r * (long ? .2 : .45)));
    c.save();
    c.translate(head.dx, head.dy);
    c.rotate(math.sin(t * 1.3) * .04);
    _head(c);
    c.restore();
    _effects(c, head, -h, 0);
  }

  void _head(Canvas c) {
    final r = b.headR;
    final ew = r * 2.1, eh = r * 1.85;
    final headRect = Rect.fromCenter(center: Offset.zero, width: ew, height: eh);
    final down = wet || sleep;

    // Erect ears sit behind the head; the far one is darker.
    if (!droopy) {
      final spec = switch (b.ears) {
        Ears.pointy => (r * .7, r * 1.0, [-r * .5, r * .02], [-.28, -.08]),
        Ears.bat => (r * .78, r * 1.05, [-r * .52, r * .05], [-.3, .02]),
        _ => (r * .95, r * 1.45, [-r * .48, r * .1], [-.65, .2]),
      };
      for (var k = 0; k < 2; k++) {
        c.save();
        c.translate(spec.$3[k], -r * .5);
        var rot = spec.$4[k];
        if (down) rot -= 1.0;
        if (pose == DogPose.happy) rot += math.sin(t * 9 + k) * .06;
        c.rotate(rot);
        _erectEar(c, spec.$1, spec.$2, k == 0);
        c.restore();
      }
    }
    if (b.ears == Ears.round) {
      // Pug ears: little folded flaps, the far one peeking over the top.
      c.save();
      c.translate(-r * .45, -r * .72);
      c.rotate(-.5);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: r * .62, height: r * .42), fill(_shade(earC, .1)));
      c.restore();
    }
    if (fluffy) {
      // Fluffy cheeks and neck ruff.
      for (var k = 0; k < 7; k++) {
        final an = math.pi * .45 + k * math.pi * .14;
        c.drawCircle(Offset(math.cos(an) * r * .9, math.sin(an) * r * .8), r * .28, fill(k < 2 ? b.belly : headC));
      }
    }
    if (b.pompoms && !wet) {
      c.drawCircle(Offset(-r * .1, -r * .8), r * .6, fill(headC));
      c.drawCircle(Offset(-r * .55, -r * .6), r * .4, fill(headC));
      c.drawCircle(Offset(r * .3, -r * .68), r * .38, fill(headC));
      c.drawCircle(Offset(-r * .2, -r * 1.1), r * .18, fill(const Color(0x44FFFFFF)));
    }
    c.drawOval(headRect, fill(headC));

    c.save();
    c.clipPath(Path()..addOval(headRect));
    final maskDark = b.mask && _dark(b.accent);
    if (b.mask && !maskDark) {
      // Husky face mask: light cheeks and chin, a light patch over the eyes.
      c.drawOval(Rect.fromLTRB(-r * .55, r * .02, r * 1.3, r * 1.2), fill(b.accent));
      c.drawOval(Rect.fromLTRB(r * .05, -r * .42, r * .75, r * .1), fill(b.accent));
    }
    if (b.blaze) {
      final p = Path()
        ..moveTo(r * .18, -r * 1.0)
        ..quadraticBezierTo(r * .5, -r * .9, r * .62, -r * .05)
        ..lineTo(r * .3, r * .1)
        ..quadraticBezierTo(r * .08, -r * .5, r * .18, -r * 1.0)
        ..close();
      c.drawPath(p, fill(b.belly));
    }
    if (b.spots) {
      c.drawCircle(Offset(-r * .35, -r * .45), r * .14, fill(b.accent));
      c.drawCircle(Offset(-r * .05, r * .45), r * .11, fill(b.accent));
    }
    if (headC != b.main && !b.mask) {
      // Cheeks in the body color (Bernese rust cheeks, collie white chin).
      c.drawOval(Rect.fromLTRB(-r * .1, r * .25, r * .8, r * 1.0), fill(b.main == b.belly ? b.belly : b.main));
    }
    if (maskDark) {
      // Pug: little forehead wrinkles.
      for (var k = 0; k < 2; k++) {
        c.drawArc(
          Rect.fromCenter(center: Offset(r * .25, -r * (.55 - k * .17)), width: r * .5, height: r * .2),
          math.pi * 1.1,
          math.pi * .8,
          false,
          stroke(_shade(b.main, .3), r * .06),
        );
      }
    }
    _mud(c, [Offset(-r * .4, -r * .2)], r * .28, headRect);
    c.restore();

    // Muzzle.
    final mx1 = r * .95 + b.snout;
    final muzzle = RRect.fromRectAndRadius(Rect.fromLTRB(r * .15, -r * .14, mx1, r * .62), Radius.circular(r * .38));
    final mcol = maskDark ? b.accent : (b.blaze || b.mask || b.belly != b.main ? b.belly : _shade(b.main, -.0));
    c.drawRRect(muzzle, fill(mcol == headC ? Color.lerp(headC, const Color(0xFFFFFFFF), .35)! : mcol));
    if (b.brows) {
      final bc = headC == b.main ? b.belly : b.main;
      c.drawOval(Rect.fromCenter(center: Offset(r * .32, -r * .48), width: r * .3, height: r * .2), fill(bc));
      if (headC != b.main) c.drawOval(Rect.fromLTRB(r * .1, r * .1, r * .45, r * .62), fill(bc));
    }

    // Nose and mouth.
    final nose = Offset(mx1 - r * .1, -r * .05);
    final nw = r * (b.snout < .1 ? .3 : .4);
    c.drawOval(Rect.fromCenter(center: nose, width: nw, height: nw * .75), fill(ink));
    c.drawCircle(nose + Offset(-nw * .12, -nw * .15), nw * .12, fill(const Color(0x66FFFFFF)));
    final mouthY = r * .38;
    final open = pose == DogPose.happy || pose == DogPose.hop || pose == DogPose.wiggle;
    final mx = nose.dx - r * .2;
    if (open) {
      final mr = Rect.fromCenter(center: Offset(mx - r * .15, mouthY), width: r * .55, height: r * .42);
      c.save();
      c.clipRect(Rect.fromLTRB(mr.left - 1, mouthY, mr.right + 1, mr.bottom + 1));
      c.drawOval(mr, fill(const Color(0xFF6A2338)));
      c.drawOval(
        Rect.fromCenter(center: Offset(mx - r * .12, mouthY + r * .2), width: r * .3, height: r * .24),
        fill(const Color(0xFFFF7A96)),
      );
      c.restore();
    } else if (pose == DogPose.dizzy) {
      final p = Path()..moveTo(mx - r * .45, mouthY);
      for (var k = 0; k < 3; k++) {
        p.relativeQuadraticBezierTo(r * .07, (k.isEven ? -1 : 1) * r * .12, r * .15, 0);
      }
      c.drawPath(p, stroke(ink, r * .06));
    } else {
      final p = Path()
        ..moveTo(nose.dx - r * .02, nose.dy + nw * .3)
        ..lineTo(nose.dx - r * .04, mouthY - r * .05)
        ..moveTo(mx - r * .38, mouthY - r * .08)
        ..quadraticBezierTo(mx - r * .2, mouthY + r * .1, nose.dx - r * .04, mouthY - r * .05);
      c.drawPath(p, stroke(ink, r * .06));
      if (wet) {
        // Pouty little tongue tip.
        c.drawOval(
          Rect.fromCenter(center: Offset(mx - r * .14, mouthY + r * .06), width: r * .14, height: r * .12),
          fill(const Color(0xFFFF7A96)),
        );
      }
    }

    // Eye.
    final big = b.snout < .1 ? 1.22 : 1.0;
    final e = Offset(r * .36, -r * .18);
    final ew2 = r * .3 * big, eh2 = r * .36 * big;
    final lid = stroke(_dark(headC) && !b.blaze ? const Color(0xFFFFE9C8) : ink, r * .085);
    if (sleep || blink) {
      c.drawArc(Rect.fromCenter(center: e, width: ew2 * 1.1, height: eh2 * .6), .1, math.pi - .2, false, lid);
    } else if (pose == DogPose.happy || pose == DogPose.hop && math.sin(_frac(t * 1.5) * math.pi) > .3) {
      c.drawArc(
        Rect.fromCenter(center: e + Offset(0, eh2 * .15), width: ew2 * 1.15, height: eh2 * .8),
        math.pi + .15,
        math.pi - .3,
        false,
        lid,
      );
    } else if (pose == DogPose.dizzy) {
      final p = Path();
      const turns = 2.2;
      for (var k = 0; k <= 30; k++) {
        final u = k / 30;
        final an = t * 6 + u * turns * math.pi * 2;
        final rad = u * ew2 * .7;
        final pt = e + Offset(math.cos(an) * rad, math.sin(an) * rad);
        k == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
      }
      c.drawCircle(e, ew2 * .72, fill(const Color(0xFFFFFFFF)));
      c.drawPath(p, stroke(ink, r * .05));
    } else {
      if (_dark(headC)) {
        c.drawOval(
          Rect.fromCenter(center: e, width: ew2 * 1.35, height: eh2 * 1.3),
          fill(Color.lerp(headC, const Color(0xFFFFFFFF), .45)!),
        );
      }
      c.drawOval(Rect.fromCenter(center: e, width: ew2, height: eh2), fill(ink));
      c.drawCircle(e + Offset(ew2 * .18, -eh2 * .2), ew2 * .22, fill(const Color(0xFFFFFFFF)));
      c.drawCircle(e + Offset(-ew2 * .15, eh2 * .22), ew2 * .1, fill(const Color(0xCCFFFFFF)));
      if (wet) {
        // Worried little brow.
        c.drawLine(e + Offset(-ew2 * .7, -eh2 * .75), e + Offset(ew2 * .5, -eh2 * .95), stroke(ink, r * .05));
      }
    }
    // Blush.
    c.drawOval(
      Rect.fromCenter(center: Offset(r * .12, r * .22), width: r * .38, height: r * .2),
      fill(pose == DogPose.happy ? const Color(0x99FF6F91) : blush),
    );

    // Droopy ears hang over the side of the head.
    if (droopy && b.ears != Ears.round) {
      final longEar = b.ears == Ears.long;
      final w = r * (longEar ? .62 : .66), hh = r * (longEar ? 1.45 : 1.05) * (wet ? 1.08 : 1);
      c.save();
      c.translate(-r * .32, -r * .62);
      var rot = .12;
      if (wet || sleep) {
        rot = .02;
      } else if (pose == DogPose.walk || pose == DogPose.hop) {
        rot = .15 + math.sin(t * 10) * .18;
      } else if (pose == DogPose.happy || pose == DogPose.wiggle) {
        rot = .2 + math.sin(t * 9) * .15;
      } else if (pose == DogPose.idle) {
        rot = .12 + math.sin(t * 1.3) * .04;
      }
      c.rotate(rot);
      if (b.pompoms && !wet) {
        for (var k = 0; k < 3; k++) {
          c.drawCircle(Offset(k * r * .03, r * .2 + k * r * .38), r * .34, fill(earC));
        }
      } else {
        final p = Path()
          ..moveTo(-w * .3, 0)
          ..cubicTo(-w * .75, hh * .35, -w * .55, hh, 0, hh)
          ..cubicTo(w * .5, hh, w * .6, hh * .3, w * .4, 0)
          ..close();
        c.drawPath(p, fill(earC));
        if (b.spots) c.drawCircle(Offset(0, hh * .5), w * .18, fill(const Color(0xFFFFFFFF)));
      }
      c.restore();
    } else if (b.ears == Ears.round) {
      c.save();
      c.translate(-r * .1, -r * .78);
      c.rotate(.35);
      final p = Path()
        ..moveTo(-r * .3, 0)
        ..quadraticBezierTo(-r * .05, -r * .35, r * .28, -r * .05)
        ..quadraticBezierTo(r * .3, r * .28, r * .05, r * .3)
        ..close();
      c.drawPath(p, fill(earC));
      c.restore();
    }
  }

  void _erectEar(Canvas c, double w, double h, bool far) {
    final col = far ? _shade(earC, .12) : earC;
    final Path p;
    if (b.ears == Ears.bat) {
      p = Path()
        ..moveTo(-w / 2, 0)
        ..lineTo(-w * .46, -h * .55)
        ..cubicTo(-w * .46, -h * 1.2, w * .46, -h * 1.2, w * .46, -h * .55)
        ..lineTo(w / 2, 0)
        ..close();
    } else {
      p = Path()
        ..moveTo(-w / 2, 0)
        ..quadraticBezierTo(-w * .3, -h * .6, -w * .06, -h)
        ..quadraticBezierTo(w * .25, -h * .85, w / 2, 0)
        ..close();
    }
    c.drawPath(p, fill(col));
    if (fluffy && !far) {
      c.drawCircle(Offset(-w * .35, -h * .05), w * .22, fill(col));
    }
    c.save();
    c.translate(0, -h * .07);
    c.scale(.58, .7);
    final inner = b.ears == Ears.pointy ? const Color(0xFFFFC7B2) : b.accent;
    c.drawPath(p, fill(far ? _shade(inner, .1) : inner));
    c.restore();
  }

  void _effects(Canvas c, Offset head, double top, double bot) {
    final r = b.headR;
    switch (pose) {
      case DogPose.sleep:
        for (var k = 0; k < 3; k++) {
          final u = _frac(t * .35 + k / 3);
          final o = head + Offset(r * .3 + u * .25, -r * 1.2 - u * .45);
          final s = .05 + u * .05;
          final a = (math.sin(u * math.pi) * 255).round().clamp(0, 255);
          final p = Path()
            ..moveTo(o.dx - s, o.dy - s)
            ..lineTo(o.dx + s, o.dy - s)
            ..lineTo(o.dx - s, o.dy + s)
            ..lineTo(o.dx + s, o.dy + s);
          c.drawPath(p, stroke(const Color(0xFF7B6CFF).withAlpha(a), .025));
        }
      case DogPose.dizzy:
        for (var k = 0; k < 3; k++) {
          final an = t * 3 + k * math.pi * 2 / 3;
          final o = head + Offset(math.cos(an) * r * 1.1, -r * 1.2 + math.sin(an) * r * .3);
          paintStarShape(c, o, r * .28, t * 4 + k, const [Color(0xFFFFD23F), Color(0xFFFF5FA2), Color(0xFF22B8CF)][k], outline: false);
        }
      case DogPose.happy:
        final u = _frac(t * .8);
        paintHeart(c, head + Offset(-r * .2, -r * 1.5 - u * .2), .13 + u * .04, Color.fromRGBO(255, 79, 123, 1 - u * u));
      case DogPose.wet:
        final drop = fill(const Color(0xCC5EC8FF));
        final l = b.bodyLen;
        for (var k = 0; k < 5; k++) {
          final u = _frac(t * 1.3 + k * .37);
          final x = -l * .35 + k * l * .18;
          final y0 = k == 4 ? head.dy + r * .8 : bot + .02;
          final o = Offset(k == 4 ? head.dx - r * .3 : x, y0 + u * u * (-y0 + .02).clamp(.05, 1.0));
          final p = Path()
            ..moveTo(o.dx, o.dy - .05)
            ..quadraticBezierTo(o.dx + .03, o.dy - .005, o.dx, o.dy + .012)
            ..quadraticBezierTo(o.dx - .03, o.dy - .005, o.dx, o.dy - .05)
            ..close();
          c.drawPath(p, drop);
        }
        for (final s in [Offset(-r * .2, -r * 1.1), Offset(r * .5, -r * 1.25)]) {
          c.drawCircle(head + s, .025, drop);
        }
      default:
    }
  }

  /// Cute mud splotches whose strength follows [dirt].
  void _mud(Canvas c, List<Offset> at, double s, Rect clip) {
    if (dirt <= 0) return;
    final mud = fill(_dark(b.main) ? Color.fromRGBO(176, 120, 64, dirt * .95) : Color.fromRGBO(122, 74, 34, dirt * .92));
    final light = fill(Color.fromRGBO(170, 110, 60, dirt * .7));
    c.save();
    c.clipRect(clip);
    for (var k = 0; k < at.length; k++) {
      final o = at[k];
      c.drawCircle(o, s, mud);
      c.drawCircle(o + Offset(s * .8, s * .3), s * .55, mud);
      c.drawCircle(o + Offset(-s * .6, s * .45), s * .45, mud);
      c.drawCircle(o + Offset(s * .3, s * 1.1), s * .22, mud);
      c.drawCircle(o + Offset(-s * .25, -s * .3), s * .22, light);
    }
    c.restore();
  }
}

/// A dog as a widget (house, results, closet). Fits the breed into [size].
class DogArt extends StatelessWidget {
  final double size;
  final int breed;
  final DogPose pose;
  final int facing;
  final double time;
  final double dirt;
  final bool silhouette;
  const DogArt({
    super.key,
    this.size = 64,
    required this.breed,
    this.pose = DogPose.idle,
    this.facing = 1,
    this.time = 0,
    this.dirt = 0,
    this.silhouette = false,
  });
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * .9), painter: _DogPainter(breeds[breed % breeds.length], pose, facing, time, dirt, silhouette));
}

class _DogPainter extends CustomPainter {
  final Breed b;
  final DogPose pose;
  final int facing;
  final double time, dirt;
  final bool silhouette;
  _DogPainter(this.b, this.pose, this.facing, this.time, this.dirt, this.silhouette);
  @override
  void paint(Canvas c, Size s) {
    final r = dogBounds(b);
    final hTiles = -r.top + .3;
    final u = math.min(math.min(s.width / 1.5, s.width * .96 / r.width), s.height * .95 / hTiles);
    c.save();
    c.translate(s.width / 2 - r.center.dx * u * facing, s.height * .96);
    c.scale(u);
    if (silhouette) {
      c.saveLayer(null, Paint()..colorFilter = const ColorFilter.mode(Color(0x55554477), BlendMode.srcIn));
    }
    paintDog(c, b, pose: pose, t: time, facing: facing, dirt: dirt);
    if (silhouette) c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(_DogPainter o) =>
      o.b != b || o.pose != pose || o.facing != facing || o.time != time || o.dirt != dirt || o.silhouette != silhouette;
}
