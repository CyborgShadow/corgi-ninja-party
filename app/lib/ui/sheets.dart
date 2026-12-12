// Pop-up cards: title, level map, pause menu, how to play, closet, stats, party.
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../art.dart';
import '../dogs.dart' show breeds;
import '../game.dart';
import '../sim.dart';
import 'theme.dart';
import 'widgets.dart';

const siteUrl = 'https://cyborgshadow.com/';

void openLink(String page) => launchUrl(Uri.parse('$siteUrl$page'), mode: LaunchMode.externalApplication);

/// Card that holds a pop-up's content; scrolls when the text is large.
class SheetCard extends StatelessWidget {
  final List<Widget> children;
  final bool center;
  final VoidCallback? onClose;
  final double maxWidth;
  const SheetCard({super.key, required this.children, this.center = false, this.onClose, this.maxWidth = 480});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final small = MediaQuery.sizeOf(context).width <= 600;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: p.panel,
          border: Border.all(color: p.line, width: 4),
          borderRadius: BorderRadius.circular(small ? 18 : 22),
          boxShadow: [BoxShadow(color: p.line, offset: const Offset(0, 8))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(small ? 14 : 18),
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: EdgeInsets.all(small ? 16 : 20),
                child: Column(
                  crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var k = 0; k < children.length; k++) ...[if (k > 0) const SizedBox(height: 14), children[k]],
                  ],
                ),
              ),
              if (onClose != null)
                Positioned(
                  top: 8,
                  right: 8,
                  child: IcoBtn('close', label: 'Close', size: 40, onTap: onClose!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget h2(BuildContext c, String t, {TextAlign align = TextAlign.start}) {
  final small = MediaQuery.sizeOf(c).width <= 600;
  return Padding(
    padding: EdgeInsets.only(right: align == TextAlign.start ? 44 : 0),
    child: Semantics(
      header: true,
      child: Text(t, textAlign: align, style: fredoka(small ? 24 : 28, Pal.of(c).ink)),
    ),
  );
}

Widget body(BuildContext c, String t, {TextAlign align = TextAlign.start}) =>
    Text(t, textAlign: align, style: nunito(16, Pal.of(c).soft, weight: 700));

/// Big menu choice with a corgi on the left.
class BigBtn extends StatelessWidget {
  final Widget art;
  final String title, sub;
  final bool hot;
  final VoidCallback onTap;
  const BigBtn({super.key, required this.art, required this.title, required this.sub, this.hot = false, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Press(
      onTap: onTap,
      color: hot ? accent : p.surf,
      shadow: p.line,
      radius: 16,
      minHeight: 64,
      label: title,
      padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
      child: Row(
        children: [
          SizedBox(width: 60, child: Center(child: art)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: fredoka(19, hot ? const Color(0xFFFFFFFF) : p.ink)),
                Text(sub, style: nunito(14, hot ? const Color(0xFFFFEADF) : p.soft, weight: 700, height: 1.3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String levelName(int n) => '${worlds[n ~/ levelsPerWorld].name} ${n % levelsPerWorld + 1}';

Widget startSheet(BuildContext context, Game g) {
  final p = Pal.of(context);
  final small = MediaQuery.sizeOf(context).width <= 600;
  final fresh = g.cleared == 0;
  return SheetCard(
    center: true,
    children: [
      SizedBox(
        height: small ? 110 : 140,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Bob(
              phase: .5,
              child: CorgiArt(size: small ? 70 : 90, hood: ninjaHoods[0], facing: 1, pose: Pose.windup),
            ),
            const SizedBox(width: 4),
            Bob(
              child: CorgiArt(size: small ? 100 : 128, look: g.look, pose: Pose.cheer, time: .2),
            ),
            const SizedBox(width: 4),
            Bob(
              phase: .2,
              child: CorgiArt(size: small ? 70 : 90, hood: ninjaHoods[2], facing: -1),
            ),
          ],
        ),
      ),
      Semantics(
        header: true,
        child: Text('Corgi Ninja Party', textAlign: TextAlign.center, style: fredoka(small ? 34 : 42, p.ink, height: 1)),
      ),
      body(
        context,
        'Run, jump and duck past the ninja pups and their foam stars. Boop them on the head and they join your party!',
        align: TextAlign.center,
      ),
      SizedBox(
        width: double.infinity,
        child: Btn(
          fresh ? 'Play' : 'Play ${levelName(g.nextLevel)}',
          hot: true,
          fontSize: 22,
          minHeight: 56,
          onTap: () => g.startLevel(g.nextLevel),
        ),
      ),
      Row(
        children: [
          Expanded(child: Btn('Levels', fontSize: 16, onTap: () => g.open(Sheet.levels))),
          const SizedBox(width: 10),
          Expanded(
            child: Btn(g.dailyDoneToday ? 'Daily dash (done!)' : 'Daily dash', fontSize: 16, onTap: () => g.startLevel(0, isDaily: true)),
          ),
        ],
      ),
      SizedBox(
        width: double.infinity,
        child: Btn(
          g.dogs == 0 ? 'My house' : 'My house (${g.dogs.clamp(0, breeds.length)} ${g.dogs == 1 ? 'friend' : 'friends'})',
          fontSize: 16,
          onTap: g.goHome,
        ),
      ),
      Text('No ads. No tracking. Just corgis.', textAlign: TextAlign.center, style: nunito(14, p.soft, weight: 700)),
    ],
  );
}

Widget levelsSheet(BuildContext context, Game g) {
  final p = Pal.of(context);
  return SheetCard(
    maxWidth: 560,
    onClose: g.close,
    children: [
      h2(context, 'Levels'),
      Text('Party hats: ${g.totalHats} of ${levelCount * 3}', style: nunito(15, p.soft, weight: 800)),
      for (var w = 0; w < worlds.length; w++)
        if (!g.unlocked(w * levelsPerWorld))
          _lockedWorld(context, g, w)
        else
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: BoxDecoration(color: themeOf(w).skyTop.withValues(alpha: .28), borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CorgiArt(size: 40, hood: hoodOf(w)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(worlds[w].name, style: fredoka(19, p.ink)),
                          Text(worlds[w].blurb, style: nunito(13.5, p.soft, weight: 700, height: 1.25)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (var i = 0; i < levelsPerWorld; i++) _levelBtn(context, g, w * levelsPerWorld + i)],
                ),
              ],
            ),
          ),
    ],
  );
}

/// A world you haven't reached yet: just its name, kept short so the list stays tidy.
Widget _lockedWorld(BuildContext context, Game g, int w) {
  final p = Pal.of(context);
  return Semantics(
    label: '${worlds[w].name}. Locked. Clear ${worlds[w - 1].name} to get here.',
    excludeSemantics: true,
    child: Opacity(
      opacity: .6,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(color: themeOf(w).skyTop.withValues(alpha: .2), borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            CorgiArt(size: 32, hood: hoodOf(w), silhouette: true),
            const SizedBox(width: 8),
            Expanded(child: Text(worlds[w].name, style: fredoka(17, p.ink))),
            LineIcon('lock', color: p.ink, size: 20),
          ],
        ),
      ),
    ),
  );
}

Widget _levelBtn(BuildContext context, Game g, int n) {
  final p = Pal.of(context);
  final open = g.unlocked(n);
  final hats = g.bestHats[n];
  final next = n == g.nextLevel && hats < 0;
  return Opacity(
    opacity: open ? 1 : .5,
    child: Press(
      onTap: open ? () => g.startLevel(n) : null,
      color: next ? accent : p.surf,
      shadow: p.line,
      radius: 14,
      minHeight: 62,
      label: open ? 'Level ${n % levelsPerWorld + 1}. ${hats < 0 ? 'Not cleared yet' : '$hats of 3 hats'}' : 'Locked',
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            open
                ? Text('${n % levelsPerWorld + 1}', style: fredoka(24, next ? const Color(0xFFFFFFFF) : p.ink, height: 1.1))
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: LineIcon('lock', color: p.ink, size: 22),
                  ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [for (var k = 0; k < 3; k++) LineIcon(k < hats ? 'hat' : 'hatoff', color: p.ink, size: 17)],
            ),
          ],
        ),
      ),
    ),
  );
}

