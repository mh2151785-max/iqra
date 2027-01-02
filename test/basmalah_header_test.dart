// The line above a surah is one line, and it is 1:1's.
//
// Two of the 113 stored headers - surahs 95 and 97 - carry a shadda where a
// kasra belongs, 39 characters against the 38 every other header has. That is
// in Tanzil's own export, and our dataset's meta records it as left verbatim
// on purpose: the licence says the text may not be changed, and a repaired
// copy would no longer match the checksum of the file the owner approved.
//
// So the dataset keeps its bytes and the app draws the header from 1:1. This
// test holds the thing the reader sees: every header on every screen is the
// same string, and it is 1:1's.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
  });

  test('every basmalah header is 1:1, character for character', () async {
    final List<Ayah> all = await Content.instance.allAyahs();
    final Ayah first =
        all.firstWhere((Ayah a) => a.surah == 1 && a.ayah == 1);
    final String canonical = first.text;

    expect(canonical.length, 38,
        reason: 'the basmalah line is 38 characters in the Uthmani text');

    final List<Ayah> headers =
        all.where((Ayah a) => a.bismillahText != null).toList();
    expect(headers.length, 113,
        reason: 'every surah opens with it except at-Tawbah, and 1:1 is one');

    final List<String> wrong = <String>[
      for (final Ayah a in headers)
        if (a.bismillahText != canonical)
          '${a.surah}:${a.ayah} ${a.bismillahText!.length} chars',
    ];
    expect(wrong, isEmpty,
        reason: 'these rows would draw a header that is not 1:1: $wrong');

    for (final Ayah a in headers) {
      expect(a.bismillahText!.length, 38,
          reason: 'surah ${a.surah} draws a header of the wrong length');
    }
  });

  test('surah 9 has no header, and every other surah has one', () async {
    final List<Ayah> all = await Content.instance.allAyahs();
    for (final Ayah a in all.where((Ayah a) => a.ayah == 1)) {
      if (a.surah == 9) {
        expect(a.bismillahText, isNull,
            reason: 'at-Tawbah opens without a basmalah');
      } else {
        expect(a.bismillahText, isNotNull,
            reason: 'surah ${a.surah} opens without its header');
      }
    }
  });
}
