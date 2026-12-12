// All Corgi Ninja Party art is drawn in code: corgis, ninja pups, foam stars,
// treats, party hats and the ten worlds. Drawings are in tile units with the
// origin at the feet, so the same code draws the game world and menu pictures.
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

Paint fill(Color c) => Paint()..color = c;
Paint stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

const ink = Color(0xFF2A1846);
const corgiOrange = Color(0xFFF39A3D);
const corgiDark = Color(0xFFD9772A);
const cream = Color(0xFFFFF6E8);
const blush = Color(0x66FF6F91);

enum Pose { idle, run, jump, fall, duck, hurt, windup, throwing, cheer, sleep }

/// The hero's outfits, unlocked with party hats.
class Look {
  final String name, blurb;
  final int need; // party hats needed
  const Look(this.name, this.blurb, this.need);
}

const looks = [
  Look('Red scarf', 'Ready for an adventure.', 0),
  Look('Sky headband', 'A real ninja-in-training look.', 3),
  Look('Flower crown', 'Picked fresh from Sunny Park.', 8),
  Look('Party hat', 'The party starts wherever you go.', 14),
  Look('Star shades', 'Too cool for foam stars.', 22),
  Look('Golden crown', 'Ruler of the rooftop party.', 32),
  Look('Ninja hood', 'Now YOU are the sneakiest pup.', 42),
];

List<int> unlockedLooks(int hats) => [
  for (var i = 0; i < looks.length; i++)
    if (hats >= looks[i].need) i,
];

/// Ninja pup hood colors, one per world.
const ninjaHoods = [
  Color(0xFF6B4BD6), // Sunny Park: purple
  Color(0xFF1E9C8A), // Bamboo Grove: teal
  Color(0xFFE0457B), // Lantern Rooftops: pink
  Color(0xFF23408E), // Seaside Boardwalk: sailor navy
  Color(0xFF3A8F3A), // Pumpkin Orchard: leaf green
  Color(0xFFC2185B), // Snowball Hills: raspberry
  Color(0xFF3A3A4E), // Cactus Canyon: classic ninja charcoal
  Color(0xFFD63A3A), // Mushroom Woods: toadstool red
  Color(0xFF1BA5D8), // Candy Clouds: sky blue
  Color(0xFFB48CFF), // Starlight Skyway: glowing lavender
];

/// The ninja hood color for world [w] (any number; wraps around).
Color hoodOf(int w) => ninjaHoods[w % ninjaHoods.length];

