// Item 4, measured: does the wash cover exactly the ayah and nothing else?
//
// The range the painter washes is a pair of character offsets into the run the
// page builds. This test builds that run with the real ayahs of a real page and
// checks, per ayah, that the characters between litStart and litEnd ARE the
// ayah's own text followed by its medallion - no more, no less - and that the
// mark's rects are not thin slivers (a zero-width box at a line break is the
// vertical bar the owner circled).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/quran_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    await MushafLayout.instance.load();
  });

  /// The plain text the run is made of: every span's text, one character per
  /// placeholder - exactly what the painter indexes into.
  String plainOf(List<InlineSpan> spans) {
    final StringBuffer b = StringBuffer();
    for (final InlineSpan sp in spans) {
      b.write(sp is TextSpan ? (sp.text ?? '') : '\uFFFC');
    }
    return b.toString();
  }

  Future<void> checkPage(int page, TextStyle style, double width) async {
    final List<Ayah> ayahs = await MushafLayout.instance.ayahsOfPage(page);
    expect(ayahs, isNotEmpty, reason: 'page $page has ayahs');

    for (final Ayah target in ayahs) {
      final List<MushafSection> secs = mushafSections(
        ayahs: ayahs,
        tone: IqraPageTone.paper,
        showNumbers: true,
        numeral: (int n) => '$n',
        hasNote: (int s, int a) => false,
        surahName: (int s) => surahNameFor(s),
        highlightSurah: target.surah,
        highlightAyah: target.ayah,
        highlightColor: const Color(0x33C0603A),
      );
      final MushafSection sec = secs.firstWhere(
          (MushafSection s) => s.litStart != null,
          orElse: () => secs.first);
      expect(sec.litStart, isNotNull,
          reason: 'page $page ayah ${target.ayah}: nothing was marked');
      final String plain = plainOf(sec.spans);
      final String washed = plain.substring(sec.litStart!, sec.litEnd!);
      // The wash must start at the ayah's first character and end at its
      // medallion: the digits the page draws for this ayah.
      // Against mushafDrawn(text): the page is drawn from the stripped copy
      // (U+06DF, the small high waw and yeh, the waqf marks are dropped by the
      // owner's decision of 29 December), while the database keeps the text
      // whole. Comparing the raw text asks the page to draw what it must not.
      final String drawn = mushafDrawn(target.text);
      expect(washed.startsWith(drawn), isTrue,
          reason: 'page $page ayah ${target.ayah}: the wash starts at '
              '«${washed.substring(0, washed.length.clamp(0, 24))}» instead of '
              '«${drawn.substring(0, drawn.length.clamp(0, 24))}»');
      final String tail = washed.substring(drawn.length);
      expect(RegExp(r'^[٠-٩]+$').hasMatch(tail), isTrue,
          reason: 'page $page ayah ${target.ayah}: after the words the wash '
              'carries «$tail», which is not only the medallion');

      // And the rects: no sliver, no rect wider than the column.
      final AyahHighlightPainter painter = AyahHighlightPainter(
        spans: sec.spans,
        placeholders: sec.placeholders,
        style: style,
        start: sec.litStart!,
        end: sec.litEnd!,
        wash: const Color(0x33C0603A),
      );
      final AyahMarkLayout layout = painter.computeMarkLayout(Size(width, 600));
      for (final Rect r in layout.rects) {
        expect(r.width, greaterThan(6),
            reason: 'page $page ayah ${target.ayah}: a ${r.width.toStringAsFixed(1)} dp '
                'wide sliver at y=${r.top.toStringAsFixed(1)} - that is the '
                'vertical bar he circled');
        expect(r.left, greaterThanOrEqualTo(-6.1));
        expect(r.right, lessThanOrEqualTo(width + 6.1));
      }
    }
  }

  test('al-Fatiha, page 1: every ayah washes its own words and medallion',
      () async {
    await checkPage(1, IqraMushafText.at(0), 342);
  });

  test('al-Kawthar and al-Ikhlas, page 604', () async {
    await checkPage(604, IqraMushafText.at(0), 342);
  });

  test('a page whose ayahs wrap over three and four lines', () async {
    // al-Baqarah's long ayahs: page 3 carries 2:14-2:20 and page 2 carries the
    // long opening of al-Baqarah.
    await checkPage(3, IqraMushafText.at(0), 342);
    await checkPage(2, IqraMushafText.at(0), 342);
  });
}

