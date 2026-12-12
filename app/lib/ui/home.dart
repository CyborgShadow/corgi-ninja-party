// The play screen: the level, the HUD, touch buttons, keyboard and menus.
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../art.dart';
import '../game.dart';
import '../sim.dart';
import 'sheets.dart';
import 'stage.dart';
import 'theme.dart';
import 'widgets.dart';

class Home extends StatefulWidget {
  final Game game;
  const Home(this.game, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with SingleTickerProviderStateMixin {
  Game get g => widget.game;
  late final Ticker _ticker;
  final frame = ValueNotifier<int>(0);
  final cam = Cam();
  Duration _last = Duration.zero;
  double clock = 0;
  Size _size = Size.zero;
  late final AppLifecycleListener _life;
  final _focus = FocusNode();
  final pad = PadState();
  Sim? _camSim;

  /// Touch buttons show on phones and tablets only, never on a PC (Windows, Linux),
  /// even a touchscreen one: there the keyboard is the way to play.
  late bool touch = defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

  /// A touch can bring the buttons back on phones and tablets, and on "Mac" because
  /// iPad Safari reports itself as a Mac (real Macs have no touchscreen).
  bool get _touchAllowed =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    _life = AppLifecycleListener(
      onHide: () {
        g.sound.suspend(true);
        if (g.sheet == Sheet.none) g.open(Sheet.menu);
      },
      onShow: () => g.sound.suspend(false),
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    _life.dispose();
    frame.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onTick(Duration now) {
    final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, .1);
    _last = now;
    clock += dt;
    _applyInput();
    g.frame(dt);
    if (!identical(_camSim, g.sim)) {
      cam.ready = false;
      _camSim = g.sim;
    }
    moveCamera(cam, g.sim, _size, _padBottom(), dt);
    frame.value++;
  }

  double _padBottom() {
    if (!touch) return 0;
    final landscape = _size.width > _size.height;
    return landscape ? 40 : 150;
  }

  void _applyInput() {
    final k = HardwareKeyboard.instance.logicalKeysPressed;
    bool any(List<LogicalKeyboardKey> keys) => keys.any(k.contains);
    final i = g.sim.input;
    if (!g.playing) {
      i.clear();
      return;
    }
    i.left = pad.left || any([LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.keyA]);
    i.right = pad.right || any([LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.keyD]);
    i.jump = pad.jump || any([LogicalKeyboardKey.space, LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.keyW, LogicalKeyboardKey.keyZ]);
    i.duck = pad.duck || any([LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.keyS]);
  }

  KeyEventResult _key(FocusNode n, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.keyP) {
      if (g.sheet == Sheet.none) {
        g.open(Sheet.menu);
      } else if (g.paused) {
        g.close();
      }
      return KeyEventResult.handled;
    }
    if (g.sheet == Sheet.start && (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.enter)) {
      g.startLevel(g.nextLevel);
      return KeyEventResult.handled;
    }
    if (g.sheet == Sheet.none) {
      g.sound.start();
      if (touch && k != LogicalKeyboardKey.escape) setState(() => touch = false);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _key,
      child: Listener(
        onPointerDown: (e) {
          if (e.kind == PointerDeviceKind.touch && !touch && _touchAllowed) setState(() => touch = true);
          if (!_focus.hasFocus) _focus.requestFocus();
        },
        child: LayoutBuilder(
          builder: (context, box) {
            _size = box.biggest;
            return Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: StagePainter(g, cam, () => clock, frame), size: Size.infinite),
                  ),
                ),
                Positioned.fill(
                  child: ListenableBuilder(listenable: g, builder: (context, _) => _overlay(context)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _overlay(BuildContext context) {
    return Stack(
      children: [
        if (g.sheet == Sheet.none || g.sheet == Sheet.win)
          SafeArea(
            child: Align(alignment: Alignment.topCenter, child: _hud(context)),
          ),
        if (g.sheet == Sheet.none && touch) Positioned.fill(child: SafeArea(child: TouchPad(pad))),
        if (g.sheet == Sheet.none && !touch) _keysHint(context),
        if (g.sheet == Sheet.none) _bannerLayer(context),
        if (g.sheet != Sheet.none) _sheetLayer(context),
      ],
    );
  }

  Widget _keysHint(BuildContext context) {
    if (g.sim.t > 9 || g.daily || g.levelNo > 1) return const SizedBox();
    final p = Pal.of(context);
    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: p.ink, borderRadius: BorderRadius.circular(99)),
            child: Text('Arrow keys run  ·  Space jumps  ·  Down ducks', style: nunito(15, p.panel, weight: 800)),
          ),
        ),
      ),
    );
  }