Widget menuSheet(BuildContext context, Game g) {
  final p = Pal.of(context);
  return SheetCard(
    onClose: g.close,
    children: [
      h2(context, 'Paused'),
      BigBtn(
        art: CorgiArt(size: 54, look: g.look, pose: Pose.run, time: .3),
        title: 'Keep going',
        sub: g.daily ? 'Daily dash' : levelName(g.levelNo),
        hot: true,
        onTap: g.close,
      ),
      Row(
        children: [
          Expanded(child: Btn('Restart', fontSize: 16, onTap: g.retry)),
          const SizedBox(width: 10),
          Expanded(child: Btn('Levels', fontSize: 16, onTap: () => g.open(Sheet.levels))),
        ],
      ),
      Row(
        children: [
          Expanded(child: Btn('How to play', fontSize: 16, onTap: () => g.open(Sheet.how))),
          const SizedBox(width: 10),
          Expanded(child: Btn('Closet', fontSize: 16, onTap: () => g.open(Sheet.closet))),
        ],
      ),
      Row(
        children: [
          Expanded(child: Btn('Stats', fontSize: 16, onTap: () => g.open(Sheet.stats))),
          const SizedBox(width: 10),
          Expanded(child: Btn('Main menu', fontSize: 16, onTap: g.toTitle)),
        ],
      ),
      _paceRow(context, g),
      Toggle('Music', 'A bouncy ninja tune', value: g.music, onChanged: g.setMusic),
      Toggle('Sounds', 'Boops, bonks and whooshes', value: g.sfx, onChanged: g.setSfx),
      Toggle('Vibration', 'A little buzz on boops and bonks', value: g.haptics, onChanged: g.setHaptics),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 18,
        children: [_link(context, 'Privacy', () => openLink('privacy.html')), _link(context, 'Terms', () => openLink('terms.html'))],
      ),
      Text('No ads. No tracking. Your progress stays on this device.', textAlign: TextAlign.center, style: nunito(13, p.soft, weight: 700)),
    ],
  );
}

