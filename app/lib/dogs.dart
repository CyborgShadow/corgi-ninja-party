// The dogs that move into your house, one per cleared stage, and the wiener dog
// bosses. All drawn in code by [paintDog].
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'art.dart';

enum Ears { pointy, floppy, round, long, bat, huge }

enum Tail { curl, up, fluffy, nub, long }

/// Something cute a dog wears.
enum Wear { none, bandana, bow, collar, crown, sweater }

class Breed {
  final String name; // the dog's name, shown in the house
  final String breed;
  final double bodyLen, bodyH, legLen, headR, snout; // tile units
  final Ears ears;
  final Tail tail;
  final Color main, belly, accent; // accent: ears/saddle/spots/mask, per breed
  final bool spots, mask, fluffy, saddle;
  final Color? head, ear; // head and ear colors when they differ from main / the usual
  final bool blaze, brows, pompoms; // white face stripe, eyebrow dots, poodle pompoms
  final bool patches, beard, longHair, brindle; // big coat patches, wiry beard, feathered fur, soft stripes
  final Wear wear;
  final Color wearC;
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
    this.head,
    this.ear,
    this.blaze = false,
    this.brows = false,
    this.pompoms = false,
    this.patches = false,
    this.beard = false,
    this.longHair = false,
    this.brindle = false,
    this.wear = Wear.none,
    this.wearC = const Color(0xFFE8343F),
  });

  /// A long, proud wiener dog (every boss is one).
  const Breed.wiener(
    this.name, {
    this.bodyLen = 2.2,
    this.legLen = .14,
    required this.main,
    required this.belly,
    required this.accent,
    this.spots = false,
    this.brows = false,
    this.patches = false,
    this.beard = false,
    this.longHair = false,
    this.ear,
    this.wear = Wear.none,
    this.wearC = const Color(0xFFE8343F),
  }) : breed = 'Wiener dog',
       bodyH = .44,
       headR = .28,
       snout = .2,
       ears = Ears.long,
       tail = Tail.long,
       mask = false,
       fluffy = false,
       saddle = false,
       head = null,
       blaze = false,
       pompoms = false,
       brindle = false;

  bool get wiener => breed == 'Wiener dog';

  /// "Waffles the Beagle".
  String get title => '$name the $breed';
}

