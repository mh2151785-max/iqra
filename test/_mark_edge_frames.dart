// The recitation mark's top edge against its own line box, drawn.
//
// mark_accuracy_test measures two numbers it does not show: on a short ayah the
// mark's top is 1.31 above the line box it belongs to, and on a six-line ayah it
// is 6.0 above. This paints the section, the mark and the line boxes on one
// canvas so the overshoot can be looked at, and prints the numbers per line.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/quran_page.dart';

import 'support/run_dir.dart';

const double kWidth = 300;
const Color kWash = Color(0x66C0504D);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final FontLoader loader = FontLoader('UthmanicHafs')
      ..addFont(rootBundle
          .load('packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf'));
    await loader.load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
  });

  const IqraPageTone tone = IqraPageTone.paper;
  final TextStyle style = IqraMushafText.at(1, color: tone.ink);

  TextPainter lay(MushafSection sec) {
    final TextPainter tp = TextPainter(
      text: TextSpan(children: sec.spans, style: style),
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
      strutStyle: mushafStrut(style),
      textHeightBehavior: const TextHeightBehavior(),
    );
    tp.setPlaceholderDimensions(sec.placeholders);
    tp.layout(maxWidth: kWidth);
    return tp;
  }

  List<Rect> textLines(TextPainter tp, int start, int end) {
    final Map<int, Rect> per = <int, Rect>{};
    for (final TextBox b in tp.getBoxesForSelection(
      TextSelection(baseOffset: start, extentOffset: end),
      boxHeightStyle: ui.BoxHeightStyle.tight,
    )) {
      final int key = (b.top * 2).round();
      final Rect r = Rect.fromLTRB(b.left, b.top, b.right, b.bottom);
      per[key] = per[key] == null ? r : per[key]!.expandToInclude(r);
    }
    return per.values.toList()..sort((Rect a, Rect b) => a.top.compareTo(b.top));
  }

  for (final (String tag, int page, int surah, int ayah)
      in <(String, int, int, int)>[
    ('mark-short', 604, 112, 1),
    ('mark-six-lines', 42, 2, 255),
  ]) {
    testWidgets(tag, (WidgetTester tester) async {
      final List<Ayah> ayahs = await Content.instance.ayahsOfPage(page);
      final List<MushafSection> secs = mushafSections(
        ayahs: ayahs,
        tone: tone,
        showNumbers: true,
        numeral: Settings.instance.n,
        hasNote: (int s, int a) => false,
        surahName: (int s) => '',
        highlightSurah: surah,
        highlightAyah: ayah,
        highlightColor: const Color(0xFFE2E2E7),
      );
      final MushafSection sec =
          secs.firstWhere((MushafSection s) => s.litStart != null);
      final TextPainter tp = lay(sec);
      final AyahHighlightPainter painter = AyahHighlightPainter(
        spans: sec.spans,
        placeholders: sec.placeholders,
        style: style,
        start: sec.litStart!,
        end: sec.litEnd!,
        wash: const Color(0xFFE2E2E7),
      );
      final AyahMarkLayout layout =
          painter.computeMarkLayout(const Size(kWidth, 2000));
      final List<Rect> mark = List<Rect>.of(layout.rects)
        ..sort((Rect a, Rect b) => a.top.compareTo(b.top));
      final List<Rect> text = textLines(tp, sec.litStart!, sec.litEnd!);

      // The numbers the test asserts on, line by line.
      for (int i = 0; i < mark.length && i < text.length; i++) {
        final Rect? band = layout.lineBoxOf(mark[i]);
        // ignore: avoid_print
        print('$tag line $i: mark.top ${mark[i].top.toStringAsFixed(2)} '
            'band.top ${band!.top.toStringAsFixed(2)} '
            'overshoot ${(band.top - mark[i].top).toStringAsFixed(2)}  '
            'mark.bottom ${mark[i].bottom.toStringAsFixed(2)} '
            'band.bottom ${band.bottom.toStringAsFixed(2)} '
            'text.top ${text[i].top.toStringAsFixed(2)}');
      }

      // The picture: paper, the mark, the words, then the line boxes in red and
      // the mark's own top edge in blue, one pixel, so the overshoot is a thing
      // you can see rather than a number you have to trust.
      final ui.PictureRecorder rec = ui.PictureRecorder();
      final Canvas canvas = Canvas(rec);
      canvas.drawRect(
          const Rect.fromLTWH(0, 0, kWidth, 400), Paint()..color = tone.page);
      for (final Rect r in layout.rects) {
        canvas.drawRect(r, Paint()..color = kWash);
      }
      tp.paint(canvas, Offset.zero);
      final Paint red = Paint()
        ..color = const Color(0xFFD32F2F)
        ..strokeWidth = 0.6;
      final Paint blue = Paint()
        ..color = const Color(0xFF1565C0)
        ..strokeWidth = 0.6;
      for (final Rect r in mark) {
        final Rect? band = layout.lineBoxOf(r);
        if (band == null) continue;
        canvas.drawLine(Offset(0, band.top), Offset(kWidth, band.top), red);
        canvas.drawLine(
            Offset(0, band.bottom), Offset(kWidth, band.bottom), red);
        canvas.drawLine(Offset(0, r.top), Offset(kWidth, r.top), blue);
      }
      final ui.Image img = await rec
          .endRecording()
          .toImage((kWidth * 3).round(), 400 * 3);
      final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
      File(runFile('$tag.png')).writeAsBytesSync(png!.buffer.asUint8List());
      img.dispose();
      tp.dispose();
    });
  }
}
