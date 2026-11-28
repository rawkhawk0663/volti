import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Mitlaufende Markierung für Stücke aus Scrivi: Wann welcher Takt wo steht (aus dem Info-Feld
/// `scriviMarks`, pro gespieltem Takt `[Beginn s, Ende s, Seite ab 0, x, y, b, h]` relativ zur Seite).
class PlayMark {
  const PlayMark(this.start, this.end, this.page, this.rect);
  final double start;
  final double end;

  /// PDF-Seite (ab 1, wie überall in Volti).
  final int page;

  /// Lage relativ zur Seite (0..1).
  final Rect rect;
}

class PlayMarks {
  PlayMarks._(this.marks);
  final List<PlayMark> marks;

  static PlayMarks? parse(String? json) {
    if (json == null || json.isEmpty) return null;
    try {
      final l = jsonDecode(json);
      if (l is! List) return null;
      final out = <PlayMark>[];
      for (final e in l) {
        if (e is! List || e.length < 7 || e.any((v) => v is! num)) continue;
        final v = [for (final x in e) (x as num).toDouble()];
        out.add(PlayMark(v[0], v[1], v[2].round() + 1, Rect.fromLTWH(v[3], v[4], v[5], v[6])));
      }
      out.sort((a, b) => a.start.compareTo(b.start));
      return out.isEmpty ? null : PlayMarks._(out);
    } catch (_) {
      return null;
    }
  }

  /// Takt zur Stelle [seconds] der Tonspur (null = davor oder danach).
  PlayMark? at(double seconds) {
    var lo = 0, hi = marks.length - 1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      final m = marks[mid];
      if (seconds < m.start) {
        hi = mid - 1;
      } else if (seconds >= m.end) {
        lo = mid + 1;
      } else {
        return m;
      }
    }
    return null;
  }
}

/// Zeichnet den gerade gespielten Takt auf der Seite [page] (leicht farbig hinterlegt mit Rahmen).
class PlayMarkLayer extends StatelessWidget {
  const PlayMarkLayer({super.key, required this.piece, required this.page, required this.current});

  /// Stück (Nummer in der Notenansicht) und PDF-Seite dieser Ebene.
  final int piece;
  final int page;

  /// Der gerade gespielte Takt und sein Stück (null = nichts anzeigen).
  final ValueListenable<(int, PlayMark)?> current;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ValueListenableBuilder<(int, PlayMark)?>(
      valueListenable: current,
      builder: (context, c, _) => c == null || c.$1 != piece || c.$2.page != page
          ? const SizedBox.expand()
          : CustomPaint(size: Size.infinite, painter: _MarkPainter(c.$2.rect, Theme.of(context).colorScheme.primary)),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.rect, this.color);
  final Rect rect;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(
      rect.left * size.width,
      rect.top * size.height,
      rect.width * size.width,
      rect.height * size.height,
    ).inflate(size.width * 0.004);
    final rr = RRect.fromRectAndRadius(r, Radius.circular(size.width * 0.006));
    canvas.drawRRect(rr, Paint()..color = color.withAlpha(34));
    canvas.drawRRect(
      rr,
      Paint()
        ..color = color.withAlpha(150)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.0025,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.rect != rect || old.color != color;
}
