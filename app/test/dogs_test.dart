// SHOTS=1 flutter test --update-goldens test/dogs_test.dart writes a sheet of
// every breed in every pose (and muddy) for a visual check.
import 'dart:io';

import 'package:corgi_ninja_party/dogs.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Sheet extends CustomPainter {
  static const cell = 150.0, unit = 80.0;
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFBFE9FF));
    final poses = DogPose.values;
    for (var i = 0; i < breeds.length; i++) {
      final b = breeds[i];
      final wide = b.bodyLen > 1.6;
      for (var p = 0; p <= poses.length; p++) {
        c.save();
        c.translate(p * cell + cell / 2, i * cell * .8 + cell * .68);
        c.scale(wide ? unit * .55 : unit);
        paintDog(c, b, pose: p < poses.length ? poses[p] : DogPose.idle, t: .37 + i * .11, dirt: p < poses.length ? 0 : 1);
        c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

void main() {
  testWidgets('dog sheet', (tester) async {
    final size = Size(_Sheet.cell * (DogPose.values.length + 1), _Sheet.cell * .8 * breeds.length + 40);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          child: CustomPaint(size: size, painter: _Sheet()),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    if (Platform.environment['SHOTS'] == '1') {
      await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/dogs-sheet.png'));
    }
  });

  testWidgets('DogArt for every breed, pose, facing and silhouette', (tester) async {
    tester.view.physicalSize = const Size(1400, 1200);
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
                DogArt(size: 90, breed: i, time: i * .3),
                DogArt(size: 90, breed: i, facing: -1, pose: DogPose.values[i % DogPose.values.length], time: i * .3),
                DogArt(size: 90, breed: i, silhouette: true),
              ],
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    if (Platform.environment['SHOTS'] == '1') {
      await expectLater(find.byType(Wrap), matchesGoldenFile('goldens/dogs-art.png'));
    }
  });

  test('every breed has a name and sane sizes', () {
    expect(breeds.length, 15);
    for (final i in bossBreed) {
      expect(breeds[i].bodyLen, greaterThan(1.6));
    }
    for (final b in breeds) {
      final r = dogBounds(b);
      expect(r.width, greaterThan(.5));
      expect(r.top, lessThan(-.6));
      expect(b.title, contains(b.name));
    }
  });
}
