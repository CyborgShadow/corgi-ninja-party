// Bath time! After you beat a world's wiener dog boss (who threw cartoon poop
// everywhere), the hero scrubs everybody clean in a big bubbly tub. A short,
// tappable cutscene: tap for bubbles, tap the rubber duck to make it squeak.
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../art.dart';
import '../dogs.dart';
import 'theme.dart';
import 'widgets.dart';

/// Full-screen bath cutscene. Calls [onDone] once, from the Done or Skip button
/// (or Enter, Space or Escape). [onSound] gets 'splash' at the start, 'bubbles'
/// for taps and each scrub, 'squeak' for the rubber duck and 'sparkle' when
/// everyone is clean.
class BathScene extends StatefulWidget {
  final int world; // 0..2
  final int pals; // ninja pups befriended this stage; 2..4 of them are shown
  final int bossBreed; // index into [breeds]
  final int look; // hero outfit
  final VoidCallback onDone;
  final void Function(String sound)? onSound;
  const BathScene({
    super.key,
    required this.world,
    required this.pals,
    required this.bossBreed,
    required this.look,
    required this.onDone,
    this.onSound,
  });
  @override
  State<BathScene> createState() => _BathSceneState();
}

// Timeline (seconds).
const _intro = 1.0; // splash, hero gets ready
const _scrubEnd = 5.4; // everyone scrubbed by now
const _cleanAt = 6.0; // "Squeaky clean!" and the Done button
const _shakeEnd = 7.6; // shake-off finished
const _endState = 8.4; // where reduced motion starts

const _hello = 'Bath time! Scrub-a-dub!';
const _clean = 'Squeaky clean!';

/// A bathtub guest: a ninja pup ([dog] false) or the wiener dog.
class _Guest {
  final double x, feet; // world units
  final int facing;
  final bool dog;
  final double scale;
  const _Guest(this.x, this.feet, this.facing, {this.dog = false, this.scale = .85});

  /// Where the brush scrubs.
  Offset get spot => dog ? Offset(x + .3, feet - .55) : Offset(x + facing * .22 * scale, feet - .8 * scale);

  /// Middle of the body, for water drops and sparkles.
  Offset get middle => dog ? Offset(x, feet - .55) : Offset(x + facing * .15, feet - .7 * scale);
}

List<_Guest> _guests(int pups) {
  final front = <_Guest>[const _Guest(-2.4, -2.02, 1), const _Guest(2.4, -2.02, -1)];
  final back = switch (pups) {
    3 => [const _Guest(-.9, -2.42, 1, scale: .8)],
    4 => [const _Guest(-1.1, -2.42, 1, scale: .8), const _Guest(1.05, -2.42, -1, scale: .8)],
    _ => <_Guest>[],
  };
  // Back row first so the front row is drawn over it.
  return [...back, const _Guest(.0, -2.0, 1, dog: true, scale: .95), ...front];
}

/// Screen placement of the world (tile units, floor at y 0, up is negative).
class _Frame {
  final Offset origin;
  final double u;
  const _Frame(this.origin, this.u);
  // The tub and the hero must fit; the shelf and towels may run off the sides.
  static const left = -3.6, right = 3.65, top = -4.3, bottom = .75;
  factory _Frame.fit(Rect stage) {
    final u = math.min(math.min(stage.width / (right - left), stage.height / (bottom - top)), 150.0);
    final spare = stage.height - (bottom - top) * u;
    final ox = stage.center.dx - (left + right) / 2 * u;
    final oy = stage.bottom - bottom * u - spare * .6;
    return _Frame(Offset(ox, oy), u);
  }
  Offset toScreen(Offset w) => origin + w * u;
}

class _Puff {
  final Offset at, vel; // screen px, px/s
  final double r, born;
  _Puff(this.at, this.vel, this.r, this.born);
}

