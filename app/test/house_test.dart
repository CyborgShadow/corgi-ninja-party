// Pumps the house on phones, tablets and desktops, with 0, 5 and 15 dogs, a new
// arrival, light and dark, and big text, and fails on any overflow or layout
// error. With SHOTS=1 and --update-goldens it also writes screenshots to
// test/goldens/.
import 'dart:io';

import 'package:corgi_ninja_party/dogs.dart';
import 'package:corgi_ninja_party/ui/house.dart';
import 'package:corgi_ninja_party/ui/theme.dart';
import 'package:corgi_ninja_party/ui/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const sizes = <String, (Size, EdgeInsets)>{
  'small320': (Size(320, 568), EdgeInsets.only(top: 20)),
  'iphone390': (Size(390, 844), EdgeInsets.only(top: 47, bottom: 34)),
  'landscape844': (Size(844, 390), EdgeInsets.only(left: 47, right: 47, bottom: 21)),
  'laptop1366': (Size(1366, 768), EdgeInsets.zero),
  'desktop1920': (Size(1920, 1080), EdgeInsets.zero),
};

/// A stand-in for the results card the game shows.
class _Card extends StatelessWidget {
  const _Card();
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: p.surf, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Text('Sunny Park 3', textAlign: TextAlign.center, style: fredoka(24, p.ink)),
          const SizedBox(height: 6),
          const Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Pill(child: Text('Hats 2/3')),
              Pill(child: Text('Treats 31/40')),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> loadFonts() async {
  for (final f in ['Fredoka', 'Nunito']) {
    final l = FontLoader(f)..addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
    await l.load();
  }
}

void main() {
  final shots = Platform.environment['SHOTS'] == '1';
  setUpAll(loadFonts);

  for (final e in sizes.entries) {
    for (final (dogs, newDog) in [(0, null), (5, 4), (15, null), (15, 14)]) {
      for (final dark in [false, true]) {
        for (final scale in [1.0, 2.0]) {
          final name = '${e.key}-d$dogs${newDog != null ? '-new' : ''}${dark ? '-dark' : ''}${scale > 1 ? '-big' : ''}';
          testWidgets(name, (tester) async {
            final (size, pad) = e.value;
            tester.view.physicalSize = size * 2;
            tester.view.devicePixelRatio = 2;
            tester.view.padding = FakeViewPadding(top: pad.top * 2, bottom: pad.bottom * 2, left: pad.left * 2, right: pad.right * 2);
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
            addTearDown(() {
              tester.view.reset();
              tester.platformDispatcher.clearAllTestValues();
            });
            final sounds = <String>[];
            var next = 0, home = 0;
            await tester.pumpWidget(
              MediaQuery.fromView(
                view: tester.view,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: HouseScreen(
                    dogs: dogs,
                    newDog: newDog,
                    look: dogs % 7,
                    world: dogs % 3,
                    card: dogs == 5 ? null : const _Card(),
                    nextLabel: dogs == 15 ? 'Party time' : 'Next stage',
                    onNext: () => next++,
                    onReplay: dogs == 0 ? null : () {},
                    onLevels: () {},
                    onCloset: () {},
                    onTitle: () => home++,
                    onSound: sounds.add,
                  ),
                ),
              ),
            );
            for (var k = 0; k < 8; k++) {
              await tester.pump(Duration(milliseconds: newDog != null ? 250 : 400));
            }
            expect(tester.takeException(), isNull, reason: name);
            if (newDog != null) expect(sounds, contains('newdog'));
            expect(find.text(houseFriendsLabel(dogs)), findsOneWidget);

            // Tap the middle of the floor: a dog may say hi.
            await tester.tap(find.byType(HouseScreen), warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.takeException(), isNull, reason: '$name tap');

            await tester.tap(find.text(dogs == 15 ? 'Party time' : 'Next stage'));
            expect(next, 1);
            await tester.tap(find.bySemanticsLabel('Home'));
            expect(home, 1);
            if (shots && (scale == 1 || dark == false && dogs == 15)) {
              await tester.pump(const Duration(milliseconds: 16));
              await expectLater(find.byType(HouseScreen), matchesGoldenFile('goldens/house-$name.png'));
            }
            await tester.pumpWidget(const SizedBox());
            await tester.pump(const Duration(seconds: 1));
          });
        }
      }
    }
  }

  testWidgets('the window shows every world', (tester) async {
    tester.view.physicalSize = const Size(2732, 1536);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    for (var w = 0; w < 10; w++) {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(1366, 768), disableAnimations: true),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: HouseScreen(dogs: 3, look: 0, world: w, nextLabel: 'Next stage', onNext: () {}, onLevels: () {}, onCloset: () {}, onTitle: () {}),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull, reason: 'world $w');
      if (shots) await expectLater(find.byType(HouseScreen), matchesGoldenFile('goldens/house-world-$w.png'));
    }
  });

  testWidgets('house holds still when animations are off', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(390, 844), disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: HouseScreen(
            dogs: 9,
            newDog: 8,
            look: 0,
            world: 1,
            nextLabel: 'Next stage',
            onNext: () {},
            onLevels: () {},
            onCloset: () {},
            onTitle: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.textContaining('${breeds[8].name} the Chihuahua moved in'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('friends label', () {
    expect(houseFriendsLabel(3), '3 of 15 friends moved in');
    expect(houseFriendsLabel(0), '0 of 15 friends moved in');
  });
}
