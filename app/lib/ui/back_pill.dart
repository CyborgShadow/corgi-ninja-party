// Small "go back" pills: "All games" on the title screen (web only) and
// "Menu" while playing. The chevron is painted, never a font glyph, so no
// fallback font is ever fetched.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import 'theme.dart';
import 'widgets.dart';

const allGamesUrl = 'https://cyborgshadow.com/';

void openAllGames() => launchUrl(Uri.parse(allGamesUrl), webOnlyWindowName: '_self');

/// True where the "All games" pill belongs (the web build only).
bool get showAllGames => kIsWeb;

class BackPill extends StatelessWidget {
  final String text;
  final String semantics;
  final VoidCallback onTap;
  const BackPill(this.text, {super.key, required this.semantics, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: Semantics(
        button: true,
        label: semantics,
        excludeSemantics: true,
        child: Press(
          onTap: onTap,
          color: p.surf,
          shadow: p.line,
          radius: 99,
          minHeight: 44,
          padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 24),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(size: const Size(16, 18), painter: _Chevron(p.ink)),
                const SizedBox(width: 6),
                Text(text, maxLines: 1, style: fredoka(17, p.ink, height: 1.1)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Chevron extends CustomPainter {
  final Color color;
  _Chevron(this.color);
  @override
  void paint(Canvas c, Size s) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(s.width * .72, s.height * .14)
      ..lineTo(s.width * .3, s.height * .5)
      ..lineTo(s.width * .72, s.height * .86);
    c.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_Chevron old) => old.color != color;
}