class _BathSceneState extends State<BathScene> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _clock = ValueNotifier<double>(0);
  final _puffs = <_Puff>[];
  final _rng = math.Random(7);
  double _base = 0, _duckHop = -10;
  int _beat = -1;
  bool _splashed = false, _sparkled = false, _finished = false, _still = false;
  _Frame _frame = const _Frame(Offset.zero, 1);

  int get _pups => widget.pals.clamp(2, 4);
  late List<_Guest> _cast = _order(_guests(_pups));

  // Scrub order: left to right across the tub.
  static List<_Guest> _order(List<_Guest> g) => [...g]..sort((a, b) => a.x.compareTo(b.x));

  @override
  void didUpdateWidget(covariant BathScene old) {
    super.didUpdateWidget(old);
    if (old.pals != widget.pals) _cast = _order(_guests(_pups));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      if (_ticker.isActive) _ticker.stop();
      _still = true;
      _sparkled = true;
      _puffs.clear();
      _clock.value = _endState;
    } else if (!_ticker.isActive) {
      _still = false;
      _base = _clock.value;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  void _sound(String s) => widget.onSound?.call(s);

  void _tick(Duration d) {
    final t = _base + d.inMicroseconds / 1e6;
    _clock.value = t;
    if (!_splashed) {
      _splashed = true;
      _sound('splash');
    }
    final slot = (_scrubEnd - _intro) / _cast.length;
    final beat = t < _intro ? -1 : math.min(((t - _intro) / slot).floor(), _cast.length - 1);
    if (t < _scrubEnd && beat > _beat) {
      _beat = beat;
      _sound('bubbles');
    }
    if (t >= _cleanAt && !_sparkled) {
      _sparkled = true;
      _sound('sparkle');
      setState(() {});
    }
    _puffs.removeWhere((p) => t - p.born > 1.4);
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onDone();
  }

  void _tap(Offset at) {
    final t = _clock.value;
    final duck = _frame.toScreen(_duckAt(t, _duckHop));
    if ((at - duck).distance < math.max(.62 * _frame.u, 26)) {
      _sound('squeak');
      _duckHop = t;
      return;
    }
    _sound('bubbles');
    if (_still) return;
    for (var k = 0; k < 12; k++) {
      final a = _rng.nextDouble() * math.pi * 2;
      final s = 30 + _rng.nextDouble() * 90;
      _puffs.add(_Puff(at, Offset(math.cos(a) * s, math.sin(a) * s - 60), 5 + _rng.nextDouble() * 11, t));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final mq = MediaQuery.of(context);
    final pad = mq.padding;
    final clean = _clock.value >= _cleanAt;
    final dir = Directionality.of(context);
    return Focus(
      autofocus: true,
      onKeyEvent: (node, e) {
        final k = e.logicalKey;
        if (e is KeyDownEvent &&
            (k == LogicalKeyboardKey.enter ||
                k == LogicalKeyboardKey.numpadEnter ||
                k == LogicalKeyboardKey.space ||
                k == LogicalKeyboardKey.escape)) {
          _finish();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final short = math.min(size.width, size.height);
          final fontSize = math.min(short * .075, size.height * .06).clamp(18.0, 40.0);
          // Big system text still grows the banner, but not so much that it hides the bath.
          final bannerScaler = mq.textScaler.clamp(maxScaleFactor: 1.5);
          final bannerMax = math.min(size.width - pad.horizontal - 24, 640.0);
          // Measure the banner and the Done button so the bathroom fits between them.
          Size measure(String s, TextStyle st, double maxW, [TextScaler? scaler]) {
            final tp = TextPainter(
              text: TextSpan(text: s, style: st),
              textDirection: dir,
              textAlign: TextAlign.center,
              textScaler: scaler ?? mq.textScaler,
            )..layout(maxWidth: math.max(maxW, 1));
            final sz = tp.size;
            tp.dispose();
            return sz;
          }

          final bannerStyle = fredoka(fontSize, const Color(0xFFFFFFFF), weight: 700);
          final hello = measure(_hello, bannerStyle, bannerMax - 46, bannerScaler);
          final done = measure(_clean, bannerStyle, bannerMax - 46, bannerScaler);
          final bannerH = math.max(hello.height, done.height) + 26;
          final bannerW = (clean ? done.width : hello.width) + 46;
          final btnH = math.max(54.0, measure('Done', fredoka(22, p.ink), 400).height + 20) + 3;
          final topY = pad.top + 10;
          final bannerRect = Rect.fromCenter(
            center: Offset(pad.left + (size.width - pad.horizontal) / 2, topY + bannerH / 2),
            width: bannerW,
            height: (clean ? done.height : hello.height) + 26,
          );
          var stage = Rect.fromLTRB(pad.left + 8, topY + bannerH + 6, size.width - pad.right - 8, size.height - pad.bottom - btnH - 16);
          if (stage.height < 80) stage = Rect.fromLTRB(stage.left, stage.bottom - 80, stage.right, stage.bottom);
          _frame = _Frame.fit(stage);

          final banner = Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: clean ? accent : party,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFFFFFF), width: 3),
              boxShadow: [BoxShadow(color: p.line, offset: const Offset(0, 4))],
            ),
            child: Text(clean ? _clean : _hello, textAlign: TextAlign.center, style: bannerStyle, textScaler: bannerScaler),
          );

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _tap(d.localPosition),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Semantics(
                  label: clean ? 'Everybody is squeaky clean!' : 'The hero scrubs the muddy pups in a bubble bath.',
                  child: CustomPaint(
                    painter: _BathPainter(this, dark: p == Pal.dark, banner: bannerRect),
                  ),
                ),
                Positioned(
                  top: topY,
                  left: pad.left + 12,
                  right: pad.right + 12,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: bannerMax),
                      child: Semantics(liveRegion: true, child: banner),
                    ),
                  ),
                ),
                Positioned(
                  left: pad.left + 12,
                  right: pad.right + 12,
                  bottom: pad.bottom + 12,
                  child: clean
                      ? Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minWidth: 160),
                            child: Btn('Done', hot: true, fontSize: 22, minHeight: 54, onTap: _finish),
                          ),
                        )
                      : Align(
                          alignment: Alignment.centerRight,
                          child: Btn('Skip', fontSize: 15, minHeight: 40, onTap: _finish),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Drawing.

const _white = Color(0xFFFFFFFF);
const _mud = Color(0xFF7B4A24);
const _mudDark = Color(0xFF5E3519);
const _water = Color(0xFF8FDCFF);
const _gold = Color(0xFFF2B84B);

double _clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);
double _ease(double v) => Curves.easeInOut.transform(_clamp01(v));