/// Stage n brings breeds[n] to your house. Every 5th stage (n % 5 == 4) is a
/// wiener dog boss, who moves in after you beat them. The most famous dogs
/// come first.
const breeds = <Breed>[
  // World 1: Sunny Park.
  Breed(
    'Mochi',
    'Shiba Inu',
    ears: Ears.pointy,
    tail: Tail.curl,
    main: Color(0xFFE8873A),
    belly: Color(0xFFFFF3E0),
    accent: Color(0xFFE8873A),
  ),
  Breed(
    'Waffles',
    'Beagle',
    snout: .17,
    ears: Ears.long,
    saddle: true,
    blaze: true,
    main: Color(0xFFD9A066),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF3B2A22),
    ear: Color(0xFFB8743C),
  ),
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
    legLen: .27,
    ears: Ears.long,
    tail: Tail.fluffy,
    fluffy: true,
    pompoms: true,
    main: Color(0xFFFFC9DE),
    belly: Color(0xFFFFE3EE),
    accent: Color(0xFFFFB3D1),
  ),
  Breed.wiener('Pickles', main: Color(0xFFB5562B), belly: Color(0xFFD9824E), accent: Color(0xFF8A3A18)),
  Breed(
    'Blizzard',
    'Husky',
    ears: Ears.pointy,
    tail: Tail.curl,
    mask: true,
    blaze: true,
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
  Breed.wiener('Pretzel', brows: true, main: Color(0xFF2E2420), belly: Color(0xFFC9813F), accent: Color(0xFF1C1512)),
  // World 2: Bamboo Grove.
  Breed(
    'Pepper',
    'Border Collie',
    snout: .19,
    ears: Ears.floppy,
    tail: Tail.fluffy,
    saddle: true,
    blaze: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF26222E),
    head: Color(0xFF26222E),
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
    headR: .26,
    tail: Tail.fluffy,
    fluffy: true,
    saddle: true,
    blaze: true,
    brows: true,
    main: Color(0xFFB8642E),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF1E1A1A),
    head: Color(0xFF1E1A1A),
  ),
  Breed.wiener('Pepperoni', main: Color(0xFFD9A066), belly: Color(0xFFF2CC94), accent: Color(0xFFA8642C)),
  Breed(
    'Biscuit',
    'Corgi',
    bodyLen: 1.05,
    bodyH: .44,
    legLen: .15,
    headR: .25,
    snout: .15,
    ears: Ears.pointy,
    tail: Tail.nub,
    blaze: true,
    main: Color(0xFFE58A3C),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFE58A3C),
    wear: Wear.bandana,
    wearC: Color(0xFF3FA9F5),
  ),
  Breed(
    'Peanut',
    'Labrador',
    bodyLen: 1.05,
    legLen: .28,
    headR: .25,
    snout: .18,
    main: Color(0xFFF0C878),
    belly: Color(0xFFF8DFAA),
    accent: Color(0xFFDDAA58),
    wear: Wear.collar,
  ),
  Breed(
    'Muffin',
    'Pomeranian',
    bodyLen: .6,
    bodyH: .4,
    legLen: .13,
    headR: .22,
    snout: .07,
    ears: Ears.pointy,
    tail: Tail.curl,
    fluffy: true,
    main: Color(0xFFF59A3E),
    belly: Color(0xFFFFD6A6),
    accent: Color(0xFFF59A3E),
  ),
  Breed(
    'Nacho',
    'German Shepherd',
    bodyLen: 1.1,
    legLen: .3,
    headR: .25,
    snout: .22,
    ears: Ears.pointy,
    tail: Tail.fluffy,
    saddle: true,
    main: Color(0xFFCB8A48),
    belly: Color(0xFFEBC38C),
    accent: Color(0xFF2A2220),
  ),
  Breed.wiener(
    'Noodle',
    brows: true,
    main: Color(0xFF5E3626),
    belly: Color(0xFFC98A55),
    accent: Color(0xFF4A2A1C),
    wear: Wear.collar,
    wearC: Color(0xFF3FA9F5),
  ),
  // World 3: Lantern Rooftops.
  Breed(
    'Oreo',
    'Boston Terrier',
    bodyLen: .72,
    bodyH: .4,
    legLen: .2,
    snout: .06,
    ears: Ears.bat,
    tail: Tail.nub,
    blaze: true,
    main: Color(0xFF2A2530),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFFFC0C8),
  ),
  Breed(
    'Honey',
    'Cocker Spaniel',
    bodyLen: .85,
    headR: .25,
    snout: .14,
    ears: Ears.long,
    longHair: true,
    main: Color(0xFFE6B46C),
    belly: Color(0xFFF4D29C),
    accent: Color(0xFFD69A4E),
  ),
  Breed(
    'Butterbean',
    'Bulldog',
    bodyLen: .88,
    bodyH: .5,
    legLen: .16,
    headR: .29,
    snout: .04,
    ears: Ears.round,
    tail: Tail.nub,
    patches: true,
    main: Color(0xFFFFF7EE),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFD9A066),
  ),
  Breed(
    'Sugar',
    'Maltese',
    bodyLen: .66,
    bodyH: .38,
    legLen: .13,
    headR: .22,
    snout: .08,
    ears: Ears.long,
    tail: Tail.fluffy,
    longHair: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFF2ECF6),
    wear: Wear.bow,
    wearC: Color(0xFFFF5FA2),
  ),
  Breed.wiener(
    'Churro',
    spots: true,
    main: Color(0xFF7A4A30),
    belly: Color(0xFFC08A5A),
    accent: Color(0xFFD8CCC0),
    ear: Color(0xFF6A3E26),
    bodyLen: 2.1,
  ),
  Breed(
    'Fudge',
    'Chocolate Lab',
    bodyLen: 1.05,
    legLen: .28,
    headR: .25,
    snout: .18,
    main: Color(0xFF7A4A2E),
    belly: Color(0xFF94603E),
    accent: Color(0xFF66391F),
    wear: Wear.bandana,
    wearC: Color(0xFF3DBE6A),
  ),
  Breed(
    'Miso',
    'Akita',
    bodyLen: 1.1,
    bodyH: .48,
    legLen: .3,
    headR: .28,
    snout: .13,
    ears: Ears.pointy,
    tail: Tail.curl,
    fluffy: true,
    mask: true,
    main: Color(0xFFD9782F),
    belly: Color(0xFFFFF6EA),
    accent: Color(0xFFFFF6EA),
  ),
  Breed(
    'Kiwi',
    'Yorkie',
    bodyLen: .62,
    bodyH: .36,
    legLen: .14,
    headR: .21,
    snout: .09,
    ears: Ears.pointy,
    saddle: true,
    longHair: true,
    main: Color(0xFFC99A5B),
    belly: Color(0xFFE2BC84),
    accent: Color(0xFF55637C),
    wear: Wear.bow,
  ),
  Breed(
    'Dumpling',
    'Shih Tzu',
    bodyLen: .7,
    bodyH: .4,
    legLen: .12,
    headR: .25,
    snout: .05,
    ears: Ears.long,
    tail: Tail.curl,
    fluffy: true,
    longHair: true,
    blaze: true,
    main: Color(0xFFF7EEE2),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFC98A4B),
    head: Color(0xFFD9A066),
    wear: Wear.bow,
    wearC: Color(0xFFFFD23F),
  ),
  Breed.wiener(
    'Meatball',
    longHair: true,
    main: Color(0xFFA8481E),
    belly: Color(0xFFC8683A),
    accent: Color(0xFF8A3A18),
    wear: Wear.bandana,
    wearC: Color(0xFF3DBE6A),
  ),
  // World 4: Seaside Boardwalk.
  Breed(
    'Sprinkles',
    'Bichon Frise',
    bodyLen: .7,
    bodyH: .44,
    legLen: .16,
    headR: .25,
    snout: .07,
    ears: Ears.floppy,
    tail: Tail.curl,
    fluffy: true,
    pompoms: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFF4EEF8),
    wear: Wear.bandana,
    wearC: Color(0xFFFF8FB1),
  ),
  Breed(
    'Bagel',
    'Basset Hound',
    bodyLen: 1.35,
    bodyH: .46,
    legLen: .13,
    headR: .27,
    snout: .18,
    ears: Ears.long,
    saddle: true,
    blaze: true,
    main: Color(0xFFD08A48),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF2E2420),
  ),
  Breed(
    'Jellybean',
    'Greyhound',
    bodyLen: 1.1,
    bodyH: .34,
    legLen: .38,
    headR: .2,
    snout: .2,
    tail: Tail.long,
    main: Color(0xFFA8A0B8),
    belly: Color(0xFFE6E2EE),
    accent: Color(0xFF8E86A0),
    wear: Wear.sweater,
    wearC: Color(0xFFFF6B2C),
  ),
  Breed(
    'Licorice',
    'Newfoundland',
    bodyLen: 1.2,
    bodyH: .56,
    legLen: .28,
    headR: .3,
    snout: .14,
    tail: Tail.fluffy,
    fluffy: true,
    main: Color(0xFF2E2934),
    belly: Color(0xFF3F3947),
    accent: Color(0xFF2E2934),
  ),
  Breed.wiener(
    'Baguette',
    beard: true,
    main: Color(0xFF8A7A68),
    belly: Color(0xFFCDBDA4),
    accent: Color(0xFF5A4A3A),
    wear: Wear.collar,
    wearC: Color(0xFFFF6B2C),
  ),
  Breed(
    'Cupcake',
    'Old English Sheepdog',
    bodyLen: 1.05,
    bodyH: .54,
    legLen: .22,
    headR: .29,
    snout: .1,
    tail: Tail.nub,
    fluffy: true,
    saddle: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF8A90A2),
  ),
  Breed(
    'Popcorn',
    'Westie',
    bodyLen: .75,
    bodyH: .4,
    legLen: .16,
    headR: .24,
    snout: .1,
    ears: Ears.pointy,
    beard: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFF0E8E0),
  ),
  Breed(
    'Gnocchi',
    'Great Dane',
    bodyLen: 1.3,
    bodyH: .46,
    legLen: .44,
    headR: .27,
    snout: .22,
    tail: Tail.long,
    main: Color(0xFF6E7A92),
    belly: Color(0xFF8C98B0),
    accent: Color(0xFF5A6478),
    wear: Wear.collar,
    wearC: Color(0xFFFFD23F),
  ),
  Breed(
    'Peaches',
    'Boxer',
    bodyLen: .95,
    bodyH: .46,
    legLen: .3,
    headR: .26,
    snout: .08,
    tail: Tail.nub,
    mask: true,
    blaze: true,
    main: Color(0xFFD9944A),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF2E2622),
  ),
  Breed.wiener(
    'Slinky',
    bodyLen: 2.35,
    main: Color(0xFFF0D8A8),
    belly: Color(0xFFFFF0D0),
    accent: Color(0xFFD4B07A),
    wear: Wear.sweater,
    wearC: Color(0xFF3FA9F5),
  ),
  // World 5: Pumpkin Orchard.
  Breed(
    'Cookie',
    'Cavalier',
    bodyLen: .8,
    bodyH: .4,
    legLen: .18,
    headR: .25,
    snout: .09,
    ears: Ears.long,
    tail: Tail.fluffy,
    patches: true,
    longHair: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFC8642E),
  ),
  Breed(
    'Sesame',
    'Schnauzer',
    bodyLen: .8,
    bodyH: .42,
    legLen: .22,
    headR: .23,
    snout: .17,
    tail: Tail.nub,
    beard: true,
    main: Color(0xFF8A8A98),
    belly: Color(0xFFE0E0E8),
    accent: Color(0xFF6A6A78),
  ),
  Breed(
    'Cinnamon',
    'Irish Setter',
    bodyLen: 1.05,
    bodyH: .4,
    legLen: .3,
    headR: .23,
    snout: .2,
    ears: Ears.long,
    tail: Tail.fluffy,
    longHair: true,
    main: Color(0xFFB5462A),
    belly: Color(0xFFC85E3A),
    accent: Color(0xFF9E3A22),
  ),
  Breed(
    'Cocoa',
    'Rottweiler',
    bodyLen: 1.05,
    bodyH: .5,
    legLen: .28,
    headR: .28,
    snout: .14,
    tail: Tail.nub,
    brows: true,
    main: Color(0xFF2A2224),
    belly: Color(0xFFC0702E),
    accent: Color(0xFF2A2224),
    wear: Wear.collar,
    wearC: Color(0xFFFF5FA2),
  ),
  Breed.wiener(
    'Corndog',
    bodyLen: 2.05,
    main: Color(0xFFD8902E),
    belly: Color(0xFFF2BE68),
    accent: Color(0xFFB8701E),
    wear: Wear.bandana,
    wearC: Color(0xFF7B6CFF),
  ),
  Breed(
    'Crumpet',
    'Papillon',
    bodyLen: .62,
    bodyH: .34,
    legLen: .17,
    headR: .2,
    snout: .1,
    ears: Ears.huge,
    tail: Tail.fluffy,
    patches: true,
    blaze: true,
    longHair: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF9A5A34),
    head: Color(0xFF9A5A34),
  ),
  Breed(
    'Chestnut',
    'Doberman',
    bodyLen: 1.0,
    bodyH: .38,
    legLen: .36,
    headR: .22,
    snout: .22,
    ears: Ears.pointy,
    tail: Tail.nub,
    brows: true,
    main: Color(0xFF7A3A28),
    belly: Color(0xFFD08A4A),
    accent: Color(0xFF7A3A28),
  ),
  Breed(
    'Blackberry',
    'Black Lab',
    bodyLen: 1.05,
    legLen: .28,
    headR: .25,
    snout: .18,
    main: Color(0xFF2B2730),
    belly: Color(0xFF3C3642),
    accent: Color(0xFF2B2730),
    wear: Wear.bandana,
    wearC: Color(0xFFFFD23F),
  ),
  Breed(
    'Nutmeg',
    'Jack Russell',
    bodyLen: .78,
    bodyH: .38,
    legLen: .2,
    headR: .22,
    snout: .14,
    patches: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFC8823E),
  ),
  Breed.wiener(
    'Pumpernickel',
    spots: true,
    brows: true,
    main: Color(0xFF2E2A34),
    belly: Color(0xFFC9813F),
    accent: Color(0xFFA8A8BC),
    ear: Color(0xFF2E2A34),
    wear: Wear.bow,
    wearC: Color(0xFF9F8CFF),
  ),
  // World 6: Snowball Hills.
  Breed(
    'Fondue',
    'Saint Bernard',
    bodyLen: 1.25,
    bodyH: .56,
    legLen: .3,
    headR: .32,
    snout: .14,
    tail: Tail.fluffy,
    saddle: true,
    blaze: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFB85A2E),
    head: Color(0xFFB85A2E),
    wear: Wear.collar,
  ),
  Breed(
    'Snowcone',
    'Malamute',
    bodyLen: 1.15,
    bodyH: .5,
    legLen: .3,
    headR: .28,
    snout: .15,
    ears: Ears.pointy,
    tail: Tail.fluffy,
    fluffy: true,
    mask: true,
    blaze: true,
    main: Color(0xFF5E5866),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFFFFFFF),
  ),
  Breed(
    'Pebbles',
    'Australian Shepherd',
    bodyLen: .95,
    legLen: .26,
    headR: .24,
    snout: .17,
    tail: Tail.nub,
    spots: true,
    blaze: true,
    longHair: true,
    main: Color(0xFFAAB6CA),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF3A3F52),
  ),
  Breed(
    'Caramel',
    'Sheltie',
    bodyLen: .8,
    bodyH: .4,
    legLen: .22,
    headR: .21,
    snout: .19,
    tail: Tail.fluffy,
    fluffy: true,
    blaze: true,
    main: Color(0xFFD08A3C),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFB87030),
  ),
  Breed.wiener(
    'Marshmallow',
    longHair: true,
    main: Color(0xFFF8EAD6),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFE4CBA8),
    wear: Wear.sweater,
  ),
  Breed(
    'Wonton',
    'Pekingese',
    bodyLen: .62,
    bodyH: .38,
    legLen: .1,
    headR: .24,
    snout: .04,
    ears: Ears.long,
    tail: Tail.fluffy,
    fluffy: true,
    longHair: true,
    mask: true,
    main: Color(0xFFE8B878),
    belly: Color(0xFFF5D8A8),
    accent: Color(0xFF3A2A22),
  ),
  Breed(
    'Gravy',
    'Bloodhound',
    bodyLen: 1.15,
    bodyH: .46,
    legLen: .28,
    headR: .28,
    snout: .22,
    ears: Ears.long,
    saddle: true,
    main: Color(0xFFB8622E),
    belly: Color(0xFFCC7A40),
    accent: Color(0xFF3A2420),
    ear: Color(0xFF9E5024),
  ),
  Breed(
    'Earl Grey',
    'Weimaraner',
    bodyLen: 1.05,
    bodyH: .4,
    legLen: .32,
    headR: .23,
    snout: .22,
    main: Color(0xFFA8A4AC),
    belly: Color(0xFFC2BEC6),
    accent: Color(0xFF908C94),
    wear: Wear.collar,
    wearC: Color(0xFFFF5FA2),
  ),
  Breed(
    'Gumdrop',
    'Bull Terrier',
    bodyLen: .9,
    bodyH: .48,
    legLen: .22,
    headR: .27,
    snout: .2,
    ears: Ears.pointy,
    patches: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF3A3236),
  ),
  Breed.wiener(
    'Frankfurter',
    beard: true,
    main: Color(0xFFB8603A),
    belly: Color(0xFFD48C5C),
    accent: Color(0xFF8A3A18),
    wear: Wear.collar,
    wearC: Color(0xFF3DBE6A),
  ),
  // World 7: Cactus Canyon.
  Breed(
    'Bao',
    'Chow Chow',
    bodyLen: .9,
    bodyH: .5,
    legLen: .2,
    headR: .29,
    snout: .07,
    ears: Ears.pointy,
    tail: Tail.curl,
    fluffy: true,
    main: Color(0xFFF2DDB4),
    belly: Color(0xFFFFF1D6),
    accent: Color(0xFFE2C496),
  ),
  Breed(
    'Butterscotch',
    'Goldendoodle',
    bodyLen: 1.0,
    bodyH: .46,
    legLen: .26,
    headR: .27,
    snout: .1,
    tail: Tail.fluffy,
    fluffy: true,
    main: Color(0xFFE8B478),
    belly: Color(0xFFF2CFA0),
    accent: Color(0xFFD99A58),
    wear: Wear.bandana,
    wearC: Color(0xFF22B8CF),
  ),
  Breed(
    'Snickerdoodle',
    'Labradoodle',
    bodyLen: 1.0,
    bodyH: .46,
    legLen: .26,
    headR: .27,
    snout: .1,
    tail: Tail.fluffy,
    fluffy: true,
    main: Color(0xFF8A5A3A),
    belly: Color(0xFFA87250),
    accent: Color(0xFF704428),
    wear: Wear.collar,
    wearC: Color(0xFF22B8CF),
  ),
  Breed(
    'Biscotti',
    'Springer Spaniel',
    bodyLen: .95,
    legLen: .26,
    headR: .24,
    snout: .17,
    ears: Ears.long,
    tail: Tail.nub,
    patches: true,
    longHair: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF6A3A24),
  ),
  Breed.wiener(
    'Burrito',
    patches: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFC8823E),
    ear: Color(0xFFC8823E),
    wear: Wear.bandana,
    wearC: Color(0xFFFFC928),
  ),
  Breed(
    'Tater Tot',
    'Cardigan Corgi',
    bodyLen: 1.1,
    bodyH: .44,
    legLen: .15,
    headR: .25,
    snout: .15,
    ears: Ears.pointy,
    tail: Tail.fluffy,
    blaze: true,
    brows: true,
    main: Color(0xFF2E2622),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF2E2622),
    head: Color(0xFF2E2622),
  ),
  Breed(
    'Cheerio',
    'Pit Bull',
    bodyLen: .95,
    bodyH: .5,
    legLen: .26,
    headR: .28,
    snout: .14,
    brindle: true,
    blaze: true,
    main: Color(0xFFB8814E),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF5A3A28),
    wear: Wear.bandana,
    wearC: Color(0xFF9F8CFF),
  ),
  Breed(
    'Pistachio',
    'Keeshond',
    bodyLen: .85,
    bodyH: .48,
    legLen: .2,
    headR: .25,
    snout: .12,
    ears: Ears.pointy,
    tail: Tail.curl,
    fluffy: true,
    saddle: true,
    main: Color(0xFFB4B4AC),
    belly: Color(0xFFE8E8E0),
    accent: Color(0xFF4A4A4A),
  ),
  Breed(
    'Sushi',
    'Shiba Inu',
    ears: Ears.pointy,
    tail: Tail.curl,
    brows: true,
    main: Color(0xFF2E2622),
    belly: Color(0xFFF5E6D0),
    accent: Color(0xFF2E2622),
    wear: Wear.bandana,
    wearC: Color(0xFFE8343F),
  ),
  Breed.wiener(
    'Tamale',
    longHair: true,
    bodyLen: 2.1,
    main: Color(0xFF6A3A24),
    belly: Color(0xFF8E5838),
    accent: Color(0xFF4A2414),
    wear: Wear.bandana,
    wearC: Color(0xFFFF6B2C),
  ),
  // World 8: Mushroom Woods.
  Breed(
    'Hazelnut',
    'Vizsla',
    bodyLen: 1.0,
    bodyH: .4,
    legLen: .32,
    headR: .22,
    snout: .2,
    tail: Tail.long,
    main: Color(0xFFC8703A),
    belly: Color(0xFFD88A50),
    accent: Color(0xFFB0602E),
  ),
  Breed(
    'Lollipop',
    'Toy Poodle',
    bodyLen: .66,
    bodyH: .38,
    legLen: .2,
    headR: .21,
    snout: .12,
    ears: Ears.long,
    tail: Tail.fluffy,
    fluffy: true,
    pompoms: true,
    main: Color(0xFFF2B880),
    belly: Color(0xFFF8D2A8),
    accent: Color(0xFFE8A060),
  ),
  Breed(
    'Olive',
    'Poodle',
    bodyLen: .95,
    legLen: .34,
    headR: .24,
    snout: .17,
    ears: Ears.long,
    tail: Tail.fluffy,
    fluffy: true,
    pompoms: true,
    main: Color(0xFF34303E),
    belly: Color(0xFF443E50),
    accent: Color(0xFF34303E),
    wear: Wear.collar,
    wearC: Color(0xFFFF5FA2),
  ),
  Breed(
    'Raisin',
    'Pug',
    snout: .06,
    ears: Ears.round,
    tail: Tail.curl,
    mask: true,
    main: Color(0xFF34303A),
    belly: Color(0xFF444050),
    accent: Color(0xFF1E1A22),
    wear: Wear.bandana,
    wearC: Color(0xFFFFD23F),
  ),
  Breed.wiener('Truffle', brows: true, main: Color(0xFFB8988C), belly: Color(0xFFDCC4B4), accent: Color(0xFF9A7A70), wear: Wear.bow),
  Breed(
    'Mango',
    'Basenji',
    bodyLen: .85,
    bodyH: .38,
    legLen: .28,
    headR: .21,
    snout: .15,
    ears: Ears.huge,
    tail: Tail.curl,
    blaze: true,
    main: Color(0xFFC8682E),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFFFB3A0),
  ),
  Breed(
    'Snowflake',
    'Pomeranian',
    bodyLen: .6,
    bodyH: .4,
    legLen: .13,
    headR: .22,
    snout: .07,
    ears: Ears.pointy,
    tail: Tail.curl,
    fluffy: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFEAF4FF),
    wear: Wear.bow,
    wearC: Color(0xFF3FA9F5),
  ),
  Breed(
    'Brownie',
    'Chihuahua',
    bodyLen: .6,
    bodyH: .32,
    legLen: .18,
    headR: .2,
    snout: .08,
    ears: Ears.huge,
    tail: Tail.fluffy,
    longHair: true,
    brows: true,
    main: Color(0xFF5E3A2C),
    belly: Color(0xFFC8946A),
    accent: Color(0xFFFFB3A0),
    wear: Wear.sweater,
    wearC: Color(0xFFFF5FA2),
  ),
  Breed(
    'Ramen',
    'Afghan Hound',
    bodyLen: 1.05,
    bodyH: .44,
    legLen: .36,
    headR: .2,
    snout: .22,
    ears: Ears.long,
    tail: Tail.curl,
    longHair: true,
    fluffy: true,
    main: Color(0xFFEAC994),
    belly: Color(0xFFF6E0B8),
    accent: Color(0xFFCFA66A),
    head: Color(0xFFCFA66A),
  ),
  Breed.wiener(
    'Spaghetti',
    brows: true,
    main: Color(0xFF6E7486),
    belly: Color(0xFFD09A60),
    accent: Color(0xFF4E5466),
    wear: Wear.sweater,
    wearC: Color(0xFFFFC928),
  ),
  // World 9: Candy Clouds.
  Breed(
    'Gumball',
    'Havanese',
    bodyLen: .72,
    bodyH: .42,
    legLen: .16,
    headR: .24,
    snout: .08,
    ears: Ears.long,
    tail: Tail.curl,
    fluffy: true,
    longHair: true,
    main: Color(0xFFD8C2AE),
    belly: Color(0xFFF5EEE6),
    accent: Color(0xFFB09A88),
    wear: Wear.bow,
    wearC: Color(0xFFFF5FA2),
  ),
  Breed(
    'Marzipan',
    'Whippet',
    bodyLen: .95,
    bodyH: .32,
    legLen: .32,
    headR: .19,
    snout: .19,
    tail: Tail.long,
    patches: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFD8A878),
    wear: Wear.collar,
    wearC: Color(0xFF7B6CFF),
  ),
  Breed(
    'Sundae',
    'Spotty mutt',
    bodyLen: .9,
    legLen: .24,
    headR: .25,
    snout: .14,
    patches: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF2E2A30),
    wear: Wear.bandana,
  ),
  Breed(
    'Taffy',
    'Australian Shepherd',
    bodyLen: .95,
    legLen: .26,
    headR: .24,
    snout: .17,
    tail: Tail.nub,
    spots: true,
    blaze: true,
    longHair: true,
    main: Color(0xFFE2B49C),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF9A4A2E),
  ),
  Breed.wiener(
    'Bubblegum',
    patches: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF2E2420),
    ear: Color(0xFF2E2420),
    wear: Wear.bow,
    wearC: Color(0xFFFF5FA2),
  ),
  Breed(
    'Sherbet',
    'Collie',
    bodyLen: 1.05,
    bodyH: .44,
    legLen: .3,
    headR: .22,
    snout: .24,
    tail: Tail.fluffy,
    fluffy: true,
    blaze: true,
    main: Color(0xFFD8963E),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFB87632),
  ),
  Breed(
    'Macaron',
    'French Bulldog',
    bodyLen: .75,
    bodyH: .44,
    snout: .05,
    ears: Ears.bat,
    tail: Tail.nub,
    main: Color(0xFFF2DEC0),
    belly: Color(0xFFFFF4E4),
    accent: Color(0xFFFFC0C8),
    wear: Wear.bow,
    wearC: Color(0xFFFF8FB1),
  ),
  Breed(
    'Pancake',
    'Golden Retriever',
    bodyLen: 1.05,
    legLen: .3,
    tail: Tail.fluffy,
    fluffy: true,
    main: Color(0xFFF6E2B8),
    belly: Color(0xFFFFF2D8),
    accent: Color(0xFFE8C88E),
    wear: Wear.bandana,
    wearC: Color(0xFF3DBE6A),
  ),
  Breed(
    'Gingersnap',
    'Husky',
    ears: Ears.pointy,
    tail: Tail.curl,
    mask: true,
    blaze: true,
    main: Color(0xFFC8703A),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFFFFFFF),
  ),
  Breed.wiener(
    'Cannoli',
    beard: true,
    main: Color(0xFFE0C088),
    belly: Color(0xFFF5E2B8),
    accent: Color(0xFFC0A068),
    wear: Wear.bow,
    wearC: Color(0xFF22B8CF),
  ),
  // World 10: Starlight Skyway.
  Breed(
    'Moon Pie',
    'Dalmatian',
    legLen: .3,
    spots: true,
    main: Color(0xFFFFFFFF),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFF8A4A2E),
    wear: Wear.collar,
    wearC: Color(0xFF3FA9F5),
  ),
  Breed(
    'Blueberry',
    'Blue Heeler',
    bodyLen: .9,
    bodyH: .44,
    legLen: .24,
    headR: .24,
    snout: .16,
    ears: Ears.pointy,
    tail: Tail.fluffy,
    spots: true,
    blaze: true,
    main: Color(0xFF7A8AA4),
    belly: Color(0xFFE8ECF4),
    accent: Color(0xFF3A4458),
  ),
  Breed(
    'Nougat',
    'Leonberger',
    bodyLen: 1.25,
    bodyH: .56,
    legLen: .3,
    headR: .3,
    snout: .14,
    tail: Tail.fluffy,
    fluffy: true,
    mask: true,
    main: Color(0xFFC8903E),
    belly: Color(0xFFE0B068),
    accent: Color(0xFF3A2A22),
  ),
  Breed(
    "S'mores",
    'Corgi mix',
    bodyLen: 1.0,
    bodyH: .44,
    legLen: .15,
    headR: .25,
    snout: .14,
    tail: Tail.up,
    patches: true,
    blaze: true,
    main: Color(0xFF6A4632),
    belly: Color(0xFFFFF4E4),
    accent: Color(0xFF2E2622),
    wear: Wear.bandana,
    wearC: Color(0xFFFF6B2C),
  ),
  Breed.wiener(
    'Linguine',
    longHair: true,
    brows: true,
    main: Color(0xFF2A2228),
    belly: Color(0xFFC07A3A),
    accent: Color(0xFF1C1418),
    wear: Wear.collar,
    wearC: Color(0xFFFFD23F),
  ),
  Breed(
    'Nori',
    'Scottie',
    bodyLen: .8,
    bodyH: .42,
    legLen: .14,
    headR: .24,
    snout: .16,
    ears: Ears.pointy,
    beard: true,
    main: Color(0xFF2E2A34),
    belly: Color(0xFF4A4452),
    accent: Color(0xFF2E2A34),
    wear: Wear.bandana,
  ),
  Breed(
    'Cheesecake',
    'Airedale',
    bodyLen: .95,
    bodyH: .44,
    legLen: .32,
    headR: .24,
    snout: .2,
    saddle: true,
    beard: true,
    main: Color(0xFFC8904E),
    belly: Color(0xFFE2B47A),
    accent: Color(0xFF2E2622),
  ),
  Breed(
    'Meringue',
    'Great Pyrenees',
    bodyLen: 1.2,
    bodyH: .56,
    legLen: .3,
    headR: .3,
    snout: .14,
    tail: Tail.fluffy,
    fluffy: true,
    main: Color(0xFFFFFDF6),
    belly: Color(0xFFFFFFFF),
    accent: Color(0xFFF0E2CC),
    wear: Wear.bow,
    wearC: Color(0xFF9F8CFF),
  ),
  Breed(
    'Tiramisu',
    'Scruffy mutt',
    bodyLen: .9,
    bodyH: .44,
    legLen: .24,
    headR: .25,
    snout: .15,
    patches: true,
    beard: true,
    main: Color(0xFFC2B29C),
    belly: Color(0xFFE6DACA),
    accent: Color(0xFF6A5444),
    wear: Wear.collar,
    wearC: Color(0xFFE8343F),
  ),
  Breed.wiener('Hot Dog', bodyLen: 2.4, main: Color(0xFFC0582C), belly: Color(0xFFE08A54), accent: Color(0xFF8A3A18), wear: Wear.crown),
];

