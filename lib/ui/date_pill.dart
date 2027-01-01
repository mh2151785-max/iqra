// The home screen's date: one line, both calendars, in a pill that hugs it.
//
// The owner sent a screenshot of his installed build with this line circled and
// asked for the line itself, bold, inside a small oval. So this is the line the
// app already had - «الجمعة ٢٣ رجب ١٤٤٨ هـ | ١ يناير ٢٠٢٧» - with the weight
// turned up and a stadium behind it, and nothing else changed.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/format.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import '../data/hijri_date.dart';

class HomeDatePill extends StatelessWidget {
  const HomeDatePill({super.key, this.now, required this.onTap});

  /// Injectable clock, so a frame can stand on a day it chose.
  final DateTime Function()? now;

  /// Opens the calendar page. The month never grows on the home screen.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final DateTime d = (now ?? DateTime.now)();
    final HijriDate hd = HijriService.instance.dateOf(d);
    final bool latin = Settings.instance.latinDigits;
    // Glass: a frosted pane, not a painted chip. The recipe is the same on both
    // themes - a white sheen that falls off downwards, a light edge, a soft
    // shadow under it - but the alphas drop on the dark screen, where a light
    // pane would read as a grey box stuck on the page.
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final List<Color> sheen = dark
        ? <Color>[const Color(0x1FFFFFFF), const Color(0x0AFFFFFF)]
        : <Color>[const Color(0xB8FFFFFF), const Color(0x59FFFFFF)];
    // Blue and lavender as light falling on the edge, never as ink drawn round
    // it. The rim is brightest at the top and fades out by 45 per cent down; the
    // inner highlight sits on the top edge alone and is blurred.
    final ColorScheme cs = Theme.of(context).colorScheme;
    final Color blue = cs.primary;
    final Color lavender = dark
        ? Color.alphaBlend(blue.withValues(alpha: 0.55), cs.primaryContainer)
        : Color.alphaBlend(blue.withValues(alpha: 0.26), cs.primaryContainer);
    final Color rimTop = (dark ? lavender : blue).withValues(alpha: dark ? 0.60 : 0.55);
    final Color innerLight = lavender.withValues(alpha: dark ? 0.45 : 0.70);
    final Color shade =
        dark ? const Color(0x70000000) : const Color(0x1F14172B);
    return Semantics(
      button: true,
      label: Tr.t('التقويم'),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: <BoxShadow>[
            BoxShadow(color: shade, blurRadius: 10, offset: const Offset(0, 2)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Stack(
              children: <Widget>[
                // The glass itself: the sheen falls off downwards.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: sheen,
                      ),
                    ),
                  ),
                ),
                // A lit top edge, inside the rim.
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.center,
                          colors: <Color>[innerLight, const Color(0x00FFFFFF)],
                        ),
                      ),
                    ),
                  ),
                ),
                // The edges are light, not lines: a rim that is bright along
                // the top and gone by the time it reaches the bottom, and a
                // soft inner highlight on the top edge only. No crisp stroke
                // anywhere, so the pill belongs to a screen whose every other
                // surface is a flat card with a soft shadow.
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _GlassEdge(rim: rimTop, highlight: innerLight),
                    ),
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    customBorder: const StadiumBorder(),
                    child: Padding(
                      // Hugs the text: no fixed width, and the vertical padding
                      // keeps the row's own height so nothing under it moves.
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 3),
                      child: Text(
                        '${fmtHijriDate(hd, d, latin: latin)} | '
                        '${fmtGregorian(d, latin: latin)}',
                        key: const Key('home-date-pill'),
                        maxLines: 1,
                        style: (t.bodySmall ?? const TextStyle()).copyWith(
                          // A small step up, not a jump: he asked for slightly
                          // bigger, and his father reads this line.
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The pill's edges as light: a rim that fades out on the way down and a
/// blurred highlight along the top. Both are painted, so neither takes space
/// and the pill's footprint is exactly what the text and its padding make.
class _GlassEdge extends CustomPainter {
  const _GlassEdge({required this.rim, required this.highlight});

  final Color rim;
  final Color highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect r = Offset.zero & size;
    final double radius = size.height / 2;
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = ui.Gradient.linear(
        r.topCenter,
        r.bottomCenter,
        <Color>[rim, rim.withValues(alpha: 0.0)],
        <double>[0.0, 0.45],
      );
    canvas.drawRRect(
      RRect.fromRectAndRadius(r.deflate(0.5), Radius.circular(radius)),
      stroke,
    );

    final Paint inner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.1)
      ..shader = ui.Gradient.linear(
        r.topCenter,
        r.center,
        <Color>[highlight, highlight.withValues(alpha: 0.0)],
        <double>[0.0, 0.55],
      );
    canvas.drawRRect(
      RRect.fromRectAndRadius(r.deflate(2.2), Radius.circular(radius)),
      inner,
    );
  }

  @override
  bool shouldRepaint(_GlassEdge old) =>
      old.rim != rim || old.highlight != highlight;
}
