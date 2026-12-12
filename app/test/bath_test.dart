// Plays the bath cutscene on phones, tablets and desktops, light and dark, at
// normal and very large text, and fails on any overflow or layout error. With
// SHOTS=1 and --update-goldens it also writes screenshots to test/goldens/.
import 'dart:io';

import 'package:corgi_ninja_party/dogs.dart';
import 'package:corgi_ninja_party/ui/bath.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const sizes = <String, (Size, EdgeInsets)>{
  'small320': (Size(320, 568), EdgeInsets.only(top: 20)),
  'iphone390': (Size(390, 844), EdgeInsets.only(top: 47, bottom: 34)),
  'phone-landscape': (Size(844, 390), EdgeInsets.only(left: 47, right: 47, bottom: 21)),
  'laptop1366': (Size(1366, 768), EdgeInsets.zero),
  'desktop1920': (Size(1920, 1080), EdgeInsets.zero),
};

Future<void> loadFonts() async {
  for (final f in ['Fredoka', 'Nunito']) {
    final l = FontLoader(f)..addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
    await l.load();
  }
}

void setView(WidgetTester tester, Size size, EdgeInsets pad, double scale, bool dark) {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.view.padding = FakeViewPadding(top: pad.top * 2, bottom: pad.bottom * 2, left: pad.left * 2, right: pad.right * 2);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });
}

Widget host(BathScene scene, {bool still = false}) => MediaQuery.fromView(
  view: WidgetsBinding.instance.platformDispatcher.views.first,
  child: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: still),
      child: Directionality(textDirection: TextDirection.ltr, child: scene),
    ),
  ),
);

void main() {
  final shots = Platform.environment['SHOTS'] == '1';
  setUpAll(loadFonts);

  for (final e in sizes.entries) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        final name = '${e.key}${dark ? '-dark' : ''}${scale > 1 ? '-bigtext' : ''}';
        testWidgets('bath $name', (tester) async {
          final (size, pad) = e.value;
          setView(tester, size, pad, scale, dark);
          final sounds = <String>[];
          var done = 0;
          final world = e.key.length % 10;
          await tester.pumpWidget(
            host(
              BathScene(
                world: world,
                pals: e.key.length % 5,
                bossBreed: bossBreed[world],
                look: e.key.length % 7,
                onDone: () => done++,
                onSound: sounds.add,
              ),
            ),
          );
          expect(find.text('Bath time! Scrub-a-dub!'), findsOneWidget);
          expect(find.text('Skip'), findsOneWidget);
          final golden = shots && !dark && scale == 1 && (e.key == 'iphone390' || e.key == 'laptop1366');
          for (var ms = 200; ms <= 10000; ms += 200) {
            await tester.pump(const Duration(milliseconds: 200));
            expect(tester.takeException(), isNull, reason: '$name at $ms ms');
            if (ms == 3000) {
              await tester.tapAt(Offset(size.width * .3, size.height * .5));
              await tester.tapAt(Offset(size.width * .7, size.height * .35));
            }
            if (golden && (ms == 1000 || ms == 4000 || ms == 8000)) {
              await expectLater(find.byType(BathScene), matchesGoldenFile('goldens/bath-${e.key}-${ms ~/ 1000}s.png'));
            }
          }
          expect(sounds, containsAll(['splash', 'bubbles', 'sparkle']));
          expect(find.text('Squeaky clean!'), findsOneWidget);
          expect(find.text('Skip'), findsNothing);
          expect(done, 0);
          await tester.tap(find.text('Done'));
          await tester.pump();
          expect(done, 1);
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }

  testWidgets('reduced motion shows the clean end and Done right away; keys work', (tester) async {
    setView(tester, const Size(390, 844), EdgeInsets.zero, 1, false);
    var done = 0;
    final sounds = <String>[];
    await tester.pumpWidget(
      host(BathScene(world: 1, pals: 0, bossBreed: bossBreed[1], look: 0, onDone: () => done++, onSound: sounds.add), still: true),
    );
    await tester.pump();
    expect(find.text('Squeaky clean!'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(done, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(done, 1); // only once
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Skip works early and the duck squeaks', (tester) async {
    setView(tester, const Size(1366, 768), EdgeInsets.zero, 1, true);
    var done = 0;
    final sounds = <String>[];
    await tester.pumpWidget(
      host(BathScene(world: 2, pals: 4, bossBreed: bossBreed[2], look: 5, onDone: () => done++, onSound: sounds.add)),
    );
    await tester.pump(const Duration(milliseconds: 500));
    // Tap all over until the duck is hit (it bobs on the right of the tub).
    for (var x = 700.0; x < 1100 && !sounds.contains('squeak'); x += 20) {
      for (var y = 300.0; y < 600 && !sounds.contains('squeak'); y += 20) {
        await tester.tapAt(Offset(x, y));
      }
    }
    expect(sounds, contains('squeak'));
    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(done, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