/// Draws a corgi standing at the origin (feet), about 1.25 tiles tall, facing
/// right unless [facing] is -1. [hood] makes it a ninja pup.
void paintCorgi(
  Canvas c, {
  Pose pose = Pose.idle,
  double t = 0,
  double run = 0,
  int facing = 1,
  Color? hood,
  int look = 0,
  bool blink = false,
  double alpha = 1,
}) {
  c.save();
  if (facing < 0) c.scale(-1, 1);
  if (alpha < 1) c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
  final duck = pose == Pose.duck || pose == Pose.sleep;
  final air = pose == Pose.jump || pose == Pose.fall;
  final runK = pose == Pose.run ? 1.0 : 0.0;
  final phase = run * 3.2;
  final bounce = pose == Pose.run ? math.sin(phase * 2).abs() * .05 : (pose == Pose.idle ? math.sin(t * 3) * .012 : 0.0);
  final legLen = duck ? .1 : .2;
  final bodyTop = duck ? -.5 : -.66;
  final bodyBot = -legLen + .02;

  // Legs: little stubs that pedal while running.
  final legPaint = fill(corgiDark);
  final legW = .12;
  final legs = duck ? [-.32, -.18, .1, .22] : [-.33, -.2, .12, .25];
  for (var i = 0; i < 4; i++) {
    var swing = runK * math.sin(phase + (i.isEven ? 0 : math.pi) + (i < 2 ? .6 : 0)) * .5;
    if (air) swing = pose == Pose.jump ? (i < 2 ? .7 : -.7) : (i < 2 ? .35 : -.35);
    c.save();
    c.translate(legs[i], bodyBot - bounce);
    c.rotate(swing);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-legW / 2, -.04, legW, legLen + .04), const Radius.circular(.06)), legPaint);
    c.drawOval(Rect.fromCenter(center: Offset(0, legLen - .01), width: .15, height: .07), fill(cream));
    c.restore();
  }

  c.save();
  c.translate(0, -bounce);
  // Fluffy bum and a tiny tail.
  c.drawCircle(Offset(-.42, bodyTop + .2), .16, fill(cream));
  c.drawCircle(Offset(-.5, bodyTop + .06 + math.sin(t * 9) * .015), .07, fill(corgiOrange));
  // Body: a long loaf.
  final body = RRect.fromRectAndRadius(Rect.fromLTRB(-.52, bodyTop, .36, bodyBot), Radius.circular((bodyBot - bodyTop) / 2));
  c.drawRRect(body, fill(corgiOrange));
  // White belly and chest.
  c.save();
  c.clipRRect(body);
  c.drawOval(Rect.fromLTRB(-.36, bodyBot - .13, .4, bodyBot + .2), fill(cream));
  c.drawOval(Rect.fromLTRB(.14, bodyTop + .1, .52, bodyBot + .06), fill(cream));
  c.restore();
  if (hood != null) {
    // A ninja sash around the middle.
    c.drawRect(Rect.fromLTRB(-.12, bodyTop, .0, bodyBot), fill(hood));
  }

  // Head.
  final hx = duck ? .34 : .3, hy = duck ? bodyTop - .02 : bodyTop - .14;
  c.save();
  c.translate(hx, hy);
  if (pose == Pose.hurt) c.rotate(-.25);
  if (pose == Pose.cheer) c.rotate(-.12 + math.sin(t * 8) * .08);
  _head(c, pose: pose, t: t, hood: hood, look: look, blink: blink, flat: duck);
  c.restore();

  // Hero scarf (look 0) flutters behind.
  if (hood == null && look == 0) {
    final s = fill(const Color(0xFFE8343F));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(.1, hy + .14, .4, hy + .24), const Radius.circular(.05)), s);
    final wave = math.sin(t * 10 + run) * .05;
    final tail = Path()
      ..moveTo(.12, hy + .16)
      ..quadraticBezierTo(-.05, hy + .1 + wave, -.2, hy + .16 + wave * 2)
      ..lineTo(-.16, hy + .26 + wave)
      ..quadraticBezierTo(-.02, hy + .24, .12, hy + .24)
      ..close();
    c.drawPath(tail, s);
  }
  c.restore();
  if (alpha < 1) c.restore();
  c.restore();
}