Widget _paceRow(BuildContext context, Game g) {
  final p = Pal.of(context);
  Widget opt(Pace v, String t, String s) {
    final on = g.pace == v;
    return Expanded(
      child: Press(
        onTap: () => g.setPace(v),
        color: on ? party : p.surf,
        shadow: p.line,
        radius: 14,
        selected: on,
        label: '$t: $s',
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t, style: fredoka(17, on ? const Color(0xFFFFFFFF) : p.ink)),
            Text(s, style: nunito(13, on ? const Color(0xFFEDEBFF) : p.soft, weight: 700, height: 1.25)),
          ],
        ),
      ),
    );
  }

  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Speed', style: nunito(15, p.soft, weight: 800)),
      const SizedBox(height: 6),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          opt(Pace.puppy, 'Puppy', '5 hearts, slow stars'),
          const SizedBox(width: 10),
          opt(Pace.ninja, 'Ninja', '3 hearts, fast stars'),
        ],
      ),
      const SizedBox(height: 4),
      Text('Changes start with the next level.', style: nunito(13, p.soft, weight: 700)),
    ],
  );
}

Widget _link(BuildContext c, String t, VoidCallback onTap) => Semantics(
  link: true,
  child: GestureDetector(
    onTap: onTap,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          t,
          style: nunito(15, Pal.of(c).ink, weight: 800).copyWith(decoration: TextDecoration.underline, decorationColor: Pal.of(c).ink),
        ),
      ),
    ),
  ),
);

Widget howSheet(BuildContext context, Game g) {
  final p = Pal.of(context);
  Widget row(Widget icon, String title, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(width: 60, child: Center(child: icon)),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: fredoka(18, p.ink)),
            Text(text, style: nunito(15, p.soft, weight: 700, height: 1.35)),
          ],
        ),
      ),
    ],
  );
  return SheetCard(
    onClose: g.close,
    children: [
      h2(context, 'How to play'),
      row(
        CorgiArt(size: 54, look: g.look, pose: Pose.run, time: .3),
        'Run to the party',
        'Get to the party gate at the end. Use the arrow buttons (or the arrow keys).',
      ),
      row(
        CorgiArt(size: 54, look: g.look, pose: Pose.jump),
        'Jump',
        'Tap JUMP (or Space). Hold it to jump higher. Jump over gaps and over low stars.',
      ),
      row(CorgiArt(size: 54, look: g.look, pose: Pose.duck), 'Duck', 'Hold DUCK (or the down arrow) and high stars fly right over you.'),
      row(
        CorgiArt(size: 50, hood: ninjaHoods[0], pose: Pose.windup, facing: -1),
        'Watch the ninja pups',
        'A bubble over their head tells you what\'s coming: a down arrow means duck, an up arrow means jump.',
      ),
      row(
        CorgiArt(size: 50, hood: ninjaHoods[1], pose: Pose.cheer),
        'Boop!',
        'Land on a ninja pup\'s head and they join your party. Bumping into one just bounces you back.',
      ),
      row(
        const LineIcon('heart', color: Color(0xFFFF4F7B), size: 40),
        'Hearts',
        'A star or a fall costs a heart. Out of hearts? No problem, you pop back at the last balloons with full hearts.',
      ),
      row(
        const LineIcon('hat', color: Color(0xFF000000), size: 40),
        'Party hats',
        'Every stage hides 3 party hats. Collect them to unlock new outfits in the closet.',
      ),
      body(context, 'Puppy speed is extra gentle. Switch to Ninja speed in the pause menu for a challenge.'),
    ],
  );
}

