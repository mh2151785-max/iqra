// Does the setting that reproduces page 129 hold for the whole mushaf? Every
// page is laid out at the reader's own width and size and its line count is
// counted. The print's page is fifteen lines; a page that needs more is a page
// whose words this size cannot hold.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/mushaf_pagination.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    final FontLoader loader = FontLoader('UthmanicHafs')
      ..addFont(Future<ByteData>.value(
          await rootBundle.load('packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf')));
    await loader.load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await MushafLayout.instance.load();
  });

  test('lines per page at the reader size', () async {
    const double width = 540 * (1 - 2 * 0.042);
    const double size = 540 * 0.0550;
    final TextStyle style = TextStyle(
        fontFamily: IqraFonts.mushaf, fontSize: size, height: 65.5 / size);
    final Map<int, int> lines = <int, int>{};
    for (int p = 1; p <= 604; p++) {
      final List<Ayah> ayahs = await Content.instance.ayahsOfPrintedPage(p);
      if (ayahs.isEmpty) continue;
      final String text = ayahs.map((Ayah a) => '${a.text} ${a.ayah}').join(' ');
      final TextPainter tp = TextPainter(
        text: TextSpan(text: text, style: style),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
      )..layout(maxWidth: width);
      lines[p] = tp.computeLineMetrics().length;
      tp.dispose();
    }
    final List<int> over = lines.entries
        .where((MapEntry<int, int> e) => e.value > 15)
        .map((MapEntry<int, int> e) => e.key)
        .toList();
    // ignore: avoid_print
    print('PAGES=${lines.length} OVER15=${over.length} worst=${lines.entries.reduce((MapEntry<int, int> a, MapEntry<int, int> b) => a.value >= b.value ? a : b).key}:${lines.values.reduce((int a, int b) => a > b ? a : b)} p129=${lines[129]} sample_over=${over.take(12).toList()}');
  });
}
