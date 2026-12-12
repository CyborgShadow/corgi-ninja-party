// Pumps the dog book on phones, tablets and desktops, light and dark, with big
// text, and fails on any overflow or layout error. With SHOTS=1 and
// --update-goldens it also writes screenshots to test/goldens/.
import 'dart:io';

import 'package:corgi_ninja_party/dogs.dart';
import 'package:corgi_ninja_party/ui/dog_book.dart';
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
    for (final (dogs, highlight) in [(0, null), (23, 22), (100, null)]) {
      for (final dark in [false, true]) {
        for (final scale in [1.0, 2.0]) {
          final name = '${e.key}-d$dogs${dark ? '-dark' : ''}${scale > 1 ? '-big' : ''}';
          testWidgets('dog book $name', (tester) async {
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
            var closed = 0;
            await tester.pumpWidget(
              MediaQuery.fromView(
                view: tester.view,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: DogBook(dogs: dogs, highlight: highlight, onClose: () => closed++, onSound: sounds.add),
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.takeException(), isNull, reason: name);
            expect(find.text(dogBookLabel(dogs)), findsOneWidget);
            if (highlight != null) {
              // Scrolled to the newest friend.
              expect(find.text(breeds[highlight].name).hitTestable(), findsOneWidget);
            }
            if (dogs > 0) {
              await tester.tap(find.text(breeds[0].name), warnIfMissed: false);
              await tester.pump();
            }
            if (shots && (scale == 1 || !dark)) {
              await expectLater(find.byType(DogBook), matchesGoldenFile('goldens/book-$name.png'));
            }
            // Scroll all the way down: every world draws without trouble.
            await tester.drag(find.byType(Scrollable).first, const Offset(0, -40000));
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.takeException(), isNull, reason: '$name scrolled');
            expect(find.text('Starlight Skyway'), findsOneWidget);
            if (shots && scale == 1 && !dark && dogs == 100) {
              await expectLater(find.byType(DogBook), matchesGoldenFile('goldens/book-$name-end.png'));
            }
            await tester.tap(find.bySemanticsLabel('Close the dog book'));
            expect(closed, 1);
          });
        }
      }
    }
  }

  test('label', () {
    expect(dogBookLabel(7), '7 of 100 dogs');
  });
}
