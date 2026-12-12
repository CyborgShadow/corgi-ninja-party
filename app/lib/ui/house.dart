// Your house: the cozy room between stages. Every stage you clear, a new dog
// friend moves in. They wander, sit, nap and wag; tap one to say hi.
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../art.dart';
import '../dogs.dart';
import 'theme.dart';
import 'widgets.dart';

/// "3 of 100 friends moved in".
String houseFriendsLabel(int dogs) => '${dogs.clamp(0, breeds.length)} of ${breeds.length} friends moved in';

/// How many dogs fit in the room at once on a screen this size.
int houseRoomFor(Size s) {
  if (s.width < 360 || s.height < 480) return 8;
  if (s.width < 600) return 10;
  if (s.height < 560 || s.width < 1000) return 12;
  return 16;
}

/// Which dogs come to the room: the new arrival, then the most recent
/// friends, then a few older friends that change from visit to visit (with at
/// least one wiener dog when you have one).
List<int> houseCrowd(int dogs, {int? newDog, int max = 16, int seed = 0}) {
  final owned = dogs.clamp(0, breeds.length);
  final ids = <int>{};
  if (newDog != null && newDog >= 0 && newDog < breeds.length) ids.add(newDog);
  if (max <= 0) return ids.toList();
  final recent = math.max(1, (max * .6).ceil());
  for (var i = owned - 1; i >= 0 && ids.length < recent; i--) {
    ids.add(i);
  }
  final older = [
    for (var i = 0; i < owned; i++)
      if (!ids.contains(i)) i,
  ]..shuffle(math.Random(seed * 7919 + owned * 31 + 1));
  if (!ids.any((i) => breeds[i].wiener)) {
    final w = older.indexWhere((i) => breeds[i].wiener);
    if (w > 0) older.insert(0, older.removeAt(w));
  }
  for (final i in older) {
    if (ids.length >= max) break;
    ids.add(i);
  }
  return ids.toList();
}

class HouseScreen extends StatefulWidget {
  final int dogs; // how many have moved in: breedAt(0..dogs-1)
  final int? newDog; // the one who just arrived (walks in through the door)
  final int look; // hero outfit
  final int world; // 0..9, the view out of the window
  final Widget? card; // optional results card
  final String nextLabel;
  final VoidCallback onNext;
  final VoidCallback? onReplay;
  final VoidCallback onLevels, onCloset, onTitle;
  final VoidCallback? onDogBook; // opens the dog book (a sticker album of every dog)
  final void Function(String sound)? onSound;
  const HouseScreen({
    super.key,
    required this.dogs,
    this.newDog,
    required this.look,
    required this.world,
    this.card,
    required this.nextLabel,
    required this.onNext,
    this.onReplay,
    required this.onLevels,
    required this.onCloset,
    required this.onTitle,
    this.onDogBook,
    this.onSound,
  });
  @override
  State<HouseScreen> createState() => _HouseScreenState();
}

/// Top bar height inside the room (Home button row).
const _barH = 60.0;
const _arriveSecs = 2.8;

enum _Do { idle, walk, sit, sleep }

class _Pal {
  final int breed; // -1 is the hero
  final math.Random rng;
  int row = 0;
  double home = 0; // slot center in px (set by layout)
  double dx = 0, target = 0; // wander offset from home, in tiles
  int facing = 1;
  _Do act = _Do.idle;
  double timer = 0, phase = 0;
  double hopAt = -9, cheerAt = -9;
  _Pal(this.breed) : rng = math.Random(breed * 31 + 7) {
    phase = rng.nextDouble() * 9;
    facing = rng.nextBool() ? 1 : -1;
    timer = 1 + rng.nextDouble() * 3;
    act = breed < 0 ? _Do.idle : _Do.values[(breed * 3) % 4];
    if (act == _Do.walk) act = _Do.idle;
  }
  bool get hero => breed < 0;
  double get width => hero ? 1.25 : dogBounds(breedAt(breed)).width;
  double get height => hero ? 1.3 : -dogBounds(breedAt(breed)).top;
}

/// Where everything sits in the room for one screen size.
class _Layout {
  final Size size;
  final double u, floorTop, areaTop;
  final List<double> base, scale; // per row, back to front
  final double left, right;
  final Offset door;
  final Size doorSize;
  _Layout(this.size, this.u, this.floorTop, this.areaTop, this.base, this.scale, this.left, this.right, this.door, this.doorSize);

  static _Layout of(Size s, EdgeInsets pad, List<_Pal> pals) {
    final areaTop = pad.top + _barH;
    final left = pad.left + 10, right = s.width - pad.right - 10;
    final avail = math.max(40.0, right - left);
    final usableH = math.max(60.0, s.height - pad.bottom - areaTop);
    final maxU = math.min(150.0, math.min(s.height * .2, s.width * .17));
    final n = pals.length;
    var best = 0.0;
    var bestRows = 1;
    List<int> bestAssign = List.filled(n, 0);
    for (var r = 1; r <= math.min(4, n); r++) {
      final sc = [for (var i = 0; i < r; i++) 1 - (r - 1 - i) * .13];
      // Hero in the front row, then each dog into the emptiest row.
      final load = List<double>.filled(r, 0);
      final assign = List<int>.filled(n, 0);
      for (var k = 0; k < n; k++) {
        var row = r - 1;
        if (!pals[k].hero) {
          var low = double.infinity;
          for (var i = r - 1; i >= 0; i--) {
            final v = (load[i] + pals[k].width) * sc[i];
            if (v < low - 1e-9) {
              low = v;
              row = i;
            }
          }
        }
        assign[k] = row;
        load[row] += pals[k].width;
      }
      var u = maxU;
      for (var i = 0; i < r; i++) {
        if (load[i] > 0) u = math.min(u, avail / (load[i] * sc[i] * 1.12 + .2));
      }
      u = math.min(u, usableH / (1.2 * sc[0] + (r - 1) * .46 + .16));
      if (u > best * 1.04) {
        best = u;
        bestRows = r;
        bestAssign = assign;
      }
    }
    final r = bestRows, u = best;
    for (var k = 0; k < n; k++) {
      pals[k].row = bestAssign[k];
    }
    final scale = [for (var i = 0; i < r; i++) 1 - (r - 1 - i) * .13];
    final front = s.height - pad.bottom - .16 * u;
    final floorWant = areaTop + usableH * .42;
    final List<double> base;
    final double floorTop;
    if (r == 1) {
      base = [front];
      floorTop = math.min(floorWant, front - .55 * u);
    } else {
      final tight = front - (r - 1) * .46 * u;
      final back = math.min(tight, math.max(floorWant + .32 * u * scale[0], areaTop + 1.2 * u * scale[0]));
      base = [for (var i = 0; i < r; i++) back + (front - back) * i / (r - 1)];
      floorTop = back - .32 * u * scale[0];
    }
    // Slots: spread each row's dogs evenly across the floor.
    for (var i = 0; i < r; i++) {
      final row = [
        for (final p in pals)
          if (p.row == i) p,
      ];
      if (row.isEmpty) continue;
      final w = row.fold(0.0, (a, p) => a + p.width) * u * scale[i];
      final gap = (avail - w) / row.length;
      var x = left + gap / 2 + (i.isOdd ? gap * .15 : 0);
      if (row.length == 1 && row.first.hero) x = left + (avail - w) / 2;
      for (final p in row) {
        final pw = p.width * u * scale[i];
        p.home = x + pw / 2;
        x += pw + gap;
      }
    }
    final wallH = math.max(40.0, floorTop);
    final dh = math.min(wallH * .72, math.max(60.0, u * 1.9));
    final dw = dh * .52;
    final door = Offset(math.min(s.width - pad.right - dw * .8, s.width * .86), floorTop);
    return _Layout(s, u, floorTop, areaTop, base, scale, left, right, door, Size(dw, dh));
  }

