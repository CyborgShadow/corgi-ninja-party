// Paints a stage of every world, mid-level, and fails on any painting error.
// With SHOTS=1 and --update-goldens it also writes one landscape screenshot
// per world to test/goldens/.
import 'dart:io';

import 'package:corgi_ninja_party/audio/sound.dart';
import 'package:corgi_ninja_party/game.dart';
import 'package:corgi_ninja_party/main.dart';
import 'package:corgi_ninja_party/sim.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layout_test.dart' show botUntil, loadFonts;

void main() {
  final shots = Platform.environment['SHOTS'] == '1';
  Sound.off = true;
  setUpAll(loadFonts);

  for (final (name, size) in [('landscape', const Size(1366, 768)), ('phone', const Size(390, 844))]) {
    testWidgets('every world paints ($name)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      late Game g;
      await tester.runAsync(() async {
        g = Game();
        await g.load(readSave: false);
      });
      await tester.pumpWidget(CorgiApp(g));
      await tester.pump(const Duration(milliseconds: 400));
      for (var w = 0; w < worlds.length; w++) {
        g.startLevel(w * levelsPerWorld + 2);
        expect(g.world, w);
        botUntil(
          g.sim,
          (s) =>
              s.phase == Phase.win ||
              s.t > 3 && s.ninjas.any((x) => x.state == NinjaState.windup && x.timer < .35 && (x.x - s.hero.x).abs() < 6),
        );
        expect(g.sim.phase, Phase.play);
        g.banner = null;
        for (var k = 0; k < 4; k++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(tester.takeException(), isNull, reason: 'world $w');
        if (shots && name == 'landscape') {
          await expectLater(find.byType(CorgiApp), matchesGoldenFile('goldens/world-$w.png'));
        }
      }
      g.dispose();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }
}
