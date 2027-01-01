// Every surah name a label can carry, in the language that label is written in.
//
// The mushaf's own header stays Arabic - that is the page. Everything else that
// names a surah (a card, a bookmark, a search row, the player, a share line) is
// chrome and follows the language. This walks all 114 against the English table
// and renders the share card in English to read the line it actually draws.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/core/surah_names_en.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/ayah_share_card.dart';
import 'package:iqra/ui/ayah_share_page.dart' show shareSurahName;

Future<void> _font(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

bool _hasArabic(String s) =>
    s.runes.any((int r) => r >= 0x0600 && r <= 0x06FF);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _font('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
    ]);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
  });

  test('all 114 have an English name, and none of them is Arabic', () {
    Settings.instance.language = 'en';
    expect(kSurahNamesEn.length, 114);
    final List<int> missing = <int>[];
    final List<int> arabic = <int>[];
    for (int s = 1; s <= 114; s++) {
      final String en = surahNameEn(s);
      if (en.trim().isEmpty) missing.add(s);
      if (_hasArabic(en)) arabic.add(s);
      if (shareSurahName(s) != en) missing.add(s);
    }
    expect(missing, isEmpty, reason: 'no English name for $missing');
    expect(arabic, isEmpty, reason: 'still Arabic: $arabic');
  });

  test('in Arabic the label is the mushaf name, in English it is the table', () {
    Settings.instance.language = 'en';
    expect(shareSurahName(2), 'Al-Baqarah');
    expect(shareSurahName(3), 'Aal Imran');
    expect(shareSurahName(114), 'An-Nas');
    Settings.instance.language = 'ar';
    expect(shareSurahName(2), Content.instance.surahNameOf(2));
    expect(_hasArabic(shareSurahName(2)), isTrue);
  });

  testWidgets('the share card in English names the surah in English', (
    WidgetTester tester,
  ) async {
    Settings.instance.language = 'en';
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Center(
          child: AyahShareCard(
            text: 'إِنَّا لِلَّهِ وَإِنَّا إِلَيْهِ رَاجِعُونَ',
            surahName: shareSurahName(2),
            ayah: 156,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final Iterable<String> texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((Text t) => t.data ?? '');
    // ignore: avoid_print
    print('SHARE-EN ${texts.toList()}');
    final String line = texts.firstWhere((String s) => s.contains('|'));
    expect(line.contains('Al-Baqarah'), isTrue, reason: line);
    expect(line.contains('156'), isTrue, reason: line);
    expect(_hasArabic(line), isFalse, reason: line);
    Settings.instance.language = 'ar';
  });
}