/// The rubber duck's spot on the foam (world units).
Offset _duckAt(double t, double hop) {
  final k = _clamp01((t - hop) / .55);
  final jump = k > 0 && k < 1 ? math.sin(k * math.pi) * .7 : 0.0;
  return Offset(3.1, -2.18 + math.sin(t * 2.6) * .05 - jump);
}

class _BathPainter extends CustomPainter {
  final _BathSceneState s;
  final bool dark;
  final Rect banner;
  _BathPainter(this.s, {required this.dark, required this.banner}) : super(repaint: s._clock);

  @override
  void paint(Canvas c, Size size) {
    final t = s._clock.value;
    final f = s._frame;
    _room(c, size, f, t);
    c.save();
    c.translate(f.origin.dx, f.origin.dy);
    c.scale(f.u);
    _world(c, t);
    c.restore();
    _tapBubbles(c, t);
    if (t >= _cleanAt) _bannerSparkles(c, t);
  }

  // Wall tiles, floor and the decorations that hang on the wall.
  void _room(Canvas c, Size size, _Frame f, double t) {
    final wall = dark ? const Color(0xFF34477E) : const Color(0xFFCDF2EF);
    final grout = dark ? const Color(0xFF2B3B6C) : const Color(0xFFAEE3DF);
    final band = dark ? const Color(0xFF6A5BC4) : const Color(0xFF7FD6CF);
    final floorA = dark ? const Color(0xFF4A3A7A) : const Color(0xFFFFD9E6);
    final floorB = dark ? const Color(0xFF3E306A) : const Color(0xFFFFC4D7);
    c.drawRect(Offset.zero & size, fill(wall));
    final tile = math.max(f.u * .62, 18.0);
    final floorY = f.toScreen(const Offset(0, -.5)).dy;
    final gp = stroke(grout, math.max(1.5, tile * .07));
    for (var x = f.origin.dx % tile; x < size.width; x += tile) {
      c.drawLine(Offset(x, 0), Offset(x, floorY), gp);
    }
    for (var y = floorY - tile; y > -tile; y -= tile) {
      c.drawLine(Offset(0, y), Offset(size.width, y), gp);
    }
    // A soft glow behind the tub.
    final glow = f.toScreen(const Offset(0, -2.2));
    c.drawCircle(
      glow,
      f.u * 4.2,
      Paint()
        ..shader = RadialGradient(colors: [(dark ? const Color(0x55FFE6A8) : const Color(0x88FFFFFF)), const Color(0x00FFFFFF)])
            .createShader(Rect.fromCircle(center: glow, radius: f.u * 4.2)),
    );
    // A colored tile band near the floor.
    final by = f.toScreen(const Offset(0, -1.25)).dy;
    c.drawRect(Rect.fromLTRB(0, by, size.width, by + f.u * .22), fill(band));
    // Floor: a checkerboard.
    c.drawRect(Rect.fromLTRB(0, floorY, size.width, size.height), fill(floorA));
    final ft = tile * 1.3;
    var row = 0;
    for (var y = floorY; y < size.height; y += ft * .6, row++) {
      for (var x = f.origin.dx % (ft * 2) - ft * 2 + (row.isEven ? 0 : ft); x < size.width; x += ft * 2) {
        c.drawRect(Rect.fromLTWH(x, y, ft, ft * .6), fill(floorB));
      }
    }
    c.drawLine(Offset(0, floorY), Offset(size.width, floorY), stroke(dark ? const Color(0xFF2A1F52) : const Color(0xFFF7A9C2), 3));
  }