/// The dog stage n brings home (clamped to the list).
Breed breedAt(int i) => breeds[i.clamp(0, breeds.length - 1)];

/// The wiener dog bosses: stage 5 and stage 10 of every world (index into [breeds]).
final bossBreed = [for (var n = 4; n < 100; n += 5) n];

enum DogPose { idle, walk, sit, hop, sleep, wiggle, dizzy, happy, wet }

/// Roughly the box a standing dog fills, in tile units around its feet (facing
/// right; mirror it for facing -1). Good for layout and hit tests.
Rect dogBounds(Breed b) {
  final r = b.headR;
  final up = switch (b.ears) {
    Ears.pointy => r * .75,
    Ears.huge => r * 1.15,
    Ears.bat => r * .85,
    Ears.round => r * .05,
    _ => b.pompoms ? r * .55 : 0.0,
  };
  final hat = switch (b.wear) {
    Wear.crown => r * .75,
    Wear.bow => r * .25,
    _ => 0.0,
  };
  final top = -(b.legLen + b.bodyH + r * .5 + r * .95 + math.max(up, hat));
  final back = switch (b.tail) {
    Tail.curl => .08,
    Tail.up => .2,
    Tail.fluffy => .36,
    Tail.nub => .06,
    Tail.long => .44,
  };
  return Rect.fromLTRB(-b.bodyLen / 2 - back, top, b.bodyLen / 2 + r * .85 + b.snout + .02, 0);
}

