// SHOTS=1 flutter test --update-goldens test/dogs_test.dart writes, for a
// visual check: a 10 by 10 grid of all 100 dogs with their names, and sheets of
// every dog in every pose (and muddy), 20 dogs to a sheet.
import 'dart:io';

import 'package:corgi_ninja_party/dogs.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Sheet extends CustomPainter {
  static const cell = 150.0, unit = 80.0;
  final int from, to;
  _Sheet(this.from, this.to);
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFBFE9FF));
    final poses = DogPose.values;
    for (var i = from; i < to; i++) {
      final b = breeds[i];
      final wide = b.bodyLen > 1.6;
      for (var p = 0; p <= poses.length; p++) {
        c.save();
        c.translate(p * cell + cell / 2, (i - from) * cell * .8 + cell * .68);
        c.scale(wide ? unit * .55 : unit);
        paintDog(c, b, pose: p < poses.length ? poses[p] : DogPose.idle, t: .37 + i * .11, dirt: p < poses.length ? 0 : 1);
        c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

Future<void> _fonts() async {
  for (final f in ['Fredoka', 'Nunito']) {
    final l = FontLoader(f)..addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
    await l.load();
  }
}

void main() {
  final shots = Platform.environment['SHOTS'] == '1';
  setUpAll(_fonts);

  for (var from = 0; from < 100; from += 20) {
    testWidgets('dog sheet $from', (tester) async {
      final size = Size(_Sheet.cell * (DogPose.values.length + 1), _Sheet.cell * .8 * 20 + 40);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            child: CustomPaint(size: size, painter: _Sheet(from, from + 20)),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      if (shots) {
        await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/dogs-sheet-$from.png'));
      }
    });
  }

  testWidgets('all 100 dogs with names', (tester) async {
    tester.view.physicalSize = const Size(1600, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: const Color(0xFFFFF3DC),
          child: Wrap(
            children: [
              for (var i = 0; i < breeds.length; i++)
                SizedBox(
                  width: 160,
                  height: 150,
                  child: Column(
                    children: [
                      DogArt(size: 120, breed: i, time: .5),
                      Text(
                        '$i ${breeds[i].name}',
                        style: const TextStyle(fontFamily: 'Fredoka', fontSize: 14, color: Color(0xFF2A1846)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    if (shots) {
      await expectLater(find.byType(Wrap), matchesGoldenFile('goldens/dogs-all.png'));
    }
  });

  testWidgets('DogArt for every breed, pose, facing and silhouette', (tester) async {
    tester.view.physicalSize = const Size(1400, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: const Color(0xFFFFF3DC),
          child: Wrap(
            children: [
              for (var i = 0; i < breeds.length; i++) ...[
                DogArt(size: 45, breed: i, time: i * .3),
                DogArt(size: 45, breed: i, facing: -1, pose: DogPose.values[i % DogPose.values.length], time: i * .3),
                DogArt(size: 45, breed: i, silhouette: true),
              ],
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  test('100 dogs, all named, wiener dog bosses every 5th stage', () {
    expect(breeds.length, 100);
    expect(breeds.map((b) => b.name).toSet().length, 100, reason: 'names must be unique');
    expect(bossBreed, [for (var n = 4; n < 100; n += 5) n]);
    for (var n = 0; n < breeds.length; n++) {
      final b = breeds[n];
      expect(b.breed == 'Wiener dog', n % 5 == 4, reason: '$n ${b.name}');
      expect(b.wiener, n % 5 == 4);
      if (b.wiener) expect(b.bodyLen, greaterThan(1.6), reason: b.name);
      expect(b.name.trim(), isNotEmpty);
      expect(b.breed.trim(), isNotEmpty);
    }
    // The first friends keep their places.
    expect(
      [for (var n = 0; n < 15; n++) breeds[n].name],
      [
        'Mochi', 'Waffles', 'Pudding', 'Coco', 'Pickles', 'Blizzard', 'Dottie', 'Sunny', //
        'Taco', 'Pretzel', 'Pepper', 'Bean', 'Cloud', 'Bear', 'Pepperoni',
      ],
    );
    // No two dogs look exactly the same.
    String look(Breed b) => [
      b.bodyLen, b.bodyH, b.legLen, b.headR, b.snout, b.ears, b.tail, b.main, b.belly, b.accent, b.spots, b.mask, //
      b.fluffy, b.saddle, b.head, b.ear, b.blaze, b.brows, b.pompoms, b.patches, b.beard, b.longHair, b.brindle, //
      b.wear, if (b.wear != Wear.none) b.wearC,
    ].join(',');
    expect(breeds.map(look).toSet().length, 100);
  });

  test('every breed has sane sizes', () {
    for (final b in breeds) {
      final r = dogBounds(b);
      expect(r.width, inInclusiveRange(.6, 3.4), reason: b.name);
      expect(r.top, inInclusiveRange(-1.8, -.6), reason: b.name);
      expect(b.title, contains(b.name));
    }
  });

  test('breedAt clamps', () {
    expect(breedAt(-3), breeds.first);
    expect(breedAt(0), breeds.first);
    expect(breedAt(99).name, 'Hot Dog');
    expect(breedAt(250), breeds.last);
  });
}
