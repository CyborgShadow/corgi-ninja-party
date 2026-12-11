// ICON=1 flutter test --update-goldens test/icon_test.dart renders the app icon to
// assets/icon/icon-1024.png (full bleed) and icon-fg-1024.png (with padding for
// adaptive/maskable icons).
import 'dart:io';

import 'package:corgi_ninja_party/art.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class IconPainter extends CustomPainter {
  final double pad;
  IconPainter(this.pad);
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7B6CFF), Color(0xFFFF8FB8), Color(0xFFFFD36E)],
        ).createShader(r),
    );
    final u = s.width * (1 - pad * 2) / 2.2;
    // Foam stars flying past.
    paintStarShape(c, Offset(s.width * .2, s.height * .24), u * .22, .3, starColors[2]);
    paintStarShape(c, Offset(s.width * .84, s.height * .5), u * .16, .9, starColors[3]);
    // Ground.
    final gy = s.height * (1 - pad) - u * .15;
    c.drawRect(Rect.fromLTRB(0, gy, s.width, s.height), Paint()..color = const Color(0xFF4CC55E));
    c.drawRect(Rect.fromLTRB(0, gy + u * .12, s.width, s.height), Paint()..color = const Color(0xFFB8774A));
    // A ninja corgi mid-leap.
    c.save();
    c.translate(s.width * .5, gy - u * .18);
    c.scale(u * 1.12);
    c.rotate(-.12);
    paintCorgi(c, pose: Pose.jump, hood: ninjaHoods[0], t: .4);
    c.restore();
  }

  @override
  bool shouldRepaint(IconPainter o) => false;
}

void main() {
  for (final (name, pad) in [('icon-1024', .06), ('icon-fg-1024', .2)]) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = const Size(1024, 1024);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          child: CustomPaint(size: const Size(1024, 1024), painter: IconPainter(pad)),
        ),
      );
      if (Platform.environment['ICON'] == '1') {
        await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('../assets/icon/$name.png'));
      }
    });
  }
}
