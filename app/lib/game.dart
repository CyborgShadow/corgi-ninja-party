// App state: the level being played, menus, settings and saved progress.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'art.dart' show unlockedLooks, looks;
import 'dogs.dart' show breeds, breedAt;
import 'audio/sound.dart';
import 'platform/platform.dart' as plat;
import 'sim.dart';

enum Sheet { none, start, levels, menu, how, closet, stats, bath, house, book }

/// Small pop-up cards that go back to wherever they were opened from.
const subSheets = {Sheet.levels, Sheet.how, Sheet.closet, Sheet.stats, Sheet.book};

/// Confetti, sparkles and dust, in world coordinates.
class Bit {
  double x, y, vx, vy;
  final double born, life, size;
  final int color;
  final int kind; // 0 confetti, 1 sparkle, 2 dust, 3 poof cloud
  Bit(this.x, this.y, this.vx, this.vy, this.born, this.life, this.size, this.color, this.kind);
}

class Stats {
  int wins = 0, treats = 0, pals = 0, hits = 0, jumps = 0, streak = 0;
  String lastDaily = '', dailyDone = '';
  Map<String, dynamic> toJson() => {
    'wins': wins,
    'treats': treats,
    'pals': pals,
    'hits': hits,
    'jumps': jumps,
    'streak': streak,
    'lastDaily': lastDaily,
    'dailyDone': dailyDone,
  };
  void read(Map<String, dynamic> j) {
    int i(String k) => (j[k] as num?)?.toInt() ?? 0;
    wins = i('wins');
    treats = i('treats');
    pals = i('pals');
    hits = i('hits');
    jumps = i('jumps');
    streak = i('streak');
    lastDaily = j['lastDaily'] as String? ?? '';
    dailyDone = j['dailyDone'] as String? ?? '';
  }
}

/// What the last finished level earned (for the party card).
class Result {
  final int hats, treats, treatsTotal, pals, hits;
  final double time;
  final bool firstClear, daily;
  final List<int> unlocked;
  Result(
    this.hats,
    this.treats,
    this.treatsTotal,
    this.pals,
    this.hits,
    this.time, {
    this.firstClear = false,
    this.daily = false,
    this.unlocked = const [],
  });
}

String dayKey([DateTime? d]) {
  final t = d ?? DateTime.now();
  return '${t.year}${t.month.toString().padLeft(2, '0')}${t.day.toString().padLeft(2, '0')}';
}

class Game extends ChangeNotifier {
  final sound = Sound();
  final stats = Stats();
  late Sim sim;
  int levelNo = 0; // 0..99
  bool daily = false;
  Sheet sheet = Sheet.start;
  Pace pace = Pace.puppy;
  bool music = true, sfx = true, haptics = true;
  int look = 0;
  List<int> bestHats = List.filled(levelCount, -1); // -1 = not cleared yet
  final bits = <Bit>[];
  Result? result;
  String? banner;
  double bannerAt = -10;
  int pulse = 0;
  final _rnd = math.Random();
  bool _firstBoop = true;

  Game() {
    sim = Sim(makeLevel(0), pace: pace);
  }

  int get totalHats => bestHats.fold(0, (a, b) => a + math.max(0, b));
  int get cleared => bestHats.where((h) => h >= 0).length;
  bool unlocked(int n) => n == 0 || bestHats[n - 1] >= 0;
  int get nextLevel {
    for (var n = 0; n < levelCount; n++) {
      if (bestHats[n] < 0) return n;
    }
    return levelCount - 1;
  }

  int get world => daily ? 1 : levelNo ~/ levelsPerWorld;

  Future<void> load({bool readSave = true}) async {
    if (readSave) {
      try {
        final raw = await plat.loadSave();
        if (raw != null) {
          final j = jsonDecode(raw) as Map<String, dynamic>;
          stats.read((j['stats'] as Map?)?.cast<String, dynamic>() ?? {});
          music = j['music'] as bool? ?? true;
          sfx = j['sfx'] as bool? ?? true;
          haptics = j['haptics'] as bool? ?? true;
          pace = (j['pace'] as String?) == 'ninja' ? Pace.ninja : Pace.puppy;
          look = (j['look'] as num?)?.toInt() ?? 0;
          final h = (j['hats'] as List?)?.cast<num>();
          if (h != null) {
            for (var k = 0; k < math.min(h.length, levelCount); k++) {
              bestHats[k] = h[k].toInt().clamp(-1, 3);
            }
          }
        }
      } catch (_) {}
    }
    if (!unlockedLooks(totalHats).contains(look)) look = 0;
    sound.music = music;
    sound.sfx = sfx;
    levelNo = nextLevel;
    sim = Sim(makeLevel(levelNo), pace: pace);
  }

  void save() {
    plat.writeSave(
      jsonEncode({
        'v': 1,
        'stats': stats.toJson(),
        'music': music,
        'sfx': sfx,
        'haptics': haptics,
        'pace': pace.name,
        'look': look,
        'hats': bestHats,
      }),
    );
  }