double _frac(double x) => x - x.floorToDouble();

Color _shade(Color c, double k) => Color.lerp(c, const Color(0xFF2A1846), k)!;

bool _dark(Color c) => c.computeLuminance() < .2;

/// Draws a dog standing at the origin (feet center; canvas y grows downward, so
/// up is negative), facing right unless [facing] is -1. Sizes in tile units.
/// [dirt] 0..1 draws cartoon mud/poop splotches (for the bath scene).
void paintDog(Canvas c, Breed b, {DogPose pose = DogPose.idle, double t = 0, int facing = 1, double dirt = 0}) {
  c.save();
  if (facing < 0) c.scale(-1, 1);
  _Dog(b, pose, t, dirt.clamp(0.0, 1.0)).paint(c);
  c.restore();
}

class _Dog {
  final Breed b;
  final DogPose pose;
  final double t, dirt;
  _Dog(this.b, this.pose, this.t, this.dirt);

  bool get wet => pose == DogPose.wet;
  bool get sleep => pose == DogPose.sleep;
  bool get sit => pose == DogPose.sit;
  bool get fluffy => b.fluffy && !wet;
  bool get long => b.bodyLen > 1.6;
  Color get headC => b.head ?? b.main;
  bool get droopy => b.ears == Ears.floppy || b.ears == Ears.long || b.ears == Ears.round;
  Color get earC => b.ear ?? (droopy ? b.accent : headC);
  double get legW => (b.bodyH * .27).clamp(.075, .12);
  double get bodyH => b.fluffy && wet ? b.bodyH * .86 : b.bodyH;
  bool get blink => (pose == DogPose.idle || pose == DogPose.walk || pose == DogPose.sit) && _frac(t / 3.3) > .955;

  double get wag => switch (pose) {
    DogPose.idle => math.sin(t * 6) * .22,
    DogPose.walk => math.sin(t * 8) * .25,
    DogPose.sit => math.sin(t * 5) * .2,
    DogPose.hop => math.sin(t * 14) * .35,
    DogPose.sleep => math.sin(t * 1.2) * .04,
    DogPose.wiggle => math.sin(t * 22) * .7,
    DogPose.dizzy => math.sin(t * 3) * .2,
    DogPose.happy => math.sin(t * 18) * .6,
    DogPose.wet => .7 + math.sin(t * 2) * .05,
  };