  /// How far (in tiles) a pal may wander from its slot.
  double range(_Pal p) {
    final s = scale[p.row] * u;
    return (((right - left) / 40) / s).clamp(.15, .9);
  }
}

class _HouseScreenState extends State<HouseScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _clock = ValueNotifier<double>(0);
  Duration _last = Duration.zero;
  List<_Pal> _pals = [];
  _Layout? _layout;
  Size? _laidFor;
  EdgeInsets? _padFor;
  bool _still = false;
  int? _bubble; // index into _pals
  double _bubbleAt = -9;
  double _arriveAt = 0;
  bool _doorOpen = false;
  int _room = 0; // how many dogs fit (0 until the screen size is known)
  static int _visits = 0; // turns the older friends who drop by

  double get now => _clock.value;

  @override
  void initState() {
    super.initState();
    _visits++;
    _cast();
    if (widget.newDog != null) {
      _doorOpen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onSound?.call('newdog');
      });
    }
  }

  void _cast() {
    final ids = houseCrowd(widget.dogs, newDog: widget.newDog, max: _room == 0 ? 16 : _room, seed: _visits);
    _pals = [_Pal(-1), for (final i in ids) _Pal(i)];
    _layout = null;
    _bubble = null;
  }

  @override
  void didUpdateWidget(HouseScreen old) {
    super.didUpdateWidget(old);
    if (old.dogs != widget.dogs || old.newDog != widget.newDog) {
      _visits++;
      _cast();
      _arriveAt = now;
      _doorOpen = widget.newDog != null;
      if (widget.newDog != null) widget.onSound?.call('newdog');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    final room = houseRoomFor(MediaQuery.sizeOf(context));
    if (room != _room) {
      _room = room;
      _cast();
    }
    if (_still) {
      if (_ticker.isActive) _ticker.stop();
      _doorOpen = false;
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  _Pal? get _newcomer => widget.newDog == null ? null : _pals.where((p) => p.breed == widget.newDog).firstOrNull;

  void _tick(Duration d) {
    final dt = _last == Duration.zero ? 0.0 : ((d - _last).inMicroseconds / 1e6).clamp(0.0, .1);
    _last = d;
    final l = _layout;
    if (l != null) {
      for (final p in _pals) {
        _think(p, dt, l);
      }
    }
    if (_doorOpen && now - _arriveAt > _arriveSecs + .6) setState(() => _doorOpen = false);
    _clock.value = now + dt;
  }

  void _think(_Pal p, double dt, _Layout l) {
    if (p.hero) return;
    if (identical(p, _newcomer) && now - _arriveAt < _arriveSecs + 1.6) return;
    p.timer -= dt;
    if (p.act == _Do.walk) {
      final speed = breedAt(p.breed).bodyLen > 1.6 ? .7 : .5;
      final step = speed * dt;
      if ((p.target - p.dx).abs() <= step) {
        p.dx = p.target;
        p.timer = 0;
      } else {
        p.dx += step * (p.target - p.dx).sign;
      }
    }
    if (p.timer > 0) return;
    final k = p.rng.nextDouble();
    if (k < .42) {
      final r = l.range(p);
      p.target = (p.rng.nextDouble() * 2 - 1) * r;
      if ((p.target - p.dx).abs() < .1) p.target = -p.dx.sign * r * .8;
      p.facing = p.target > p.dx ? 1 : -1;
      p.act = _Do.walk;
      p.timer = 30;
    } else if (k < .68) {
      p.act = _Do.idle;
      p.timer = 2 + p.rng.nextDouble() * 3;
      if (p.rng.nextDouble() < .3) p.facing = -p.facing;
    } else if (k < .86) {
      p.act = _Do.sit;
      p.timer = 3 + p.rng.nextDouble() * 4;
    } else {
      p.act = _Do.sleep;
      p.timer = 6 + p.rng.nextDouble() * 6;
    }
  }

  void _tap(Offset at) {
    final l = _layout;
    if (l == null) return;
    final shots = _placed(l);
    for (final s in shots.reversed) {
      if (s.box.inflate(6).contains(at)) {
        final p = s.pal;
        widget.onSound?.call('woof');
        setState(() {
          _bubble = _pals.indexOf(p);
          _bubbleAt = now;
          if (p.hero) {
            p.cheerAt = now;
          } else {
            p.hopAt = now;
            if (p.act == _Do.sleep) p.act = _Do.idle;
            p.timer = math.max(p.timer, 1.2);
          }
        });
        return;
      }
    }
    if (_bubble != null) setState(() => _bubble = null);
  }

  /// Where each pal is drawn right now, back to front.
  List<_Shot> _placed(_Layout l) {
    final out = <_Shot>[];
    final nc = _newcomer;
    for (var i = 0; i < _pals.length; i++) {
      final p = _pals[i];
      final s = l.scale[p.row] * l.u;
      var x = p.home + p.dx * s;
      var y = l.base[p.row] + ((i * 37) % 7 - 3) * .012 * l.u;
      var facing = p.facing;
      Object pose;
      var t = now + p.phase;
      if (p.hero) {
        final cheer = now - p.cheerAt < 1.4 || (nc != null && !_still && now - _arriveAt < _arriveSecs + 1.6 && now - _arriveAt > 1);
        pose = cheer ? Pose.cheer : Pose.idle;
        facing = 1;
        if (nc != null) facing = nc.home > p.home ? 1 : -1;
      } else if (identical(p, nc) && !_still && now - _arriveAt < _arriveSecs + 1.6) {
        final k = ((now - _arriveAt) / _arriveSecs).clamp(0.0, 1.0);
        final e = Curves.easeInOut.transform(k);
        final from = Offset(l.door.dx, l.floorTop + .1 * l.u);
        x = from.dx + (p.home - from.dx) * e;
        y = from.dy + (y - from.dy) * e;
        facing = p.home >= from.dx ? 1 : -1;
        pose = k < 1 ? DogPose.walk : DogPose.happy;
      } else if (_still) {
        pose = identical(p, nc)
            ? DogPose.happy
            : switch (p.act) {
                _Do.sit => DogPose.sit,
                _Do.sleep => DogPose.sleep,
                _ => DogPose.idle,
              };
        t = p.phase.floorToDouble() * 3.3;
      } else if (now - p.hopAt < 2 / 3) {
        pose = DogPose.hop;
        t = now - p.hopAt;
      } else if (nc != null && now - _arriveAt < _arriveSecs + 1.6 && now - _arriveAt > _arriveSecs * .5) {
        pose = DogPose.happy;
        facing = nc.home > p.home ? 1 : -1;
      } else {
        pose = switch (p.act) {
          _Do.walk => DogPose.walk,
          _Do.sit => DogPose.sit,
          _Do.sleep => DogPose.sleep,
          _Do.idle => DogPose.idle,
        };
      }
      // Hit box.
      final Rect box;
      final double sc = identical(p, nc) && !_still ? s * (.8 + .2 * ((now - _arriveAt) / _arriveSecs).clamp(0.0, 1.0)) : s;
      if (p.hero) {
        box = Rect.fromLTRB(x - .62 * sc, y - 1.25 * sc, x + .62 * sc, y);
      } else {
        final b = dogBounds(breedAt(p.breed));
        final lx = facing > 0 ? b.left : -b.right, rx = facing > 0 ? b.right : -b.left;
        box = Rect.fromLTRB(x + lx * sc, y + b.top * sc, x + rx * sc, y);
      }
      out.add(_Shot(p, Offset(x, y), sc, facing, pose, t, box));
    }
    out.sort((a, b) => a.at.dy.compareTo(b.at.dy));
    return out;
  }

  void _say(String s) => widget.onSound?.call(s);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final pad = mq.padding;
    final side = size.width > size.height && size.width >= 560;
    final dark = Pal.of(context) == Pal.dark;
    final stage = LayoutBuilder(
      builder: (context, box) {
        final s = box.biggest;
        final sp = side
            ? EdgeInsets.only(top: pad.top, left: pad.left, bottom: pad.bottom)
            : EdgeInsets.only(top: pad.top, left: pad.left, right: pad.right);
        if (_layout == null || _laidFor != s || _padFor != sp) {
          _layout = _Layout.of(s, sp, _pals);
          _laidFor = s;
          _padFor = sp;
        }
        final l = _layout!;
        return Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(child: CustomPaint(painter: _RoomPainter(l, widget.world, dark, _doorOpen))),
            ),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => _tap(d.localPosition),
                child: CustomPaint(painter: _PalsPainter(this, l, widget.look, mq.textScaler)),
              ),
            ),
            Positioned(
              top: sp.top + 8,
              left: sp.left + 8,
              right: 8,
              height: 44,
              child: Row(
                children: [
                  IcoBtn(
                    'home',
                    label: 'Home',
                    onTap: () {
                      _say('click');
                      widget.onTitle();
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Pill(child: Text(houseFriendsLabel(widget.dogs))),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_pals.length == 1)
              Positioned(
                left: sp.left + 16,
                right: 16,
                top: l.areaTop + 4,
                height: math.max(40.0, l.floorTop - l.areaTop - 8),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: math.max(200.0, math.min(440.0, s.width - 32))),
                      child: _Hint(dark: dark),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
    final panel = _Panel(
      side: side,
      pad: pad,
      top: [if (widget.newDog != null && widget.newDog! >= 0 && widget.newDog! < breeds.length) _Banner(widget.newDog!), ?widget.card],
      buttons: [
        Btn(
          widget.nextLabel,
          hot: true,
          fontSize: 22,
          minHeight: 56,
          onTap: () {
            _say('click');
            widget.onNext();
          },
        ),
        // The small buttons keep their text a little smaller so all four fit
        // on small phones with big text.
        MediaQuery(
          data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3)),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (widget.onReplay != null) _small('Play again', widget.onReplay!),
              _small('Levels', widget.onLevels),
              _small('Closet', widget.onCloset),
              if (widget.onDogBook != null) _small('Dog book', widget.onDogBook!),
            ],
          ),
        ),
      ],
    );
    return ColoredBox(
      color: Pal.of(context).bg,
      child: side
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: stage),
                SizedBox(width: (size.width * .37).clamp(250.0, 420.0) + pad.right, child: panel),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: stage),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: size.height * (size.height < 700 ? .5 : (widget.card != null || widget.newDog != null ? .58 : .5)),
                  ),
                  child: panel,
                ),
              ],
            ),
    );
  }

  Widget _small(String text, VoidCallback onTap) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 92),
    child: Btn(
      text,
      onTap: () {
        _say('click');
        onTap();
      },
    ),
  );
}