  bool get playing => sheet == Sheet.none;
  bool get paused => sheet == Sheet.menu || subSheets.contains(sheet) && back == Sheet.menu;

  /// Where a sub-sheet (levels, how to play, closet, stats) returns to.
  Sheet back = Sheet.start;

  /// The dog that just moved in (shown walking through the door), if any.
  int? newDog;

  /// Dogs living in your house: one per cleared stage.
  int get dogs => cleared;
  bool get isBossLevel => !daily && sim.boss != null;

  /// Called every frame with the real time since the last one.
  void frame(double dt) {
    if (sheet == Sheet.none) {
      sim.advance(dt);
      var changed = false;
      for (final e in sim.takeEvents()) {
        changed = true;
        _react(e);
      }
      if (changed) notifyListeners();
    }
    _moveBits(dt);
    if (sim.phase == Phase.win && sim.phaseT > 1.4 && sheet == Sheet.none) _finish();
  }

  void _moveBits(double dt) {
    final t = sim.t;
    for (final b in bits) {
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      if (b.kind == 0) {
        b.vy -= 9 * dt;
        b.vx *= 1 - dt * 1.5;
      } else if (b.kind == 3) {
        b.vx *= 1 - dt * 4;
        b.vy *= 1 - dt * 4;
      }
    }
    bits.removeWhere((b) => t - b.born > b.life || t < b.born);
  }

  void _burst(double x, double y, int n, {int kind = 0, double speed = 6}) {
    for (var k = 0; k < n; k++) {
      final a = _rnd.nextDouble() * math.pi * 2;
      final s = speed * (.4 + _rnd.nextDouble() * .6);
      bits.add(
        Bit(
          x,
          y,
          math.cos(a) * s,
          math.sin(a) * s + (kind == 0 ? 3 : 0),
          sim.t,
          kind == 0 ? 1.4 : .6,
          kind == 3 ? .35 + _rnd.nextDouble() * .25 : .12 + _rnd.nextDouble() * .08,
          _rnd.nextInt(5),
          kind,
        ),
      );
    }
  }

  void _buzz(String k) {
    if (haptics) plat.buzz(k);
  }

  void _react(Ev e) {
    switch (e.type) {
      case 'jump':
        sound.play('jump');
        stats.jumps++;
      case 'land':
        sound.play('land');
        if (e.n > 9) _burst(e.x, e.y, 5, kind: 2, speed: 2.5);
      case 'treat':
        sound.play('treat', e.n);
        _burst(e.x, e.y, 5, kind: 1, speed: 3);
        pulse++;
      case 'hat':
        sound.play('hat');
        _buzz('merge');
        _burst(e.x, e.y, 22, speed: 7);
        _say('Party hat! ${e.n} of 3');
        pulse++;
      case 'heart':
        sound.play('heart');
        _burst(e.x, e.y, 8, kind: 1, speed: 3);
        _say('A heart for you!');
      case 'drum':
        sound.play('drum');
        _buzz('slide');
      case 'boop':
        sound.play('boop');
        _buzz('merge');
        _burst(e.x, e.y, 26, speed: 7);
        _burst(e.x, e.y - .3, 6, kind: 3, speed: 2);
        if (_firstBoop) {
          _firstBoop = false;
          _say('Boop! A ninja pup joined the party!');
        }
        pulse++;
      case 'bonk':
        sound.play('bonk');
        _buzz('tap');
      case 'windup':
        sound.play('windup');
      case 'throw':
        sound.play('throw');
      case 'thunk':
        sound.play('thunk');
      case 'hurt':
        sound.play('hurt');
        _buzz('stuck');
        _burst(e.x, e.y + .5, 8, kind: 1, speed: 3);
        _say(e.n == 1 ? 'Bonk! Last heart, careful!' : 'Bonk! ${e.n} hearts left');
      case 'fall':
        sound.play('fall');
      case 'oops':
        sound.play('oops');
        _buzz('big');
        _burst(e.x, e.y + .4, 8, kind: 3, speed: 2.5);
        _say('Oopsie! Back to the balloons');
      case 'respawn':
        _burst(e.x, e.y + .4, 6, kind: 3, speed: 2);
      case 'checkpoint':
        sound.play('checkpoint');
        _buzz('merge');
        _burst(e.x, e.y + 2, 14, speed: 5);
        _say('Checkpoint! Hearts filled up');
      case 'bossIn':
        sound.play('bossIn');
        _buzz('big');
        _burst(e.x, e.y + .6, 8, kind: 3, speed: 3);
        _say('${breedAt(e.n).name} the wiener dog wants to play!');
      case 'bossWiggle':
        sound.play('wiggle');
      case 'poop':
        sound.play('poop');
      case 'splat':
        sound.play('splat');
        _burst(e.x, e.y + .1, 5, kind: 2, speed: 2);
      case 'bossHit':
        sound.play('bossHit');
        _buzz('merge');
        _burst(e.x, e.y + .3, 14, speed: 6);
        if (e.n > 0) _say(e.n == 1 ? 'Boop! One more!' : 'Boop! ${e.n} more!');
        pulse++;
      case 'bossDown':
        sound.play('hat');
        _buzz('big');
        _burst(e.x, e.y + .5, 30, speed: 8);
        _say('${breedAt(sim.boss?.breed ?? 4).name} wants to come to the party!');
      case 'win':
        sound.play('win');
        _buzz('big');
        for (var k = 0; k < 3; k++) {
          _burst(e.x + (k - 1) * 1.4, e.y + 3.5, 26, speed: 8);
        }
    }
  }

