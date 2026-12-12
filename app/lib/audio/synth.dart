// Every sound is synthesized in Dart and rendered to samples once, so the same
// sounds play on every platform with no audio files.
import 'dart:math' as math;
import 'dart:typed_data';

import '../level.dart' show mulberry;

const int sampleRate = 32000;
const double beat = 60 / 116;
double mf(num m) => 440 * math.pow(2, (m - 69) / 12).toDouble();
const penta = [60, 62, 64, 67, 69, 72, 74, 76, 79, 81];

/// RBJ biquad, the same filter shapes Web Audio uses.
class _Biquad {
  double b0 = 1, b1 = 0, b2 = 0, a1 = 0, a2 = 0, x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  _Biquad.lowpass(double f, [double q = 0.8]) {
    final w = 2 * math.pi * f / sampleRate, al = math.sin(w) / (2 * q), c = math.cos(w), a0 = 1 + al;
    b0 = (1 - c) / 2 / a0;
    b1 = (1 - c) / a0;
    b2 = b0;
    a1 = -2 * c / a0;
    a2 = (1 - al) / a0;
  }
  _Biquad.bandpass(double f, double q) {
    final w = 2 * math.pi * f / sampleRate, al = math.sin(w) / (2 * q), c = math.cos(w), a0 = 1 + al;
    b0 = al / a0;
    b1 = 0;
    b2 = -al / a0;
    a1 = -2 * c / a0;
    a2 = (1 - al) / a0;
  }
  void _copyState(_Biquad? o) {
    if (o == null) return;
    x1 = o.x1;
    x2 = o.x2;
    y1 = o.y1;
    y2 = o.y2;
  }

  double run(double x) {
    final y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
    x2 = x1;
    x1 = x;
    y2 = y1;
    y1 = y;
    return y;
  }
}

/// A mix being rendered: a dry bus, an echo send and a reverb send.
class Mix {
  final Float32List dry, echo, verb;
  Mix(double seconds)
    : dry = Float32List((seconds * sampleRate).ceil()),
      echo = Float32List((seconds * sampleRate).ceil()),
      verb = Float32List((seconds * sampleRate).ceil());
  int get length => dry.length;

  /// One note, mirroring the web game's tone(): exponential attack and decay,
  /// optional pitch glide, optional low or band pass filter.
  void tone(
    double f,
    double t,
    double d, {
    String type = 'sine',
    double? from,
    double glide = .06,
    double? to,
    double a = .008,
    double v = .3,
    double? lp,
    bool bp = false,
    double q = 1,
    bool echoSend = false,
    double verbSend = .25,
  }) {
    final start = (t * sampleRate).round(), len = ((d + .05) * sampleRate).round();
    final filter = lp == null ? null : (bp ? _Biquad.bandpass(lp, q) : _Biquad.lowpass(lp));
    var phase = 0.0;
    for (var k = 0; k < len; k++) {
      final idx = start + k;
      if (idx >= length) break;
      final s = k / sampleRate;
      // pitch
      double fr;
      if (from != null && s < glide) {
        fr = from * math.pow(f / from, s / glide);
      } else if (to != null) {
        final t0 = from != null ? glide : 0.0, t1 = d * .8;
        fr = s >= t1 ? to : f * math.pow(to / f, (s - t0) / (t1 - t0));
      } else {
        fr = f;
      }
      phase += fr / sampleRate;
      phase -= phase.floorToDouble();
      double w;
      switch (type) {
        case 'triangle':
          w = 1 - 4 * (phase - .5).abs();
        case 'sawtooth':
          w = 2 * phase - 1;
        default:
          w = math.sin(2 * math.pi * phase);
      }
      // gain envelope: .0001 -> v over a, then -> .0001 at d
      double g;
      if (s < a) {
        g = .0001 * math.pow(v / .0001, s / a);
      } else if (s < d) {
        g = v * math.pow(.0001 / v, (s - a) / (d - a));
      } else {
        g = 0;
      }
      var y = w * g;
      if (filter != null) y = filter.run(y);
      dry[idx] += y;
      verb[idx] += y * verbSend;
      if (echoSend) echo[idx] += y;
    }
  }