  void _world(Canvas c, double t) {
    final clean = _clamp01((t - _cleanAt) / .4);
    _window(c, t);
    _shelf(c);
    _towels(c, t);
    // Bath mat.
    c.drawOval(
      Rect.fromCenter(center: const Offset(-.2, .42), width: 6.6, height: .7),
      fill(dark ? const Color(0xFF7B6CFF) : const Color(0xFF9EE6FF)),
    );
    c.drawOval(Rect.fromCenter(center: const Offset(-.2, .42), width: 5.8, height: .5), stroke(_white.withValues(alpha: .7), .06));
    _shower(c, t);
    // Inside of the tub, at the back.
    c.drawOval(Rect.fromLTRB(-3.3, -2.25, 3.3, -1.75), fill(const Color(0xFFBFE9FF)));

    final slot = (_scrubEnd - _intro) / s._cast.length;
    for (final g in s._cast) {
      final i = s._cast.indexOf(g);
      _guest(c, g, i, t, slot);
    }
    _foam(c, t, slot);
    _tub(c);
    _foamTop(c, t, slot);
    _duck(c, t);
    _scrubFx(c, t, slot);
    _hero(c, t, slot);
    if (clean > 0) _shakeDrops(c, t);
    _sparkleBurst(c, t, slot);
  }

  // Dirt left on guest i at time t.
  double _dirt(int i, double t, double slot) {
    final start = _intro + i * slot;
    final travel = math.min(.35, slot * .3);
    return 1 - _clamp01((t - start - travel) / (slot - travel - .05));
  }

  double _shake(double t) {
    if (t < _cleanAt + .25 || t > _shakeEnd) return 0;
    final k = (t - _cleanAt - .25) / (_shakeEnd - _cleanAt - .25);
    return math.sin(k * math.pi) * math.sin(t * 34);
  }

  void _guest(Canvas c, _Guest g, int i, double t, double slot) {
    final dirt = _dirt(i, t, slot);
    final party = t > _cleanAt + .2;
    final hop = party && t < _shakeEnd - .2 ? 0.0 : (party ? math.max(0.0, math.sin((t - _cleanAt) * 5 + i * 1.3)) * .12 : 0.0);
    c.save();
    c.translate(g.x, g.feet - hop);
    // Shake off: wiggle around the middle.
    final sh = _shake(t);
    if (sh != 0) {
      c.translate(0, -.5);
      c.rotate(sh * .14);
      c.translate(0, .5);
    }
    if (g.dog) {
      c.scale(g.scale);
      final b = breeds[s.widget.bossBreed.clamp(0, breeds.length - 1)];
      paintDog(c, b, pose: t >= _cleanAt ? DogPose.happy : DogPose.wet, t: t, facing: g.facing, dirt: dirt);
    } else {
      c.scale(g.scale * g.facing, g.scale);
      final hood = ninjaHoods[s.widget.world.clamp(0, ninjaHoods.length - 1)];
      paintCorgi(c, pose: dirt < .05 ? Pose.cheer : Pose.idle, t: t + i, hood: hood, blink: dirt >= .05);
      if (dirt > 0) _splotches(c, dirt, i);
    }
    c.restore();
  }

  // Cartoon mud splotches on a ninja pup (in corgi units, facing right).
  void _splotches(Canvas c, double dirt, int seed) {
    const spots = [(.38, -.98, .085), (.18, -.72, .07), (.5, -.7, .06), (.04, -.95, .06), (-.2, -.62, .1), (.3, -.58, .07)];
    for (var k = 0; k < spots.length; k++) {
      if ((k + seed) % 5 == 4) continue;
      final (x, y, r0) = spots[k];
      final r = r0 * (.35 + .65 * dirt);
      final col = Color.lerp(_mud, _mudDark, (k % 2) * .6)!.withValues(alpha: math.min(1, dirt * 1.6));
      final o = Offset(x, y);
      c.drawCircle(o, r, fill(col));
      c.drawCircle(o + Offset(r * .8, r * .4), r * .5, fill(col));
      c.drawCircle(o + Offset(-r * .7, r * .5), r * .4, fill(col));
      c.drawCircle(o + Offset(r * .2, r * 1.4), r * .22, fill(col));
      c.drawCircle(o + Offset(-r * .3, -r * .35), r * .25, fill(_white.withValues(alpha: .35 * dirt)));
    }
  }