void _head(Canvas c, {required Pose pose, required double t, Color? hood, int look = 0, bool blink = false, bool flat = false}) {
  // Ears: big and pointy (flatter when ducking).
  final earBack = flat ? .9 : 0.0;
  for (final e in [(-.1, -.03), (.08, .0)]) {
    c.save();
    c.translate(e.$1, -.14);
    c.rotate(-.18 - earBack + e.$2 + (pose == Pose.run ? math.sin(t * 14) * .05 : 0));
    final ear = Path()
      ..moveTo(-.1, .02)
      ..lineTo(-.02, -.3)
      ..quadraticBezierTo(.04, -.31, .1, .02)
      ..close();
    c.drawPath(ear, fill(hood ?? corgiOrange));
    if (hood == null) {
      final inner = Path()
        ..moveTo(-.05, 0)
        ..lineTo(-.01, -.2)
        ..lineTo(.05, 0)
        ..close();
      c.drawPath(inner, fill(const Color(0xFFFFC7A8)));
    }
    c.restore();
  }
  // Head shape and muzzle.
  c.drawOval(Rect.fromCenter(center: Offset.zero, width: .5, height: .42), fill(corgiOrange));
  final muzzle = RRect.fromRectAndRadius(Rect.fromLTRB(.06, -.02, .34, .17), const Radius.circular(.09));
  c.drawRRect(muzzle, fill(cream));
  // White blaze down the forehead.
  c.drawOval(Rect.fromCenter(center: const Offset(.06, -.1), width: .08, height: .2), fill(cream));
  if (hood != null) {
    // Ninja hood: covers the top of the head, a mask covers the muzzle,
    // leaving a band for the eyes. Two knot tails flutter behind.
    c.save();
    c.clipRect(const Rect.fromLTRB(-.4, -.4, .5, -.07));
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: .54, height: .46), fill(hood));
    c.restore();
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-.02, .03, .36, .2), const Radius.circular(.08)), fill(hood));
    final tw = math.sin(t * 9) * .05;
    for (final k in [0.0, .07]) {
      final tail = Path()
        ..moveTo(-.22, -.06 + k)
        ..quadraticBezierTo(-.38, -.12 + k + tw, -.5, -.02 + k + tw * 1.6)
        ..lineTo(-.46, .04 + k + tw)
        ..quadraticBezierTo(-.34, -.02 + k, -.22, .02 + k)
        ..close();
      c.drawPath(tail, fill(hood));
    }
  }
  // Nose.
  c.drawOval(Rect.fromCenter(center: Offset(.33, hood != null ? .02 : -.0), width: .1, height: .075), fill(ink));
  // Eye.
  final ex = .13, ey = -.04;
  if (pose == Pose.hurt) {
    final p = stroke(ink, .03);
    c.drawLine(Offset(ex - .04, ey - .04), Offset(ex + .03, ey), p);
    c.drawLine(Offset(ex + .03, ey), Offset(ex - .04, ey + .04), p);
  } else if (blink || pose == Pose.sleep) {
    c.drawArc(Rect.fromCenter(center: Offset(ex, ey), width: .09, height: .07), 0, math.pi, false, stroke(ink, .025));
  } else if (pose == Pose.cheer) {
    c.drawArc(Rect.fromCenter(center: Offset(ex, ey + .02), width: .09, height: .08), math.pi, math.pi, false, stroke(ink, .03));
  } else {
    final h = pose == Pose.windup ? .06 : .085;
    c.drawOval(Rect.fromCenter(center: Offset(ex, ey), width: .075, height: h), fill(ink));
    c.drawCircle(Offset(ex + .015, ey - .018), .015, fill(const Color(0xFFFFFFFF)));
    if (hood != null) {
      // A determined little eyebrow.
      c.drawLine(Offset(ex - .05, ey - .08), Offset(ex + .05, ey - .06), stroke(ink, .025));
    }
  }
  if (hood == null) {
    // Smile and blush.
    final m = Path()
      ..moveTo(.22, .09)
      ..quadraticBezierTo(.26, .13, .3, .09);
    c.drawPath(m, stroke(ink, .02));
    if (pose == Pose.cheer || pose == Pose.jump) {
      c.drawOval(Rect.fromCenter(center: const Offset(.26, .12), width: .06, height: .06), fill(const Color(0xFFFF6F91)));
    }
  }
  c.drawOval(Rect.fromCenter(center: const Offset(.06, .06), width: .1, height: .05), fill(blush));
  if (hood == null) _look(c, look, t);
}

