// SHOTS=1 flutter test --update-goldens test/art_sheet_test.dart writes a sheet of
// every pose, ninja pup and look for a visual check.
import 'dart:io';

import 'package:corgi_ninja_party/art.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Bits extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.scale(90);
    paintStarShape(c, const Offset(.6, .6), .3, .3, starColors[0]);
    paintStarShape(c, const Offset(1.4, .6), .3, .8, starColors[1]);
    paintTreat(c, const Offset(2.3, .6), .6, tilt: -.4);
    paintHat(c, const Offset(3.2, .95), .6);
    paintHeart(c, const Offset(4.1, .6), .6, const Color(0xFFFF4F7B));
    c.save();
    c.translate(5.2, 1.1);
    paintDrum(c, 0);
    c.restore();
    c.save();
    c.translate(6.4, 2.6);
    paintPost(c, false, 0);
    c.translate(1, 0);
    paintPost(c, true, 0);
    c.restore();
    c.save();
    c.translate(10, 4.2);
    paintGate(c, 0, a: const Color(0xFFFF5FA2), b: const Color(0xFFFFD23F));
    c.restore();
  }

  @override
  bool shouldRepaint(_) => false;
}

void main() {
  testWidgets('art sheet', (tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: const Color(0xFF9BE3FF),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in Pose.values) CorgiArt(size: 150, pose: p, time: .3),
              for (final h in ninjaHoods) CorgiArt(size: 150, hood: h, facing: -1),
              CorgiArt(size: 150, hood: ninjaHoods[0], pose: Pose.windup, facing: -1),
              CorgiArt(size: 150, hood: ninjaHoods[1], pose: Pose.run, time: .2),
              for (var i = 0; i < looks.length; i++) CorgiArt(size: 130, look: i, time: .5),
              CustomPaint(size: const Size(1150, 400), painter: _Bits()),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    if (Platform.environment['SHOTS'] == '1') {
      await expectLater(find.byType(Wrap), matchesGoldenFile('goldens/art-sheet.png'));
    }
  });
}