  // Foam behind the tub rim, around the guests' middles.
  void _foam(Canvas c, double t, double slot) {
    final p = fill(_white);
    for (var k = 0; k < 15; k++) {
      final x = -3.1 + k * .44;
      final r = .24 + (k * 37 % 5) * .025 + math.sin(t * 2 + k) * .02;
      c.drawCircle(Offset(x, -2.0 - (k * 13 % 3) * .04), r, p);
    }
  }

  // Bubble heaps on the rim, puffing up as scrubbing goes on.
  void _foamTop(Canvas c, double t, double slot) {
    final scrubbed = _clamp01((t - _intro) / (_scrubEnd - _intro));
    final shine = fill(const Color(0xFFE6F6FF));
    for (var k = 0; k < 13; k++) {
      final x = -3.05 + k * .51;
      final puff = 1 + scrubbed * .25 + math.sin(t * 2.4 + k * 1.7) * .04;
      final r = (.22 + (k * 29 % 4) * .035) * puff;
      final o = Offset(x, -1.98 - r * .15);
      c.drawCircle(o + Offset(0, r * .12), r, shine);
      c.drawCircle(o, r * .94, fill(_white));
      c.drawCircle(o + Offset(-r * .35, -r * .35), r * .2, fill(const Color(0xFFD6F0FF)));
    }
    // A few loose bubbles floating up.
    for (var k = 0; k < 9; k++) {
      final ph = (t * .35 + k / 9) % 1;
      final o = Offset(-3 + (k * 0.71) % 6.2 + math.sin(t * 2 + k) * .1, -2.2 - ph * 1.8);
      _bubble(c, o, .07 + (k % 3) * .03, 1 - ph);
    }
  }

  void _bubble(Canvas c, Offset o, double r, double alpha) {
    if (alpha <= 0) return;
    c.drawCircle(o, r, fill(const Color(0xFFE8F8FF).withValues(alpha: .35 * alpha)));
    c.drawCircle(o, r, stroke(_white.withValues(alpha: .9 * alpha), r * .22));
    c.drawCircle(o + Offset(-r * .35, -r * .35), r * .22, fill(_white.withValues(alpha: alpha)));
  }

  // The clawfoot tub, in front of everyone.
  void _tub(Canvas c) {
    final body = Path()
      ..moveTo(-3.3, -1.95)
      ..lineTo(3.3, -1.95)
      ..cubicTo(3.3, -1.0, 2.9, -.45, 2.2, -.45)
      ..lineTo(-2.2, -.45)
      ..cubicTo(-2.9, -.45, -3.3, -1.0, -3.3, -1.95)
      ..close();
    // Claw feet.
    for (final x in [-2.3, 2.3]) {
      final foot = Path()
        ..moveTo(x - .22, -.6)
        ..quadraticBezierTo(x - .3, -.15, x - .38, 0)
        ..lineTo(x + .1, 0)
        ..quadraticBezierTo(x + .14, -.2, x + .26, -.6)
        ..close();
      c.drawPath(foot, fill(_gold));
      c.drawPath(foot, stroke(const Color(0xFFC98A22), .05));
    }
    c.drawPath(body, fill(dark ? const Color(0xFFF1EEFF) : _white));
    c.save();
    c.clipPath(body);
    c.drawOval(Rect.fromLTRB(-3.6, -1.1, 3.6, 0), fill(dark ? const Color(0xFFD6D0F5) : const Color(0xFFE3F1FF)));
    c.drawOval(Rect.fromLTRB(-2.8, -1.75, -1.2, -1.45), fill(_white.withValues(alpha: .9)));
    c.restore();
    c.drawPath(body, stroke(const Color(0xFF9FB2E0), .06));
    // Rim.
    final rim = RRect.fromRectAndRadius(Rect.fromLTRB(-3.45, -2.07, 3.45, -1.87), const Radius.circular(.1));
    c.drawRRect(rim, fill(_white));
    c.drawRRect(rim, stroke(const Color(0xFF9FB2E0), .05));
    // A pink stripe along the side.
    c.drawLine(const Offset(-3.05, -1.62), const Offset(3.05, -1.62), stroke(const Color(0xFFFF8FB8), .08));
  }

