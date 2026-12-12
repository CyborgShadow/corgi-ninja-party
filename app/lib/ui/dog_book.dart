// The dog book: a sticker album of all 100 dog friends, ten to a world. Dogs
// who moved in show up in color with their name and breed; the rest wait as
// shadows that say which stage brings them home. Fills its parent (give it a
// bounded size, like a full screen).
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../dogs.dart';
import '../level.dart' show worlds;
import 'back_pill.dart';
import 'theme.dart';
import 'widgets.dart';

/// "12 of 100 dogs".
String dogBookLabel(int dogs) => '${dogs.clamp(0, breeds.length)} of ${breeds.length} dogs';

class DogBook extends StatefulWidget {
  final int dogs; // how many have moved in: breeds 0..dogs-1
  final int? highlight; // a dog to scroll to and make shine (the newest one)
  final VoidCallback onClose;
  final void Function(String sound)? onSound;
  const DogBook({super.key, required this.dogs, this.highlight, required this.onClose, this.onSound});
  @override
  State<DogBook> createState() => _DogBookState();
}

class _DogBookState extends State<DogBook> {
  final _scroll = ScrollController();
  final _shine = GlobalKey();
  int? _picked; // the card tapped last, which does a happy wiggle

  static const perWorld = 10;

  @override
  void initState() {
    super.initState();
    final h = widget.highlight;
    if (h != null && h >= perWorld) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _shine.currentContext;
        if (mounted && c != null) Scrollable.ensureVisible(c, alignment: .3);
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  bool _has(int i) => i < widget.dogs || i == widget.highlight;

  void _tap(int i) {
    widget.onSound?.call(_has(i) ? 'woof' : 'click');
    setState(() => _picked = i);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final mq = MediaQuery.of(context);
    final pad = mq.padding;
    final scale = mq.textScaler.scale(10) / 10;
    final count = widget.dogs.clamp(0, breeds.length);
    return ColoredBox(
      color: p.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top bar.
          Padding(
            padding: EdgeInsets.fromLTRB(pad.left + 10, pad.top + 8, pad.right + 10, 6),
            child: Row(
              children: [
                BackPill(
                  'Back',
                  semantics: 'Close the dog book',
                  onTap: () {
                    widget.onSound?.call('click');
                    widget.onClose();
                  },
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('Dog book', style: fredoka(28, p.ink)),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Pill(child: Text(dogBookLabel(count))),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final side = box.maxWidth < 600 ? 10.0 : 18.0;
                final avail = math.min(box.maxWidth, 1500.0) - side * 2 - pad.left - pad.right;
                final minCard = 112 * scale.clamp(1.0, 1.5);
                const gap = 10.0;
                final cols = [10, 5, 4, 3].firstWhere((c) => (avail - gap * (c - 1)) / c >= minCard, orElse: () => 2);
                return SingleChildScrollView(
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(side + pad.left, 4, side + pad.right, pad.bottom + 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1500),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var w = 0; w * perWorld < breeds.length; w++)
                            _world(context, w, cols, gap, (avail - gap * (cols - 1)) / cols),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _world(BuildContext context, int w, int cols, double gap, double cardW) {
    final p = Pal.of(context);
    final first = w * perWorld, last = math.min(breeds.length, first + perWorld);
    final have = [for (var i = first; i < last; i++) _has(i)].where((x) => x).length;
    final name = w < worlds.length ? worlds[w].name : 'World ${w + 1}';
    final rows = <Widget>[];
    for (var r = first; r < last; r += cols) {
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: gap),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var k = 0; k < cols; k++) ...[
                  if (k > 0) SizedBox(width: gap),
                  Expanded(child: r + k < last ? _card(context, r + k, cardW) : const SizedBox()),
                ],
              ],
            ),
          ),
        ),
      );
    }
    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: p.ink, shape: BoxShape.circle),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('${w + 1}', style: fredoka(18, p.bg)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(name, style: fredoka(21, p.ink))),
                const SizedBox(width: 8),
                Pill(child: Text('$have/${last - first}')),
              ],
            ),
            ...rows,
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, int i, double cardW) {
    final p = Pal.of(context);
    final b = breeds[i];
    final has = _has(i);
    final shine = i == widget.highlight;
    final dark = p == Pal.dark;
    final art = math.max(40.0, cardW - 12);
    final card = Press(
      key: shine ? _shine : null,
      onTap: () => _tap(i),
      color: has ? p.surf : (dark ? const Color(0xFF34265A) : const Color(0xFFFFE7B0)),
      shadow: p.line,
      radius: 16,
      minHeight: 120,
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      border: shine ? Border.all(color: accent, width: 4) : null,
      selected: shine,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: art * .62,
            // Long wiener dogs get the whole width of the card.
            child: OverflowBox(
              alignment: Alignment.bottomCenter,
              maxHeight: art * .9,
              child: DogArt(
                size: b.wiener ? art : art * .69,
                breed: i,
                pose: has && _picked == i ? DogPose.happy : DogPose.idle,
                time: has && _picked == i ? .3 : i * .7,
                silhouette: !has,
              ),
            ),
          ),
          const SizedBox(height: 4),
          if (has) ...[
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(b.name, maxLines: 1, style: fredoka(18, p.ink)),
            ),
            const SizedBox(height: 2),
            Text(b.breed, textAlign: TextAlign.center, style: nunito(13, p.soft, weight: 700, height: 1.2)),
          ] else ...[
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('Stage ${i + 1}', maxLines: 1, style: fredoka(17, p.soft)),
            ),
            const SizedBox(height: 2),
            Text('Coming soon', textAlign: TextAlign.center, style: nunito(13, p.soft, weight: 700, height: 1.2)),
          ],
        ],
      ),
    );
    return Semantics(
      button: true,
      label: has ? '${b.title}. Stage ${i + 1}${b.wiener ? '. Boss' : ''}' : 'Stage ${i + 1}: a new friend is waiting',
      excludeSemantics: true,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          card,
          if (b.wiener)
            Positioned(
              top: 6,
              right: 6,
              child: IgnorePointer(
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3)),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                    decoration: BoxDecoration(color: has ? accent : p.soft.withValues(alpha: .5), borderRadius: BorderRadius.circular(99)),
                    child: Text('Boss', style: fredoka(12, const Color(0xFFFFFFFF))),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