class _Shot {
  final _Pal pal;
  final Offset at;
  final double scale;
  final int facing;
  final Object pose; // DogPose or Pose (hero)
  final double t;
  final Rect box;
  _Shot(this.pal, this.at, this.scale, this.facing, this.pose, this.t, this.box);
}

class _Panel extends StatelessWidget {
  final bool side;
  final EdgeInsets pad;
  final List<Widget> top; // scrolls when it is too tall
  final List<Widget> buttons; // always in view
  const _Panel({required this.side, required this.pad, required this.top, required this.buttons});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final small = MediaQuery.sizeOf(context).width <= 600;
    final inner = EdgeInsets.fromLTRB(
      small ? 12 : 18,
      side ? pad.top + 14 : 12,
      (small ? 12 : 18) + (side ? pad.right : 0),
      pad.bottom + 12,
    );
    List<Widget> spaced(List<Widget> w) => [
      for (var k = 0; k < w.length; k++) ...[if (k > 0) const SizedBox(height: 10), w[k]],
    ];
    return Container(
      decoration: BoxDecoration(
        color: p.panel,
        border: side ? Border(left: BorderSide(color: p.line, width: 4)) : Border(top: BorderSide(color: p.line, width: 4)),
      ),
      padding: inner,
      child: Align(
        alignment: side ? Alignment.center : Alignment.topCenter,
        heightFactor: side ? null : 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (top.isNotEmpty) ...[
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced(top)),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              ...spaced(buttons),
            ],
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  final int dog;
  const _Banner(this.dog);
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final b = breedAt(dog);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
        decoration: BoxDecoration(
          color: party,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: p.line, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(color: const Color(0x33FFFFFF), borderRadius: BorderRadius.circular(12)),
              child: DogArt(size: 64, breed: dog, pose: DogPose.happy, time: .3),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hooray!', style: fredoka(22, const Color(0xFFFFE066))),
                  Text('${b.title} moved in!', style: fredoka(17, const Color(0xFFFFFFFF), weight: 500, height: 1.2)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  final bool dark;
  const _Hint({required this.dark});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: p.surf,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line, width: 3),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Your cozy house!', textAlign: TextAlign.center, style: fredoka(20, p.ink)),
          const SizedBox(height: 4),
          Text(
            'Every stage you clear brings a new dog friend home.',
            textAlign: TextAlign.center,
            style: nunito(15, p.soft, weight: 700, height: 1.3),
          ),
        ],
      ),
    );
  }
}