void _look(Canvas c, int look, double t) {
  switch (look) {
    case 1: // sky headband
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCenter(center: Offset.zero, width: .52, height: .44)));
      c.drawRect(const Rect.fromLTRB(-.3, -.15, .3, -.07), fill(const Color(0xFF3BA6FF)));
      c.restore();
      final w = math.sin(t * 9) * .04;
      c.drawPath(
        Path()
          ..moveTo(-.22, -.12)
          ..lineTo(-.42, -.18 + w)
          ..lineTo(-.4, -.08 + w)
          ..close(),
        fill(const Color(0xFF3BA6FF)),
      );
    case 2: // flower crown
      for (var k = 0; k < 5; k++) {
        final x = -.24 + k * .12;
        final y = -.17 - math.sin(k / 4 * math.pi) * .05;
        final col = [const Color(0xFFFF7EB6), const Color(0xFFFFD23F), const Color(0xFFFFFFFF)][k % 3];
        for (var p = 0; p < 5; p++) {
          final a = p * math.pi * 2 / 5;
          c.drawCircle(Offset(x + math.cos(a) * .042, y + math.sin(a) * .042), .034, fill(col));
        }
        c.drawCircle(Offset(x, y), .028, fill(const Color(0xFFFF9F1C)));
      }
    case 3: // party hat
      paintHat(c, const Offset(-.02, -.16), .48, tilt: -.3);
    case 4: // star shades
      c.drawLine(const Offset(-.12, -.06), const Offset(.25, -.05), stroke(ink, .025));
      for (final x in [.1, .3]) {
        paintStarShape(c, Offset(x, -.05), .11, -math.pi / 2, const Color(0xFFFF4FA0), outline: false);
      }
    case 5: // crown
      final cr = Path()
        ..moveTo(-.14, -.14)
        ..lineTo(-.16, -.32)
        ..lineTo(-.07, -.23)
        ..lineTo(0, -.36)
        ..lineTo(.07, -.23)
        ..lineTo(.16, -.32)
        ..lineTo(.14, -.14)
        ..close();
      c.save();
      c.translate(0, .02);
      c.scale(1.3);
      c.translate(0, .05);
      c.drawPath(cr, fill(const Color(0xFFFFC928)));
      c.drawPath(cr, stroke(const Color(0xFFD99A00), .02));
      c.drawCircle(const Offset(0, -.2), .03, fill(const Color(0xFFFF4F7B)));
      c.restore();
    case 6: // hero ninja hood (white with a red band)
      c.save();
      c.clipRect(const Rect.fromLTRB(-.4, -.4, .5, -.07));
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: .54, height: .46), fill(const Color(0xFFF5F2FF)));
      c.restore();
      c.drawRect(const Rect.fromLTRB(-.27, -.1, .27, -.06), fill(const Color(0xFFE8343F)));
  }
}

/// A 4-point foam ninja star.
void paintStarShape(Canvas c, Offset o, double r, double spin, Color color, {bool outline = true}) {
  final p = Path();
  for (var k = 0; k < 8; k++) {
    final a = spin + k * math.pi / 4;
    final rr = k.isEven ? r : r * .36;
    final pt = o + Offset(math.cos(a), math.sin(a)) * rr;
    k == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
  }
  p.close();
  c.drawPath(p, fill(color));
  if (outline) c.drawPath(p, stroke(const Color(0xFFFFFFFF), r * .16));
  c.drawCircle(o, r * .17, fill(const Color(0xFFFFFFFF)));
}

const starColors = [Color(0xFFFF5FA2), Color(0xFF7B6CFF), Color(0xFF22B8CF), Color(0xFFFF9F1C)];

/// A party hat (collectible) with its tip at the top. [o] is the base center.
void paintHat(Canvas c, Offset o, double h, {double tilt = 0, double t = 0}) {
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(tilt);
  final w = h * .62;
  final cone = Path()
    ..moveTo(-w / 2, 0)
    ..lineTo(0, -h)
    ..lineTo(w / 2, 0)
    ..close();
  c.drawPath(cone, fill(const Color(0xFF7B6CFF)));
  c.save();
  c.clipPath(cone);
  for (var k = 0; k < 4; k++) {
    final y = -h * (.15 + k * .24);
    c.drawLine(Offset(-w, y + w * .3), Offset(w, y - w * .3), stroke(const Color(0xFFFFD23F), h * .09));
  }
  c.restore();
  c.drawPath(cone, stroke(ink, h * .05));
  c.drawCircle(Offset(0, -h), h * .13, fill(const Color(0xFFFF5FA2)));
  c.drawOval(Rect.fromCenter(center: Offset.zero, width: w * 1.05, height: h * .16), fill(const Color(0xFFFF5FA2)));
  c.restore();
}

