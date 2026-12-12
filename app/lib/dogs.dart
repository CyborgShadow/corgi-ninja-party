// The dogs that move into your house, one per cleared stage, and the wiener dog
// bosses. All drawn in code by [paintDog].
import 'dart:ui';

enum Ears { pointy, floppy, round, long, bat, huge }

enum Tail { curl, up, fluffy, nub, long }

class Breed {
  final String name; // the dog's name, shown in the house
  final String breed;
  final double bodyLen, bodyH, legLen, headR, snout; // tile units
  final Ears ears;
  final Tail tail;
  final Color main, belly, accent; // accent: ears/saddle/spots/mask, per breed
  final bool spots, mask, fluffy, saddle;
  const Breed(
    this.name,
    this.breed, {
    this.bodyLen = .9,
    this.bodyH = .42,
    this.legLen = .22,
    this.headR = .24,
    this.snout = .16,
    this.ears = Ears.floppy,
    this.tail = Tail.up,
    required this.main,
    required this.belly,
    required this.accent,
    this.spots = false,
    this.mask = false,
    this.fluffy = false,
    this.saddle = false,
  });
}

/// Stage n (0..14) brings breeds[n] to your house. 4, 9 and 14 are the wiener
/// dog bosses of each world, who move in after you beat them.
const breeds = <Breed>[
  Breed(
    'Mochi',
    'Shiba Inu',
    ears: Ears.pointy,
    tail: Tail.curl,
    main: Color(0xFFE8873A),
    belly: Color(0xFFFFF3E0),
    accent: Color(0xFFE8873A),
  ),
  Breed('Waffles', 'Beagle', ears: Ears.long, saddle: true, main: Color(0xFFD9A066), belly: Color(0xFFFFFFFF), accent: Color(0xFF3B2A22)),
  Breed(
    'Pudding',
    'Pug',
    snout: .06,
    ears: Ears.round,
    tail: Tail.curl,
    mask: true,
    main: Color(0xFFE9CFA0),
    belly: Color(0xFFF3E2C2),
    accent: Color(0xFF2E2622),
  ),
  Breed(
    'Coco',
    'Poodle',
    ears: Ears.long,
    tail: Tail.fluffy,
    fluffy: true,
    main: Color(0xFFFFC9DE),
    belly: Color(0xFFFFE3EE),
    accent: Color(0xFFFFB3D1),
  ),
  Breed(
    'Pickles',
    'Wiener dog',
    bodyLen: 2.2,
    bodyH: .44,
    legLen: .14,
    ears: Ears.long,
    tail: Tail.long,
    main: Color(0xFFB5562B),
    belly: Color(0xFFD9824E),
    accent: Color(0xFF8A3A18),
  ),
  Breed(
    'Blizzard',
    'Husky',
    ears: Ears.pointy,
    tail: Tail.curl,
    mask: true,
    main: Color(0xFF7E8AA3),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFFFFFFF),
  ),
  Breed('Dottie', 'Dalmatian', legLen: .3, spots: true, main: Color(0xFFFFFFFF), belly: Color(0xFFFFFFFF), accent: Color(0xFF2B2B2B)),
  Breed(
    'Sunny',
    'Golden Retriever',
    bodyLen: 1.05,
    legLen: .3,
    tail: Tail.fluffy,
    fluffy: true,
    main: Color(0xFFF2B450),
    belly: Color(0xFFF9D48A),
    accent: Color(0xFFE09A35),
  ),
  Breed(
    'Taco',
    'Chihuahua',
    bodyLen: .6,
    bodyH: .32,
    legLen: .18,
    headR: .2,
    snout: .08,
    ears: Ears.huge,
    main: Color(0xFFE2B47A),
    belly: Color(0xFFF7DDB8),
    accent: Color(0xFFFFB3A0),
  ),
  Breed(
    'Pretzel',
    'Wiener dog',
    bodyLen: 2.2,
    bodyH: .44,
    legLen: .14,
    ears: Ears.long,
    tail: Tail.long,
    main: Color(0xFF2E2420),
    belly: Color(0xFFC9813F),
    accent: Color(0xFF1C1512),
  ),
  Breed(
    'Pepper',
    'Border Collie',
    ears: Ears.floppy,
    tail: Tail.fluffy,
    saddle: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF26222E),
  ),
  Breed(
    'Bean',
    'French Bulldog',
    bodyLen: .75,
    bodyH: .44,
    snout: .05,
    ears: Ears.bat,
    tail: Tail.nub,
    main: Color(0xFF9AA0B0),
    belly: Color(0xFFE6E2EC),
    accent: Color(0xFFFFC0C8),
  ),
  Breed(
    'Cloud',
    'Samoyed',
    bodyLen: 1.0,
    ears: Ears.pointy,
    tail: Tail.curl,
    fluffy: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFEDEBF5),
  ),
  Breed(
    'Bear',
    'Bernese Mountain Dog',
    bodyLen: 1.1,
    bodyH: .5,
    legLen: .3,
    tail: Tail.fluffy,
    fluffy: true,
    saddle: true,
    main: Color(0xFFB8642E),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF1E1A1A),
  ),
  Breed(
    'Pepperoni',
    'Wiener dog',
    bodyLen: 2.2,
    bodyH: .44,
    legLen: .14,
    ears: Ears.long,
    tail: Tail.long,
    main: Color(0xFFD9A066),
    belly: Color(0xFFF2CC94),
    accent: Color(0xFFA8642C),
  ),
];

/// The wiener dog boss of each world (index into [breeds]).
const bossBreed = [4, 9, 14];

enum DogPose { idle, walk, sit, hop, sleep, wiggle, dizzy, happy, wet }

/// Draws a dog standing at the origin (feet center; canvas y grows downward, so
/// up is negative), facing right unless [facing] is -1. Sizes in tile units.
/// [dirt] 0..1 draws cartoon mud/poop splotches (for the bath scene).
void paintDog(Canvas c, Breed b, {DogPose pose = DogPose.idle, double t = 0, int facing = 1, double dirt = 0}) {
  // PLACEHOLDER: replaced by the real drawing.
  final p = Paint()..color = b.main;
  c.save();
  if (facing < 0) c.scale(-1, 1);
  c.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTRB(-b.bodyLen / 2, -b.legLen - b.bodyH, b.bodyLen / 2, -b.legLen), Radius.circular(b.bodyH / 2)),
    p,
  );
  c.drawCircle(Offset(b.bodyLen / 2, -b.legLen - b.bodyH - b.headR * .4), b.headR, p);
  c.restore();
}