/// The dogs, the hero, confetti and the name bubble. Repaints every tick.
class _PalsPainter extends CustomPainter {
  final _HouseScreenState st;
  final _Layout l;
  final int look;
  final TextScaler scaler;
  _PalsPainter(this.st, this.l, this.look, this.scaler) : super(repaint: st._clock);

  @override
  void paint(Canvas c, Size s) {
    final shots = st._placed(l);
    for (final sh in shots) {
      c.save();
      c.translate(sh.at.dx, sh.at.dy);
      c.scale(sh.scale);
      if (sh.pal.hero) {
        final p = sh.pose as Pose;
        final blink = !st._still && (st.now % 3.7) > 3.55;
        c.drawOval(Rect.fromCenter(center: Offset.zero, width: 1.1, height: .1), fill(const Color(0x22000000)));
        paintCorgi(c, pose: p, t: sh.t, facing: sh.facing, look: look, blink: blink);
      } else {
        paintDog(c, breedAt(sh.pal.breed), pose: sh.pose as DogPose, t: sh.t, facing: sh.facing);
      }
      c.restore();
    }
    // Confetti for a new friend.
    if (st.widget.newDog != null && !st._still) {
      final k = st.now - st._arriveAt;
      if (k < 4.5) {
        final rnd = math.Random(3);
        final a = k < 3.5 ? 1.0 : (4.5 - k);
        for (var i = 0; i < 70; i++) {
          final x0 = rnd.nextDouble() * s.width;
          final sp = .35 + rnd.nextDouble() * .4;
          final y = -20 + ((k * sp + rnd.nextDouble() * .5) % 1.2) * s.height;
          final x = x0 + math.sin(k * 3 + i) * 14;
          final col = starColors[i % starColors.length];
          c.save();
          c.translate(x, y);
          c.rotate(k * 4 + i);
          c.drawRect(const Rect.fromLTWH(-5, -3, 10, 6), fill(col.withValues(alpha: a)));
          c.restore();
        }
      }
    }
    // Name bubble.
    final bi = st._bubble;
    if (bi != null && bi < st._pals.length && (st._still || st.now - st._bubbleAt < 2.6)) {
      final sh = shots.firstWhere((x) => identical(x.pal, st._pals[bi]));
      final text = sh.pal.hero ? 'You! Home sweet home.' : breedAt(sh.pal.breed).title;
      _bubble(c, s, sh.box, text);
    }
  }

  void _bubble(Canvas c, Size s, Rect over, String text) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: fredoka(15, plum)),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      textScaler: scaler,
    )..layout(maxWidth: math.max(80.0, math.min(260.0, s.width - 40)));
    final w = tp.width + 20, h = tp.height + 12;
    var cx = over.center.dx.clamp(w / 2 + 6, math.max(w / 2 + 6, s.width - w / 2 - 6));
    var top = over.top - h - 10;
    top = math.max(top, l.areaTop - _barH + 4);
    final r = RRect.fromRectAndRadius(Rect.fromLTWH(cx - w / 2, top, w, h), const Radius.circular(14));
    final tipX = over.center.dx.clamp(r.left + 14, r.right - 14);
    final tail = Path()
      ..moveTo(tipX - 8, r.bottom - 1)
      ..lineTo(tipX, r.bottom + 9)
      ..lineTo(tipX + 8, r.bottom - 1)
      ..close();
    c.drawRRect(r.shift(const Offset(0, 3)), fill(plum));
    c.drawPath(tail, fill(plum));
    c.drawRRect(r, fill(const Color(0xFFFFFBF2)));
    c.drawRRect(r, stroke(plum, 2.5));
    c.drawPath(
      Path()
        ..moveTo(tipX - 6, r.bottom - 1.5)
        ..lineTo(tipX, r.bottom + 5.5)
        ..lineTo(tipX + 6, r.bottom - 1.5)
        ..close(),
      fill(const Color(0xFFFFFBF2)),
    );
    tp.paint(c, Offset(cx - tp.width / 2, top + 6));
    tp.dispose();
  }

  @override
  bool shouldRepaint(_PalsPainter o) => true;
}

/// The room: wallpaper, window, door, frames, couch, rug, beds, bowl and toys.
class _RoomPainter extends CustomPainter {
  final _Layout l;
  final int world;
  final bool dark, doorOpen;
  _RoomPainter(this.l, this.world, this.dark, this.doorOpen);

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height, f = l.floorTop.clamp(30.0, h - 20);
    final u = l.u.clamp(18.0, 150.0);
    final wall = dark ? const Color(0xFF4A3472) : const Color(0xFFFFE0C7);
    final stripe = dark ? const Color(0xFF523B7D) : const Color(0xFFFFD3B4);
    final dot = dark ? const Color(0xFF6A51A0) : const Color(0xFFFFB9A0);
    final floor = dark ? const Color(0xFF9A6646) : const Color(0xFFF0BE80);
    final plank = dark ? const Color(0xFF85563A) : const Color(0xFFDDA568);