  void paint(Canvas c) {
    final leg = b.legLen, l = b.bodyLen, h = bodyH;
    // Hop height, bounces and tilts of the body.
    var lift = 0.0, tilt = 0.0;
    if (pose == DogPose.hop) {
      final k = math.sin(_frac(t * 1.5) * math.pi);
      lift = k * .34;
      tilt = -math.cos(_frac(t * 1.5) * math.pi) * .14;
    } else if (pose == DogPose.happy) {
      lift = math.sin(t * 9).abs() * .05;
    } else if (pose == DogPose.walk) {
      lift = math.sin(t * 20).abs() * .015;
    } else if (pose == DogPose.idle) {
      lift = math.sin(t * 3) * .008;
    }

    // Shadow on the ground.
    final sw = (l + b.headR) * (1 - lift * 1.2);
    c.drawOval(Rect.fromCenter(center: Offset(sleep ? l * .08 : 0, 0), width: sw, height: .1 * (1 - lift)), fill(const Color(0x22000000)));

    if (sit) {
      _paintSitting(c);
      return;
    }

    final bot = sleep ? 0.0 : -leg + .03;
    final top = bot - h * (sleep ? 1.04 : 1) * (sleep ? 1 + math.sin(t * 2) * .03 : 1);
    c.save();
    c.translate(0, -lift);
    if (tilt != 0) _rotateAbout(c, Offset(0, (top + bot) / 2), tilt);
    if (pose == DogPose.wiggle) {
      _rotateAbout(c, Offset(l / 2, bot), math.sin(t * 22) * .06);
      c.translate(math.sin(t * 22) * .015, 0);
    }
    if (pose == DogPose.dizzy) _rotateAbout(c, Offset(0, bot), math.sin(t * 4) * .04);

    // Legs (far side first, a little darker).
    if (!sleep) {
      final xs = [-l / 2 + legW * .9 + .03, l / 2 - legW * .9 - .03];
      for (final far in [true, false]) {
        for (var i = 0; i < 2; i++) {
          var swing = 0.0;
          if (pose == DogPose.walk) {
            swing = math.sin(t * 10 + (i == 0 ? math.pi : 0) + (far ? math.pi : 0)) * (long ? .55 : .42);
          } else if (pose == DogPose.hop) {
            swing = (i == 0 ? .5 : -.55) * math.sin(_frac(t * 1.5) * math.pi);
          } else if (pose == DogPose.happy) {
            swing = i == 1 && !far ? -.25 - math.sin(t * 9).abs() * .2 : 0;
          }
          _leg(c, Offset(xs[i] + (far ? .05 : 0), bot - .06), .06 - bot, swing, far, i == 0);
        }
      }
    }
    final tailFirst = b.tail != Tail.curl || wet || sleep;
    if (tailFirst) _tail(c, top, bot);
    _body(c, top, bot);
    if (!tailFirst) _tail(c, top, bot);
    if (sleep) {
      // Front paws tucked under the chin.
      for (final dx in [.0, .1]) {
        c.drawOval(
          Rect.fromCenter(center: Offset(l / 2 + dx - .02, -.035), width: legW * 1.6, height: .075),
          fill(_shade(b.belly, dx * .4)),
        );
      }
    }

    // Head.
    final r = b.headR;
    var hx = l / 2 - r * .15, hy = top - r * .45;
    var hRot = 0.0;
    if (long && !sleep) {
      hx = l / 2 + r * .05;
      hy = top - r * .55;
    }
    if (sleep) {
      hx = l / 2 + r * .25;
      hy = -r * .85;
      hRot = .12;
    }
    if (pose == DogPose.walk) hy += math.sin(t * 20).abs() * .015;
    if (pose == DogPose.dizzy) hRot = math.sin(t * 5) * .16;
    if (pose == DogPose.happy) hRot = -.08 + math.sin(t * 9) * .05;
    if (pose == DogPose.hop) hRot = -.1;
    if (pose == DogPose.wet) hRot = .1;
    if (pose == DogPose.idle) hRot = math.sin(t * 1.3) * .03;
    if (long && !sleep) {
      // A proud little neck lifts the wiener dog's head.
      c.drawLine(
        Offset(l / 2 - h * .45, top + h * .45),
        Offset(hx - r * .25, hy + r * .2),
        stroke(b.main, h * .75)..strokeCap = StrokeCap.round,
      );
      c.drawLine(Offset(l / 2 - h * .1, top + h * .7), Offset(hx + r * .05, hy + r * .55), stroke(b.belly, h * .3));
    }
    c.save();
    c.translate(hx, hy);
    c.rotate(hRot);
    _head(c);
    c.restore();
    c.restore();
    _effects(c, Offset(hx, hy - lift), top - lift, bot - lift);
  }

  void _rotateAbout(Canvas c, Offset p, double a) {
    c.translate(p.dx, p.dy);
    c.rotate(a);
    c.translate(-p.dx, -p.dy);
  }