  /// Short filtered noise click (paw taps).
  void tick(double freq, double v, double t, math.Random rnd) {
    final start = (t * sampleRate).round(), len = (.08 * sampleRate).round();
    final f = _Biquad.bandpass(freq, 4);
    for (var k = 0; k < len && start + k < length; k++) {
      final s = k / sampleRate;
      final g = s < .06 ? v * math.pow(.0001 / v, s / .06) : 0.0;
      final y = f.run((rnd.nextDouble() * 2 - 1) * g);
      dry[start + k] += y;
      verb[start + k] += y * .18;
    }
  }

  /// Filtered noise burst (splashes, rustles), optionally sweeping its center.
  void noise(double t, double d, double freq, double q, double v, math.Random rnd, {double? sweepTo}) {
    final start = (t * sampleRate).round(), len = (d * sampleRate).round();
    for (var k = 0; k < len && start + k < length; k++) {
      final s = k / sampleRate;
      final f = sweepTo == null ? freq : freq * math.pow(sweepTo / freq, s / d);
      if (k % 64 == 0) _nf = _Biquad.bandpass(f.toDouble(), q).._copyState(_nf);
      final g = s < .01 ? v * s / .01 : v * math.pow(.0001 / v, (s - .01) / (d - .01));
      final y = _nf!.run((rnd.nextDouble() * 2 - 1) * g);
      dry[start + k] += y;
      verb[start + k] += y * .25;
    }
    _nf = null;
  }

  _Biquad? _nf;

  /// Echo (delay with filtered feedback) and reverb, then a gentle limiter.
  Float32List finish({double gain = 1, bool wrap = false, int loopLen = 0}) {
    final out = Float32List(length);
    // echo: delay 0.75 beat, feedback .35 through a 1800 Hz low pass
    final dl = (beat * .75 * sampleRate).round();
    final buf = Float32List(dl);
    final lpf = _Biquad.lowpass(1800);
    var p = 0;
    for (var i = 0; i < length; i++) {
      final delayed = buf[p];
      final y = lpf.run(delayed);
      buf[p] = echo[i] + y * .35;
      p = (p + 1) % dl;
      out[i] = dry[i] + y;
      verb[i] += y * .5;
    }
    // reverb: Schroeder (4 combs, 2 allpasses), about a 2.5 s tail
    const combs = [1557, 1617, 1491, 1422];
    const fb = [.84, .83, .85, .82];
    final rev = Float32List(length);
    for (var c = 0; c < combs.length; c++) {
      final n = (combs[c] * sampleRate / 44100).round();
      final cb = Float32List(n);
      var lp = 0.0;
      var j = 0;
      for (var i = 0; i < length; i++) {
        final y = cb[j];
        lp = y * .7 + lp * .3;
        cb[j] = verb[i] + lp * fb[c];
        j = (j + 1) % n;
        rev[i] += y * .25;
      }
    }
    for (final ap in const [556, 225]) {
      final n = (ap * sampleRate / 44100).round();
      final ab = Float32List(n);
      var j = 0;
      for (var i = 0; i < length; i++) {
        final bo = ab[j];
        final x = rev[i];
        ab[j] = x + bo * .5;
        rev[i] = bo - x * .5;
        j = (j + 1) % n;
      }
    }
    for (var i = 0; i < length; i++) {
      out[i] += rev[i] * .6;
    }
    if (wrap && loopLen > 0) {
      for (var i = loopLen; i < length; i++) {
        out[i % loopLen] += out[i];
      }
    }
    final n = wrap && loopLen > 0 ? loopLen : length;
    final res = Float32List(n);
    for (var i = 0; i < n; i++) {
      final x = out[i] * gain;
      res[i] = x / (1 + x.abs() * .6); // soft limiter, like the compressor on the web
    }
    return res;
  }
}