    // Wallpaper: soft stripes with little hearts.
    c.drawRect(Rect.fromLTWH(0, 0, w, f), fill(wall));
    final sw = (u * .45).clamp(16.0, 40.0);
    for (var x = 0.0; x < w; x += sw * 2) {
      c.drawRect(Rect.fromLTWH(x, 0, sw, f), fill(stripe));
    }
    for (var y = sw * .8, row = 0; y < f - sw * .5; y += sw * 1.6, row++) {
      for (var x = (row.isEven ? sw * .5 : sw * 1.5); x < w; x += sw * 2) {
        paintHeart(c, Offset(x, y), sw * .32, dot);
      }
    }
    // Wainscot and baseboard.
    final wb = math.min(f * .22, u * .7);
    c.drawRect(Rect.fromLTRB(0, f - wb, w, f), fill(dark ? const Color(0xFF3B2A63) : const Color(0xFFBFE8D6)));
    c.drawRect(Rect.fromLTRB(0, f - wb - 5, w, f - wb + 1), fill(dark ? const Color(0xFF2F2052) : const Color(0xFFFFFFFF)));
    for (var x = sw; x < w; x += sw * 1.4) {
      c.drawLine(Offset(x, f - wb + 6), Offset(x, f - 6), stroke(dark ? const Color(0xFF34255A) : const Color(0xFFA8DCC6), 2));
    }

    // Floor: warm wooden planks.
    c.drawRect(Rect.fromLTRB(0, f, w, h), fill(floor));
    final ph = (u * .32).clamp(10.0, 34.0);
    var k = 0;
    for (var y = f + ph; y < h; y += ph, k++) {
      c.drawLine(Offset(0, y), Offset(w, y), stroke(plank, 2));
      for (var x = (k.isEven ? 0.0 : ph * 3) + ph * 2; x < w; x += ph * 6) {
        c.drawLine(Offset(x, y - ph), Offset(x, y), stroke(plank, 2));
      }
    }
    c.drawRect(Rect.fromLTRB(0, f - 2, w, f + 6), fill(dark ? const Color(0xFF2F2052) : const Color(0xFFFFFFFF)));

    // Window with the world outside.
    final ww = math.min(w * .3, math.max(70.0, f * .75)), wh = math.min(f * .55, ww * .85);
    final wx = w * .08 + l.left * .3, wy = math.max(l.areaTop + 4, f - wb - wh - f * .1);
    if (wh > 30 && wy + wh < f - 4) _window(c, Rect.fromLTWH(wx, wy, ww, wh));

    // Picture frames between the window and the door.
    final fs = (u * .55).clamp(22.0, 64.0);
    final fy = math.max(l.areaTop + 8, f - wb - fs * 2.4);
    if (fy + fs < f - wb - 4) {
      final gapL = wx + ww + fs * .6, gapR = l.door.dx - l.doorSize.width / 2 - fs * .6;
      final kinds = [0, 1, 2];
      final room = gapR - gapL;
      final n = room > fs * 3.6 ? 3 : (room > fs * 2.3 ? 2 : (room > fs * 1.1 ? 1 : 0));
      for (var i = 0; i < n; i++) {
        final x = gapL + room * (i + .5) / n - fs / 2;
        _frame(c, Rect.fromLTWH(x, fy + (i.isOdd ? fs * .35 : 0), fs, fs * (i == 1 ? .8 : 1)), kinds[i]);
      }
    }

    // Door.
    _door(c, l.door, l.doorSize);

    // Couch against the wall, a lamp, a plant.
    final cw = math.min(w * .34, u * 3.2), ch = cw * .42;
    final cx = w * .5;
    _couch(c, Rect.fromLTWH(cx - cw / 2, f - ch * .62, cw, ch));
    _lamp(c, Offset(cx + cw / 2 + u * .45, f + 4), u);
    _plant(c, Offset(math.max(u * .5, wx - u * .1), f + 6), u * .9);

    // Rug in the middle of the floor.
    final fd = h - f;
    final rug = Rect.fromCenter(center: Offset(w * .5, f + fd * .58), width: w * .78, height: fd * .62);
    c.drawOval(rug.shift(const Offset(0, 4)), fill(const Color(0x22000000)));
    c.drawOval(rug, fill(dark ? const Color(0xFFD9577E) : const Color(0xFFFF8FB1)));
    c.drawOval(rug.deflate(fd * .06), stroke(dark ? const Color(0xFFFFC93C) : const Color(0xFFFFE066), math.max(3, fd * .025)));
    c.drawOval(rug.deflate(fd * .14), fill(dark ? const Color(0xFF7E5FD0) : const Color(0xFF9F8CFF)));
    c.drawOval(rug.deflate(fd * .2), stroke(dark ? const Color(0xFFFFF4E2) : const Color(0xFFFFFFFF), math.max(2, fd * .015)));

    // Dog beds, a food bowl and toys.
    final bu = u * .9;
    _bed(c, Offset(w * .13, f + fd * .3), bu, const Color(0xFF22B8CF));
    _bed(c, Offset(w * .87, f + fd * .82), bu, const Color(0xFFFF6B2C));
    _bowl(c, Offset(math.min(w - u * .5, l.door.dx + l.doorSize.width * .9), f + fd * .2), u * .5);
    _ball(c, Offset(w * .32, h - fd * .12), u * .14);
    paintTreat(c, Offset(w * .7, f + fd * .25), u * .35, tilt: .5);
    _duck(c, Offset(w * .06, h - fd * .1), u * .3);