  void _duck(Canvas c, double t) {
    final o = _duckAt(t, s._duckHop);
    final k = _clamp01((t - s._duckHop) / .55);
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(math.sin(t * 2.6 + 1) * .1 + (k > 0 && k < 1 ? math.sin(k * math.pi * 2) * .3 : 0));
    const y = Color(0xFFFFD23F);
    c.drawOval(Rect.fromCenter(center: const Offset(0, -.12), width: .62, height: .36), fill(y));
    c.drawPath(
      Path()
        ..moveTo(-.3, -.18)
        ..lineTo(-.42, -.34)
        ..lineTo(-.22, -.26)
        ..close(),
      fill(y),
    );
    c.drawCircle(const Offset(.16, -.38), .17, fill(y));
    c.drawOval(Rect.fromCenter(center: const Offset(.36, -.35), width: .2, height: .09), fill(const Color(0xFFFF8A1F)));
    c.drawCircle(const Offset(.2, -.42), .035, fill(ink));
    c.drawOval(Rect.fromCenter(center: const Offset(-.04, -.12), width: .26, height: .14), fill(const Color(0xFFFFB81F)));
    c.restore();
  }

  // Bubbles and sparkles where the brush is working.
  void _scrubFx(Canvas c, double t, double slot) {
    for (var i = 0; i < s._cast.length; i++) {
      final d = _dirt(i, t, slot);
      if (d <= 0 || d >= 1) continue;
      final at = s._cast[i].spot;
      for (var k = 0; k < 8; k++) {
        final ph = (t * 1.6 + k / 8) % 1;
        final a = k * 2.4;
        final o = at + Offset(math.cos(a) * (.2 + ph * .5), -ph * .7 + math.sin(a) * .15);
        _bubble(c, o, .06 + (k % 3) * .035, 1 - ph);
      }
      for (var k = 0; k < 3; k++) {
        final a = t * 3 + k * 2.1;
        _twinkle(c, at + Offset(math.cos(a) * .45, math.sin(a) * .35 - .1), .1 * (1 - d) + .03, _white);
      }
    }
  }

  // A burst of sparkles as each guest turns clean, and a big one at the end.
  void _sparkleBurst(Canvas c, double t, double slot) {
    for (var i = 0; i < s._cast.length; i++) {
      final end = _intro + (i + 1) * slot - .05;
      final k = (t - end) / .6;
      if (k < 0 || k > 1) continue;
      final at = s._cast[i].middle;
      for (var j = 0; j < 6; j++) {
        final a = j * math.pi / 3 + i;
        _twinkle(c, at + Offset(math.cos(a), math.sin(a)) * (.3 + k * .5), .16 * (1 - k), const Color(0xFFFFE680));
      }
    }
    final k = (t - _cleanAt) / 1.2;
    if (k >= 0 && k <= 1) {
      for (var j = 0; j < 14; j++) {
        final a = j * math.pi * 2 / 14;
        final o = const Offset(0, -2.4) + Offset(math.cos(a) * 3.4, math.sin(a) * 1.3) * (.5 + k * .7);
        _twinkle(c, o, .22 * math.sin(k * math.pi), j.isEven ? const Color(0xFFFFE680) : _white);
      }
    }
  }

  void _twinkle(Canvas c, Offset o, double r, Color col) {
    if (r <= 0) return;
    final p = Path()
      ..moveTo(o.dx, o.dy - r)
      ..quadraticBezierTo(o.dx, o.dy, o.dx + r, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r)
      ..quadraticBezierTo(o.dx, o.dy, o.dx - r, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r)
      ..close();
    c.drawPath(p, fill(col));
  }

  // Water drops flying off everyone during the shake.
  void _shakeDrops(Canvas c, double t) {
    final k = (t - _cleanAt - .25) / (_shakeEnd - _cleanAt);
    if (k < 0 || k > 1) return;
    for (var i = 0; i < s._cast.length; i++) {
      final at = s._cast[i].middle;
      for (var j = 0; j < 9; j++) {
        final a = -math.pi * (.08 + .84 * j / 8);
        final sp = 1.6 + (j * 7 % 3) * .5;
        final life = (k * 2 + j * .13) % 1;
        final o = at + Offset(math.cos(a) * sp * life, math.sin(a) * sp * life + 2.2 * life * life);
        _drop(c, o, .07, 1 - life);
      }
    }
  }