/// All sound effects, rendered once. Variants add a little variety.
Map<String, List<Float32List>> renderSfx() {
  final rnd = math.Random(11);
  final out = <String, List<Float32List>>{};
  Float32List one(double secs, void Function(Mix m) f) {
    final m = Mix(secs);
    f(m);
    return m.finish(gain: .7);
  }

  // A springy "boing" up.
  out['jump'] = [
    for (var k = 0; k < 3; k++)
      one(.5, (m) {
        m.tone(520.0 + k * 40, 0, .16, from: 260, glide: .12, type: 'triangle', v: .09, verbSend: .05);
      }),
  ];
  // Soft paw thump.
  out['land'] = [
    for (var k = 0; k < 2; k++)
      one(.4, (m) {
        m.tone(150.0 + k * 20, 0, .12, from: 230, glide: .05, v: .2, verbSend: .05);
        m.tick(900, .06, 0, rnd);
      }),
  ];
  // Treats: a bright pluck that climbs as you collect more.
  out['treat'] = [
    for (var c = 0; c < 10; c++)
      one(.8, (m) {
        final n = penta[c % penta.length] + 12;
        m.tone(mf(n), 0, .22, type: 'triangle', v: .08, echoSend: true, verbSend: .2);
        m.tone(mf(n + 12), .04, .16, v: .04);
      }),
  ];
  out['hat'] = [
    one(1.6, (m) {
      for (var k = 0; k < 5; k++) {
        m.tone(mf(72 + [0, 4, 7, 12, 16][k]), k * .06, .4, type: 'triangle', v: .09, echoSend: true);
      }
      m.noise(.0, .3, 6000, 2, .025, rnd);
    }),
  ];
  out['heart'] = [
    one(1.0, (m) {
      m.tone(mf(76), 0, .25, v: .1, echoSend: true);
      m.tone(mf(81), .1, .35, v: .1, echoSend: true);
    }),
  ];
  out['drum'] = [
    for (var k = 0; k < 2; k++)
      one(1.0, (m) {
        m.tone(110.0 + k * 10, 0, .35, from: 190, glide: .08, v: .35, verbSend: .2);
        m.tone(500, .02, .25, from: 250, glide: .2, type: 'triangle', v: .06);
      }),
  ];
  // Boop! A squeaky pop and a confetti sparkle.
  out['boop'] = [
    for (var k = 0; k < 3; k++)
      one(1.0, (m) {
        m.tone(700.0 + k * 60, 0, .12, from: 380, glide: .08, v: .14, verbSend: .1);
        m.noise(.05, .25, 5000, 1.5, .03, rnd);
        for (var j = 0; j < 3; j++) {
          m.tone(mf(84 + [0, 4, 7][j] + k), .08 + j * .04, .2, type: 'triangle', v: .04, echoSend: true);
        }
      }),
  ];
  out['bonk'] = [
    for (var k = 0; k < 2; k++)
      one(.5, (m) {
        m.tone(300.0 - k * 30, 0, .12, from: 420, glide: .1, type: 'triangle', v: .12);
      }),
  ];
  // A tiny "shing" when a ninja pup gets ready.
  out['windup'] = [one(.6, (m) => m.tone(mf(96), 0, .18, type: 'triangle', v: .02, echoSend: true))];
  // Whoosh of a thrown foam star.
  out['throw'] = [for (var k = 0; k < 3; k++) one(.6, (m) => m.noise(0, .28, 1200.0 + k * 300, 1.4, .05, rnd, sweepTo: 3500))];
  out['thunk'] = [
    one(.4, (m) {
      m.tick(500, .12, 0, rnd);
      m.tone(240, 0, .06, from: 320, glide: .03, v: .05);
    }),
  ];
  out['hurt'] = [
    one(1.0, (m) {
      m.tone(mf(76), 0, .15, type: 'triangle', v: .12);
      m.tone(mf(70), .13, .3, type: 'triangle', v: .12, from: mf(72), glide: .2);
    }),
  ];
  out['fall'] = [one(1.0, (m) => m.tone(600, 0, .6, to: 180, type: 'triangle', v: .09))];
  out['oops'] = [
    one(2.0, (m) {
      m.tone(mf(72), 0, .2, type: 'triangle', v: .12);
      m.tone(mf(67), .18, .2, type: 'triangle', v: .12);
      m.tone(mf(64), .36, .5, type: 'triangle', v: .12);
      m.noise(.3, .4, 1500, .8, .05, rnd);
    }),
  ];
  out['checkpoint'] = [
    one(1.8, (m) {
      for (var k = 0; k < 4; k++) {
        m.tone(mf(67 + [0, 5, 9, 12][k]), k * .08, .5, v: .09, echoSend: true);
      }
    }),
  ];
  out['win'] = [
    one(3.4, (m) {
      final ns = [67, 72, 76, 79, 84, 88];
      for (var k = 0; k < ns.length; k++) {
        m.tone(mf(ns[k]), k * .09, .8, type: 'triangle', v: .1, echoSend: true);
      }
      for (final n in [60, 64, 67, 72]) {
        m.tone(mf(n), .55, 1.8, type: 'triangle', a: .03, v: .06);
      }
      for (var k = 0; k < 4; k++) {
        m.noise(.55 + k * .12, .2, 7000, 2, .02, rnd);
      }
    }),
  ];
  out['click'] = [one(.4, (m) => m.tone(mf(84), 0, .07, type: 'triangle', v: .022))];
  // The wiener dog boss trots in: a goofy "da-da-DAAA" on a kazoo-ish saw.
  out['bossIn'] = [
    one(2.0, (m) {
      for (var k = 0; k < 3; k++) {
        m.tone(mf([60, 62, 67][k]), k * .14, k == 2 ? .5 : .13, type: 'sawtooth', v: .05, lp: 1400, verbSend: .15);
      }
      m.tone(98, 0, .4, from: 140, glide: .1, v: .18);
    }),
  ];
  // Waggly bum wiggle: a wobbly little trill.
  out['wiggle'] = [
    one(.8, (m) {
      for (var k = 0; k < 4; k++) {
        m.tone(mf(k.isEven ? 74 : 77), k * .07, .08, type: 'triangle', v: .05);
      }
    }),
  ];
  // Cartoon poop launch: a silly low "pbbt".
  out['poop'] = [
    for (var k = 0; k < 3; k++)
      one(.6, (m) {
        m.tone(120.0 + k * 15, 0, .18, from: 70, glide: .05, type: 'sawtooth', v: .09, lp: 700, verbSend: .05);
        m.noise(0, .12, 400, 1.2, .05, rnd);
      }),
  ];
  // Soft squishy splat on the ground.
  out['splat'] = [
    for (var k = 0; k < 2; k++)
      one(.6, (m) {
        m.noise(0, .2, 900.0 - k * 150, 1, .08, rnd, sweepTo: 250);
        m.tone(170, 0, .1, from: 260, glide: .06, v: .08);
      }),
  ];
  // Booped the boss: a big springy boing up.
  out['bossHit'] = [
    one(1.2, (m) {
      m.tone(mf(79), 0, .2, from: mf(67), glide: .12, type: 'triangle', v: .12, verbSend: .1);
      m.tone(mf(86), .12, .3, type: 'triangle', v: .06, echoSend: true);
      m.noise(.05, .25, 5000, 1.5, .03, rnd);
    }),
  ];
  // House: a friendly two-note "woof" (low triangle bark).
  out['woof'] = [
    for (var k = 0; k < 3; k++)
      one(.7, (m) {
        m.tone(330.0 + k * 40, 0, .1, from: 220, glide: .04, type: 'sawtooth', v: .07, lp: 1100, verbSend: .1);
        m.tone(300.0 + k * 40, .14, .14, from: 200, glide: .05, type: 'sawtooth', v: .07, lp: 1000, verbSend: .1);
      }),
  ];
  // A new friend moved in: doorbell ding-dong, then a happy arpeggio.
  out['newdog'] = [
    one(2.6, (m) {
      m.tone(mf(76), 0, .6, v: .1, verbSend: .3);
      m.tone(mf(72), .35, .8, v: .1, verbSend: .3);
      for (var k = 0; k < 4; k++) {
        m.tone(mf(72 + [0, 4, 7, 12][k]), .9 + k * .08, .4, type: 'triangle', v: .07, echoSend: true);
      }
    }),
  ];
  // Bath: a splashy wash, little bubble pops, a rubber duck squeak, a clean sparkle.
  out['splash'] = [
    one(1.4, (m) {
      m.noise(0, .6, 2500, .7, .1, rnd, sweepTo: 600);
      m.tone(200, 0, .15, from: 400, glide: .1, v: .08);
    }),
  ];
  out['bubbles'] = [
    for (var k = 0; k < 3; k++)
      one(.8, (m) {
        for (var j = 0; j < 4; j++) {
          final f = 600.0 + rnd.nextDouble() * 700 + k * 80;
          m.tone(f * 1.6, j * .06 + rnd.nextDouble() * .03, .06, from: f, glide: .04, v: .045, verbSend: .1);
        }
      }),
  ];
  out['squeak'] = [
    for (var k = 0; k < 2; k++)
      one(.6, (m) {
        m.tone(1500.0 + k * 150, 0, .16, from: 1000, glide: .06, to: 1300, type: 'triangle', v: .06, lp: 2600, bp: true, q: 3);
      }),
  ];
  out['sparkle'] = [
    one(1.8, (m) {
      for (var k = 0; k < 6; k++) {
        m.tone(mf(84 + [0, 4, 7, 12, 16, 19][k]), k * .06, .3, type: 'triangle', v: .05, echoSend: true);
      }
      m.noise(.0, .5, 8000, 2, .02, rnd);
    }),
  ];
  return out;
}