/// A bone-shaped biscuit centered at [o].
void paintTreat(Canvas c, Offset o, double s, {double tilt = 0}) {
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(tilt);
  final col = fill(const Color(0xFFE9B46A));
  final edge = stroke(const Color(0xFFB57A35), s * .07);
  final bone = Path()
    ..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s * .8, height: s * .26), Radius.circular(s * .1)));
  for (final x in [-.4, .4]) {
    for (final y in [-.13, .13]) {
      bone.addOval(Rect.fromCircle(center: Offset(x * s, y * s), radius: s * .14));
    }
  }
  final merged = Path.combine(PathOperation.union, bone, Path());
  c.drawPath(merged, edge);
  c.drawPath(merged, col);
  c.drawCircle(Offset(-s * .12, -s * .02), s * .03, fill(const Color(0xFFB57A35)));
  c.drawCircle(Offset(s * .1, s * .03), s * .03, fill(const Color(0xFFB57A35)));
  c.restore();
}

void paintHeart(Canvas c, Offset o, double s, Color color) {
  final h = Path()
    ..moveTo(o.dx, o.dy + s * .38)
    ..cubicTo(o.dx - s * .5, o.dy + .0, o.dx - s * .45, o.dy - s * .45, o.dx, o.dy - s * .2)
    ..cubicTo(o.dx + s * .45, o.dy - s * .45, o.dx + s * .5, o.dy, o.dx, o.dy + s * .38);
  c.drawPath(h, fill(color));
  c.drawCircle(Offset(o.dx - s * .17, o.dy - s * .15), s * .07, fill(const Color(0x99FFFFFF)));
}

/// A bouncy drum, sitting on the ground at the origin. [squash] 0..1.
void paintDrum(Canvas c, double squash) {
  final h = .42 * (1 - squash * .35), w = .9 * (1 + squash * .12);
  final body = Rect.fromLTRB(-w / 2, -h, w / 2, 0);
  c.drawRRect(RRect.fromRectAndRadius(body, const Radius.circular(.08)), fill(const Color(0xFFE8343F)));
  for (final x in [-.25, 0.0, .25]) {
    c.drawLine(Offset(x * w / .9, -h + .06), Offset(x * w / .9 + .08, -.04), stroke(const Color(0xFFFFD23F), .04));
  }
  c.drawOval(Rect.fromCenter(center: Offset(0, -h), width: w, height: .2), fill(cream));
  c.drawOval(Rect.fromCenter(center: Offset(0, -h), width: w, height: .2), stroke(const Color(0xFFB8232D), .035));
}

/// A checkpoint post with balloons (deflated until reached).
void paintPost(Canvas c, bool lit, double t) {
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-.06, -1.5, .06, 0), const Radius.circular(.04)), fill(const Color(0xFF9A6B3F)));
  c.drawOval(Rect.fromCenter(center: const Offset(0, 0), width: .5, height: .12), fill(const Color(0x33000000)));
  final cols = lit ? [const Color(0xFFFF5FA2), const Color(0xFFFFD23F), const Color(0xFF22B8CF)] : [const Color(0xFFC9C3D6)];
  for (var k = 0; k < cols.length; k++) {
    final off = lit ? (k - 1) * .26 : 0.0;
    final sway = math.sin(t * 2 + k) * .05;
    final top = Offset(off + sway, lit ? -2.15 - (k == 1 ? .2 : 0) : -1.62);
    c.drawLine(const Offset(0, -1.45), top + const Offset(0, .22), stroke(const Color(0x88FFFFFF), .02));
    final r = lit ? .2 : .1;
    c.drawOval(Rect.fromCenter(center: top, width: r * 1.7, height: r * 2), fill(cols[k]));
    c.drawCircle(top + Offset(-r * .3, -r * .4), r * .22, fill(const Color(0x88FFFFFF)));
  }
}