  void _drop(Canvas c, Offset o, double r, double alpha) {
    final p = Path()
      ..moveTo(o.dx, o.dy - r * 2)
      ..quadraticBezierTo(o.dx + r * 1.1, o.dy - r * .2, o.dx, o.dy + r)
      ..quadraticBezierTo(o.dx - r * 1.1, o.dy - r * .2, o.dx, o.dy - r * 2)
      ..close();
    c.drawPath(p, fill(_water.withValues(alpha: alpha)));
    c.drawCircle(o + Offset(-r * .3, -r * .2), r * .25, fill(_white.withValues(alpha: alpha)));
  }

  void _shower(Canvas c, double t) {
    final pipe = stroke(const Color(0xFFB9C2D9), .14);
    c.drawLine(const Offset(2.35, -12), const Offset(2.35, -4.0), pipe);
    c.drawLine(const Offset(2.35, -4.0), const Offset(1.75, -3.75), pipe);
    c.save();
    c.translate(1.65, -3.72);
    c.rotate(-.35);
    final head = Path()
      ..moveTo(-.18, -.08)
      ..lineTo(.18, -.08)
      ..lineTo(.36, .16)
      ..lineTo(-.36, .16)
      ..close();
    c.drawPath(head, fill(const Color(0xFFCDD5EA)));
    c.drawPath(head, stroke(const Color(0xFF8E9AB8), .04));
    c.restore();
    // Sprinkles.
    for (var k = 0; k < 10; k++) {
      final ph = (t * 1.3 + k * .37) % 1;
      final x = 1.6 + (k % 5 - 2) * .14 - ph * (.35 + (k % 3) * .12);
      _drop(c, Offset(x, -3.45 + ph * 1.3), .05, ph < .85 ? .9 : (1 - ph) * 6);
    }
  }