  void _say(String s) {
    banner = s;
    bannerAt = sim.t;
  }

  void _finish() {
    final s = sim;
    final st = stats;
    final before = unlockedLooks(totalHats);
    var first = false;
    st.wins++;
    st.treats += s.treats;
    st.pals += s.pals;
    st.hits += s.hits;
    if (daily) {
      final today = dayKey();
      if (st.dailyDone != today) {
        final yesterday = dayKey(DateTime.now().subtract(const Duration(days: 1)));
        st.streak = st.dailyDone == yesterday ? st.streak + 1 : 1;
        st.dailyDone = today;
      }
    } else {
      first = bestHats[levelNo] < 0;
      bestHats[levelNo] = math.max(bestHats[levelNo], s.hats);
    }
    final after = unlockedLooks(totalHats);
    result = Result(
      s.hats,
      s.treats,
      s.treatsInLevel,
      s.pals,
      s.hits,
      s.t,
      firstClear: first,
      daily: daily,
      unlocked: [
        for (final l in after)
          if (!before.contains(l)) l,
      ],
    );
    save();
    newDog = first && levelNo < breeds.length ? levelNo : null;
    back = Sheet.house;
    sheet = sim.boss != null ? Sheet.bath : Sheet.house;
    notifyListeners();
  }

  /// The bath is over: everyone goes home.
  void bathDone() {
    sound.play('click');
    sheet = Sheet.house;
    notifyListeners();
  }

  /// Back to the title screen. Progress is saved; a level in progress is left.
  void toTitle() {
    sound.start();
    sound.play('click');
    newDog = null;
    result = null;
    back = Sheet.start;
    sheet = Sheet.start;
    notifyListeners();
  }

  /// Your house, from the title screen.
  void goHome() {
    sound.start();
    sound.play('click');
    newDog = null;
    result = null;
    back = Sheet.house;
    sheet = Sheet.house;
    notifyListeners();
  }

  // ---------------------------------------------------------------- flow

  void startLevel(int n, {bool isDaily = false}) {
    sound.start();
    sound.setMusic(music);
    daily = isDaily;
    levelNo = n;
    sim = Sim(
      isDaily ? makeLevel(0, daily: int.parse(dayKey())) : makeLevel(n),
      pace: pace,
      seed: n + 1,
    );
    bits.clear();
    banner = null;
    result = null;
    _firstBoop = true;
    newDog = null;
    back = Sheet.menu;
    sheet = Sheet.none;
    _say(isDaily ? 'Daily dash! Go go go!' : '${worlds[world].name} ${n % levelsPerWorld + 1}');
    notifyListeners();
  }

  void next() {
    if (daily || levelNo >= levelCount - 1) {
      open(Sheet.levels);
    } else {
      startLevel(levelNo + 1);
    }
  }

  void retry() => startLevel(levelNo, isDaily: daily);

  void open(Sheet s) {
    sound.start();
    sound.play('click');
    if (subSheets.contains(s)) {
      if (!subSheets.contains(sheet)) back = sheet == Sheet.none ? Sheet.menu : sheet;
    } else if (s == Sheet.menu) {
      back = Sheet.menu;
    }
    sheet = s;
    notifyListeners();
  }

  /// Closes the pause menu (back to playing) or a sub-sheet (back where it came from).
  void close() {
    sound.play('click');
    sheet = subSheets.contains(sheet) ? back : Sheet.none;
    if (sheet == Sheet.menu && sim.phase == Phase.win) sheet = Sheet.house;
    notifyListeners();
  }

  void setMusic(bool on) {
    music = on;
    sound.start();
    sound.setMusic(on);
    save();
    notifyListeners();
  }

  void setSfx(bool on) {
    sfx = on;
    sound.sfx = on;
    save();
    notifyListeners();
  }

  void setHaptics(bool on) {
    haptics = on;
    if (on) plat.buzz('merge');
    save();
    notifyListeners();
  }

  void setPace(Pace p) {
    pace = p;
    save();
    notifyListeners();
  }

  void setLook(int l) {
    look = l;
    sound.play('hat');
    save();
    notifyListeners();
  }

  bool get dailyDoneToday => stats.dailyDone == dayKey();
  int get nextLook {
    for (final l in looks) {
      if (l.need > totalHats) return l.need;
    }
    return 0;
  }
}