  Widget _hud(BuildContext context) {
    final p = Pal.of(context);
    final sim = g.sim;
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    final narrow = MediaQuery.sizeOf(context).width < 400;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IcoBtn('pause', label: 'Pause', onTap: () => g.open(Sheet.menu)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
              decoration: BoxDecoration(
                color: p.surf,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: p.line, offset: const Offset(0, 3))],
              ),
              child: Semantics(
                label: '${sim.hearts} of ${sim.rules.hearts} hearts',
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < sim.rules.hearts; i++)
                      LineIcon(
                        'heart',
                        color: i < sim.hearts ? const Color(0xFFFF4F7B) : p.ink.withValues(alpha: .18),
                        size: narrow ? 19 : 26,
                      ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            Bouncy(
              pulse: g.pulse,
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
                decoration: BoxDecoration(
                  color: p.surf,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: p.line, offset: const Offset(0, 3))],
                ),
                child: Semantics(
                  label: '${sim.hats} of 3 party hats, ${sim.treats} treats',
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 3; i++) LineIcon(i < sim.hats ? 'hat' : 'hatoff', color: p.ink, size: narrow ? 19 : 26),
                      const SizedBox(width: 6),
                      LineIcon('treat', color: p.ink, size: narrow ? 19 : 26),
                      const SizedBox(width: 2),
                      Text('${sim.treats}', style: fredoka(20, p.ink, height: 1.1)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bannerLayer(BuildContext context) {
    final p = Pal.of(context);
    return IgnorePointer(
      child: ValueListenableBuilder<int>(
        valueListenable: frame,
        builder: (context, _, _) {
          final b = g.banner;
          final age = g.sim.t - g.bannerAt;
          if (b == null || age > 2.2 || age < 0) return const SizedBox();
          final a = age < .2
              ? age / .2
              : age > 1.7
              ? (2.2 - age) / .5
              : 1.0;
          final pop = age < .2 ? .85 + age / .2 * .15 : 1.0;
          return Align(
            alignment: const Alignment(0, -.55),
            child: Opacity(
              opacity: a.clamp(0, 1),
              child: Transform.scale(
                scale: pop,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: p.surf,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.line, width: 3),
                  ),
                  child: Text(
                    b,
                    textAlign: TextAlign.center,
                    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                    style: fredoka(20, p.ink),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _sheetLayer(BuildContext context) {
    final s = g.sheet;
    final dismissable = g.paused;
    final Widget card = switch (s) {
      Sheet.start => startSheet(context, g),
      Sheet.levels => levelsSheet(context, g),
      Sheet.menu => menuSheet(context, g),
      Sheet.how => howSheet(context, g),
      Sheet.closet => closetSheet(context, g),
      Sheet.stats => statsSheet(context, g),
      Sheet.win => winSheet(context, g),
      Sheet.none => const SizedBox(),
    };
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: dismissable ? g.close : null,
            child: ColoredBox(color: s == Sheet.start ? const Color(0x33000000) : const Color(0x662A1846)),
          ),
        ),
        SafeArea(
          child: Center(
            child: Padding(padding: const EdgeInsets.all(14), child: card),
          ),
        ),
      ],
    );
  }
}

/// Which touch buttons are held right now.
class PadState {
  bool left = false, right = false, jump = false, duck = false;
}

/// On-screen buttons: run left/right on the left, duck and jump on the right.
/// Every finger is tracked on its own, so you can run and jump at once, and
/// sliding a thumb from one arrow to the other switches direction.
class TouchPad extends StatefulWidget {
  final PadState pad;
  const TouchPad(this.pad, {super.key});
  @override
  State<TouchPad> createState() => _TouchPadState();
}

class _TouchPadState extends State<TouchPad> {
  final _fingers = <int, String>{};
  Map<String, Rect> _rects = {};

  void _update() {
    final held = _fingers.values.toSet();
    final p = widget.pad;
    p.left = held.contains('left');
    p.right = held.contains('right');
    p.jump = held.contains('jump');
    p.duck = held.contains('duck');
    setState(() {});
  }

  String? _hit(Offset o, Size size) {
    String? best;
    var bestD = double.infinity;
    for (final e in _rects.entries) {
      // Generous targets: anything near a button counts, on its own half of the screen.
      final r = e.value.inflate(18);
      final side = e.key == 'left' || e.key == 'right' ? o.dx < size.width / 2 : o.dx >= size.width / 2;
      if (!side || !r.contains(o)) continue;
      final d = (r.center - o).distanceSquared;
      if (d < bestD) {
        bestD = d;
        best = e.key;
      }
    }
    return best;
  }

  @override
  void dispose() {
    final p = widget.pad;
    p.left = p.right = p.jump = p.duck = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final landscape = size.width > size.height;
        final b = (landscape ? size.height * .2 : size.width * .19).clamp(60.0, 92.0);
        final gap = b * .18;
        final bottom = size.height - 12;
        _rects = {
          'left': Rect.fromLTWH(12, bottom - b, b, b),
          'right': Rect.fromLTWH(12 + b + gap, bottom - b, b, b),
          'duck': Rect.fromLTWH(size.width - 12 - b * 2.1 - gap, bottom - b * .82, b * .82 + gap * 0, b * .82),
          'jump': Rect.fromLTWH(size.width - 12 - b * 1.25, bottom - b * 1.25, b * 1.25, b * 1.25),
        };
        final held = _fingers.values.toSet();
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) {
            final h = _hit(e.localPosition, size);
            if (h != null) {
              _fingers[e.pointer] = h;
              _update();
            }
          },
          onPointerMove: (e) {
            if (!_fingers.containsKey(e.pointer)) return;
            final h = _hit(e.localPosition, size);
            final was = _fingers[e.pointer];
            // Thumbs can slide between the two arrows.
            if (h != null && h != was && (was == 'left' || was == 'right') && (h == 'left' || h == 'right')) {
              _fingers[e.pointer] = h;
              _update();
            }
          },
          onPointerUp: (e) {
            if (_fingers.remove(e.pointer) != null) _update();
          },
          onPointerCancel: (e) {
            if (_fingers.remove(e.pointer) != null) _update();
          },
          child: Stack(
            children: [
              for (final e in _rects.entries)
                Positioned.fromRect(
                  rect: e.value,
                  child: Semantics(
                    button: true,
                    label: {'left': 'Run left', 'right': 'Run right', 'jump': 'Jump', 'duck': 'Duck'}[e.key],
                    child: _PadButton(e.key, held.contains(e.key)),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PadButton extends StatelessWidget {
  final String name;
  final bool down;
  const _PadButton(this.name, this.down);
  @override
  Widget build(BuildContext context) {
    final big = name == 'jump';
    final color = big
        ? accent
        : name == 'duck'
        ? party
        : const Color(0xFFFFFBF2);
    final iconColor = big || name == 'duck' ? const Color(0xFFFFFFFF) : plum;
    return LayoutBuilder(
      builder: (context, box) {
        final s = box.maxWidth;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 60),
          transform: Matrix4.translationValues(0, down ? 3 : 0, 0),
          decoration: BoxDecoration(
            color: color.withValues(alpha: down ? 1 : .82),
            shape: BoxShape.circle,
            border: Border.all(color: plum.withValues(alpha: .75), width: 3),
            boxShadow: [if (!down) BoxShadow(color: plum.withValues(alpha: .55), offset: const Offset(0, 4))],
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LineIcon(
                  name == 'jump'
                      ? 'up'
                      : name == 'duck'
                      ? 'down'
                      : name,
                  color: iconColor,
                  size: s * .36,
                ),
                if (big || name == 'duck')
                  Text(
                    big ? 'JUMP' : 'DUCK',
                    textScaler: TextScaler.noScaling,
                    style: fredoka(s * (big ? .15 : .17), iconColor, height: 1.1),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