  void _window(Canvas c, double t) {
    const o = Offset(-1.3, -3.55);
    c.drawCircle(o, .62, fill(_white));
    c.drawCircle(o, .52, fill(dark ? const Color(0xFF2B1E5C) : const Color(0xFF7FD3FF)));
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: .52)));
    if (dark) {
      c.drawCircle(o + const Offset(.16, -.12), .17, fill(const Color(0xFFFFF0B3)));
      c.drawCircle(o + const Offset(.24, -.17), .14, fill(const Color(0xFF2B1E5C)));
      for (final st in const [Offset(-.25, -.2), Offset(-.1, .2), Offset(.2, .25)]) {
        _twinkle(c, o + st, .06 + math.sin(t * 3 + st.dx * 9) * .02, const Color(0xFFFFE680));
      }
    } else {
      c.drawCircle(o + const Offset(.2, -.18), .14, fill(const Color(0xFFFFE066)));
      final cx = (t * .08) % 1.4 - .7;
      for (final b in const [Offset(0, 0), Offset(.14, -.05), Offset(.27, .01)]) {
        c.drawCircle(o + Offset(cx, .15) + b, .1, fill(_white));
      }
    }
    c.restore();
    c.drawLine(o + const Offset(-.52, 0), o + const Offset(.52, 0), stroke(_white, .06));
    c.drawCircle(o, .57, stroke(const Color(0xFF9FB2E0), .06));
  }

  void _shelf(Canvas c) {
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-4.3, -3.05, -2.75, -2.93), const Radius.circular(.05)),
      fill(const Color(0xFFC98A52)),
    );
    const bottles = [(-4.05, .5, Color(0xFFFF7EB6)), (-3.62, .66, Color(0xFF7B6CFF)), (-3.15, .42, Color(0xFF3DDC84))];
    for (final (x, h, col) in bottles) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x - .15, -3.05 - h, x + .15, -3.05), const Radius.circular(.08)), fill(col));
      c.drawRect(Rect.fromLTRB(x - .06, -3.13 - h, x + .06, -3.0 - h), fill(_white));
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(x - .09, -2.98 - h * .7, x + .09, -3.1 - h * .3), const Radius.circular(.03)),
        fill(_white.withValues(alpha: .7)),
      );
    }
  }

  void _towels(Canvas c, double t) {
    c.drawLine(const Offset(3.75, -3.5), const Offset(4.85, -3.5), stroke(_gold, .08));
    for (final x in [3.75, 4.85]) {
      c.drawCircle(Offset(x, -3.5), .08, fill(const Color(0xFFC98A22)));
    }
    const cols = [Color(0xFFFF8FB8), Color(0xFF7FD6CF)];
    for (var k = 0; k < 2; k++) {
      final x = 3.85 + k * .5;
      final sway = math.sin(t * 1.5 + k) * .03;
      final towel = RRect.fromRectAndRadius(Rect.fromLTRB(x, -3.5, x + .48, -2.55 + k * .15 + sway), const Radius.circular(.07));
      c.drawRRect(towel, fill(cols[k]));
      c.drawLine(Offset(x + .04, -2.75 + k * .15 + sway), Offset(x + .44, -2.75 + k * .15 + sway), stroke(_white, .06));
    }
  }

  // The hero walks along the front of the tub and scrubs each guest in turn.
  void _hero(Canvas c, double t, double slot) {
    const scale = 1.3, floor = .35, startX = -2.75;
    double heroX(int i) => (s._cast[i].x - 1.2).clamp(-3.0, 1.6);
    var x = startX;
    var moving = false;
    Offset? target;
    var hopY = 0.0;
    final n = s._cast.length;
    if (t >= _intro) {
      final i = math.min(((t - _intro) / slot).floor(), n - 1);
      final local = t - _intro - i * slot;
      final travel = math.min(.35, slot * .3);
      final from = i == 0 ? startX : heroX(i - 1);
      final k = _ease(local / travel);
      x = from + (heroX(i) - from) * k;
      moving = local < travel && t < _scrubEnd;
      if (moving) hopY = math.sin(k * math.pi) * .3;
      if (!moving && t < _scrubEnd) target = s._cast[i].spot + Offset(math.sin(t * 22) * .2, math.cos(t * 22) * .05);
    }
    final party = t >= _cleanAt;
    if (party) hopY = math.max(0.0, math.sin((t - _cleanAt) * 6)) * .35;
    final bob = moving || party ? 0.0 : math.sin(t * 22).abs() * .04;
    final feet = Offset(x, floor - hopY - bob);
    c.drawOval(Rect.fromCenter(center: Offset(x, floor), width: 1.2 * (1 - hopY * .5), height: .2), fill(const Color(0x33000000)));
    final mouth = feet + const Offset(.62, -.72) * scale;
    final brush = target ?? (mouth + (party ? const Offset(.55, -1.0) : const Offset(.4, -.9)));
    _brush(c, mouth, brush, party ? (t - _cleanAt) * 4 : 0);
    c.save();
    c.translate(feet.dx, feet.dy);
    c.scale(scale);
    final pose = party ? Pose.cheer : (moving ? Pose.run : Pose.idle);
    paintCorgi(c, pose: pose, t: t, run: t * 2, look: s.widget.look);
    c.restore();
  }

  void _brush(Canvas c, Offset from, Offset to, double wave) {
    final d = to - from;
    final ang = math.atan2(d.dy, d.dx);
    c.drawLine(from, to, stroke(const Color(0xFFA9683A), .09));
    c.drawLine(from, to, stroke(const Color(0xFFD99A5E), .05));
    c.save();
    c.translate(to.dx, to.dy);
    c.rotate(ang + math.sin(wave) * .2);
    // Bristles first, then the wooden back.
    for (var k = 0; k < 7; k++) {
      final y = -.27 + k * .09;
      c.drawLine(Offset(.08, y), Offset(.24, y), stroke(const Color(0xFF7B6CFF), .06));
    }
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-.1, -.34, .12, .34), const Radius.circular(.1)),
      fill(const Color(0xFFE9A65E)),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-.1, -.34, .12, .34), const Radius.circular(.1)),
      stroke(const Color(0xFFA9683A), .04),
    );
    c.restore();
  }

  void _tapBubbles(Canvas c, double t) {
    for (final p in s._puffs) {
      final age = t - p.born;
      if (age < 0) continue;
      final k = age / 1.4;
      final o = p.at + p.vel * age + Offset(math.sin(age * 6 + p.r) * 4, -30 * age * age);
      _bubble(c, o, p.r * (1 + k * .3), 1 - k);
    }
  }

  void _bannerSparkles(Canvas c, double t) {
    final k = _clamp01((t - _cleanAt) / .5);
    for (var j = 0; j < 6; j++) {
      final side = j.isEven ? -1 : 1;
      final o = Offset(banner.center.dx + side * (banner.width / 2 + 4), banner.top + banner.height * (.2 + (j ~/ 2) * .3));
      final r = (8 + 4 * math.sin(t * 5 + j)) * k;
      _twinkle(c, o + Offset(side * (j ~/ 2) * 6.0, 0), r, j % 3 == 0 ? _white : const Color(0xFFFFE680));
    }
  }

  @override
  bool shouldRepaint(_BathPainter old) => true;
}