Widget closetSheet(BuildContext context, Game g) {
  final p = Pal.of(context);
  final hats = g.totalHats;
  return SheetCard(
    onClose: g.close,
    children: [
      h2(context, 'Closet'),
      body(context, 'Party hats unlock new outfits. You have $hats.'),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        alignment: WrapAlignment.center,
        children: [
          for (var i = 0; i < looks.length; i++)
            Press(
              onTap: hats >= looks[i].need ? () => g.setLook(i) : null,
              color: g.look == i ? party : p.surf,
              shadow: p.line,
              radius: 14,
              selected: g.look == i,
              label: hats >= looks[i].need ? '${looks[i].name}: ${looks[i].blurb}' : 'Locked. Needs ${looks[i].need} party hats.',
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              child: SizedBox(
                width: 112,
                child: Column(
                  children: [
                    CorgiArt(size: 84, look: i, silhouette: hats < looks[i].need, time: .4),
                    const SizedBox(height: 4),
                    Text(
                      hats >= looks[i].need ? looks[i].name : '${looks[i].need} hats',
                      textAlign: TextAlign.center,
                      style: fredoka(15, g.look == i ? const Color(0xFFFFFFFF) : p.ink),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ],
  );
}

Widget statsSheet(BuildContext context, Game g) {
  final p = Pal.of(context);
  final s = g.stats;
  Widget stat(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(child: Text(k, style: nunito(16, p.soft, weight: 700))),
        Text(v, style: fredoka(18, p.ink)),
      ],
    ),
  );
  return SheetCard(
    onClose: g.close,
    children: [
      h2(context, 'Stats'),
      Column(
        children: [
          stat('Levels cleared', '${g.cleared} of $levelCount'),
          stat('Party hats', '${g.totalHats} of ${levelCount * 3}'),
          stat('Ninja pups booped', '${s.pals}'),
          stat('Treats eaten', '${s.treats}'),
          stat('Jumps', '${s.jumps}'),
          stat('Parties reached', '${s.wins}'),
          stat('Daily dash streak', '${s.streak}'),
        ],
      ),
    ],
  );
}

/// What you earned, shown in the house after a stage.
Widget resultCard(BuildContext context, Game g) {
  final p = Pal.of(context);
  final r = g.result;
  if (r == null) return const SizedBox();
  final last = !r.daily && g.levelNo >= levelCount - 1;
  final title = r.daily
      ? 'Daily dash done!'
      : last
      ? 'Best party ever!'
      : 'Party time!';
  return Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    mainAxisSize: MainAxisSize.min,
    children: [
      Semantics(
        header: true,
        child: Text(title, textAlign: TextAlign.center, style: fredoka(26, p.ink, height: 1.05)),
      ),
      const SizedBox(height: 6),
      Semantics(
        label: '${r.hats} of 3 party hats',
        excludeSemantics: true,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var k = 0; k < 3; k++)
              Bouncy(
                pulse: k < r.hats ? 1 : 0,
                child: LineIcon(k < r.hats ? 'hat' : 'hatoff', color: p.ink, size: 36),
              ),
          ],
        ),
      ),
      const SizedBox(height: 6),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          Pill(child: Text('Treats ${r.treats}/${r.treatsTotal}')),
          if (r.pals > 0) Pill(child: Text(r.pals == 1 ? '1 ninja pal' : '${r.pals} ninja pals')),
          if (r.hits == 0) Pill(dark: true, child: const Text('No bonks!')),
          if (r.daily) Pill(dark: true, child: Text('Streak ${g.stats.streak}')),
        ],
      ),
      for (final u in r.unlocked) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: p.surf, borderRadius: BorderRadius.circular(14)),
          child: Row(
            children: [
              CorgiArt(size: 52, look: u),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('New outfit: ${looks[u].name}', style: fredoka(17, p.ink)),
                    Text('Wear it from the Closet.', style: nunito(14, p.soft, weight: 700, height: 1.3)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
      if (r.hats < 3 && !r.daily) ...[
        const SizedBox(height: 6),
        body(context, 'Psst: ${3 - r.hats} party ${r.hats == 2 ? 'hat is' : 'hats are'} still hiding there.', align: TextAlign.center),
      ],
    ],
  );
}