/// The party gate at the end of each level: an arch with bunting and balloons.
void paintGate(Canvas c, double t, {required Color a, required Color b}) {
  final post = fill(const Color(0xFFFFFFFF));
  for (final x in [-1.3, 1.3]) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x - .12, -3.2, x + .12, 0), const Radius.circular(.08)), post);
    for (var k = 0; k < 5; k++) {
      c.drawRect(Rect.fromLTRB(x - .12, -3.0 + k * .62, x + .12, -2.75 + k * .62), fill(k.isEven ? a : b));
    }
  }
  final arch = Path()
    ..moveTo(-1.4, -3.1)
    ..quadraticBezierTo(0, -4.1, 1.4, -3.1);
  c.drawPath(arch, stroke(const Color(0xFFFFFFFF), .3));
  // Bunting.
  final cols = [
    const Color(0xFFFF5FA2),
    const Color(0xFFFFD23F),
    const Color(0xFF22B8CF),
    const Color(0xFF7B6CFF),
    const Color(0xFF3DDC84),
  ];
  for (var k = 0; k < 7; k++) {
    final u = (k + .5) / 7;
    final x = -1.25 + u * 2.5;
    final y = -2.6 + math.sin(u * math.pi) * -.25;
    final f = Path()
      ..moveTo(x - .16, y)
      ..lineTo(x + .16, y)
      ..lineTo(x, y + .32 + math.sin(t * 3 + k) * .03)
      ..close();
    c.drawPath(f, fill(cols[k % cols.length]));
  }
  c.drawPath(
    Path()
      ..moveTo(-1.25, -2.6)
      ..quadraticBezierTo(0, -2.35, 1.25, -2.6),
    stroke(const Color(0xFFFFFFFF), .03),
  );
  // Balloons on each post.
  for (final x in [-1.3, 1.3]) {
    for (var k = 0; k < 2; k++) {
      final o = Offset(x + (k == 0 ? -.2 : .2), -3.5 - k * .2 + math.sin(t * 2 + x + k) * .05);
      c.drawLine(Offset(x, -3.1), o, stroke(const Color(0xAAFFFFFF), .02));
      c.drawOval(Rect.fromCenter(center: o, width: .36, height: .42), fill(cols[(k + (x > 0 ? 2 : 0)) % cols.length]));
    }
  }
  // A star sign on the top.
  paintStarShape(c, Offset(0, -3.75), .3, t * .8, const Color(0xFFFFD23F));
}

/// World colors: sky top/bottom, far hills, near hills, ground, grass, dirt dots, ledge.
class Theme3 {
  final Color skyTop, skyBot, far, near, dirt, grass, dot, ledge, ledgeDark, sun;
  final bool night;
  const Theme3(
    this.skyTop,
    this.skyBot,
    this.far,
    this.near,
    this.dirt,
    this.grass,
    this.dot,
    this.ledge,
    this.ledgeDark,
    this.sun, {
    this.night = false,
  });
}

/// The look of world [w] (any number; wraps around).
Theme3 themeOf(int w) => themes[w % themes.length];