/// A bouncy little ninja march in a pentatonic scale: taiko-ish thumps, a
/// plucky koto-like melody and a walking bass. 16 bars, loops without a gap.
Future<Float32List> renderMusic({Future<void> Function()? yieldFn}) async {
  const roots = [50, 48, 46, 48, 50, 53, 46, 45];
  const scale = [62, 64, 67, 69, 71, 74, 76, 79, 81, 83];
  const bars = 16, steps = bars * 8;
  final loopSecs = steps * beat / 2;
  final m = Mix(loopSecs + 6);
  final rnd = mulberry(2027);
  var walk = 4;
  for (var s = 0; s < steps; s++) {
    final t = s * beat / 2, bar = s >> 3, e = s & 7;
    final root = roots[(bar >> 1) % roots.length];
    // Taiko on 1 and 3, a lighter tap on the "and" of 4.
    if (e == 0 || e == 4) m.tone(95, t, .25, from: 160, glide: .05, v: .16, verbSend: .25);
    if (e == 7 && bar.isOdd) m.tone(140, t, .12, from: 200, glide: .04, v: .07, verbSend: .2);
    // Shaker on every off-beat.
    if (e.isOdd) m.tone(6200, t, .025, type: 'triangle', v: .006, verbSend: .1);
    // Bass: root and fifth, bouncing.
    if (e == 0) m.tone(mf(root - 12), t, beat * .8, type: 'triangle', a: .005, v: .12, verbSend: .2);
    if (e == 3) m.tone(mf(root - 5), t, beat * .5, type: 'triangle', a: .005, v: .09, verbSend: .2);
    if (e == 6) m.tone(mf(root - 12), t, beat * .5, type: 'triangle', a: .005, v: .08, verbSend: .2);
    // Soft pad chord at the start of each two bars.
    if (e == 0 && bar.isEven) {
      for (final iv in [12, 19, 24]) {
        m.tone(mf(root + iv), t, beat * 7, type: 'triangle', a: .3, v: .012, lp: 1400, verbSend: 1);
      }
    }
    // Melody: plucks that wander the scale, resting every fourth bar's end.
    final quiet = bar % 4 == 3 && e >= 4;
    final pr = quiet ? 0.0 : (e.isOdd ? .3 : .65);
    if (rnd() < pr) {
      walk = math.max(0, math.min(scale.length - 1, walk + (rnd() * 5).floor() - 2));
      final n = scale[walk];
      m.tone(mf(n), t, beat * .45, type: 'triangle', a: .002, v: .05, echoSend: true, verbSend: .4);
      m.tone(mf(n + 12), t, .05, a: .001, v: .012);
    }
    if (yieldFn != null && e == 7) await yieldFn();
  }
  return m.finish(gain: 1.4, wrap: true, loopLen: (loopSecs * sampleRate).round());
}

/// 16-bit mono WAV file bytes for native players.
Uint8List toWav(Float32List s) {
  final data = ByteData(44 + s.length * 2);
  void str(int o, String v) {
    for (var i = 0; i < v.length; i++) {
      data.setUint8(o + i, v.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + s.length * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, s.length * 2, Endian.little);
  for (var i = 0; i < s.length; i++) {
    data.setInt16(44 + i * 2, (s[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}
