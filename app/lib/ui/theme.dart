import 'package:flutter/widgets.dart';

/// Studio colors, in light and dark versions.
class Pal {
  final Color bg, ink, soft, surf, panel, line, cloud;
  const Pal(this.bg, this.ink, this.soft, this.surf, this.panel, this.line, this.cloud);
  static const light = Pal(
    Color(0xFFFFD36E),
    Color(0xFF2A1846),
    Color(0xFF5A4A7A),
    Color(0xFFFFFBF2),
    Color(0xFFFFF3DC),
    Color(0xFF2A1846),
    Color(0x8CFFFFFF),
  );
  static const dark = Pal(
    Color(0xFF2A1846),
    Color(0xFFFFF4E2),
    Color(0xFFD0C4EE),
    Color(0xFF3B2A63),
    Color(0xFF2F2052),
    Color(0xFFFFC93C),
    Color(0x0FFFF1E0),
  );
  static Pal of(BuildContext c) => MediaQuery.platformBrightnessOf(c) == Brightness.dark ? dark : light;
}

const accent = Color(0xFFFF6B2C); // corgi orange
const plum = Color(0xFF2A1846);
const party = Color(0xFF7B6CFF);

TextStyle fredoka(double size, Color color, {double weight = 600, double height = 1.15}) =>
    TextStyle(fontFamily: 'Fredoka', fontSize: size, color: color, height: height, fontVariations: [FontVariation('wght', weight)]);

TextStyle nunito(double size, Color color, {double weight = 700, double height = 1.4}) =>
    TextStyle(fontFamily: 'Nunito', fontSize: size, color: color, height: height, fontVariations: [FontVariation('wght', weight)]);