const themes = [
  // Sunny Park
  Theme3(
    Color(0xFF6FD3FF),
    Color(0xFFFFF1B8),
    Color(0xFFA5E6A0),
    Color(0xFF68CC72),
    Color(0xFFB8774A),
    Color(0xFF4CC55E),
    Color(0xFF9A5E37),
    Color(0xFFE5A15C),
    Color(0xFFB8733A),
    Color(0xFFFFE066),
  ),
  // Bamboo Grove
  Theme3(
    Color(0xFF9EE7D8),
    Color(0xFFFFE3F0),
    Color(0xFFBCE8C4),
    Color(0xFF7FCF95),
    Color(0xFF8C6A4A),
    Color(0xFF2FB38A),
    Color(0xFF6D4F35),
    Color(0xFF9FD66B),
    Color(0xFF5DA24A),
    Color(0xFFFFB3D1),
  ),
  // Lantern Rooftops (evening)
  Theme3(
    Color(0xFF2B1E5C),
    Color(0xFFFF8FA3),
    Color(0xFF4B3A8C),
    Color(0xFF3A2C70),
    Color(0xFF5B4A9E),
    Color(0xFFE0457B),
    Color(0xFF443681),
    Color(0xFFC9733D),
    Color(0xFF8E4A24),
    Color(0xFFFFF0B3),
    night: true,
  ),
  // Seaside Boardwalk: far is the sea, near is the surf.
  Theme3(
    Color(0xFF5EC8FF),
    Color(0xFFE9FBFF),
    Color(0xFF2FA6D9),
    Color(0xFF7FDDEB),
    Color(0xFFE7C27D),
    Color(0xFFFFF0C4),
    Color(0xFFCFA161),
    Color(0xFFD99B5C),
    Color(0xFFA8693A),
    Color(0xFFFFE45C),
  ),
  // Pumpkin Orchard
  Theme3(
    Color(0xFFFFAF73),
    Color(0xFFFFF0D2),
    Color(0xFFE09A6A),
    Color(0xFFB9A14A),
    Color(0xFF8B5A3C),
    Color(0xFFE3A93A),
    Color(0xFF6E452C),
    Color(0xFFC77A44),
    Color(0xFF8E4F26),
    Color(0xFFFFD45C),
  ),
  // Snowball Hills
  Theme3(
    Color(0xFF8ED0FF),
    Color(0xFFF2FBFF),
    Color(0xFFDCEEFF),
    Color(0xFFB7DCF4),
    Color(0xFF86A9D6),
    Color(0xFFFFFFFF),
    Color(0xFF6E92C2),
    Color(0xFFC98A5A),
    Color(0xFF8E5A34),
    Color(0xFFFFF0A0),
  ),
  // Cactus Canyon: far is the mesas, near is the dunes.
  Theme3(
    Color(0xFF66C7F0),
    Color(0xFFFFE6B0),
    Color(0xFFE5865A),
    Color(0xFFF2B872),
    Color(0xFFC8643C),
    Color(0xFFF5C46E),
    Color(0xFFA24E2C),
    Color(0xFF9A6B4A),
    Color(0xFF6E4A30),
    Color(0xFFFFF3A0),
  ),
  // Mushroom Woods (dusky)
  Theme3(
    Color(0xFF3E6E8E),
    Color(0xFFC3B2EE),
    Color(0xFF3F7468),
    Color(0xFF3C8A62),
    Color(0xFF6B4A3A),
    Color(0xFF6CC46A),
    Color(0xFF54382A),
    Color(0xFFB88A5A),
    Color(0xFF7D5634),
    Color(0xFFFFE9A8),
  ),
  // Candy Clouds: far is cotton candy, the ground is frosted chocolate.
  Theme3(
    Color(0xFFFFA8D8),
    Color(0xFFFFF0FA),
    Color(0xFFFFD3EE),
    Color(0xFFC6B3FF),
    Color(0xFF8B5A3C),
    Color(0xFFFF7EB6),
    Color(0xFFFFF0A0),
    Color(0xFFF2C47E),
    Color(0xFFC98E48),
    Color(0xFFFFF6B0),
  ),
  // Starlight Skyway (night)
  Theme3(
    Color(0xFF0F1446),
    Color(0xFF4A3496),
    Color(0xFF2E2878),
    Color(0xFF221D62),
    Color(0xFF2E2970),
    Color(0xFF7FE3FF),
    Color(0xFF5A52B8),
    Color(0xFFFFC94A),
    Color(0xFFB9851E),
    Color(0xFFFFF6C8),
    night: true,
  ),
];

/// Simple line icons for buttons.
class LineIcon extends StatelessWidget {
  final String name;
  final Color color;
  final double size;
  const LineIcon(this.name, {super.key, required this.color, this.size = 22});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _IconPainter(name, color));
}