    if (dark) {
      // Warm lamp glow.
      final g = Offset(cx + cw / 2 + u * .45, f - u * 1.3);
      c.drawCircle(
        g,
        u * 2.6,
        Paint()
          ..shader = RadialGradient(colors: const [Color(0x55FFD98A), Color(0x00FFD98A)])
              .createShader(Rect.fromCircle(center: g, radius: u * 2.6)),
      );
    }
  }

  void _window(Canvas c, Rect r) {
    final th = themeOf(world);
    final frame = dark ? const Color(0xFFFFF4E2) : const Color(0xFFFFFFFF);
    c.drawRRect(RRect.fromRectAndRadius(r.inflate(7), const Radius.circular(10)), fill(frame));
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)));
    c.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [th.skyTop, th.skyBot]).createShader(r),
    );
    final x0 = r.left, y0 = r.top, rw = r.width, rh = r.height;
    if (th.night) {
      for (var i = 0; i < 9; i++) {
        c.drawCircle(Offset(x0 + rw * ((i * .37) % 1), y0 + rh * ((i * .23) % .5)), 1.6, fill(const Color(0xCCFFFFFF)));
      }
      c.drawCircle(Offset(x0 + rw * .75, y0 + rh * .25), rh * .12, fill(th.sun));
    } else {
      c.drawCircle(Offset(x0 + rw * .78, y0 + rh * .24), rh * .13, fill(th.sun));
    }
    // Far and near hills.
    c.drawOval(Rect.fromLTWH(x0 - rw * .2, y0 + rh * .62, rw * .9, rh * .7), fill(th.far));
    c.drawOval(Rect.fromLTWH(x0 + rw * .4, y0 + rh * .58, rw * .9, rh * .8), fill(th.far));
    switch (world) {
      case 1:
        // Bamboo stalks.
        for (var i = 0; i < 5; i++) {
          final x = x0 + rw * (.08 + i * .22);
          c.drawRect(Rect.fromLTWH(x, y0, rw * .05, rh), fill(i.isEven ? th.grass : th.near));
          for (var j = 1; j < 4; j++) {
            c.drawRect(Rect.fromLTWH(x - 1, y0 + rh * j * .26, rw * .05 + 2, 3), fill(th.ledgeDark));
          }
          c.drawOval(Rect.fromLTWH(x + rw * .04, y0 + rh * (.15 + i * .1), rw * .14, rh * .06), fill(th.ledge));
        }
      case 2:
        // Evening rooftops with lanterns.
        for (var i = 0; i < 4; i++) {
          final x = x0 + rw * (i * .28 - .05);
          final top = y0 + rh * (.55 + (i % 2) * .1);
          final roof = Path()
            ..moveTo(x - rw * .04, top)
            ..lineTo(x + rw * .13, top - rh * .14)
            ..lineTo(x + rw * .3, top)
            ..close();
          c.drawPath(roof, fill(th.ledgeDark));
          c.drawRect(Rect.fromLTRB(x, top, x + rw * .26, y0 + rh), fill(th.near));
          c.drawRect(Rect.fromLTWH(x + rw * .08, top + rh * .1, rw * .07, rh * .08), fill(const Color(0xFFFFE08A)));
        }
        for (var i = 0; i < 3; i++) {
          final o = Offset(x0 + rw * (.2 + i * .3), y0 + rh * .32 + (i % 2) * rh * .06);
          c.drawOval(Rect.fromCenter(center: o, width: rw * .07, height: rh * .11), fill(const Color(0xFFFF5F7E)));
        }
      case 3:
        // The sea with a little sailboat.
        c.drawRect(Rect.fromLTRB(x0, y0 + rh * .58, x0 + rw, y0 + rh), fill(th.far));
        c.drawRect(Rect.fromLTRB(x0, y0 + rh * .72, x0 + rw, y0 + rh), fill(th.near));
        final b = Offset(x0 + rw * .3, y0 + rh * .6);
        c.drawPath(
          Path()
            ..moveTo(b.dx - rw * .08, b.dy)
            ..lineTo(b.dx + rw * .08, b.dy)
            ..lineTo(b.dx + rw * .05, b.dy + rh * .05)
            ..lineTo(b.dx - rw * .05, b.dy + rh * .05)
            ..close(),
          fill(const Color(0xFFFF6B6B)),
        );
        c.drawPath(
          Path()
            ..moveTo(b.dx, b.dy - rh * .02)
            ..lineTo(b.dx, b.dy - rh * .2)
            ..lineTo(b.dx - rw * .08, b.dy - rh * .02)
            ..close(),
          fill(const Color(0xFFFFFFFF)),
        );
      case 4:
        // Pumpkins in the field.
        for (var i = 0; i < 3; i++) {
          final o = Offset(x0 + rw * (.2 + i * .3), y0 + rh * (.8 - (i % 2) * .03));
          final pr = rh * (.07 + (i % 2) * .02);
          c.drawOval(Rect.fromCenter(center: o, width: pr * 2.6, height: pr * 2), fill(const Color(0xFFF28A1E)));
          c.drawOval(Rect.fromCenter(center: o, width: pr * 1.1, height: pr * 2), fill(const Color(0xFFFF9F2E)));
          c.drawRect(Rect.fromLTWH(o.dx - 1.5, o.dy - pr * 1.4, 3, pr * .5), fill(const Color(0xFF4E8A2E)));
        }
      case 5:
        // A snowman and falling snow.
        final pine = Offset(x0 + rw * .68, y0 + rh * .86);
        for (var i = 0; i < 2; i++) {
          final by = pine.dy - rh * (.05 + i * .13);
          c.drawPath(
            Path()
              ..moveTo(pine.dx - rw * (.1 - i * .025), by)
              ..lineTo(pine.dx, by - rh * .2)
              ..lineTo(pine.dx + rw * (.1 - i * .025), by)
              ..close(),
            fill(const Color(0xFF2F9E7A)),
          );
        }
        final o = Offset(x0 + rw * .3, y0 + rh * .78);
        c.drawCircle(o, rh * .1 + 2, fill(const Color(0xFF9FC4E8)));
        c.drawCircle(o - Offset(0, rh * .15), rh * .07 + 2, fill(const Color(0xFF9FC4E8)));
        c.drawCircle(o, rh * .1, fill(const Color(0xFFFFFFFF)));
        c.drawCircle(o - Offset(0, rh * .15), rh * .07, fill(const Color(0xFFFFFFFF)));
        c.drawRect(Rect.fromCenter(center: o - Offset(0, rh * .09), width: rh * .14, height: rh * .03), fill(const Color(0xFF3FA7FF)));
        c.drawCircle(o - Offset(-rh * .025, rh * .16), 1.4, fill(ink));
        for (var i = 0; i < 12; i++) {
          c.drawCircle(Offset(x0 + rw * ((i * .41) % 1), y0 + rh * ((i * .29) % .8)), 2, fill(const Color(0xEEFFFFFF)));
        }
      case 6:
        // A mesa and a cactus.
        c.drawPath(
          Path()
            ..moveTo(x0 + rw * .45, y0 + rh * .85)
            ..lineTo(x0 + rw * .55, y0 + rh * .45)
            ..lineTo(x0 + rw * .95, y0 + rh * .45)
            ..lineTo(x0 + rw * 1.05, y0 + rh * .85)
            ..close(),
          fill(th.far),
        );
        final cx = x0 + rw * .25;
        final green = fill(const Color(0xFF4DB36A));
        c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTRB(cx - rw * .035, y0 + rh * .45, cx + rw * .035, y0 + rh * .86), Radius.circular(rw * .035)),
          green,
        );
        c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTRB(cx - rw * .12, y0 + rh * .52, cx - rw * .06, y0 + rh * .68), Radius.circular(rw * .03)),
          green,
        );
        c.drawRect(Rect.fromLTRB(cx - rw * .1, y0 + rh * .63, cx, y0 + rh * .68), green);
        c.drawCircle(Offset(cx, y0 + rh * .45), rw * .025, fill(const Color(0xFFFF7EB6)));
      case 7:
        // A big spotty mushroom and fireflies.
        final o = Offset(x0 + rw * .3, y0 + rh * .5);
        c.drawRect(Rect.fromLTRB(o.dx - rw * .04, o.dy, o.dx + rw * .04, y0 + rh * .86), fill(const Color(0xFFF6EAD7)));
        c.drawArc(Rect.fromCenter(center: o, width: rw * .4, height: rh * .32), math.pi, math.pi, true, fill(const Color(0xFFE94F4F)));
        c.drawCircle(o - Offset(rw * .07, rh * .07), rw * .03, fill(const Color(0xFFFFFFFF)));
        c.drawCircle(o - Offset(-rw * .06, rh * .09), rw * .025, fill(const Color(0xFFFFFFFF)));
        for (var i = 0; i < 6; i++) {
          final f = Offset(x0 + rw * (.15 + (i * .37) % .8), y0 + rh * (.3 + (i * .23) % .45));
          c.drawCircle(f, 5, fill(const Color(0x44FFF08C)));
          c.drawCircle(f, 1.8, fill(const Color(0xFFFFF8BE)));
        }
      case 8:
        // Cotton candy clouds and a lollipop.
        for (var i = 0; i < 4; i++) {
          c.drawCircle(Offset(x0 + rw * (.1 + i * .28), y0 + rh * .72), rh * .16, fill(th.far));
        }
        final o = Offset(x0 + rw * .28, y0 + rh * .48);
        c.drawLine(o, Offset(o.dx, y0 + rh * .86), stroke(const Color(0xFFFFFFFF), 3));
        c.drawCircle(o, rh * .1, fill(const Color(0xFFFF5FA2)));
        c.drawArc(Rect.fromCircle(center: o, radius: rh * .06), 0, 4.5, false, stroke(const Color(0xFFFFFFFF), 2.5));
      case 9:
        // A ringed planet among the stars.
        final o = Offset(x0 + rw * .3, y0 + rh * .45);
        final ring = Rect.fromCenter(center: o, width: rw * .38, height: rh * .1);
        final rp = stroke(const Color(0xFFFFD27A), 3);
        c.drawArc(ring, math.pi, math.pi, false, rp);
        c.drawCircle(o, rh * .1, fill(const Color(0xFFFF8FC0)));
        c.drawArc(ring, 0, math.pi, false, rp);
      default:
        // A round park tree.
        c.drawRect(Rect.fromLTWH(x0 + rw * .25, y0 + rh * .45, rw * .05, rh * .4), fill(th.ledgeDark));
        c.drawCircle(Offset(x0 + rw * .275, y0 + rh * .42), rh * .2, fill(th.grass));
    }
    c.drawRect(Rect.fromLTWH(x0, y0 + rh * .84, rw, rh * .2), fill(th.near));
    c.restore();
    // Panes and curtains.
    c.drawLine(Offset(r.center.dx, r.top), Offset(r.center.dx, r.bottom), stroke(frame, 6));
    c.drawLine(Offset(r.left, r.center.dy), Offset(r.right, r.center.dy), stroke(frame, 6));
    final cur = fill(dark ? const Color(0xFFE0457B) : const Color(0xFFFF7EB6));
    for (final side in [-1.0, 1.0]) {
      final x = side < 0 ? r.left - 10 : r.right + 10;
      final p = Path()
        ..moveTo(x - side * 4, r.top - 12)
        ..lineTo(x + side * r.width * .2, r.top - 12)
        ..quadraticBezierTo(x + side * r.width * .02, r.center.dy, x + side * r.width * .14, r.bottom + 10)
        ..lineTo(x - side * 4, r.bottom + 10)
        ..close();
      c.drawPath(p, cur);
    }
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(r.left - 18, r.top - 18, r.right + 18, r.top - 10), const Radius.circular(4)),
      fill(const Color(0xFFB8733A)),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(r.left - 12, r.bottom + 6, r.right + 12, r.bottom + 14), const Radius.circular(4)),
      fill(frame),
    );
  }

  void _frame(Canvas c, Rect r, int kind) {
    c.drawRRect(RRect.fromRectAndRadius(r.inflate(4), const Radius.circular(5)), fill(const Color(0xFFB8733A)));
    c.drawRect(r, fill(dark ? const Color(0xFFFFF0D6) : const Color(0xFFFFFBF2)));
    final m = r.shortestSide;
    switch (kind) {
      case 0:
        paintTreat(c, r.center, m * .7, tilt: -.4);
      case 1:
        paintHeart(c, r.center, m * .65, const Color(0xFFFF4F7B));
      default:
        // A paw print.
        final o = r.center + Offset(0, m * .1);
        c.drawOval(Rect.fromCenter(center: o, width: m * .34, height: m * .28), fill(plum));
        for (var i = 0; i < 4; i++) {
          final a = -math.pi * (.15 + i * .233);
          c.drawCircle(o + Offset(math.cos(a), math.sin(a)) * m * .27, m * .08, fill(plum));
        }
    }
  }

  void _door(Canvas c, Offset bottom, Size d) {
    final r = Rect.fromLTWH(bottom.dx - d.width / 2, bottom.dy - d.height, d.width, d.height);
    final arch = RRect.fromRectAndCorners(r, topLeft: Radius.circular(d.width / 2), topRight: Radius.circular(d.width / 2));
    c.drawRRect(arch.inflate(5), fill(dark ? const Color(0xFF2F2052) : const Color(0xFFFFFFFF)));
    if (doorOpen) {
      final th = themeOf(world);
      c.drawRRect(
        arch,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [th.skyTop, th.skyBot, th.near],
            stops: const [0, .7, .7],
          ).createShader(r),
      );
      final leaf = Path()
        ..moveTo(r.left, r.top + d.width * .3)
        ..lineTo(r.left - d.width * .3, r.top + d.width * .45)
        ..lineTo(r.left - d.width * .3, r.bottom + 4)
        ..lineTo(r.left, r.bottom)
        ..close();
      c.drawPath(leaf, fill(const Color(0xFFE0457B)));
    } else {
      c.drawRRect(arch, fill(const Color(0xFFE0457B)));
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(r.left + d.width * .18, r.top + d.height * .45, r.right - d.width * .18, r.bottom - d.height * .1),
          const Radius.circular(4),
        ),
        fill(const Color(0xFFC93468)),
      );
      c.drawCircle(Offset(r.center.dx, r.top + d.width * .45), d.width * .2, fill(const Color(0xFFFFE9A8)));
      c.drawCircle(Offset(r.right - d.width * .16, r.top + d.height * .58), d.width * .07, fill(const Color(0xFFFFC928)));
    }
    // Welcome mat.
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: bottom + Offset(0, 8), width: d.width * 1.15, height: 12), const Radius.circular(4)),
      fill(const Color(0xFF3DDC84)),
    );
  }

  void _couch(Canvas c, Rect r) {
    final body = dark ? const Color(0xFF6A5BD9) : const Color(0xFF7B6CFF);
    final cush = dark ? const Color(0xFF8577F0) : const Color(0xFF9F94FF);
    final w = r.width, h = r.height;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left + w * .06, r.top, w * .88, h * .6), Radius.circular(h * .2)), fill(body));
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(r.left + w * .1, r.top + h * .45, w * .8, h * .3), Radius.circular(h * .12)),
      fill(cush),
    );
    for (final x in [r.left, r.right - w * .14]) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, r.top + h * .3, w * .14, h * .62), Radius.circular(h * .14)), fill(body));
    }
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(r.left + w * .06, r.top + h * .7, w * .88, h * .22), Radius.circular(h * .08)),
      fill(body),
    );
    for (final x in [.1, .86]) {
      c.drawRect(Rect.fromLTWH(r.left + w * x, r.bottom - h * .08, w * .04, h * .12), fill(const Color(0xFF5A3A2A)));
    }
    // A throw pillow.
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(r.left + w * .2, r.top + h * .2, w * .18, h * .3), Radius.circular(h * .08)),
      fill(const Color(0xFFFFD23F)),
    );
    paintStarShape(c, Offset(r.left + w * .29, r.top + h * .35), h * .1, .3, const Color(0xFFFF5FA2), outline: false);
  }

  void _lamp(Canvas c, Offset base, double u) {
    c.drawLine(base, base + Offset(0, -u * 1.15), stroke(const Color(0xFF5A3A2A), math.max(2, u * .06)));
    c.drawOval(Rect.fromCenter(center: base, width: u * .45, height: u * .1), fill(const Color(0xFF5A3A2A)));
    final shade = Path()
      ..moveTo(-u * .2, -u * 1.1)
      ..lineTo(-u * .3, -u * .85)
      ..lineTo(u * .3, -u * .85)
      ..lineTo(u * .2, -u * 1.1)
      ..close();
    c.drawPath(shade.shift(base), fill(const Color(0xFFFFD23F)));
  }

  void _plant(Canvas c, Offset base, double u) {
    final leaf = fill(const Color(0xFF3DBE6A));
    for (var i = 0; i < 5; i++) {
      c.save();
      c.translate(base.dx, base.dy - u * .35);
      c.rotate(-1.0 + i * .5);
      c.drawOval(Rect.fromCenter(center: Offset(0, -u * .28), width: u * .18, height: u * .5), leaf);
      c.restore();
    }
    final pot = Path()
      ..moveTo(base.dx - u * .22, base.dy - u * .4)
      ..lineTo(base.dx + u * .22, base.dy - u * .4)
      ..lineTo(base.dx + u * .16, base.dy)
      ..lineTo(base.dx - u * .16, base.dy)
      ..close();
    c.drawPath(pot, fill(const Color(0xFFE5A15C)));
  }

  void _bed(Canvas c, Offset o, double u, Color col) {
    c.drawOval(Rect.fromCenter(center: o + Offset(0, u * .04), width: u * 1.5, height: u * .45), fill(const Color(0x22000000)));
    c.drawOval(Rect.fromCenter(center: o, width: u * 1.45, height: u * .5), fill(col));
    c.drawOval(Rect.fromCenter(center: o + Offset(0, u * .03), width: u * 1.05, height: u * .3), fill(const Color(0xFFFFF6E8)));
  }

  void _bowl(Canvas c, Offset o, double u) {
    c.drawOval(Rect.fromCenter(center: o - Offset(0, u * .25), width: u * .9, height: u * .22), fill(const Color(0xFF8A5A2B)));
    for (var i = 0; i < 4; i++) {
      c.drawCircle(o + Offset(-u * .24 + i * u * .16, -u * .3 - (i % 2) * u * .04), u * .07, fill(const Color(0xFFB57A35)));
    }
    final b = Path()
      ..moveTo(o.dx - u * .5, o.dy - u * .25)
      ..lineTo(o.dx + u * .5, o.dy - u * .25)
      ..lineTo(o.dx + u * .38, o.dy)
      ..lineTo(o.dx - u * .38, o.dy)
      ..close();
    c.drawPath(b, fill(const Color(0xFFE8343F)));
    paintHeart(c, o - Offset(0, u * .12), u * .16, const Color(0xFFFFFFFF));
  }

  void _ball(Canvas c, Offset o, double r) {
    c.drawCircle(o - Offset(0, r), r, fill(const Color(0xFFFFD23F)));
    c.drawArc(Rect.fromCircle(center: o - Offset(0, r), radius: r * .7), -.6, 2.2, false, stroke(const Color(0xFFFF5FA2), r * .3));
  }

  void _duck(Canvas c, Offset o, double u) {
    c.drawOval(Rect.fromCenter(center: o - Offset(0, u * .2), width: u * .7, height: u * .4), fill(const Color(0xFFFFD23F)));
    c.drawCircle(o - Offset(-u * .2, u * .45), u * .17, fill(const Color(0xFFFFD23F)));
    c.drawOval(Rect.fromCenter(center: o - Offset(-u * .4, u * .42), width: u * .18, height: u * .09), fill(const Color(0xFFFF9F1C)));
    c.drawCircle(o - Offset(-u * .24, u * .5), u * .03, fill(plum));
  }

  @override
  bool shouldRepaint(_RoomPainter o) => o.l != l || o.world != world || o.dark != dark || o.doorOpen != doorOpen;
}