  void _leg(Canvas c, Offset hip, double len, double swing, bool far, bool back) {
    c.save();
    c.translate(hip.dx, hip.dy);
    c.rotate(swing);
    final col = far ? _shade(b.main, .14) : b.main;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-legW / 2, 0, legW, len), Radius.circular(legW / 2)), fill(col));
    if (b.pompoms) {
      final pc = far ? _shade(b.main, .14) : b.main;
      c.drawOval(Rect.fromCenter(center: Offset(legW * .25, len - legW * .3), width: legW * 1.4, height: legW * .75), fill(pc));
      c.drawCircle(Offset(0, len * .62), legW * .95, fill(pc));
      c.drawCircle(Offset(legW * .3, len * .62 - legW * .35), legW * .3, fill(const Color(0x55FFFFFF)));
    } else {
      final paw = b.belly == b.main ? _shade(b.main, .05) : b.belly;
      c.drawOval(
        Rect.fromCenter(center: Offset(legW * .25, len - legW * .3), width: legW * 1.5, height: legW * .8),
        fill(far ? _shade(paw, .14) : paw),
      );
    }
    if (b.spots && !far) c.drawCircle(Offset(0, len * .35), legW * .3, fill(b.accent));
    _mud(c, [Offset(0, len * .55)], legW * .55, Rect.fromLTWH(-legW, 0, legW * 2, len));
    c.restore();
  }

  void _body(Canvas c, double top, double bot, [double? len]) {
    final l = len ?? b.bodyLen, h = bot - top;
    final rect = Rect.fromLTRB(-l / 2, top, l / 2, bot);
    final body = RRect.fromRectAndRadius(rect, Radius.circular(h / 2));
    final main = fill(b.main);
    if (fluffy) {
      // A puffy cloud outline: soft bumps along the back, fluffy pants,
      // belly feathers and a chest ruff.
      final n = math.max(2, (l / (h * .6)).round());
      for (var k = 0; k <= n; k++) {
        c.drawCircle(Offset(-l / 2 + h * .35 + (l - h * .75) * k / n, top + h * .2), h * .26, main);
      }
      c.drawCircle(Offset(-l / 2 + h * .22, top + h * .5), h * .36, main);
      c.drawCircle(Offset(-l / 2 + h * .3, bot - h * .1), h * .24, main);
      for (var k = 0; k < 3; k++) {
        c.drawCircle(Offset(-l * .05 + k * l * .13, bot - h * .08), h * .17, fill(b.belly));
      }
      for (var k = 0; k < 3; k++) {
        c.drawCircle(Offset(l / 2 - h * .02 + k * h * .03, top + h * (.32 + k * .2)), h * .2, fill(b.belly));
      }
    }
    if (wet) {
      // Wet fur hangs in drippy points.
      final n = math.max(3, (l / .14).round());
      for (var k = 0; k < n; k++) {
        final x = -l / 2 + h * .35 + (l - h * .7) * (k + .5) / n;
        final p = Path()
          ..moveTo(x - .045, bot - .04)
          ..lineTo(x + .045, bot - .04)
          ..lineTo(x + .005, bot + .06 + (k % 2) * .025)
          ..close();
        c.drawPath(p, fill(x > 0 ? b.belly : b.main));
      }
    }
    if (b.longHair && !wet) {
      // Feathered fur: a wavy fringe under the belly.
      final n = math.max(3, ((l - h * .8) / .16).round());
      final fw = (l - h * .8) / n;
      for (var k = 0; k < n; k++) {
        final x = -l / 2 + h * .4 + fw * (k + .5);
        c.drawOval(Rect.fromCenter(center: Offset(x, bot - h * .02), width: fw * 1.35, height: h * .46), fill(_shade(b.main, .05)));
      }
    }
    c.drawRRect(body, main);
    c.save();
    c.clipRRect(body);
    // Belly and chest.
    c.drawOval(Rect.fromLTRB(-l * .4, bot - h * .3, l * .46, bot + h * .35), fill(b.belly));
    c.drawOval(Rect.fromLTRB(l / 2 - h * .7, top + h * .28, l / 2 + h * .25, bot + h * .1), fill(b.belly));
    if (b.saddle) {
      c.drawOval(Rect.fromLTRB(-l * .62, top - h * .35, l * .28, top + h * .72), fill(b.accent));
    }
    if (b.brindle) {
      for (var k = 0; k < 8; k++) {
        final x = -l * .46 + k * l * .125 + h * .1;
        c.drawLine(
          Offset(x, top + h * .04),
          Offset(x - h * .2, top + h * .7),
          stroke(b.accent.withAlpha(110), h * .075)..strokeCap = StrokeCap.round,
        );
      }
    }
    if (b.patches) {
      c.drawOval(Rect.fromCenter(center: Offset(-l * .2, top + h * .22), width: l * .42, height: h * .8), fill(b.accent));
      c.drawOval(Rect.fromCenter(center: Offset(l * .2, top + h * .02), width: l * .2, height: h * .5), fill(b.accent));
    }
    if (b.spots) {
      for (final s in const [
        (-.32, .3, .07),
        (-.12, .16, .055),
        (.12, .32, .06),
        (.3, .18, .045),
        (-.4, .62, .05),
        (-.02, .55, .045),
        (.22, .66, .05),
        (.02, .04, .04),
      ]) {
        c.drawCircle(Offset(l * s.$1, top + h * s.$2), s.$3, fill(b.accent));
      }
    }
    if (b.wear == Wear.sweater) {
      // A cozy stripy sweater around the middle.
      final x0 = long ? -l * .3 : -l * .28, x1 = long ? l * .22 : l * .3;
      c.drawRect(Rect.fromLTRB(x0, top - .1, x1, bot + .1), fill(b.wearC));
      final light = fill(Color.lerp(b.wearC, const Color(0xFFFFFFFF), .6)!);
      for (var k = 1; k < 3; k++) {
        c.drawRect(Rect.fromLTRB(x0, top + h * (k * .3), x1, top + h * (k * .3 + .1)), light);
      }
      for (final x in [x0, x1]) {
        c.drawRect(Rect.fromLTRB(x - .025, top - .1, x + .025, bot + .1), fill(_shade(b.wearC, .2)));
      }
    }
    if (wet) {
      // Damp, flat fur: a few darker streaks.
      for (var k = 0; k < 4; k++) {
        final x = -l * .3 + k * l * .2;
        c.drawLine(Offset(x, top + h * .2), Offset(x - .03, top + h * .55), stroke(const Color(0x22304060), .025));
      }
    }
    // A soft shine on the back.
    c.drawOval(Rect.fromLTRB(-l * .2, top + h * .08, l * .2, top + h * .2), fill(const Color(0x22FFFFFF)));
    _mud(
      c,
      [
        Offset(-l * .2, top + h * .42),
        Offset(l * .16, top + h * .22),
        Offset(l * .3, bot - h * .25),
        if (long) Offset(-l * .38, top + h * .3),
      ],
      h * .2,
      rect.inflate(.05),
    );
    c.restore();
  }

  void _tail(Canvas c, double top, double bot, [double? len, double tip = 0]) {
    final l = len ?? b.bodyLen, h = bot - top;
    final base = Offset(-l / 2 + h * .18, top + h * .22);
    c.save();
    c.translate(base.dx, base.dy);
    var a = -wag + tip;
    if (sleep && b.tail != Tail.curl) a = 1.0;
    c.rotate(a);
    final main = fill(b.main);
    switch (b.tail) {
      case Tail.curl:
        if (wet) {
          // A soggy tail hangs down.
          c.drawPath(
            Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(-.16, .06, -.14, .26),
            stroke(b.main, .07),
          );
          break;
        }
        final rr = b.snout < .1 ? .065 : (b.fluffy ? .12 : .1);
        final ctr = Offset(.02, -rr * .95);
        if (fluffy) {
          for (var k = 0; k < 7; k++) {
            final an = math.pi * .5 + k * math.pi * 1.6 / 6;
            c.drawCircle(ctr + Offset(math.cos(an), math.sin(an)) * rr * 1.05, rr * .55, main);
          }
          c.drawCircle(ctr, rr * .95, main);
          c.drawCircle(ctr + Offset(-rr * .2, -rr * .1), rr * .35, fill(_shade(b.accent, .04)));
        } else {
          c.drawCircle(ctr, rr, stroke(b.main, rr * .85));
          c.drawArc(Rect.fromCircle(center: ctr, radius: rr * .82), math.pi * .7, math.pi * 1.1, false, stroke(b.belly, rr * .3));
        }
      case Tail.up:
        final p = Path()
          ..moveTo(-.04, .03)
          ..quadraticBezierTo(-.2, -.06, -.18, -.27)
          ..quadraticBezierTo(-.13, -.12, .04, -.03)
          ..close();
        c.drawPath(p, main);
        c.drawCircle(const Offset(-.175, -.25), .035, fill(b.belly == b.main ? b.main : b.belly));
      case Tail.fluffy:
        if (b.pompoms && !wet) {
          c.drawLine(Offset.zero, const Offset(-.16, -.2), stroke(b.main, .05));
          c.drawCircle(const Offset(-.19, -.25), .11, main);
          c.drawCircle(const Offset(-.16, -.29), .04, fill(const Color(0x55FFFFFF)));
          break;
        }
        c.save();
        c.rotate(-.55);
        final len = wet ? .3 : .4, wid = wet ? .07 : .13;
        final plume = Path()
          ..moveTo(0, -wid * .35)
          ..quadraticBezierTo(-len * .55, -wid * 1.1, -len, -wid * .1)
          ..quadraticBezierTo(-len * .6, wid * 1.0, 0, wid * .5)
          ..close();
        c.drawPath(plume, main);
        if (fluffy) {
          for (var k = 1; k < 4; k++) {
            c.drawCircle(Offset(-len * k / 4, wid * .45), wid * .4, main);
          }
        }
        c.drawCircle(Offset(-len * .93, -wid * .1), wid * .42, fill(b.belly == b.main ? b.accent : b.belly));
        c.restore();
      case Tail.nub:
        c.drawCircle(const Offset(-.02, 0), .06, main);
      case Tail.long:
        final p = Path()
          ..moveTo(.02, -.035)
          ..quadraticBezierTo(-.25, -.08, -.44, -.2)
          ..quadraticBezierTo(-.26, -.02, .02, .035)
          ..close();
        c.drawPath(p, main);
    }
    c.restore();
  }

  void _paintSitting(Canvas c) {
    final h = bodyH, leg = b.legLen, r = b.headR;
    final l = long ? b.bodyLen : math.min(b.bodyLen, h * 1.9);
    final a = long ? math.asin(((leg + h * .45) / (l - h * .4)).clamp(0.0, .62)) : .78;
    final pivot = Offset(-l / 2 + h * .45, 0);
    // Body frame: the bottom sits on the floor, tipped up around the bum.
    Offset map(Offset p) {
      final d = p - pivot;
      final ca = math.cos(-a), sa = math.sin(-a);
      return pivot + Offset(d.dx * ca - d.dy * sa, d.dx * sa + d.dy * ca);
    }

    final shoulder = map(Offset(l / 2 - legW * .9 - .03, -.06));
    // Front legs, straight down to the floor.
    for (final far in [true, false]) {
      _leg(c, shoulder + Offset(far ? .05 : 0, 0), -shoulder.dy, 0, far, false);
    }
    c.save();
    _rotateAbout(c, pivot, -a);
    final top = -h;
    if (b.tail == Tail.curl && !wet) {
      _body(c, top, 0, l);
      _tail(c, top, 0, l, long ? 0 : a * .9);
    } else {
      _tail(c, top, 0, l, long ? 0 : a * .9);
      _body(c, top, 0, l);
    }
    c.restore();
    // Back haunch and paw.
    final haunch = Offset(-l / 2 + h * .55 + (long ? .2 : 0), -h * .36);
    c.drawOval(
      Rect.fromCenter(center: haunch + Offset(h * .35, h * .33), width: h * .55, height: legW * 1.1),
      fill(b.belly == b.main ? _shade(b.main, .05) : b.belly),
    );
    c.drawCircle(haunch, h * .36, fill(b.main));
    if (b.saddle) {
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCircle(center: haunch, radius: h * .36)));
      c.drawCircle(haunch + Offset(-h * .2, -h * .3), h * .3, fill(b.accent));
      c.restore();
    }
    if (b.patches) {
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCircle(center: haunch, radius: h * .36)));
      c.drawCircle(haunch + Offset(-h * .15, -h * .2), h * .32, fill(b.accent));
      c.restore();
    }
    if (b.spots) c.drawCircle(haunch + Offset(h * .08, -h * .05), .045, fill(b.accent));
    final head = map(Offset(l / 2 - r * .1, -h - r * (long ? .2 : .45)));
    c.save();
    c.translate(head.dx, head.dy);
    c.rotate(math.sin(t * 1.3) * .04);
    _head(c);
    c.restore();
    _effects(c, head, -h, 0);
  }

  void _head(Canvas c) {
    final r = b.headR;
    final ew = r * 2.1, eh = r * 1.85;
    final headRect = Rect.fromCenter(center: Offset.zero, width: ew, height: eh);
    final down = wet || sleep;

    // Erect ears sit behind the head; the far one is darker.
    if (!droopy) {
      final spec = switch (b.ears) {
        Ears.pointy => (r * .7, r * 1.0, [-r * .5, r * .02], [-.28, -.08]),
        Ears.bat => (r * .78, r * 1.05, [-r * .52, r * .05], [-.3, .02]),
        _ => (r * .95, r * 1.45, [-r * .48, r * .1], [-.65, .2]),
      };
      for (var k = 0; k < 2; k++) {
        c.save();
        c.translate(spec.$3[k], -r * .5);
        var rot = spec.$4[k];
        if (down) rot -= 1.0;
        if (pose == DogPose.happy) rot += math.sin(t * 9 + k) * .06;
        c.rotate(rot);
        _erectEar(c, spec.$1, spec.$2, k == 0);
        c.restore();
      }
    }
    if (b.ears == Ears.round) {
      // Pug ears: little folded flaps, the far one peeking over the top.
      c.save();
      c.translate(-r * .45, -r * .72);
      c.rotate(-.5);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: r * .62, height: r * .42), fill(_shade(earC, .1)));
      c.restore();
    }
    if (fluffy) {
      // Fluffy cheeks and neck ruff.
      for (var k = 0; k < 7; k++) {
        final an = math.pi * .45 + k * math.pi * .14;
        c.drawCircle(Offset(math.cos(an) * r * .9, math.sin(an) * r * .8), r * .28, fill(k < 2 ? b.belly : headC));
      }
    }
    if (b.pompoms && !wet) {
      c.drawCircle(Offset(-r * .1, -r * .8), r * .6, fill(headC));
      c.drawCircle(Offset(-r * .55, -r * .6), r * .4, fill(headC));
      c.drawCircle(Offset(r * .3, -r * .68), r * .38, fill(headC));
      c.drawCircle(Offset(-r * .2, -r * 1.1), r * .18, fill(const Color(0x44FFFFFF)));
    }
    c.drawOval(headRect, fill(headC));

    c.save();
    c.clipPath(Path()..addOval(headRect));
    final maskDark = b.mask && _dark(b.accent);
    if (b.mask && !maskDark) {
      // Husky face mask: light cheeks and chin, a light patch over the eyes.
      c.drawOval(Rect.fromLTRB(-r * .55, r * .02, r * 1.3, r * 1.2), fill(b.accent));
      c.drawOval(Rect.fromLTRB(r * .05, -r * .42, r * .75, r * .1), fill(b.accent));
    }
    if (b.blaze) {
      final p = Path()
        ..moveTo(r * .18, -r * 1.0)
        ..quadraticBezierTo(r * .5, -r * .9, r * .62, -r * .05)
        ..lineTo(r * .3, r * .1)
        ..quadraticBezierTo(r * .08, -r * .5, r * .18, -r * 1.0)
        ..close();
      c.drawPath(p, fill(b.belly));
    }
    if (b.patches) {
      c.drawOval(Rect.fromCenter(center: Offset(r * .3, -r * .28), width: r * .78, height: r * .72), fill(b.accent));
    }
    if (b.spots) {
      c.drawCircle(Offset(-r * .35, -r * .45), r * .14, fill(b.accent));
      c.drawCircle(Offset(-r * .05, r * .45), r * .11, fill(b.accent));
    }
    if (headC != b.main && !b.mask) {
      // Cheeks in the body color (Bernese rust cheeks, collie white chin).
      c.drawOval(Rect.fromLTRB(-r * .1, r * .25, r * .8, r * 1.0), fill(b.main == b.belly ? b.belly : b.main));
    }
    if (maskDark) {
      // Pug: little forehead wrinkles.
      for (var k = 0; k < 2; k++) {
        c.drawArc(
          Rect.fromCenter(center: Offset(r * .25, -r * (.55 - k * .17)), width: r * .5, height: r * .2),
          math.pi * 1.1,
          math.pi * .8,
          false,
          stroke(_shade(b.main, .3), r * .06),
        );
      }
    }
    _mud(c, [Offset(-r * .4, -r * .2)], r * .28, headRect);
    c.restore();
    if (b.wear == Wear.bandana || b.wear == Wear.collar) _neckWear(c, r);

    // Muzzle.
    final mx1 = r * .95 + b.snout;
    final muzzle = RRect.fromRectAndRadius(Rect.fromLTRB(r * .15, -r * .14, mx1, r * .62), Radius.circular(r * .38));
    final mcol = maskDark ? b.accent : (b.blaze || b.mask || b.belly != b.main ? b.belly : _shade(b.main, -.0));
    c.drawRRect(muzzle, fill(mcol == headC ? Color.lerp(headC, const Color(0xFFFFFFFF), .35)! : mcol));
    if (b.beard) {
      // A wiry beard and bushy brows.
      final bc = b.belly == headC ? Color.lerp(headC, const Color(0xFFFFFFFF), .45)! : b.belly;
      for (var k = 0; k < 4; k++) {
        final x = r * .3 + (mx1 - r * .4) * k / 3;
        c.drawCircle(Offset(x, r * .66 + (k.isOdd ? r * .06 : 0)), r * .2, fill(bc));
      }
      final brow = Path()
        ..moveTo(r * .02, -r * .4)
        ..quadraticBezierTo(r * .4, -r * .7, r * .76, -r * .36)
        ..quadraticBezierTo(r * .4, -r * .46, r * .02, -r * .4)
        ..close();
      c.drawPath(brow, fill(bc));
    }
    if (b.brows) {
      final bc = headC == b.main ? b.belly : b.main;
      c.drawOval(Rect.fromCenter(center: Offset(r * .32, -r * .48), width: r * .3, height: r * .2), fill(bc));
      if (headC != b.main) c.drawOval(Rect.fromLTRB(r * .1, r * .1, r * .45, r * .62), fill(bc));
    }

    // Nose and mouth.
    final nose = Offset(mx1 - r * .1, -r * .05);
    final nw = r * (b.snout < .1 ? .3 : .4);
    c.drawOval(Rect.fromCenter(center: nose, width: nw, height: nw * .75), fill(ink));
    c.drawCircle(nose + Offset(-nw * .12, -nw * .15), nw * .12, fill(const Color(0x66FFFFFF)));
    final mouthY = r * .38;
    final open = pose == DogPose.happy || pose == DogPose.hop || pose == DogPose.wiggle;
    final mx = nose.dx - r * .2;
    if (open) {
      final mr = Rect.fromCenter(center: Offset(mx - r * .15, mouthY), width: r * .55, height: r * .42);
      c.save();
      c.clipRect(Rect.fromLTRB(mr.left - 1, mouthY, mr.right + 1, mr.bottom + 1));
      c.drawOval(mr, fill(const Color(0xFF6A2338)));
      c.drawOval(
        Rect.fromCenter(center: Offset(mx - r * .12, mouthY + r * .2), width: r * .3, height: r * .24),
        fill(const Color(0xFFFF7A96)),
      );
      c.restore();
    } else if (pose == DogPose.dizzy) {
      final p = Path()..moveTo(mx - r * .45, mouthY);
      for (var k = 0; k < 3; k++) {
        p.relativeQuadraticBezierTo(r * .07, (k.isEven ? -1 : 1) * r * .12, r * .15, 0);
      }
      c.drawPath(p, stroke(ink, r * .06));
    } else {
      final p = Path()
        ..moveTo(nose.dx - r * .02, nose.dy + nw * .3)
        ..lineTo(nose.dx - r * .04, mouthY - r * .05)
        ..moveTo(mx - r * .38, mouthY - r * .08)
        ..quadraticBezierTo(mx - r * .2, mouthY + r * .1, nose.dx - r * .04, mouthY - r * .05);
      c.drawPath(p, stroke(ink, r * .06));
      if (wet) {
        // Pouty little tongue tip.
        c.drawOval(
          Rect.fromCenter(center: Offset(mx - r * .14, mouthY + r * .06), width: r * .14, height: r * .12),
          fill(const Color(0xFFFF7A96)),
        );
      }
    }

    // Eye.
    final big = b.snout < .1 ? 1.22 : 1.0;
    final e = Offset(r * .36, -r * .18);
    final ew2 = r * .3 * big, eh2 = r * .36 * big;
    final eyeBg = b.patches ? b.accent : headC;
    final lid = stroke(_dark(eyeBg) && !b.blaze ? const Color(0xFFFFE9C8) : ink, r * .085);
    if (sleep || blink) {
      c.drawArc(Rect.fromCenter(center: e, width: ew2 * 1.1, height: eh2 * .6), .1, math.pi - .2, false, lid);
    } else if (pose == DogPose.happy || pose == DogPose.hop && math.sin(_frac(t * 1.5) * math.pi) > .3) {
      c.drawArc(
        Rect.fromCenter(center: e + Offset(0, eh2 * .15), width: ew2 * 1.15, height: eh2 * .8),
        math.pi + .15,
        math.pi - .3,
        false,
        lid,
      );
    } else if (pose == DogPose.dizzy) {
      final p = Path();
      const turns = 2.2;
      for (var k = 0; k <= 30; k++) {
        final u = k / 30;
        final an = t * 6 + u * turns * math.pi * 2;
        final rad = u * ew2 * .7;
        final pt = e + Offset(math.cos(an) * rad, math.sin(an) * rad);
        k == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
      }
      c.drawCircle(e, ew2 * .72, fill(const Color(0xFFFFFFFF)));
      c.drawPath(p, stroke(ink, r * .05));
    } else {
      if (_dark(eyeBg)) {
        c.drawOval(
          Rect.fromCenter(center: e, width: ew2 * 1.35, height: eh2 * 1.3),
          fill(Color.lerp(eyeBg, const Color(0xFFFFFFFF), .45)!),
        );
      }
      c.drawOval(Rect.fromCenter(center: e, width: ew2, height: eh2), fill(ink));
      c.drawCircle(e + Offset(ew2 * .18, -eh2 * .2), ew2 * .22, fill(const Color(0xFFFFFFFF)));
      c.drawCircle(e + Offset(-ew2 * .15, eh2 * .22), ew2 * .1, fill(const Color(0xCCFFFFFF)));
      if (wet) {
        // Worried little brow.
        c.drawLine(e + Offset(-ew2 * .7, -eh2 * .75), e + Offset(ew2 * .5, -eh2 * .95), stroke(ink, r * .05));
      }
    }
    // Blush.
    c.drawOval(
      Rect.fromCenter(center: Offset(r * .12, r * .22), width: r * .38, height: r * .2),
      fill(pose == DogPose.happy ? const Color(0x99FF6F91) : blush),
    );

    // Droopy ears hang over the side of the head.
    if (droopy && b.ears != Ears.round) {
      final longEar = b.ears == Ears.long;
      final feathered = b.longHair && !wet;
      final w = r * (longEar ? .62 : .66), hh = r * (longEar ? 1.45 : 1.05) * (wet ? 1.08 : 1) * (feathered ? 1.15 : 1);
      c.save();
      c.translate(-r * .32, -r * .62);
      var rot = .12;
      if (wet || sleep) {
        rot = .02;
      } else if (pose == DogPose.walk || pose == DogPose.hop) {
        rot = .15 + math.sin(t * 10) * .18;
      } else if (pose == DogPose.happy || pose == DogPose.wiggle) {
        rot = .2 + math.sin(t * 9) * .15;
      } else if (pose == DogPose.idle) {
        rot = .12 + math.sin(t * 1.3) * .04;
      }
      c.rotate(rot);
      if (b.pompoms && !wet) {
        for (var k = 0; k < 3; k++) {
          c.drawCircle(Offset(k * r * .03, r * .2 + k * r * .38), r * .34, fill(earC));
        }
      } else {
        final p = Path()
          ..moveTo(-w * .3, 0)
          ..cubicTo(-w * .75, hh * .35, -w * .55, hh, 0, hh)
          ..cubicTo(w * .5, hh, w * .6, hh * .3, w * .4, 0)
          ..close();
        c.drawPath(p, fill(earC));
        if (feathered) {
          for (var k = 0; k < 3; k++) {
            c.drawCircle(Offset(-w * .32 + k * w * .32, hh - w * .08 + (k == 1 ? w * .08 : 0)), w * .27, fill(earC));
          }
        }
        if (b.spots) c.drawCircle(Offset(0, hh * .5), w * .18, fill(const Color(0xFFFFFFFF)));
      }
      c.restore();
    } else if (b.ears == Ears.round) {
      c.save();
      c.translate(-r * .1, -r * .78);
      c.rotate(.35);
      final p = Path()
        ..moveTo(-r * .3, 0)
        ..quadraticBezierTo(-r * .05, -r * .35, r * .28, -r * .05)
        ..quadraticBezierTo(r * .3, r * .28, r * .05, r * .3)
        ..close();
      c.drawPath(p, fill(earC));
      c.restore();
    }
    if (b.wear == Wear.bow) _bow(c, r);
    if (b.wear == Wear.crown) _crown(c, r);
  }

  void _neckWear(Canvas c, double r) {
    final col = b.wearC;
    final tuck = sleep ? .7 : 1.0;
    if (b.wear == Wear.bandana) {
      final p = Path()
        ..moveTo(-r * .86, r * .46)
        ..quadraticBezierTo(-r * .1, r * 1.02, r * .7, r * .62)
        ..lineTo(-r * .08, r * (.8 + .95 * tuck))
        ..close();
      c.drawPath(p, fill(col));
      for (final o in [Offset(-r * .3, r * .98), Offset(r * .16, r * .96), Offset(-r * .08, r * (.9 + .5 * tuck))]) {
        c.drawCircle(o, r * .08, fill(const Color(0xBBFFFFFF)));
      }
    } else {
      final band = Path()
        ..moveTo(-r * .76, r * .52)
        ..quadraticBezierTo(-r * .1, r * 1.08, r * .6, r * .7);
      c.drawPath(band, stroke(col, r * .24)..strokeCap = StrokeCap.round);
      c.drawCircle(Offset(-r * .1, r * 1.04), r * .17, fill(const Color(0xFFFFD23F)));
      c.drawCircle(Offset(-r * .14, r * 1.0), r * .06, fill(const Color(0x88FFFFFF)));
    }
  }

  void _bow(Canvas c, double r) {
    final col = b.wearC;
    c.save();
    c.translate(-r * .02, -r * .86);
    c.rotate(-.3);
    final wing = Path()
      ..moveTo(0, 0)
      ..lineTo(-r * .5, -r * .32)
      ..quadraticBezierTo(-r * .62, 0, -r * .5, r * .32)
      ..close();
    c.drawPath(wing, fill(col));
    c.save();
    c.scale(-1, 1);
    c.drawPath(wing, fill(col));
    c.restore();
    c.drawCircle(Offset.zero, r * .15, fill(_shade(col, .18)));
    c.drawCircle(Offset(-r * .28, -r * .08), r * .06, fill(const Color(0x77FFFFFF)));
    c.restore();
  }

  void _crown(Canvas c, double r) {
    c.save();
    c.translate(-r * .02, -r * .74);
    c.rotate(-.12);
    final w = r * 1.2, hh = r * .82;
    final p = Path()
      ..moveTo(-w / 2, 0)
      ..lineTo(-w / 2, -hh * .75)
      ..lineTo(-w / 4, -hh * .38)
      ..lineTo(0, -hh)
      ..lineTo(w / 4, -hh * .38)
      ..lineTo(w / 2, -hh * .75)
      ..lineTo(w / 2, 0)
      ..close();
    c.drawPath(p, fill(const Color(0xFFFFC928)));
    c.drawPath(p, stroke(const Color(0xFFE08A00), r * .05));
    for (final x in [-w / 2, 0.0, w / 2]) {
      c.drawCircle(Offset(x, x == 0 ? -hh : -hh * .75), r * .07, fill(const Color(0xFFFFF4C0)));
    }
    c.drawCircle(Offset(0, -hh * .25), r * .09, fill(b.wearC));
    c.restore();
  }

  void _erectEar(Canvas c, double w, double h, bool far) {
    final col = far ? _shade(earC, .12) : earC;
    final Path p;
    if (b.ears == Ears.bat) {
      p = Path()
        ..moveTo(-w / 2, 0)
        ..lineTo(-w * .46, -h * .55)
        ..cubicTo(-w * .46, -h * 1.2, w * .46, -h * 1.2, w * .46, -h * .55)
        ..lineTo(w / 2, 0)
        ..close();
    } else {
      p = Path()
        ..moveTo(-w / 2, 0)
        ..quadraticBezierTo(-w * .3, -h * .6, -w * .06, -h)
        ..quadraticBezierTo(w * .25, -h * .85, w / 2, 0)
        ..close();
    }
    c.drawPath(p, fill(col));
    if (fluffy && !far) {
      c.drawCircle(Offset(-w * .35, -h * .05), w * .22, fill(col));
    }
    c.save();
    c.translate(0, -h * .07);
    c.scale(.58, .7);
    final inner = b.ears == Ears.pointy ? const Color(0xFFFFC7B2) : b.accent;
    c.drawPath(p, fill(far ? _shade(inner, .1) : inner));
    c.restore();
  }

  void _effects(Canvas c, Offset head, double top, double bot) {
    final r = b.headR;
    switch (pose) {
      case DogPose.sleep:
        for (var k = 0; k < 3; k++) {
          final u = _frac(t * .35 + k / 3);
          final o = head + Offset(r * .3 + u * .25, -r * 1.2 - u * .45);
          final s = .05 + u * .05;
          final a = (math.sin(u * math.pi) * 255).round().clamp(0, 255);
          final p = Path()
            ..moveTo(o.dx - s, o.dy - s)
            ..lineTo(o.dx + s, o.dy - s)
            ..lineTo(o.dx - s, o.dy + s)
            ..lineTo(o.dx + s, o.dy + s);
          c.drawPath(p, stroke(const Color(0xFF7B6CFF).withAlpha(a), .025));
        }
      case DogPose.dizzy:
        for (var k = 0; k < 3; k++) {
          final an = t * 3 + k * math.pi * 2 / 3;
          final o = head + Offset(math.cos(an) * r * 1.1, -r * 1.2 + math.sin(an) * r * .3);
          paintStarShape(c, o, r * .28, t * 4 + k, const [Color(0xFFFFD23F), Color(0xFFFF5FA2), Color(0xFF22B8CF)][k], outline: false);
        }
      case DogPose.happy:
        final u = _frac(t * .8);
        paintHeart(c, head + Offset(-r * .2, -r * 1.5 - u * .2), .13 + u * .04, Color.fromRGBO(255, 79, 123, 1 - u * u));
      case DogPose.wet:
        final drop = fill(const Color(0xCC5EC8FF));
        final l = b.bodyLen;
        for (var k = 0; k < 5; k++) {
          final u = _frac(t * 1.3 + k * .37);
          final x = -l * .35 + k * l * .18;
          final y0 = k == 4 ? head.dy + r * .8 : bot + .02;
          final o = Offset(k == 4 ? head.dx - r * .3 : x, y0 + u * u * (-y0 + .02).clamp(.05, 1.0));
          final p = Path()
            ..moveTo(o.dx, o.dy - .05)
            ..quadraticBezierTo(o.dx + .03, o.dy - .005, o.dx, o.dy + .012)
            ..quadraticBezierTo(o.dx - .03, o.dy - .005, o.dx, o.dy - .05)
            ..close();
          c.drawPath(p, drop);
        }
        for (final s in [Offset(-r * .2, -r * 1.1), Offset(r * .5, -r * 1.25)]) {
          c.drawCircle(head + s, .025, drop);
        }
      default:
    }
  }

  /// Cute mud splotches whose strength follows [dirt].
  void _mud(Canvas c, List<Offset> at, double s, Rect clip) {
    if (dirt <= 0) return;
    final mud = fill(_dark(b.main) ? Color.fromRGBO(176, 120, 64, dirt * .95) : Color.fromRGBO(122, 74, 34, dirt * .92));
    final light = fill(Color.fromRGBO(170, 110, 60, dirt * .7));
    c.save();
    c.clipRect(clip);
    for (var k = 0; k < at.length; k++) {
      final o = at[k];
      c.drawCircle(o, s, mud);
      c.drawCircle(o + Offset(s * .8, s * .3), s * .55, mud);
      c.drawCircle(o + Offset(-s * .6, s * .45), s * .45, mud);
      c.drawCircle(o + Offset(s * .3, s * 1.1), s * .22, mud);
      c.drawCircle(o + Offset(-s * .25, -s * .3), s * .22, light);
    }
    c.restore();
  }
}

