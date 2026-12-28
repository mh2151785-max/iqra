// The guide in English: every page and every sentence of it.
//
// The guide is the one screen whose copy lives in a data list rather than in
// `Tr.t('...')` literals, so the coverage test that reads call sites cannot see
// it. This walks the list itself: with the language set to English, no title
// and no paragraph may come back as its Arabic self.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/ui/guide_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  test('every guide page has an English title and body', () {
    Settings.instance.language = 'en';
    expect(Tr.isEnglish, isTrue);
    final List<String> missing = <String>[];
    for (final GuideSection s in kGuide) {
      final String title = Tr.t(s.title);
      if (title == s.title) missing.add('title: ${s.title}');
      for (final String line in s.body) {
        final String en = Tr.t(line);
        if (en == line) missing.add('body: ${line.substring(0, 24)}...');
      }
    }
    expect(missing, isEmpty,
        reason: 'these guide strings have no English entry in strings.dart');
  });

  test('the guide keeps eleven pages in both languages', () {
    // Eleven on 27 December: the nine that were there, plus «آية الصلاة» and
    // «الصلاة على النبي», the two features this release added.
    Settings.instance.language = 'en';
    expect(kGuide.length, 11);
    Settings.instance.language = 'ar';
    expect(kGuide.length, 11);
  });
}
