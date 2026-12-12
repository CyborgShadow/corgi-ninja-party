// Walks every screen on phones (including very large system text), tablets and
// desktops, light and dark, and fails on any overflow or layout error. With
// SHOTS=1 and --update-goldens it also writes screenshots to test/goldens/.
import 'dart:io';

import 'package:corgi_ninja_party/audio/sound.dart';
import 'package:corgi_ninja_party/game.dart';
import 'package:corgi_ninja_party/main.dart';
import 'package:corgi_ninja_party/sim.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bot.dart';

const devices = <String, (Size, double, EdgeInsets)>{
  'small320': (Size(320, 568), 1.0, EdgeInsets.only(top: 20)),
  'phone360': (Size(360, 760), 1.0, EdgeInsets.only(top: 24, bottom: 16)),
  'phone360-bigtext': (Size(360, 760), 1.3, EdgeInsets.only(top: 24, bottom: 16)),
  'phone412-hugetext': (Size(412, 915), 1.6, EdgeInsets.only(top: 28, bottom: 16)),
  'phone412-maxtext': (Size(412, 915), 2.0, EdgeInsets.only(top: 28, bottom: 16)),
  'iphone390': (Size(390, 844), 1.0, EdgeInsets.only(top: 47, bottom: 34)),
  'phone-landscape': (Size(844, 390), 1.0, EdgeInsets.only(left: 47, right: 47, bottom: 21)),
  'tablet768': (Size(768, 1024), 1.0, EdgeInsets.only(top: 24)),
  'tablet1024': (Size(1024, 768), 1.0, EdgeInsets.only(top: 24)),
  'laptop1366': (Size(1366, 768), 1.0, EdgeInsets.zero),
  'desktop1920': (Size(1920, 1080), 1.0, EdgeInsets.zero),
};

Future<void> loadFonts() async {
  for (final f in ['Fredoka', 'Nunito']) {
    final l = FontLoader(f)..addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
    await l.load();
  }
}

/// Plays with the robot until [stop] says so (or time runs out).
void botUntil(Sim s, bool Function(Sim) stop, {double limit = 120}) {
  final bot = Bot();
  final end = s.t + limit;
  while (s.t < end && !stop(s)) {
    bot.drive(s, 1 / 120);
    s.step(1 / 120);
  }
  s.takeEvents();
}

void main() {
  final shots = Platform.environment['SHOTS'] == '1';
  Sound.off = true;
  setUpAll(loadFonts);

  for (final e in devices.entries) {
    for (final dark in [false, true]) {
      testWidgets('${e.key}${dark ? ' dark' : ''}', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final (size, scale, pad) = e.value;
        tester.view.physicalSize = size * 2;
        tester.view.devicePixelRatio = 2;
        tester.view.padding = FakeViewPadding(top: pad.top * 2, bottom: pad.bottom * 2, left: pad.left * 2, right: pad.right * 2);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
        addTearDown(() {
          tester.view.reset();
          tester.platformDispatcher.clearAllTestValues();
        });

        late Game g;
        await tester.runAsync(() async {
          g = Game();
          await g.load(readSave: false);
        });
        await tester.pumpWidget(CorgiApp(g));
        await tester.pump(const Duration(milliseconds: 400));

        Future<void> shot(String name) async {
          await tester.pump(const Duration(milliseconds: 16));
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.takeException(), isNull, reason: '${e.key} $name');
          if (shots && (!dark || e.key == 'iphone390' || e.key == 'phone412-hugetext')) {
            await expectLater(find.byType(CorgiApp), matchesGoldenFile('goldens/${e.key}${dark ? '-dark' : ''}-$name.png'));
          }
        }

        await shot('1-start');
        for (final (n, tag) in [(0, '2-park'), (10, '3-bamboo'), (20, '4-rooftops')]) {
          g.startLevel(n);
          final s = g.sim;
          // Run until a ninja pup is winding up a throw near the hero.
          botUntil(
            s,
            (s) =>
                s.phase == Phase.win ||
                s.t > 3 && s.ninjas.any((x) => x.state == NinjaState.windup && x.timer < .35 && (x.x - s.hero.x).abs() < 6),
          );
          expect(s.phase, Phase.play);
          g.banner = null;
          await shot(tag);
        }
        g.bestHats = List.filled(levelCount, 3);
        g.bestHats[14] = -1;
        g.look = 3;
        for (final sh in [Sheet.menu, Sheet.how, Sheet.closet, Sheet.stats, Sheet.levels]) {
          g.open(sh);
          await shot('5-${sh.name}');
        }
        g.startLevel(3);
        botUntil(g.sim, (s) => s.phase == Phase.win && s.phaseT > 1);
        await tester.pump(const Duration(milliseconds: 16));
        for (var k = 0; k < 10 && g.sheet != Sheet.house; k++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(g.sheet, Sheet.house);
        await shot('6-house');
        g.open(Sheet.levels);
        await shot('6b-house-levels');
        g.close();
        expect(g.sheet, Sheet.house);
        g.open(Sheet.book);
        await tester.pump(const Duration(milliseconds: 600));
        await shot('6c-book');
        g.close();
        expect(g.sheet, Sheet.house);
        g.startLevel(4);
        botUntil(g.sim, (s) => s.phase == Phase.win || s.boss != null && s.boss!.active && s.poops.isNotEmpty);
        expect(g.sim.phase, Phase.play);
        g.banner = null;
        // Let the camera catch up and frame the hero and the wiener dog together.
        for (var k = 0; k < 20; k++) {
          await tester.pump(const Duration(milliseconds: 30));
        }
        await shot('7-boss');
        botUntil(g.sim, (s) => s.phase == Phase.win && s.phaseT > 1);
        for (var k = 0; k < 10 && g.sheet != Sheet.bath; k++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(g.sheet, Sheet.bath);
        await tester.pump(const Duration(seconds: 7));
        await shot('8-bath');
        g.bathDone();
        await tester.pump(const Duration(seconds: 3));
        await shot('9-house-newdog');
        g.toTitle();
        await shot('10-title');
        g.dispose();
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 3));
      });
    }
  }
}