/// A dog as a widget (house, results, closet). Fits the breed into [size].
class DogArt extends StatelessWidget {
  final double size;
  final int breed;
  final DogPose pose;
  final int facing;
  final double time;
  final double dirt;
  final bool silhouette;
  const DogArt({
    super.key,
    this.size = 64,
    required this.breed,
    this.pose = DogPose.idle,
    this.facing = 1,
    this.time = 0,
    this.dirt = 0,
    this.silhouette = false,
  });
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * .9), painter: _DogPainter(breedAt(breed), pose, facing, time, dirt, silhouette));
}

class _DogPainter extends CustomPainter {
  final Breed b;
  final DogPose pose;
  final int facing;
  final double time, dirt;
  final bool silhouette;
  _DogPainter(this.b, this.pose, this.facing, this.time, this.dirt, this.silhouette);
  @override
  void paint(Canvas c, Size s) {
    final r = dogBounds(b);
    final hTiles = -r.top + .3;
    final u = math.min(math.min(s.width / 1.5, s.width * .96 / r.width), s.height * .95 / hTiles);
    c.save();
    c.translate(s.width / 2 - r.center.dx * u * facing, s.height * .96);
    c.scale(u);
    if (silhouette) {
      c.saveLayer(null, Paint()..colorFilter = const ColorFilter.mode(Color(0x55554477), BlendMode.srcIn));
    }
    paintDog(c, b, pose: pose, t: time, facing: facing, dirt: dirt);
    if (silhouette) c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(_DogPainter o) =>
      o.b != b || o.pose != pose || o.facing != facing || o.time != time || o.dirt != dirt || o.silhouette != silhouette;
}
