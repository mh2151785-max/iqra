// The home screen's date: one line, both calendars, in a pill that hugs it.
//
// The owner sent a screenshot of his installed build with this line circled and
// asked for the line itself, bold, inside a small oval. So this is the line the
// app already had - «الجمعة ٢٣ رجب ١٤٤٨ هـ | ١ يناير ٢٠٢٧» - with the weight
// turned up and a stadium behind it, and nothing else changed.
import 'dart:ui' show ImageFilter;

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
    final Color edge =
        dark ? const Color(0x33FFFFFF) : const Color(0xE6FFFFFF);
    final Color shade =
        dark ? const Color(0x66000000) : const Color(0x14000000);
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
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: sheen,
                ),
                border: Border.all(color: edge, width: 0.8),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  customBorder: const StadiumBorder(),
                  child: Padding(
                    // Hugs the text: no fixed width, and the vertical padding
                    // keeps the row's own height so nothing under it moves.
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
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
            ),
          ),
        ),
      ),
    );
  }
}