class _IconPainter extends CustomPainter {
  final String name;
  final Color color;
  _IconPainter(this.name, this.color);
  @override
  void paint(Canvas c, Size s) {
    final u = s.width;
    final p = stroke(color, u * .12);
    switch (name) {
      case 'menu':
        for (final y in [.25, .5, .75]) {
          c.drawLine(Offset(u * .18, u * y), Offset(u * .82, u * y), p);
        }
      case 'pause':
        c.drawLine(Offset(u * .35, u * .2), Offset(u * .35, u * .8), stroke(color, u * .16));
        c.drawLine(Offset(u * .65, u * .2), Offset(u * .65, u * .8), stroke(color, u * .16));
      case 'close':
        c.drawLine(Offset(u * .25, u * .25), Offset(u * .75, u * .75), p);
        c.drawLine(Offset(u * .75, u * .25), Offset(u * .25, u * .75), p);
      case 'left' || 'right':
        c.save();
        if (name == 'left') {
          c.translate(u, 0);
          c.scale(-1, 1);
        }
        final a = Path()
          ..moveTo(u * .3, u * .18)
          ..lineTo(u * .78, u * .5)
          ..lineTo(u * .3, u * .82)
          ..close();
        c.drawPath(a, fill(color));
        c.drawPath(a, stroke(color, u * .1));
        c.restore();
      case 'up':
        final a = Path()
          ..moveTo(u * .18, u * .7)
          ..lineTo(u * .5, u * .22)
          ..lineTo(u * .82, u * .7)
          ..close();
        c.drawPath(a, fill(color));
        c.drawPath(a, stroke(color, u * .1));
      case 'down':
        final a = Path()
          ..moveTo(u * .18, u * .3)
          ..lineTo(u * .5, u * .78)
          ..lineTo(u * .82, u * .3)
          ..close();
        c.drawPath(a, fill(color));
        c.drawPath(a, stroke(color, u * .1));
      case 'home':
        final h = Path()
          ..moveTo(u * .12, u * .5)
          ..lineTo(u * .5, u * .16)
          ..lineTo(u * .88, u * .5);
        c.drawPath(h, p);
        final body = Path()
          ..moveTo(u * .24, u * .44)
          ..lineTo(u * .24, u * .84)
          ..lineTo(u * .42, u * .84)
          ..lineTo(u * .42, u * .64)
          ..lineTo(u * .58, u * .64)
          ..lineTo(u * .58, u * .84)
          ..lineTo(u * .76, u * .84)
          ..lineTo(u * .76, u * .44);
        c.drawPath(body, stroke(color, u * .1));
      case 'heart':
        paintHeart(c, Offset(u * .5, u * .5), u * 1.0, color);
      case 'lock':
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(u * .2, u * .45, u * .6, u * .42), Radius.circular(u * .08)), fill(color));
        c.drawArc(Rect.fromLTWH(u * .3, u * .15, u * .4, u * .5), math.pi, math.pi, false, stroke(color, u * .1));
      case 'hat':
        paintHat(c, Offset(u * .5, u * .9), u * .8);
      case 'hatoff':
        c.saveLayer(null, Paint()..color = const Color(0x55000000));
        paintHat(c, Offset(u * .5, u * .9), u * .8);
        c.restore();
      case 'treat':
        paintTreat(c, Offset(u * .5, u * .5), u * .95, tilt: -.4);
      case 'star':
        paintStarShape(c, Offset(u * .5, u * .5), u * .45, .3, color);
    }
  }

  @override
  bool shouldRepaint(_IconPainter o) => o.name != name || o.color != color;
}

/// A corgi as a widget (menus, results, wardrobe).
class CorgiArt extends StatelessWidget {
  final double size;
  final Pose pose;
  final Color? hood;
  final int look;
  final int facing;
  final double time;
  final bool silhouette;
  const CorgiArt({
    super.key,
    this.size = 64,
    this.pose = Pose.idle,
    this.hood,
    this.look = 0,
    this.facing = 1,
    this.time = 0,
    this.silhouette = false,
  });
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * .9), painter: _CorgiPainter(pose, hood, look, facing, time, silhouette));
}

class _CorgiPainter extends CustomPainter {
  final Pose pose;
  final Color? hood;
  final int look, facing;
  final double time;
  final bool silhouette;
  _CorgiPainter(this.pose, this.hood, this.look, this.facing, this.time, this.silhouette);
  @override
  void paint(Canvas c, Size s) {
    final u = s.width / 1.25;
    c.save();
    c.translate(s.width / 2 + (facing > 0 ? -.04 : .04) * u, s.height * .97);
    c.scale(u);
    if (silhouette) {
      c.saveLayer(null, Paint()..colorFilter = const ColorFilter.mode(Color(0x55554477), BlendMode.srcIn));
    }
    paintCorgi(c, pose: pose, t: time, facing: facing, hood: hood, look: look);
    if (silhouette) c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(_CorgiPainter o) =>
      o.pose != pose || o.hood != hood || o.look != look || o.facing != facing || o.time != time || o.silhouette != silhouette;
}
