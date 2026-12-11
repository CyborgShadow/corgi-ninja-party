# Corgi Ninja Party

A cozy, ad-free side-scrolling platformer. You're a corgi on the way to a party, and
ninja pups keep tossing soft foam stars at you. Run, jump and duck past them, and boop
them on the head so they join the party too.

**Play:** https://cyborgshadow.github.io/corgi-ninja-party/

- **Jump** over gaps and low stars, **duck** under high stars. A bubble over each ninja
  pup shows what's coming: down arrow means duck, up arrow means jump.
- **Boop!** Land on a ninja pup's head and they join your party (they cheer at the gate).
  Bumping into one never hurts; you just bounce back.
- Made for kids: **Puppy speed** (the default) has 5 hearts and slow stars. Out of hearts?
  You pop back at the last balloon checkpoint with full hearts. No game over, ever.
  **Ninja speed** (3 hearts, fast stars) is there for a challenge.
- 15 levels across **Sunny Park**, **Bamboo Grove** and **Lantern Rooftops**, plus a
  **Daily dash** that's the same for everyone each day.
- 3 party hats hide in every level and unlock 7 outfits in the **Closet**.
- Touch buttons on phones and tablets (multi-touch: run and jump at once), arrow keys /
  WASD + Space on a keyboard.
- No ads, no tracking, no accounts. Progress stays on your device.
  [Privacy](https://cyborgshadow.com/privacy.html) · [Terms](https://cyborgshadow.com/terms.html)

Levels are stitched together from hand-drawn chunks by a seeded random generator, so
they're fresh but always fair; a test robot plays through every level on both speeds to
prove it. Built with Flutter (`app/`) for the web, Android, iOS and Steam. All art is
drawn in code and all sound is synthesized.

## Working on it

```
cd app
flutter test                                  # rules, robot play-through, 22 screen layouts, sounds
flutter test --platform chrome test/sim_test.dart
SHOTS=1 flutter test --update-goldens test/layout_test.dart   # screenshots in test/goldens/
ICON=1 flutter test --update-goldens test/icon_test.dart      # redraw the app icon
dart run flutter_launcher_icons                               # platform icons from it
```

Made by CyborgShadow.
